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
    if not m.top.cancelled then m.top.result = result
end sub

function DownloadPlaylist(transfer as object, address as string, allowHttp as boolean, file as string) as object
    if not CmtvIsWebUrl(address) or (not allowHttp and not CmtvIsSecureUrl(address))
        return { status: "invalid" }
    end if

    transfer.SetCertificatesFile("common:/certs/ca-bundle.crt")
    transfer.EnablePeerVerification(true)
    transfer.EnableHostVerification(true)
    transfer.RetainBodyOnError(false)
    transfer.SetUrl(address)
    port = CreateObject("roMessagePort")
    transfer.SetMessagePort(port)

    filesystem = CreateObject("roFileSystem")
    if filesystem.Exists(file)
        if not DeleteFile(file) then return { status: "failed" }
    end if
    if not transfer.AsyncGetToFile(file) then return { status: "network" }

    maxBytes = 32 * 1024 * 1024
    reader = CmtvPlaylistReader(address, allowHttp, 2500)
    reader.parser.sectionLimits = { tv: 1000, movies: 750, series: 750 }
    reader.blocksPerRead = 4
    reader.readAvailableLines = true
    timer = CreateObject("roTimespan")
    reader.timer = timer
    reader.timeoutMs = 90000
    timer.Mark()
    published = 0
    lastBatch = 0
    lastGrowth = 0
    previousSize = 0
    complete = false
    pause = 200
    while timer.TotalMilliseconds() < reader.timeoutMs
        if m.top.cancelled
            if not complete then transfer.AsyncCancel()
            return { status: "cancelled" }
        end if
        if not complete
            message = wait(pause, port)
            complete = type(message) = "roUrlEvent"
            if complete
                status = CmtvPlaylistResponseStatus(message.GetResponseCode())
                if status <> "ok" then return { status: status }
            end if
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
        elapsed = timer.TotalMilliseconds()
        if size > previousSize
            previousSize = size
            lastGrowth = elapsed
        end if
        offset = reader.offset
        result = CmtvReadPlaylistBlocks(reader, file, readable, complete and size <= maxBytes)
        stopReading = complete or size >= maxBytes
        if result = invalid and stopReading
            if reader.offset = readable or reader.offset = offset
                result = CmtvFinishPlaylist(reader.parser, reader.offset < size or not complete)
            end if
        end if

        if result = invalid and published > 0 and elapsed - lastGrowth >= 40000 and not stopReading and reader.offset = offset
            result = CmtvPlaylistTimeout(reader.parser)
        end if
        if result <> invalid
            if not complete then transfer.AsyncCancel()
            return CmtvPlaylistFinalBatch(result, published)
        end if

        count = reader.parser.entries.Count()
        if count > published and (published = 0 or elapsed - lastBatch >= 750)
            reader.timeoutMs = 300000
            lastBatch = elapsed
            m.top.result = { status: "batch", entries: CmtvPlaylistEntriesSince(reader.parser.entries, published) }
            published = count
        end if
        pause = 200
        if reader.offset > offset and reader.offset < readable then pause = 1
    end while

    if not complete then transfer.AsyncCancel()
    return CmtvPlaylistFinalBatch(CmtvPlaylistTimeout(reader.parser), published)
end function

function CmtvPlaylistFinalBatch(result as object, published as integer) as object
    if result.status = "ok" then result.entries = CmtvPlaylistEntriesSince(result.entries, published)
    return result
end function
