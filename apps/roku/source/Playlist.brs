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
    if Len(address) > 4096 then return false
    ' Userinfo and backslashes are excluded to keep the authority unambiguous.
    pattern = CreateObject("roRegex", "^https?://([a-z0-9.-]+|\[[0-9a-f:.]+\])(:[0-9]{1,5})?([/?#][^\s\\]*)?$", "i")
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

function CmtvPlaylistMetadata(line as string) as object
    inQuotes = false
    for index = 1 to Len(line)
        character = Mid(line, index, 1)
        if character = Chr(34) then inQuotes = not inQuotes
        if character = "," and not inQuotes
            title = Mid(line, index + 1).Trim()
            if Instr(1, title, "://") > 0 then title = ""
            group = "Canales"
            quote = Chr(34)
            attribute = CreateObject("roRegex", "[ \t]group-title=" + quote + "([^" + quote + "]*)" + quote, "i")
            match = attribute.Match(Left(line, index - 1))
            if match.Count() > 1
                name = match[1].Trim()
                if name <> "" and Instr(1, name, "://") = 0 then group = Left(name, 80)
            end if
            return { title: Left(title, 160), group: group }
        end if
    end for
    return { title: "", group: "Canales" }
end function

function CmtvParsePlaylist(body as string, address as string, allowHttp as boolean, limit as integer) as object
    newline = Chr(10)
    lineBreak = CreateObject("roRegex", "\r\n|\r", "")
    body = lineBreak.ReplaceAll(body, newline)
    bodySize = Len(body)
    bom = "﻿"
    header = CreateObject("roRegex", "^#EXTM3U([ \t]|$)", "i")
    hls = CreateObject("roRegex", "^#EXT-X-(STREAM-INF:|TARGETDURATION:|MEDIA-SEQUENCE:|I-FRAME-STREAM-INF:|PART:)", "i")
    cursor = 1
    headerSeen = false
    entries = []
    metadata = invalid
    for lineNumber = 1 to 30000
        if cursor > bodySize then exit for
        separator = Instr(cursor, body, newline)
        if separator = 0 then separator = bodySize + 1
        lineSize = separator - cursor
        start = cursor
        cursor = separator + 1

        if lineSize > 4096
            if not headerSeen then return { status: "invalid", entries: [] }
            metadata = invalid
        else if lineSize > 0
            line = Mid(body, start, lineSize).Trim()
            if not headerSeen
                if Left(line, Len(bom)) = bom then line = Mid(line, Len(bom) + 1)
                if line <> ""
                    if not header.IsMatch(line) then return { status: "invalid", entries: [] }
                    headerSeen = true
                end if
            else if hls.IsMatch(line)
                entry = { title: "Reproducir HLS", group: "Canales", url: address, format: "hls" }
                return { status: "ok", entries: [entry], limited: false }
            else if Left(UCase(line), 8) = "#EXTINF:"
                metadata = CmtvPlaylistMetadata(line)
            else if line <> "" and Left(line, 1) <> "#"
                if CmtvIsWebUrl(line) and (allowHttp or CmtvIsSecureUrl(line))
                    format = CmtvStreamFormat(line)
                    if format <> ""
                        if entries.Count() >= limit then return { status: "ok", entries: entries, limited: true }
                        if metadata = invalid then metadata = { title: "", group: "Canales" }
                        if metadata.title = "" then metadata.title = "Canal " + (entries.Count() + 1).ToStr()
                        entries.Push({ title: metadata.title, group: metadata.group, url: line, format: format })
                    end if
                end if
                metadata = invalid
            end if
        end if
    end for

    if cursor <= bodySize and entries.Count() = 0 then return { status: "tooLarge", entries: [] }
    if not headerSeen then return { status: "invalid", entries: [] }
    if entries.Count() = 0 then return { status: "empty", entries: [] }
    return { status: "ok", entries: entries, limited: cursor <= bodySize }
end function

function CmtvCatalogRows(catalog as object, query as string) as object
    term = LCase(query.Trim())
    rows = []
    indexes = {}
    for each entry in catalog
        key = LCase(entry.group)
        if term = "" or Instr(1, LCase(entry.title), term) > 0 or Instr(1, key, term) > 0
            index = indexes.Lookup(key)
            if index = invalid
                index = rows.Count()
                indexes[key] = index
                rows.Push({ label: entry.group, entries: [] })
            end if
            rows[index].entries.Push(entry)
        end if
    end for
    return rows
end function
