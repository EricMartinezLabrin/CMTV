sub init()
    m.top.functionName = "LoadPlaylist"
end sub

sub LoadPlaylist()
    address = m.top.address
    username = m.top.userName
    password = m.top.password
    isXtream = m.top.isXtream
    allowHttp = m.top.allowHttp
    m.top.address = ""
    m.top.userName = ""
    m.top.password = ""

    file = "tmp:/cmtv-player-playlist-" + m.top.requestId.ToStr() + ".m3u"
    transfer = invalid
    try
        transfer = CreateObject("roUrlTransfer")
        if isXtream
            address = CmtvXtreamPlaylistUrl(address, transfer.Escape(username), transfer.Escape(password))
        end if
        result = DownloadPlaylist(transfer, address, allowHttp, file)
    catch error
        if transfer <> invalid then transfer.AsyncCancel()
        result = { status: "failed" }
    end try
    DeleteFile(file)
    m.top.result = result
end sub

function DownloadPlaylist(transfer as object, address as string, allowHttp as boolean, file as string) as object
    if not CmtvIsWebUrl(address) or (not allowHttp and not CmtvIsSecureUrl(address))
        return { status: "invalid" }
    end if

    transfer.SetCertificatesFile("common:/certs/ca-bundle.crt")
    transfer.EnablePeerVerification(true)
    transfer.EnableHostVerification(true)
    transfer.SetUrl(address)
    port = CreateObject("roMessagePort")
    transfer.SetMessagePort(port)

    filesystem = CreateObject("roFileSystem")
    if not transfer.AsyncGetToFile(file) then return { status: "network" }

    maxBytes = 8 * 1024 * 1024
    timer = CreateObject("roTimespan")
    timer.Mark()
    while timer.TotalMilliseconds() < 20000
        message = wait(200, port)
        if filesystem.Exists(file)
            fileInfo = filesystem.Stat(file)
            if type(fileInfo) = "roAssociativeArray"
                if fileInfo.DoesExist("size")
                    if fileInfo.size > maxBytes
                        transfer.AsyncCancel()
                        return { status: "tooLarge" }
                    end if
                end if
            end if
        end if

        if type(message) = "roUrlEvent"
            status = CmtvPlaylistResponseStatus(message.GetResponseCode())
            if status <> "ok" then return { status: status }
            body = ReadAsciiFile(file)
            if body = "" then return { status: "invalid" }
            if Len(body) > maxBytes then return { status: "tooLarge" }
            return CmtvParsePlaylist(body, address, allowHttp, 2500)
        end if
    end while

    transfer.AsyncCancel()
    return { status: "timeout" }
end function
