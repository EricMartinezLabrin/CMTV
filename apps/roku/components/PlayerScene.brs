sub init()
    m.browser = m.top.FindNode("browser")
    m.actions = m.top.FindNode("actions")
    m.channels = m.top.FindNode("channels")
    m.player = m.top.FindNode("player")
    m.status = m.top.FindNode("status")
    m.settingsStatus = m.top.FindNode("settingsStatus")
    m.settingsPanel = m.top.FindNode("settingsPanel")
    m.settingsButton = m.top.FindNode("settingsButton")
    m.searchButton = m.top.FindNode("searchButton")
    m.primaryButton = m.top.FindNode("primaryButton")
    m.heroTitle = m.top.FindNode("heroTitle")
    m.heroCategory = m.top.FindNode("heroCategory")
    m.credentials = { server: "", username: "", password: "" }
    m.catalog = []
    m.visibleRows = []
    m.featured = invalid
    m.playing = false
    m.task = invalid

    actions = CreateObject("roSGNode", "ContentNode")
    titles = ["Servidor Xtream", "Usuario Xtream", "Contraseña Xtream", "Cargar Xtream", "Abrir URL M3U/HLS", "Borrar sesión"]
    for each title in titles
        actions.CreateChild("ContentNode").title = title
    end for
    m.actions.content = actions
    m.actions.ObserveField("itemSelected", "OnAction")
    m.channels.ObserveField("rowItemSelected", "OnChannel")
    m.channels.ObserveField("rowItemFocused", "OnChannelFocused")
    m.settingsButton.ObserveField("buttonSelected", "OpenSettings")
    m.searchButton.ObserveField("buttonSelected", "OpenSearch")
    m.primaryButton.ObserveField("buttonSelected", "OnPrimary")
    m.player.ObserveField("state", "OnPlaybackState")
    UpdateFeature(invalid)
    m.primaryButton.SetFocus(true)
    SetStatus("Conecta tu proveedor con Xtream o una URL M3U/HLS.")
end sub

sub SetStatus(message as string)
    m.status.text = message
    m.settingsStatus.text = message
end sub

sub OpenSettings()
    m.settingsPanel.visible = true
    m.actions.SetFocus(true)
end sub

sub OpenSearch()
    if m.catalog.Count() = 0
        SetStatus("Carga una lista para buscar canales.")
        return
    end if
    OpenKeyboard("search", "Buscar canales o categorías", false, "")
end sub

sub OnPrimary()
    if m.featured = invalid
        OpenSettings()
    else
        PlayEntry(m.featured)
    end if
end sub

sub OnAction(event as object)
    if m.task <> invalid then return
    action = event.GetData()
    if action = 0
        OpenKeyboard("server", "Servidor Xtream", false, m.credentials.server)
    else if action = 1
        OpenKeyboard("username", "Usuario Xtream", false, m.credentials.username)
    else if action = 2
        OpenKeyboard("password", "Contraseña Xtream", true, "")
    else if action = 3
        LoadXtream()
    else if action = 4
        OpenKeyboard("m3u", "URL M3U o HLS", true, "")
    else if action = 5
        ClearSession()
    end if
end sub

sub OpenKeyboard(field as string, title as string, secret as boolean, value as string)
    dialog = CreateObject("roSGNode", "KeyboardDialog")
    dialog.title = title
    dialog.buttons = ["Aceptar", "Cancelar"]
    dialog.keyboard.textEditBox.secureMode = secret
    dialog.text = value
    dialog.ObserveField("buttonSelected", "OnKeyboard")
    m.editField = field
    m.top.dialog = dialog
end sub

sub OnKeyboard(event as object)
    dialog = event.GetRoSGNode()
    field = m.editField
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
        if server <> m.credentials.server
            ClearSession()
            m.credentials.server = server
        end if
        SetStatus("Servidor configurado. Añade el usuario y la contraseña de ese proveedor.")
    else if field = "username"
        if value.Trim() <> m.credentials.username then m.credentials.password = ""
        m.credentials.username = value.Trim()
        SetStatus("Usuario configurado.")
    else if field = "password"
        m.credentials.password = value
        SetStatus("Contraseña configurada para esta sesión.")
    else if field = "m3u"
        address = value.Trim()
        if not CmtvIsWebUrl(address)
            SetStatus("Introduce una URL HTTP o HTTPS válida.")
            return
        end if
        ConfirmConnection(address, false)
    else if field = "search"
        ShowCatalog(value)
    end if
end sub

sub LoadXtream()
    if m.credentials.server = "" or m.credentials.username = "" or m.credentials.password = ""
        SetStatus("Completa servidor, usuario y contraseña antes de cargar Xtream.")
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
    m.catalog = []
    m.visibleRows = []
    m.channels.content = CreateObject("roSGNode", "ContentNode")
    UpdateFeature(invalid)
    SetStatus("Cargando lista…")

    task = CreateObject("roSGNode", "PlaylistTask")
    task.address = address
    task.isXtream = isXtream
    task.allowHttp = allowHttp
    if isXtream
        task.userName = m.credentials.username
        task.password = m.credentials.password
    else
        m.credentials = { server: "", username: "", password: "" }
    end if
    task.ObserveField("result", "OnPlaylist")
    m.task = task
    task.control = "run"
end sub

sub OnPlaylist(event as object)
    result = event.GetData()
    m.task = invalid
    if result.status = "ok"
        m.catalog = result.entries
        m.settingsPanel.visible = false
        ShowCatalog("")
        if result.limited then SetStatus("Se cargaron " + m.catalog.Count().ToStr() + " entradas. La lista supera el límite de lectura.")
        return
    end if
    messages = {
        denied: "El proveedor rechazó el acceso. Comprueba tus datos."
        network: "No se pudo abrir la lista. Comprueba el servidor y la conexión."
        timeout: "El servidor tardó demasiado. Puedes volver a cargar la lista."
        empty: "La lista no contiene entradas HLS, MP4 o MKV compatibles."
        invalid: "El servidor no devolvió una lista M3U o HLS válida."
        tooLarge: "La lista supera el límite de lectura. Solicita a tu proveedor una lista más pequeña."
    }
    SetStatus(messages[result.status])
    OpenSettings()
end sub

sub ShowCatalog(query as string)
    m.visibleRows = CmtvCatalogRows(m.catalog, query)
    root = CreateObject("roSGNode", "ContentNode")
    total = 0
    for each category in m.visibleRows
        row = root.CreateChild("ContentNode")
        row.title = category.label
        for each entry in category.entries
            row.CreateChild("ContentNode").title = entry.title
            total++
        end for
    end for
    m.channels.content = root
    if total > 0
        m.channels.jumpToRowItem = [0, 0]
        UpdateFeature(m.visibleRows[0].entries[0])
        SetStatus(total.ToStr() + " resultados  ·  OK para reproducir  ·  Opciones para configurar")
        m.channels.SetFocus(true)
    else
        UpdateFeature(invalid)
        SetStatus("Sin resultados. Pulsa Buscar para cambiar el filtro.")
        m.searchButton.SetFocus(true)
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

sub ClearSession()
    m.credentials = { server: "", username: "", password: "" }
    m.catalog = []
    m.visibleRows = []
    m.channels.content = CreateObject("roSGNode", "ContentNode")
    UpdateFeature(invalid)
    SetStatus("Sesión borrada.")
    m.actions.SetFocus(true)
end sub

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
    if entry <> invalid then PlayEntry(entry)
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
    if state = "error"
        StopPlayback("No se pudo reproducir. Comprueba el formato y el acceso con tu proveedor.")
    else if state = "finished"
        StopPlayback("Reproducción finalizada.")
    end if
end sub

sub StopPlayback(message as string)
    m.playing = false
    m.player.control = "stop"
    m.player.content = invalid
    m.player.visible = false
    m.browser.visible = true
    SetStatus(message)
    m.channels.SetFocus(true)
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
        if key <> "back" then return false
        m.settingsPanel.visible = false
        m.settingsButton.SetFocus(true)
        return true
    end if

    if key = "options"
        OpenSettings()
        return true
    else if key = "back" and m.channels.HasFocus()
        m.settingsButton.SetFocus(true)
        return true
    else if key = "up" and m.primaryButton.HasFocus()
        m.settingsButton.SetFocus(true)
        return true
    else if key = "down" and (m.settingsButton.HasFocus() or m.searchButton.HasFocus())
        m.primaryButton.SetFocus(true)
        return true
    else if key = "down" and m.primaryButton.HasFocus() and m.visibleRows.Count() > 0
        m.channels.SetFocus(true)
        return true
    else if key = "right" and m.settingsButton.HasFocus()
        m.searchButton.SetFocus(true)
        return true
    else if key = "left" and m.searchButton.HasFocus()
        m.settingsButton.SetFocus(true)
        return true
    end if
    return false
end function
