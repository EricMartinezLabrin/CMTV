function CmtvXtreamBase(input as string) as string
    address = input.Trim()
    if Len(address) > 512 then return ""
    if Instr(1, address, "://") = 0 then address = "https://" + address

    pattern = CreateObject("roRegex", "^https?://([a-z0-9.-]+|\[[0-9a-f:.]+\])(:[0-9]{1,5})?(/[a-z0-9._~/-]*)?$", "i")
    if not pattern.IsMatch(address) then return ""
    while Right(address, 1) = "/"
        address = Left(address, Len(address) - 1)
    end while
    if Right(LCase(address), 4) = ".php" then return ""
    return address
end function

function CmtvXtreamPlaylistUrl(server as string, encodedUser as string, encodedPassword as string) as string
    return server + "/get.php?username=" + encodedUser + "&password=" + encodedPassword + "&type=m3u_plus&output=m3u8"
end function

function CmtvPlaylistResponseStatus(code as integer) as string
    if code = 200 then return "ok"
    if code = 401 or code = 403 then return "denied"
    if code = 404 then return "endpoint"
    return "network"
end function

function CmtvIsWebUrl(address as string) as boolean
    return CmtvMatchesWebUrl(address, CmtvWebUrlPattern())
end function

function CmtvWebUrlPattern() as object
    ' Userinfo and backslashes are excluded to keep the authority unambiguous.
    return CreateObject("roRegex", "^https?://([a-z0-9.-]+|\[[0-9a-f:.]+\])(:[0-9]{1,5})?([/?#][^\s\\]*)?$", "i")
end function

function CmtvMatchesWebUrl(address as string, pattern as object) as boolean
    if Len(address) > 4096 then return false
    return pattern.IsMatch(address)
end function

function CmtvIsSecureUrl(address as string) as boolean
    return Left(LCase(address), 8) = "https://"
end function

function CmtvStreamFormat(address as string) as string
    path = LCase(address)
    query = Instr(1, path, "?")
    if query > 0 then path = Left(path, query - 1)
    fragment = Instr(1, path, "#")
    if fragment > 0 then path = Left(path, fragment - 1)
    if Right(path, 5) = ".m3u8" then return "hls"
    if Right(path, 4) = ".mp4" or Right(path, 4) = ".m4v" or Right(path, 4) = ".mov" then return "mp4"
    if Right(path, 4) = ".mkv" then return "mkv"
    return ""
end function

function CmtvEntrySection(parser as object, address as string, format as string, group as string) as string
    route = parser.xtreamRoute.Match(address)
    if route.Count() > 1
        kind = LCase(route[1])
        if kind = "live" then return "tv"
        if kind = "movie" then return "movies"
        return "series"
    end if
    if parser.seriesGroup.IsMatch(group) then return "series"
    if parser.movieGroup.IsMatch(group) or format <> "hls" then return "movies"
    return "tv"
end function

function CmtvPlaylistMetadata(parser as object, line as string) as object
    fields = parser.metadataFields.Match(line)
    if fields.Count() < 3 then return invalid

    title = fields[2].Trim()
    if Instr(1, title, "://") > 0 then title = ""
    group = "Canales"
    match = parser.groupAttribute.Match(fields[1])
    if match.Count() > 1
        name = match[1].Trim()
        if name <> "" and Instr(1, name, "://") = 0 then group = Left(name, 80)
    end if
    link = parser.linkAttribute.Match(fields[1])
    contentId = ""
    if link.Count() > 1 then contentId = link[1]
    return { title: Left(title, 160), group: group, contentId: contentId }
end function

function CmtvPlaylistParser(address as string, allowHttp as boolean, limit as integer) as object
    quote = Chr(34)
    return {
        address: address
        allowHttp: allowHttp
        limit: limit
        entries: []
        sectionLimits: invalid
        sectionCounts: { tv: 0, movies: 0, series: 0 }
        limited: false
        metadata: invalid
        headerSeen: false
        webUrl: CmtvWebUrlPattern()
        ' Quoted attributes may contain commas. The first unquoted comma starts the title.
        metadataFields: CreateObject("roRegex", "^((?:[^" + quote + ",]|" + quote + "[^" + quote + "]*" + quote + ")*),(.*)$", "")
        groupAttribute: CreateObject("roRegex", "[ \t]group-title=" + quote + "([^" + quote + "]*)" + quote, "i")
        linkAttribute: CreateObject("roRegex", "[ \t]cmtv-id=" + quote + "([A-Za-z0-9][A-Za-z0-9_-]{0,127})" + quote, "i")
        lineBreak: CreateObject("roRegex", "\r\n|\r", "")
        header: CreateObject("roRegex", "^#EXTM3U([ \t]|$)", "i")
        hls: CreateObject("roRegex", "^#EXT-X-(STREAM-INF:|TARGETDURATION:|MEDIA-SEQUENCE:|I-FRAME-STREAM-INF:|PART:)", "i")
        xtreamRoute: CreateObject("roRegex", "^https?://[^/?#]+(?:/[^/?#]+)*/(live|movie|series)/[^/?#]+/[^/?#]+/[^/?#]+([?#]|$)", "i")
        seriesGroup: CreateObject("roRegex", "^series([ /:|_-]|$)", "i")
        movieGroup: CreateObject("roRegex", "^(pel[ií]culas|movies|vod)([ /:|_-]|$)", "i")
    }
end function

function CmtvFeedPlaylist(parser as object, body as string) as dynamic
    newline = Chr(10)
    body = parser.lineBreak.ReplaceAll(body, newline)
    bodySize = Len(body)
    bom = "﻿"
    cursor = 1
    while cursor <= bodySize
        separator = Instr(cursor, body, newline)
        if separator = 0 then separator = bodySize + 1
        lineSize = separator - cursor
        start = cursor
        cursor = separator + 1

        if lineSize > 4096
            if not parser.headerSeen then return { status: "invalid", entries: [] }
            parser.metadata = invalid
        else if lineSize > 0
            line = Mid(body, start, lineSize).Trim()
            if not parser.headerSeen
                if Left(line, Len(bom)) = bom then line = Mid(line, Len(bom) + 1)
                if line <> ""
                    if not parser.header.IsMatch(line) then return { status: "invalid", entries: [] }
                    parser.headerSeen = true
                end if
            else if parser.hls.IsMatch(line)
                section = CmtvEntrySection(parser, parser.address, "hls", "Canales")
                entry = { title: "Reproducir HLS", group: "Canales", url: parser.address, format: "hls", section: section, contentId: "" }
                return { status: "ok", entries: [entry], limited: false }
            else if Left(UCase(line), 8) = "#EXTINF:"
                parser.metadata = CmtvPlaylistMetadata(parser, line)
            else if line <> "" and Left(line, 1) <> "#"
                if CmtvMatchesWebUrl(line, parser.webUrl) and (parser.allowHttp or CmtvIsSecureUrl(line))
                    format = CmtvStreamFormat(line)
                    if format <> ""
                        if parser.entries.Count() >= parser.limit then return CmtvFinishPlaylist(parser, true)
                        metadata = parser.metadata
                        if metadata = invalid then metadata = { title: "", group: "Canales", contentId: "" }
                        section = CmtvEntrySection(parser, line, format, metadata.group)
                        count = parser.sectionCounts[section]
                        if parser.sectionLimits <> invalid and count >= parser.sectionLimits[section]
                            parser.limited = true
                        else
                            if metadata.title = "" then metadata.title = "Entrada " + (parser.entries.Count() + 1).ToStr()
                            parser.entries.Push({ title: metadata.title, group: metadata.group, url: line, format: format, section: section, contentId: metadata.contentId })
                            parser.sectionCounts[section] = count + 1
                        end if
                    end if
                end if
                parser.metadata = invalid
            end if
        end if
    end while
    return invalid
end function

function CmtvFinishPlaylist(parser as object, limited as boolean) as object
    if limited and parser.entries.Count() = 0 then return { status: "tooLarge", entries: [] }
    if not parser.headerSeen then return { status: "invalid", entries: [] }
    if parser.entries.Count() = 0 then return { status: "empty", entries: [] }
    return { status: "ok", entries: parser.entries, limited: limited or parser.limited }
end function

function CmtvPlaylistTimeout(parser as object) as object
    if parser.entries.Count() > 0 then return CmtvFinishPlaylist(parser, true)
    return { status: "timeout" }
end function

function CmtvPlaylistReader(address as string, allowHttp as boolean, limit as integer) as object
    return {
        parser: CmtvPlaylistParser(address, allowHttp, limit)
        offset: 0
        discardLine: false
        blockSize: 64 * 1024
        blocksPerRead: 0
        readAvailableLines: false
        timer: invalid
        timeoutMs: 0
        readBytes: CmtvReadPlaylistBytes
        decodeBytes: CmtvDecodePlaylistBytes
    }
end function

function CmtvReadPlaylistBytes(file as string, offset as integer, length as integer) as dynamic
    block = CreateObject("roByteArray")
    if not block.ReadFile(file, offset, length) then return invalid
    if block.Count() <> length then return invalid
    return block
end function

function CmtvDecodePlaylistBytes(block as object) as string
    return block.ToAsciiString()
end function

function CmtvReadPlaylistBlocks(reader as object, file as string, available as integer, complete as boolean) as dynamic
    blockSize = reader.blockSize
    readBytes = reader.readBytes
    decodeBytes = reader.decodeBytes
    blocks = 0
    while reader.offset < available
        if reader.timer <> invalid
            if reader.timer.TotalMilliseconds() >= reader.timeoutMs then return CmtvPlaylistTimeout(reader.parser)
        end if
        length = available - reader.offset
        if length >= blockSize
            length = blockSize
        else if not complete and not reader.readAvailableLines
            exit while
        end if

        block = readBytes(file, reader.offset, length)
        if block = invalid then return { status: "failed" }
        finalBlock = complete and reader.offset + length = available
        boundary = length
        if not finalBlock
            ' Decode only complete lines so split UTF-8 characters are re-read.
            while boundary > 0
                value = block[boundary - 1]
                if value = 10 or value = 13 then exit while
                boundary--
            end while
        end if

        if boundary = 0
            if length < blockSize then exit while
            if not reader.parser.headerSeen then return { status: "invalid" }
            reader.offset += length
            reader.parser.metadata = invalid
            reader.discardLine = true
        else
            start = 0
            if reader.discardLine
                while start < boundary
                    value = block[start]
                    start++
                    if value = 10 or value = 13
                        reader.discardLine = false
                        exit while
                    end if
                end while
            end if
            if start < boundary
                if start > 0 or boundary < length
                    block = readBytes(file, reader.offset + start, boundary - start)
                    if block = invalid then return { status: "failed" }
                end if
                result = CmtvFeedPlaylist(reader.parser, decodeBytes(block))
                if result <> invalid then return result
            end if
            reader.offset += boundary
        end if
        blocks++
        if reader.blocksPerRead > 0 and blocks >= reader.blocksPerRead then exit while
    end while
    return invalid
end function

function CmtvPlaylistEntriesSince(entries as object, published as integer) as object
    batch = []
    for index = published to entries.Count() - 1
        batch.Push(entries[index])
    end for
    return batch
end function

function CmtvParsePlaylist(body as string, address as string, allowHttp as boolean, limit as integer) as object
    parser = CmtvPlaylistParser(address, allowHttp, limit)
    result = CmtvFeedPlaylist(parser, body)
    if result <> invalid then return result
    return CmtvFinishPlaylist(parser, false)
end function

function CmtvSectionLabel(section as string) as string
    if section = "tv" then return "TV"
    if section = "movies" then return "Películas"
    return "Series"
end function

function CmtvCatalogRows(catalog as object, query as string, section as string) as object
    term = LCase(query.Trim())
    rows = []
    indexes = {}
    for each entry in catalog
        key = LCase(entry.group)
        matchesSection = section = "" or entry.section = section
        matchesTerm = term = "" or Instr(1, LCase(entry.title), term) > 0 or Instr(1, key, term) > 0
        if matchesSection and matchesTerm
            label = entry.group
            if section = "" and term <> ""
                key = entry.section + ":" + key
                label = CmtvSectionLabel(entry.section) + " · " + label
            end if
            index = indexes.Lookup(key)
            if index = invalid
                index = rows.Count()
                indexes[key] = index
                rows.Push({ label: label, entries: [] })
            end if
            rows[index].entries.Push(entry)
        end if
    end for
    return rows
end function
