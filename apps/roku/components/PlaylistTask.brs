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

    maxBytes = 32 * 1024 * 1024
    reader = CmtvPlaylistReader(address, allowHttp, 2500)
    reader.parser.sectionLimits = { tv: 1000, movies: 750, series: 750 }
    timer = CreateObject("roTimespan")
    timer.Mark()
    while timer.TotalMilliseconds() < 40000
        message = wait(200, port)
        complete = type(message) = "roUrlEvent"
        if complete
            status = CmtvPlaylistResponseStatus(message.GetResponseCode())
            if status <> "ok" then return { status: status }
        end if

        size = 0
        if filesystem.Exists(file)
            fileInfo = filesystem.Stat(file)
            if type(fileInfo) = "roAssociativeArray"
                if fileInfo.DoesExist("size") then size = fileInfo.size
            end if
        end if

        readable = size
        if size > maxBytes then readable = maxBytes
        result = CmtvReadPlaylistBlocks(reader, file, readable, complete and size <= maxBytes)
        if result <> invalid
            if not complete then transfer.AsyncCancel()
            return result
        end if

        if complete or size >= maxBytes
            if not complete then transfer.AsyncCancel()
            return CmtvFinishPlaylist(reader.parser, size > maxBytes or not complete)
        end if
    end while

    transfer.AsyncCancel()
    if reader.parser.entries.Count() > 0 then return CmtvFinishPlaylist(reader.parser, true)
    return { status: "timeout" }
end function
