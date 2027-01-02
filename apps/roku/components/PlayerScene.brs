sub init()
    m.browser = m.top.FindNode("browser")
    m.channels = m.top.FindNode("channels")
    m.player = m.top.FindNode("player")
    m.status = m.top.FindNode("status")
    m.settingsStatus = m.top.FindNode("settingsStatus")
    m.settingsPanel = m.top.FindNode("settingsPanel")
    m.settingsButton = m.top.FindNode("settingsButton")
    m.logoutButton = m.top.FindNode("logoutButton")
    m.expiryLabel = m.top.FindNode("expiryLabel")
    m.expiryTimer = m.top.FindNode("expiryTimer")
    m.searchButton = m.top.FindNode("searchButton")
    m.activeSection = m.top.FindNode("activeSection")
    m.sections = ["tv", "movies", "series"]
    m.navigation = [m.top.FindNode("tvButton"), m.top.FindNode("moviesButton"), m.top.FindNode("seriesButton"), m.searchButton, m.settingsButton, m.logoutButton]
    m.sectionIndex = 0
    m.query = ""
    m.catalogLimited = false
    m.primaryButton = m.top.FindNode("primaryButton")
    m.heroTitle = m.top.FindNode("heroTitle")
    m.heroCategory = m.top.FindNode("heroCategory")
    m.usernameButton = m.top.FindNode("usernameButton")
    m.passwordButton = m.top.FindNode("passwordButton")
    m.serverButton = m.top.FindNode("serverButton")
    m.loginButton = m.top.FindNode("loginButton")
    m.clearButton = m.top.FindNode("clearButton")
    m.m3uButton = m.top.FindNode("m3uButton")
    m.deadline = m.top.FindNode("playlistDeadline")
    m.requestId = 0
    m.externalMode = false
    m.credentials = { server: "", username: "", password: "" }
    m.catalog = []
    m.visibleRows = []
    m.featured = invalid
    m.playing = false
    m.task = invalid
    m.accountTask = invalid
    m.activeSession = invalid
    m.sessionCandidate = invalid
    m.launchComplete = false
    m.pendingLink = invalid
    m.linkedReplacement = invalid

    m.usernameButton.ObserveField("buttonSelected", "EditUsername")
    m.passwordButton.ObserveField("buttonSelected", "EditPassword")
    m.serverButton.ObserveField("buttonSelected", "EditServer")
    m.loginButton.ObserveField("buttonSelected", "SubmitLogin")
    m.clearButton.ObserveField("buttonSelected", "ClearLoginDraft")
    m.m3uButton.ObserveField("buttonSelected", "EditM3u")
    m.deadline.ObserveField("fire", "OnPlaylistDeadline")
    m.channels.ObserveField("rowItemSelected", "OnChannel")
    m.channels.ObserveField("rowItemFocused", "OnChannelFocused")
    m.settingsButton.ObserveField("buttonSelected", "OpenSettings")
    m.logoutButton.ObserveField("buttonSelected", "Logout")
    m.expiryTimer.ObserveField("fire", "UpdateExpiry")
    m.expiryTimer.control = "start"
    m.searchButton.ObserveField("buttonSelected", "OpenSearch")
    for index = 0 to m.sections.Count() - 1
        m.navigation[index].ObserveField("buttonSelected", "OnSectionSelected")
    end for
    m.primaryButton.ObserveField("buttonSelected", "OnPrimary")
    m.player.ObserveField("state", "OnPlaybackState")
    UpdateFeature(invalid)
    ShowLogin()
    m.top.SignalBeacon("AppDialogInitiate")
end sub

sub RestoreSession()
    session = CmtvReadSession()
    if session = invalid then return
    m.activeSession = session
    if session.kind = "xtream"
        m.credentials = { server: session.address, username: session.username, password: session.password }
        m.externalMode = true
        UpdateLoginControls()
    end if
    StartPlaylist(session.address, session.kind = "xtream", session.allowHttp = true)
    SetStatus("Restaurando sesión…")
end sub

sub Logout()
    CancelPlaylist()
    ClearLoginDraft()
end sub

sub RememberLoadedSession()
    if m.sessionCandidate = invalid then return
    m.activeSession = m.sessionCandidate
    if not CmtvSaveSession(m.activeSession) then m.sessionSaveFailed = true
    UpdateExpiry()
    if m.activeSession.kind <> "xtream" then return
    task = CreateObject("roSGNode", "AccountTask")
    task.requestId = m.requestId
    task.session = m.activeSession
    task.ObserveField("expiry", "OnAccountExpiry")
    m.accountTask = task
    task.control = "run"
end sub

sub OnAccountExpiry(event as object)
    if m.accountTask = invalid or m.activeSession = invalid then return
    if event.GetRoSGNode().requestId <> m.requestId then return
    m.accountTask = invalid
    expiry = event.GetData()
    if expiry = "" then return
    m.activeSession.expiry = expiry
    m.sessionSaveFailed = not CmtvSaveSession(m.activeSession)
    UpdateExpiry()
    if m.browser.visible then UpdateCatalogStatus()
end sub

sub UpdateExpiry()
    if m.activeSession = invalid or m.activeSession.kind <> "xtream"
        m.expiryLabel.text = "Vencimiento no disponible"
    else
        now = CreateObject("roDateTime")
        m.expiryLabel.text = CmtvExpiryLabel(m.activeSession.expiry, now.AsSecondsLong())
    end if
end sub

sub SetStatus(message as string)
    m.status.text = message
    m.settingsStatus.text = message
end sub

sub ShowLogin()
    m.browser.visible = false
    m.settingsPanel.visible = true
    UpdateLoginControls()
    m.usernameButton.SetFocus(true)
end sub

sub OpenSettings()
    if m.task <> invalid and m.catalog.Count() > 0
        CancelPlaylist()
        m.catalogLimited = true
        m.pendingLink = invalid
        UpdateCatalogStatus()
    end if
    m.externalMode = m.credentials.username <> "" or m.credentials.server <> ""
    ShowLogin()
end sub

sub UpdateLoginControls()
    m.usernameButton.text = "Usuario"
    if m.credentials.username <> "" then m.usernameButton.text = "Usuario: " + Left(m.credentials.username, 72)
    m.passwordButton.text = "Contraseña"
    if m.credentials.password <> "" then m.passwordButton.text = "Contraseña: ********"
    m.serverButton.text = "URL del proveedor"
    if m.credentials.server <> "" then m.serverButton.text = "URL del proveedor configurada"

    m.loginButton.translation = [0, 360]
    if m.externalMode
        m.loginButton.translation = [0, 411]
    end if
    m.serverButton.visible = m.externalMode
    m.clearButton.visible = m.externalMode
    m.m3uButton.visible = m.externalMode
end sub

sub ClearLoginDraft()
    if m.task <> invalid then return
    if not CmtvForgetSession()
        SetStatus("No se pudo borrar la sesión del Roku. Vuelve a intentarlo.")
        return
    end if
    m.accountTask = invalid
    m.activeSession = invalid
    m.sessionCandidate = invalid
    m.sessionSaveFailed = false
    m.pendingLink = invalid
    m.externalMode = false
    m.credentials = { server: "", username: "", password: "" }
    m.catalog = []
    m.visibleRows = []
    m.channels.content = CreateObject("roSGNode", "ContentNode")
    m.catalogRoot = invalid
    UpdateFeature(invalid)
    SetStatus("Sesión cerrada.")
    ShowLogin()
end sub

sub EditUsername()
    if m.task = invalid then OpenKeyboard("username", "Usuario", false, m.credentials.username)
end sub

sub EditPassword()
    if m.task = invalid then OpenKeyboard("password", "Contraseña", true, m.credentials.password)
end sub

sub EditServer()
    if m.task = invalid and m.externalMode then OpenKeyboard("server", "URL del proveedor Xtream", false, m.credentials.server)
end sub

sub EditM3u()
    if m.task = invalid then OpenKeyboard("m3u", "URL M3U o HLS", true, "")
end sub

sub SubmitLogin()
    if m.task <> invalid then return
    if m.credentials.username = "" or m.credentials.password = ""
        SetStatus("Escribe tu usuario y contraseña.")
        return
    end if
    LoadXtream()
end sub

sub OpenSearch()
    OpenKeyboard("search", "Buscar en TV, Películas y Series", false, m.query)
end sub

sub OnSectionSelected(event as object)
    selected = event.GetRoSGNode().id
    for index = 0 to m.sections.Count() - 1
        if m.navigation[index].id = selected
            m.sectionIndex = index
            ShowCatalog("")
            return
        end if
    end for
end sub

sub OnPrimary()
    if m.featured = invalid
        OpenSettings()
    else
        m.pendingLink = invalid
        PlayEntry(m.featured)
    end if
end sub

sub OpenKeyboard(field as string, title as string, secret as boolean, value as string)
    dialog = CreateObject("roSGNode", "StandardKeyboardDialog")
    dialog.title = title
    dialog.buttons = ["Aceptar", "Cancelar"]
    if field = "password"
        dialog.keyboardDomain = "password"
        dialog.buttons = ["Aceptar", "Mostrar / ocultar", "Cancelar"]
    end if
    dialog.textEditBox.secureMode = secret
    dialog.text = value
    dialog.ObserveField("buttonSelected", "OnKeyboard")
    m.editField = field
    m.top.dialog = dialog
end sub

sub OnKeyboard(event as object)
    dialog = event.GetRoSGNode()
    field = m.editField
    if field = "password" and event.GetData() = 1
        ' Keep the active dialog buttons and their focus stable during this event.
        inputField = dialog.textEditBox
        inputField.secureMode = not inputField.secureMode
        return
    end if
    value = dialog.text
    accepted = event.GetData() = 0
    dialog.text = ""
    dialog.close = true
    if not accepted then return

    if field = "server"
        server = CmtvXtreamBase(value)
        if server = ""
            SetStatus("Escribe la dirección base del servidor, con su puerto si corresponde.")
            return
        end if
        m.credentials.server = server
        SetStatus("")
        m.loginButton.SetFocus(true)
    else if field = "username"
        m.credentials.username = value.Trim()
        ' This development build has no CMTV account lookup. Reveal the
        ' external destination locally, before any credentials are sent.
        m.externalMode = m.credentials.username <> "" or m.credentials.server <> ""
        SetStatus("")
        UpdateLoginControls()
        if m.credentials.username <> "" then m.passwordButton.SetFocus(true)
    else if field = "password"
        m.credentials.password = value
        SetStatus("")
        if m.serverButton.visible and m.credentials.server = "" then m.serverButton.SetFocus(true)
    else if field = "m3u"
        address = value.Trim()
        if not CmtvIsWebUrl(address)
            SetStatus("Introduce una URL HTTP o HTTPS válida.")
            return
        end if
        ConfirmConnection(address, false)
    else if field = "search"
        ShowCatalog(value)
        if m.visibleRows.Count() > 0 then m.channels.SetFocus(true)
    end if
    UpdateLoginControls()
end sub

sub LoadXtream()
    if m.credentials.server = ""
        SetStatus("Escribe la URL base de tu proveedor Xtream.")
        m.serverButton.SetFocus(true)
        return
    end if
    if Len(m.credentials.username) > 256 or Len(m.credentials.password) > 256
        SetStatus("El usuario o la contraseña supera el tamaño admitido.")
        return
    end if
    ConfirmConnection(m.credentials.server, true)
end sub

sub ConfirmConnection(address as string, isXtream as boolean)
    if CmtvIsSecureUrl(address)
        StartPlaylist(address, isXtream, false)
        return
    end if

    dialog = CreateObject("roSGNode", "StandardMessageDialog")
    dialog.title = "Conexión HTTP"
    dialog.message = ["Tu proveedor usa HTTP. El enlace y las credenciales pueden viajar sin cifrar."]
    dialog.buttons = ["Continuar", "Cancelar"]
    dialog.ObserveField("buttonSelected", "OnHttpChoice")
    dialog.ObserveField("wasClosed", "OnHttpDialogClosed")
    m.pendingConnection = { address: address, isXtream: isXtream }
    m.top.dialog = dialog
end sub

sub OnHttpChoice(event as object)
    pending = m.pendingConnection
    dialog = event.GetRoSGNode()
    dialog.close = true
    if event.GetData() = 0 and pending <> invalid
        StartPlaylist(pending.address, pending.isXtream, true)
    end if
end sub

sub OnHttpDialogClosed()
    m.pendingConnection = invalid
end sub

sub StartPlaylist(address as string, isXtream as boolean, allowHttp as boolean)
    if m.task <> invalid then return
    m.accountTask = invalid
    m.sessionSaveFailed = false
    m.sessionCandidate = { address: address, kind: "m3u", allowHttp: allowHttp, expiry: "" }
    if isXtream
        m.sessionCandidate.kind = "xtream"
        m.sessionCandidate.username = m.credentials.username
        m.sessionCandidate.password = m.credentials.password
        if m.activeSession <> invalid and m.activeSession.kind = "xtream"
            if m.activeSession.address = address and m.activeSession.username = m.credentials.username and m.activeSession.password = m.credentials.password
                m.sessionCandidate.expiry = m.activeSession.expiry
            end if
        end if
    end if
    m.catalog = []
    m.visibleRows = []
    m.catalogLimited = false
    m.channels.content = CreateObject("roSGNode", "ContentNode")
    UpdateFeature(invalid)
    SetStatus("Cargando lista…")

    task = CreateObject("roSGNode", "PlaylistTask")
    m.requestId++
    task.requestId = m.requestId
    task.address = address
    task.isXtream = isXtream
    task.allowHttp = allowHttp
    if isXtream
        task.userName = m.credentials.username
        task.password = m.credentials.password
    end if
    task.ObserveField("result", "OnPlaylist")
    m.task = task
    m.deadline.duration = 100
    m.deadline.control = "start"
    task.control = "run"
end sub

sub OnPlaylistDeadline()
    if m.task = invalid then return
    CancelPlaylist()
    if m.catalog.Count() > 0
        m.catalogLimited = true
        m.pendingLink = invalid
        UpdateCatalogStatus()
        return
    end if
    SetStatus("La app agotó el tiempo de carga. Pulsa Iniciar sesión para reintentar.")
    m.loginButton.SetFocus(true)
end sub

sub CancelPlaylist()
    m.deadline.control = "stop"
    task = m.task
    m.task = invalid
    if task <> invalid
        task.UnobserveField("result")
        task.cancelled = true
    end if
end sub

sub OnPlaylist(event as object)
    if m.task = invalid then return
    if event.GetRoSGNode().requestId <> m.task.requestId then return
    result = event.GetData()
    syncing = result.status = "batch"
    if not syncing
        m.deadline.control = "stop"
        m.task = invalid
    end if
    if syncing or result.status = "ok"
        firstBatch = m.catalog.Count() = 0
        for each entry in result.entries
            m.catalog.Push(entry)
        end for
        if firstBatch
            RememberLoadedSession()
            OpenLoadedCatalog()
            if syncing
                m.deadline.control = "stop"
                m.deadline.duration = 310
                m.deadline.control = "start"
            end if
        else
            AppendCatalogRows(result.entries)
        end if
        if not syncing then m.catalogLimited = result.limited
        UpdateCatalogStatus()
        if syncing
            CompleteLaunch()
        else
            if not PlayPendingLink() then CompleteLaunch()
        end if
        return
    end if
    if m.catalog.Count() > 0
        m.catalogLimited = true
        m.pendingLink = invalid
        UpdateCatalogStatus()
        return
    end if
    messages = {
        denied: "El proveedor rechazó el acceso. Comprueba tus datos."
        endpoint: "El servidor no ofrece esta ruta de lista. Revisa la URL base o usa Abrir URL M3U/HLS."
        network: "No se pudo abrir la lista. Comprueba el servidor y la conexión."
        timeout: "La lista no entregó contenido compatible a tiempo. Puedes reintentar."
        empty: "La lista no contiene entradas HLS, MP4 o MKV compatibles."
        invalid: "El servidor no devolvió una lista M3U o HLS válida."
        tooLarge: "No se encontraron canales compatibles en la parte que se pudo leer."
    }
    message = messages.Lookup(result.status)
    if message = invalid then message = "No se pudo procesar la lista. Puedes reintentar."
    SetStatus(message)
    ShowLogin()
    m.loginButton.SetFocus(true)
end sub

sub OpenLoadedCatalog()
    available = {}
    for each entry in m.catalog
        available[entry.section] = true
    end for
    for index = 0 to m.sections.Count() - 1
        if available.DoesExist(m.sections[index])
            m.sectionIndex = index
            exit for
        end if
    end for
    m.settingsPanel.visible = false
    m.browser.visible = true
    if not m.launchComplete then m.top.SignalBeacon("AppDialogComplete")
    ShowCatalog("")
end sub

sub OnDeepLink()
    args = m.top.deepLink
    m.pendingLink = CmtvParseDeepLink(args)
    if m.task <> invalid then return
    if m.settingsPanel.visible and m.catalog.Count() = 0
        if m.task = invalid and m.pendingLink <> invalid then SetStatus("Carga tu lista autorizada para abrir el contenido solicitado.")
        return
    end if

    if not PlayPendingLink()
        if m.playing then StopPlayback("")
        if m.top.dialog <> invalid then m.top.dialog.close = true
        m.settingsPanel.visible = false
        m.browser.visible = true
        ShowCatalog("")
        SetStatus("El contenido solicitado no está disponible en esta lista.")
    end if
end sub

function PlayPendingLink() as boolean
    link = m.pendingLink
    m.pendingLink = invalid
    if link = invalid then return false
    entry = CmtvResolveDeepLink(m.catalog, link)
    if entry = invalid then return false

    if m.top.dialog <> invalid then m.top.dialog.close = true
    m.settingsPanel.visible = false
    if m.playing
        m.linkedReplacement = entry
        m.player.control = "stop"
    else
        PlayEntry(entry)
    end if
    return true
end function

sub CompleteLaunch()
    if m.launchComplete then return
    m.top.SignalBeacon("AppLaunchComplete")
    m.launchComplete = true
end sub

sub ShowCatalog(query as string)
    m.query = query.Trim()
    selected = m.navigation[m.sectionIndex]
    section = m.sections[m.sectionIndex]
    focus = selected
    if m.query <> ""
        section = ""
        focus = m.searchButton
    end if
    m.activeSection.translation = [focus.translation[0], 74]
    m.activeSection.width = focus.minWidth
    m.catalogSection = section
    m.visibleRows = []
    m.visibleCount = 0
    m.rowIndexes = {}
    m.catalogRoot = CreateObject("roSGNode", "ContentNode")
    UpdateFeature(invalid)
    AppendCatalogRows(m.catalog)
    m.channels.content = m.catalogRoot
    if m.visibleCount > 0 then m.channels.jumpToRowItem = [0, 0]
    if m.visibleCount > 0 and m.query <> "" then m.heroCategory.text = "Búsqueda: " + Left(m.query, 65)
    UpdateCatalogStatus()
    focus.SetFocus(true)
end sub

sub AppendCatalogRows(entries as object)
    for each category in CmtvCatalogRows(entries, m.query, m.catalogSection)
        key = LCase(category.label)
        index = m.rowIndexes.Lookup(key)
        newRow = index = invalid
        if newRow
            index = m.visibleRows.Count()
            m.rowIndexes[key] = index
            row = CreateObject("roSGNode", "ContentNode")
            row.title = category.label
            m.visibleRows.Push({ entries: [], node: row })
        end if
        current = m.visibleRows[index]
        children = []
        for each entry in category.entries
            current.entries.Push(entry)
            item = CreateObject("roSGNode", "ContentNode")
            item.title = entry.title
            children.Push(item)
            m.visibleCount++
        end for
        current.node.AppendChildren(children)
        if newRow then m.catalogRoot.AppendChild(current.node)
    end for
    if m.featured = invalid and m.visibleCount > 0
        UpdateFeature(m.visibleRows[0].entries[0])
    end if
end sub

sub UpdateCatalogStatus()
    if m.visibleCount > 0
        message = m.visibleCount.ToStr() + " resultados"
    else if m.query = ""
        m.heroTitle.text = CmtvSectionLabel(m.catalogSection)
        message = "Sin contenido compatible en esta sección."
    else
        m.heroTitle.text = "Sin resultados"
        message = "Pulsa Buscar para cambiar el texto."
    end if
    if m.task <> invalid
        message = message + "  ·  Sincronizando lista…"
    else if m.catalogLimited
        message = message + "  ·  Lista parcial"
    end if
    if m.sessionSaveFailed = true then message = message + "  ·  No se pudo guardar la sesión"
    SetStatus(message)
end sub

sub FocusCatalogMenu()
    if m.query <> ""
        m.searchButton.SetFocus(true)
    else
        m.navigation[m.sectionIndex].SetFocus(true)
    end if
end sub

sub UpdateFeature(entry as dynamic)
    m.featured = entry
    if entry = invalid
        m.heroCategory.text = ""
        m.heroTitle.text = "Tu lista IPTV"
        m.primaryButton.text = "Configurar IPTV"
    else
        m.heroCategory.text = entry.group
        m.heroTitle.text = entry.title
        m.primaryButton.text = "Reproducir"
    end if
end sub

function MoveLoginFocus(key as string) as boolean
    if key <> "up" and key <> "down" and key <> "left" and key <> "right" then return false
    controls = [m.usernameButton, m.passwordButton]
    if m.serverButton.visible then controls.Push(m.serverButton)
    controls.Push(m.loginButton)
    if m.clearButton.visible then controls.Push(m.clearButton)
    if m.m3uButton.visible then controls.Push(m.m3uButton)

    direction = 1
    if key = "up" or key = "left" then direction = -1
    for index = 0 to controls.Count() - 1
        if controls[index].HasFocus()
            nextIndex = index + direction
            if nextIndex >= 0 and nextIndex < controls.Count() then controls[nextIndex].SetFocus(true)
            return true
        end if
    end for
    return false
end function

function CatalogEntry(position as object) as dynamic
    if position.Count() <> 2 then return invalid
    row = position[0]
    column = position[1]
    if row < 0 or row >= m.visibleRows.Count() then return invalid
    entries = m.visibleRows[row].entries
    if column < 0 or column >= entries.Count() then return invalid
    return entries[column]
end function

sub OnChannelFocused(event as object)
    entry = CatalogEntry(event.GetData())
    if entry <> invalid then UpdateFeature(entry)
end sub

sub OnChannel(event as object)
    entry = CatalogEntry(event.GetData())
    if entry <> invalid
        m.pendingLink = invalid
        PlayEntry(entry)
    end if
end sub

sub PlayEntry(entry as object)
    if m.playing then return
    content = CreateObject("roSGNode", "ContentNode")
    content.url = entry.url
    content.streamFormat = entry.format
    content.title = entry.title
    m.playing = true
    m.browser.visible = false
    m.player.content = content
    m.player.visible = true
    m.player.SetFocus(true)
    m.player.control = "play"
end sub

sub OnPlaybackState(event as object)
    if not m.playing then return
    state = event.GetData()
    if state <> m.player.state then return
    if m.linkedReplacement <> invalid
        if state = "stopped" or state = "finished" or state = "error"
            entry = m.linkedReplacement
            m.linkedReplacement = invalid
            m.playing = false
            PlayEntry(entry)
        end if
        return
    end if
    if state = "playing" then CompleteLaunch()
    if state = "error"
        StopPlayback("No se pudo reproducir. Comprueba el formato y el acceso con tu proveedor.")
    else if state = "finished"
        StopPlayback("Reproducción finalizada.")
    end if
end sub

sub StopPlayback(message as string)
    m.playing = false
    m.linkedReplacement = invalid
    m.player.control = "stop"
    m.player.content = invalid
    m.player.visible = false
    m.browser.visible = true
    SetStatus(message)
    m.channels.SetFocus(true)
    CompleteLaunch()
end sub

function onKeyEvent(key as string, press as boolean) as boolean
    if not press then return false
    if m.playing
        if key = "back"
            StopPlayback("Reproducción detenida.")
            return true
        end if
        return false
    end if

    if m.settingsPanel.visible
        if key = "options" and m.task = invalid
            EditM3u()
            return true
        end if
        if key = "back"
            if m.task <> invalid
                CancelPlaylist()
                SetStatus("Carga cancelada. Puedes reintentar.")
                m.loginButton.SetFocus(true)
                return true
            end if
            if m.catalog.Count() > 0
                m.settingsPanel.visible = false
                m.browser.visible = true
                FocusCatalogMenu()
                return true
            end if
        end if
        return MoveLoginFocus(key)
    end if

    if key = "options"
        OpenSettings()
        return true
    else if key = "back"
        if m.primaryButton.HasFocus() or m.channels.IsInFocusChain()
            FocusCatalogMenu()
            return true
        end if
        if m.query = "" then return false
        ShowCatalog("")
        return true
    else if key = "up" and m.primaryButton.HasFocus()
        FocusCatalogMenu()
        return true
    else if key = "down" and m.primaryButton.HasFocus() and m.visibleRows.Count() > 0
        m.channels.SetFocus(true)
        return true
    else if key = "up" and m.channels.IsInFocusChain()
        position = m.channels.rowItemFocused
        if position.Count() = 0 or position[0] = 0
            FocusCatalogMenu()
            return true
        end if
    end if
    for index = 0 to m.navigation.Count() - 1
        if m.navigation[index].HasFocus()
            if key = "down"
                m.primaryButton.SetFocus(true)
            else if key = "left" and index > 0
                m.navigation[index - 1].SetFocus(true)
            else if key = "right" and index < m.navigation.Count() - 1
                m.navigation[index + 1].SetFocus(true)
            else
                return false
            end if
            return true
        end if
    end for
    return false
end function
