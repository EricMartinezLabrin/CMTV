sub init()
    m.top.functionName = "LoadPlaylist"
end sub

sub LoadPlaylist()
    transfer = CreateObject("roUrlTransfer")
    address = m.top.address
    if m.top.isXtream
        address = CmtvXtreamPlaylistUrl(address, transfer.Escape(m.top.userName), transfer.Escape(m.top.password))
    end if
    allowHttp = m.top.allowHttp
    m.top.address = ""
    m.top.userName = ""
    m.top.password = ""

    result = DownloadPlaylist(transfer, address, allowHttp)
    m.top.result = result
end sub

function DownloadPlaylist(transfer as object, address as string, allowHttp as boolean) as object
    if not CmtvIsWebUrl(address) or (not allowHttp and not CmtvIsSecureUrl(address))
        return { status: "invalid" }
    end if

    transfer.SetCertificatesFile("common:/certs/ca-bundle.crt")
    transfer.EnablePeerVerification(true)
    transfer.EnableHostVerification(true)
    transfer.SetUrl(address)
    port = CreateObject("roMessagePort")
    transfer.SetMessagePort(port)

    file = "tmp:/cmtv-player-playlist.m3u"
    filesystem = CreateObject("roFileSystem")
    filesystem.Delete(file)
    if not transfer.AsyncGetToFile(file) then return { status: "network" }

    maxBytes = 8 * 1024 * 1024
    timer = CreateObject("roTimespan")
    timer.Mark()
    while timer.TotalMilliseconds() < 20000
        message = wait(200, port)
        fileInfo = filesystem.Stat(file)
        if fileInfo <> invalid
            if fileInfo.size > maxBytes
                transfer.AsyncCancel()
                filesystem.Delete(file)
                return { status: "tooLarge" }
            end if
        end if

        if type(message) = "roUrlEvent"
            status = message.GetResponseCode()
            if status <> 200
                filesystem.Delete(file)
                if status = 401 or status = 403 then return { status: "denied" }
                return { status: "network" }
            end if
            body = ReadAsciiFile(file)
            filesystem.Delete(file)
            if body = "" then return { status: "invalid" }
            if Len(body) > maxBytes then return { status: "tooLarge" }
            return CmtvParsePlaylist(body, address, allowHttp, 2500)
        end if
    end while

    transfer.AsyncCancel()
    filesystem.Delete(file)
    return { status: "timeout" }
end function
