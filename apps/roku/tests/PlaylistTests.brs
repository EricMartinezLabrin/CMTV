sub Main()
    newline = Chr(10)

    Check("Xtream SSL by default", CmtvXtreamBase("provider.example.invalid:8443/") = "https://provider.example.invalid:8443")
    Check("Xtream explicit HTTP", CmtvXtreamBase("http://provider.example.invalid:8080") = "http://provider.example.invalid:8080")
    Check("Xtream rejects embedded userinfo", CmtvXtreamBase("https://user:pass@provider.example.invalid") = "")
    Check("Xtream rejects password-bearing links", CmtvXtreamBase("https://provider.example.invalid/get.php?password=placeholder") = "")
    Check("Xtream uses M3U Plus HLS", CmtvXtreamPlaylistUrl("https://provider.example.invalid", "test%2Buser", "test%26pass") = "https://provider.example.invalid/get.php?username=test%2Buser&password=test%26pass&type=m3u_plus&output=m3u8")
    Check("Playlist classifies rejected access", CmtvPlaylistResponseStatus(401) = "denied" and CmtvPlaylistResponseStatus(403) = "denied")
    Check("Playlist classifies missing endpoint", CmtvPlaylistResponseStatus(404) = "endpoint")
    Check("Playlist classifies timeouts and server errors", CmtvPlaylistResponseStatus(-28) = "network" and CmtvPlaylistResponseStatus(503) = "network")
    Check("URL rejects file scheme", not CmtvIsWebUrl("file:///private/list.m3u"))
    Check("URL rejects embedded credentials", not CmtvIsWebUrl("https://user:pass@provider.example.invalid/live.m3u8"))
    Check("URL rejects backslash", not CmtvIsWebUrl("https://provider.example.invalid/a" + Chr(92) + "b.m3u"))
    Check("URL accepts signed query", CmtvIsWebUrl("https://provider.example.invalid/live.m3u8?k=a%26b"))
    Check("URL accepts IPv6", CmtvIsWebUrl("https://[2001:db8::1]:8443/live.m3u8"))

    catalog = "#EXTM3U" + newline
    catalog += "#EXTINF:-1 tvg-name=" + Chr(34) + "Prueba, uno" + Chr(34)
    catalog += " group-title=" + Chr(34) + "Noticias, local" + Chr(34) + ",Canal, uno" + newline
    catalog += "https://provider.example.invalid/live/A.M3U8?token=fixture" + newline
    catalog += "#EXTINF:-1,Clip" + newline
    catalog += "https://provider.example.invalid/lab/clip.mp4" + newline
    catalog += "#EXTINF:-1,Canal sin HLS" + newline
    catalog += "https://provider.example.invalid/live/a.ts" + newline
    catalog += "#EXTINF:-1,Canal sin TLS" + newline
    catalog += "http://provider.example.invalid/live/b.m3u8" + newline

    result = CmtvParsePlaylist(catalog, "https://provider.example.invalid/list.m3u", false, 100)
    Check("M3U parses supported entries", result.status = "ok" and result.entries.Count() = 2)
    Check("M3U separates quoted attributes and title", result.entries[0].title = "Canal, uno")
    Check("M3U maps supported formats", result.entries[0].format = "hls" and result.entries[1].format = "mp4")
    Check("M3U keeps group names with commas", result.entries[0].group = "Noticias, local")
    rows = CmtvCatalogRows(result.entries, "", "")
    Check("Catalog builds ordered rows with a default group", rows.Count() = 2 and rows[1].label = "Canales")
    rows = CmtvCatalogRows(result.entries, "NOTICIAS", "")
    Check("Search matches category and ignores case", rows.Count() = 1 and rows[0].entries[0].title = "Canal, uno")
    rows = CmtvCatalogRows(result.entries, "clip", "")
    Check("Search also matches titles", rows.Count() = 1 and rows[0].entries[0].format = "mp4")
    result = CmtvParsePlaylist(catalog, "http://provider.example.invalid/list.m3u", true, 100)
    Check("HTTP requires caller authorization", result.entries.Count() = 3)
    result = CmtvParsePlaylist(catalog, "https://provider.example.invalid/list.m3u", false, 1)
    Check("Catalog enforces entry limit", result.entries.Count() = 1 and result.limited)

    hlsAddress = "https://provider.example.invalid/index.m3u8"
    hls = "#EXTM3U" + newline + "#EXT-X-TARGETDURATION:4" + newline + "#EXTINF:4," + newline + "part.ts" + newline
    result = CmtvParsePlaylist(hls, hlsAddress, false, 100)
    Check("Direct HLS keeps playlist instead of segments", result.entries.Count() = 1 and result.entries[0].url = hlsAddress)
    Check("Empty response is invalid", CmtvParsePlaylist("", hlsAddress, false, 100).status = "invalid")
    Check("HTML response is invalid", CmtvParsePlaylist("<html>Denied</html>", hlsAddress, false, 100).status = "invalid")
    Check("Malformed header is invalid", CmtvParsePlaylist("#EXTM3UX", hlsAddress, false, 100).status = "invalid")
    Check("Empty catalog differs from invalid response", CmtvParsePlaylist("#EXTM3U", hlsAddress, false, 100).status = "empty")
    lateEntry = "#EXTM3U" + String(30001, newline) + "https://provider.example.invalid/a.m3u8"
    Check("Catalog reaches entries after 30000 lines", CmtvParsePlaylist(lateEntry, hlsAddress, false, 100).entries.Count() = 1)
    windowsList = "﻿#EXTM3U" + Chr(13) + newline + "https://provider.example.invalid/a.m3u8"
    Check("Catalog accepts BOM and CRLF", CmtvParsePlaylist(windowsList, hlsAddress, false, 100).entries.Count() = 1)
    CheckCatalogSections()
    CheckPlaylistBlocks()
    CheckProgressiveCatalog()
    CheckSession()
    CheckLoginDraft()
    CheckBackNavigation()
    CheckDeepLinks()
    print "CMTV playlist tests passed"
end sub

sub CheckSession()
    session = { kind: "xtream", address: "https://provider.example.invalid", username: "demo", password: "demo", allowHttp: false }
    Check("A saved Xtream session round-trips", CmtvSessionFromJson(FormatJson(session)).username = "demo")
    session.address = "http://provider.example.invalid"
    Check("An insecure session needs the prior explicit approval", CmtvSessionFromJson(FormatJson(session)) = invalid)
    session.allowHttp = true
    Check("An approved HTTP session retains its source", CmtvSessionFromJson(FormatJson(session)).address = session.address)
    Check("A direct playlist can be restored", CmtvSessionFromJson(FormatJson({ kind: "m3u", address: "https://provider.example.invalid/list.m3u" })).kind = "m3u")
    Check("Provider expiry accepts text or integer seconds", CmtvXtreamExpiry(FormatJson({ user_info: { auth: "1", exp_date: "1800000000" } })) = "1800000000" and CmtvXtreamExpiry(FormatJson({ user_info: { auth: 1, exp_date: 1800000000 } })) = "1800000000")
    Check("A missing or unauthenticated expiry is unknown", CmtvXtreamExpiry(FormatJson({ user_info: { auth: 1 } })) = "" and CmtvXtreamExpiry(FormatJson({ user_info: { auth: 0, exp_date: "1800000000" } })) = "")
    Check("Provider can report no expiration", CmtvXtreamExpiry("{""user_info"":{""auth"":1,""exp_date"":null}}") = "never")
    Check("Days update from the remaining seconds", CmtvExpiryLabel("1800000000", 1799913599) = "Quedan 2 días" and CmtvExpiryLabel("1800000000", 1799999999) = "Queda 1 día")
    Check("Past expiry is shown as expired", CmtvExpiryLabel("1800000000", 1800000000) = "Suscripción vencida")
end sub

sub CheckCatalogSections()
    newline = Chr(10)
    address = "https://provider.example.invalid"
    group = " group-title=" + Chr(34) + "Estrenos" + Chr(34)
    catalog = "#EXTM3U" + newline
    catalog += "#EXTINF:-1" + group + ",Aventura TV" + newline + address + "/live/user/pass/1.m3u8" + newline
    catalog += "#EXTINF:-1,Otro canal" + newline + address + "/live/user/pass/2.m3u8" + newline
    catalog += "#EXTINF:-1" + group + ",Aventura película" + newline + address + "/movie/user/pass/3.m3u8" + newline
    catalog += "#EXTINF:-1" + group + ",Aventura episodio" + newline + address + "/iptv/series/user/pass/4.mp4"
    parser = CmtvPlaylistParser(address, false, 5)
    parser.sectionLimits = { tv: 1, movies: 2, series: 2 }
    Check("Section quota keeps scanning for other content", CmtvFeedPlaylist(parser, catalog) = invalid)
    result = CmtvFinishPlaylist(parser, false)
    Check("Section quota preserves later movies and series", result.entries.Count() = 3 and result.limited)
    Check("Xtream routes classify HLS movies and MP4 episodes", result.entries[0].section = "tv" and result.entries[1].section = "movies" and result.entries[2].section = "series")
    rows = CmtvCatalogRows(result.entries, "", "movies")
    Check("Movies tab only shows movies", rows.Count() = 1 and rows[0].entries[0].section = "movies")
    rows = CmtvCatalogRows(result.entries, "AVENTURA", "")
    Check("Search spans all sections and separates identical category names", rows.Count() = 3 and rows[2].label = "Series · Estrenos")
    Check("Search without matches returns no rows", CmtvCatalogRows(result.entries, "sin coincidencias", "").Count() = 0)
    Check("Routes in query parameters are ignored", CmtvEntrySection(parser, address + "/a.m3u8?redirect=/series/u/p/4", "hls", "Canales") = "tv")
    Check("Explicit live route wins over group hints", CmtvEntrySection(parser, address + "/live/u/p/a.m3u8", "hls", "Series") = "tv")
    Check("Generic M3U can identify groups", CmtvEntrySection(parser, address + "/a.m3u8", "hls", "Películas HD") = "movies" and CmtvEntrySection(parser, address + "/b.mp4", "mp4", "Series | Acción") = "series")
end sub

sub CheckPlaylistBlocks()
    newline = Chr(10)
    header = "#EXTM3U" + newline
    first = "#EXTINF:-1,Café local" + newline + "https://provider.example.invalid/first.m3u8" + newline
    second = "#EXTINF:-1,Canal dos" + newline + "https://provider.example.invalid/second.m3u8" + newline
    file = "tmp:/cmtv-large-playlist-test.m3u"
    address = "https://provider.example.invalid/catalog.m3u"
    prefix = header + String(42, "#") + newline + first + second
    m.playlistFixture = prefix + String(512, "#")

    reader = CmtvPlaylistReader(address, false, 1)
    ' The desktop simulator lacks Roku byte I/O. Inject the byte buffer and decoder.
    reader.readBytes = ReadFixtureBytes
    reader.decodeBytes = DecodeFixtureBytes
    reader.blockSize = 64
    Check("Incomplete block does not advance", CmtvReadPlaylistBlocks(reader, file, 63, false) = invalid and reader.offset = 0)
    result = CmtvReadPlaylistBlocks(reader, file, 9 * 1024 * 1024, false)
    Check("Large file reaches first playable entries across blocks", result.status = "ok" and result.limited and result.entries.Count() = 1)
    Check("Windows preserve UTF-8 and EXTINF metadata", result.entries[0].title = "Café local")

    m.playlistFixture = header + first + second
    reader = CmtvPlaylistReader(address, false, 10)
    reader.readBytes = ReadFixtureBytes
    reader.decodeBytes = DecodeFixtureBytes
    reader.blockSize = Len(header + first)
    reader.timeoutMs = 40000
    reader.timer = {
        elapsed: 10000
        TotalMilliseconds: function() as integer
            m.elapsed += 15000
            return m.elapsed
        end function
    }
    result = CmtvReadPlaylistBlocks(reader, file, Len(m.playlistFixture), true)
    Check("A slow playlist can still return entries after the old watchdog", result.status = "ok" and result.limited and result.entries.Count() = 1)
    Check("The reader stops before processing another block at the deadline", reader.offset = Len(header + first))

    reader = CmtvPlaylistReader(address, false, 10)
    reader.readBytes = ReadFixtureBytes
    reader.decodeBytes = DecodeFixtureBytes
    reader.timer = {
        TotalMilliseconds: function() as integer
            return 40000
        end function
    }
    reader.timeoutMs = 40000
    result = CmtvReadPlaylistBlocks(reader, file, Len(m.playlistFixture), true)
    Check("Deadline before any playable entry returns a timeout", result.status = "timeout" and reader.offset = 0)

    reader = CmtvPlaylistReader(address, false, 10)
    reader.readBytes = ReadFixtureBytes
    reader.decodeBytes = DecodeFixtureBytes
    reader.readAvailableLines = true
    visibleBytes = Len(header + first) + 5
    result = CmtvReadPlaylistBlocks(reader, file, visibleBytes, false)
    Check("First entry is available before the transfer finishes or fills a block", result = invalid and reader.parser.entries.Count() = 1)
    Check("Reader leaves the unfinished line for the next pass", reader.offset = Len(header + first))
    firstBatch = CmtvPlaylistEntriesSince(reader.parser.entries, 0)
    result = CmtvReadPlaylistBlocks(reader, file, Len(m.playlistFixture), true)
    tail = CmtvPlaylistEntriesSince(reader.parser.entries, firstBatch.Count())
    Check("Later reads preserve the original batch and send only new entries", firstBatch.Count() = 1 and tail.Count() = 1 and tail[0].title = "Canal dos")
end sub

sub CheckProgressiveCatalog()
    button = {
        translation: [0, 0]
        minWidth: 100
        focused: false
        SetFocus: sub(gain as boolean)
            m.focused = gain
        end sub
    }
    m.catalog = []
    m.catalogLimited = false
    m.sections = ["tv", "movies", "series"]
    m.navigation = [button]
    m.activeSection = {}
    m.query = ""
    m.channels = {}
    m.deadline = {}
    m.task = { requestId: 2 }
    m.launchComplete = true
    m.pendingLink = invalid
    m.playing = false
    m.settingsPanel = { visible: true }
    m.browser = { visible: false }
    m.status = {}
    m.settingsStatus = {}
    m.heroTitle = {}
    m.heroCategory = {}
    m.primaryButton = {}
    first = { title: "Canal uno", group: "Canales", section: "tv" }
    second = { title: "Canal dos", group: "Canales", section: "tv" }
    movie = { title: "Película", group: "Estrenos", section: "movies" }
    event = {
        node: { requestId: 2 }
        payload: { status: "batch", entries: [first] }
        GetRoSGNode: function() as object
            return m.node
        end function
        GetData: function() as object
            return m.payload
        end function
    }
    OnPlaylist(event)
    Check("First batch opens the browser while the task is active", m.browser.visible and not m.settingsPanel.visible and m.task <> invalid)
    Check("The first entry is navigable while synchronizing", CatalogEntry([0, 0]).title = first.title)
    m.channels.jumpToRowItem = [0, 2]
    button.focused = false
    m.playing = true
    m.browser.visible = false
    event.payload.entries = [second, movie]
    OnPlaylist(event)
    Check("Background updates preserve playback and focus", m.playing and not m.browser.visible and not button.focused and m.channels.jumpToRowItem[1] = 2)
    Check("Existing rows keep their positions as entries are appended", CatalogEntry([0, 0]).title = first.title and CatalogEntry([0, 1]).title = second.title)
    Check("A later batch populates the other sections", m.catalog.Count() = 3 and m.visibleCount = 2)
    event.node.requestId = 1
    OnPlaylist(event)
    Check("Stale updates are ignored", m.catalog.Count() = 3)
    event.node.requestId = 2
    event.payload = { status: "network" }
    OnPlaylist(event)
    Check("A background failure preserves the loaded catalog", m.task = invalid and m.catalogLimited and m.playing and m.catalog.Count() = 3)
end sub

function ReadFixtureBytes(file as string, offset as integer, length as integer) as object
    m.lastFixtureRead = Mid(m.playlistFixture, offset + 1, length)
    block = []
    for index = 1 to length
        block.Push(Asc(Mid(m.lastFixtureRead, index, 1)))
    end for
    return block
end function

function DecodeFixtureBytes(block as object) as string
    return m.lastFixtureRead
end function

sub CheckLoginDraft()
    control = {
        SetFocus: sub(focus as boolean)
            m.focused = focus
        end sub
    }
    m.credentials = { username: "", password: "clave-de-prueba", server: "" }
    m.externalMode = false
    m.usernameButton = {}
    m.passwordButton = control
    m.serverButton = control
    m.loginButton = control
    m.clearButton = {}
    m.m3uButton = {}
    m.status = {}
    m.settingsStatus = {}
    event = {
        selection: 0
        dialog: { text: "usuario-de-prueba", textEditBox: { secureMode: true } }
        GetData: function() as integer
            return m.selection
        end function
        GetRoSGNode: function() as object
            return m.dialog
        end function
    }

    m.editField = "username"
    OnKeyboard(event)
    Check("Username reveals server and preserves password", m.serverButton.visible and m.credentials.password = "clave-de-prueba")

    m.editField = "server"
    event.dialog.text = "https://provider.example.invalid"
    OnKeyboard(event)
    Check("Entering provider preserves login draft", m.credentials.username = "usuario-de-prueba" and m.credentials.password = "clave-de-prueba")

    m.editField = "password"
    event.selection = 1
    event.dialog.close = false
    event.dialog.text = "clave-mientras-escribo"
    event.dialog.buttons = ["Aceptar", "Mostrar / ocultar", "Cancelar"]
    OnKeyboard(event)
    Check("Show password keeps dialog and text", not event.dialog.textEditBox.secureMode and not event.dialog.close and event.dialog.text = "clave-mientras-escribo")
    Check("Visibility toggle leaves the active button list alone", event.dialog.buttons[1] = "Mostrar / ocultar")
    OnKeyboard(event)
    Check("Hide password preserves the draft", event.dialog.textEditBox.secureMode and event.dialog.text = "clave-mientras-escribo")
    Check("Visibility toggle never changes the active dialog buttons", event.dialog.buttons[1] = "Mostrar / ocultar" and not event.dialog.close)
    event.selection = 0
    OnKeyboard(event)
    Check("Password can be accepted after toggling twice", event.dialog.close and m.credentials.password = "clave-mientras-escribo")
end sub

sub CheckBackNavigation()
    control = {
        inFocusChain: false
        rowItemFocused: [0, 0]
        HasFocus: function() as boolean
            return false
        end function
        IsInFocusChain: function() as boolean
            return m.inFocusChain
        end function
        SetFocus: sub(focus as boolean)
            m.focused = focus
        end sub
    }
    m.playing = false
    m.launchComplete = true
    m.browser = { visible: true }
    m.settingsPanel = { visible: false }
    m.query = ""
    m.channels = control
    m.primaryButton = control
    Check("Back at the catalog root is delegated to Roku", not onKeyEvent("back", true))
    m.navigation = [{ SetFocus: control.SetFocus }]
    m.sectionIndex = 0
    m.channels.inFocusChain = true
    Check("Back from a row opens the top navigation", onKeyEvent("back", true) and m.navigation[0].focused)
    m.navigation[0].focused = false
    Check("Up from the first row opens the top navigation", onKeyEvent("up", true) and m.navigation[0].focused)

    m.player = { visible: true }
    m.playing = true
    m.browser.visible = false
    Check("Back during playback returns to the catalog", onKeyEvent("back", true) and m.browser.visible and not m.player.visible and m.player.control = "stop")

    m.catalog = [{}]
    m.task = invalid
    m.navigation = [control]
    m.sectionIndex = 0
    m.settingsPanel.visible = true
    m.browser.visible = false
    Check("Back from provider settings restores the catalog", onKeyEvent("back", true) and m.browser.visible and not m.settingsPanel.visible)
end sub

sub CheckDeepLinks()
    address = "https://provider.example.invalid/"
    quote = Chr(34)
    newline = Chr(10)
    playlist = "#EXTM3U" + newline
    playlist += "#EXTINF:-1 cmtv-id=" + quote + "lab-tv" + quote + ",Canal" + newline + address + "live/u/p/1.m3u8" + newline
    playlist += "#EXTINF:-1 cmtv-id=" + quote + "lab-movie" + quote + ",Película" + newline + address + "movie/u/p/2.mp4" + newline
    playlist += "#EXTINF:-1 cmtv-id=" + quote + "lab-episode" + quote + ",Episodio" + newline + address + "series/u/p/3.mp4" + newline
    playlist += "#EXTINF:-1,Sin ID" + newline + address + "movie/u/p/4.mp4" + newline
    entries = CmtvParsePlaylist(playlist, address + "list.m3u", false, 10).entries

    link = CmtvParseDeepLink({ ContentID: "lab-tv", MEDIATYPE: "livefeed" })
    Check("Roku keys are case insensitive", link <> invalid and link.contentId = "lab-tv")
    Check("Live feed resolves to the loaded stream", CmtvResolveDeepLink(entries, link).url = address + "live/u/p/1.m3u8")
    movie = CmtvParseDeepLink({ contentId: "lab-movie", mediaType: "movie" })
    Check("Movie resolves in the active catalog", CmtvResolveDeepLink(entries, movie).title = "Película")
    episode = CmtvParseDeepLink({ contentId: "lab-episode", mediaType: "episode" })
    Check("Episode resolves in the active catalog", CmtvResolveDeepLink(entries, episode).title = "Episodio")
    Check("Missing catalog does not grant playback", CmtvResolveDeepLink([], movie) = invalid)
    Check("A mismatched media type is rejected", CmtvResolveDeepLink(entries, { contentId: "lab-tv", mediaType: "movie" }) = invalid)
    Check("Content IDs are case sensitive", CmtvResolveDeepLink(entries, { contentId: "LAB-TV", mediaType: "livefeed" }) = invalid)
    Check("An unmarked catalog entry has no link ID", entries[3].contentId = "")
    entries.Push(entries[0])
    Check("An ambiguous ID does not silently select one item", CmtvResolveDeepLink(entries, link) = invalid)
    Check("Deep links reject URLs and missing parameters", CmtvParseDeepLink({ contentId: address, mediaType: "livefeed" }) = invalid and CmtvParseDeepLink({ contentId: "lab-tv" }) = invalid)
    Check("Unmapped series and transport commands are excluded", CmtvParseDeepLink({ contentId: "lab-series", mediaType: "series" }) = invalid and CmtvParseDeepLink({ type: "transport", command: "play" }) = invalid)
    Check("The input gate separates malformed links from unrelated transport events", CmtvIsDeepLinkRequest({ MEDIATYPE: "livefeed" }) and not CmtvIsDeepLinkRequest({ type: "transport", command: "play" }))

    m.top = { deepLink: { contentId: "lab-movie", mediaType: "movie" }, dialog: invalid }
    m.settingsPanel = { visible: true }
    m.catalog = []
    m.task = invalid
    m.playing = false
    OnDeepLink()
    Check("Initial link waits for the user to load a catalog", m.pendingLink <> invalid and m.settingsPanel.visible and not m.playing)
    m.catalog = entries
    m.playing = true
    m.player = { control: "play" }
    OnDeepLink()
    Check("A running app queues the authorized match before stopping the previous video", m.pendingLink = invalid and m.linkedReplacement.title = "Película" and m.player.control = "stop")
end sub

sub Check(label as string, passed as boolean)
    if not passed
        print "FAIL: " + label
        stop
    end if
end sub
