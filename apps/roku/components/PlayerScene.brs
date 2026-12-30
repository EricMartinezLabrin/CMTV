sub init()
    m.browser = m.top.FindNode("browser")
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
    m.loginTitle = m.top.FindNode("loginTitle")
    m.usernameButton = m.top.FindNode("usernameButton")
    m.passwordButton = m.top.FindNode("passwordButton")
    m.serverButton = m.top.FindNode("serverButton")
    m.loginButton = m.top.FindNode("loginButton")
    m.externalButton = m.top.FindNode("externalButton")
    m.m3uButton = m.top.FindNode("m3uButton")
    m.deadline = m.top.FindNode("playlistDeadline")
    m.requestId = 0
    m.externalMode = false
    m.offerExternal = false
    m.credentials = { server: "", username: "", password: "" }
    m.catalog = []
    m.visibleRows = []
    m.featured = invalid
    m.playing = false
    m.task = invalid

    m.usernameButton.ObserveField("buttonSelected", "EditUsername")
    m.passwordButton.ObserveField("buttonSelected", "EditPassword")
    m.serverButton.ObserveField("buttonSelected", "EditServer")
    m.loginButton.ObserveField("buttonSelected", "SubmitLogin")
    m.externalButton.ObserveField("buttonSelected", "SwitchLoginMode")
    m.m3uButton.ObserveField("buttonSelected", "EditM3u")
    m.deadline.ObserveField("fire", "OnPlaylistDeadline")
    m.channels.ObserveField("rowItemSelected", "OnChannel")
    m.channels.ObserveField("rowItemFocused", "OnChannelFocused")
    m.settingsButton.ObserveField("buttonSelected", "OpenSettings")
    m.searchButton.ObserveField("buttonSelected", "OpenSearch")
    m.primaryButton.ObserveField("buttonSelected", "OnPrimary")
    m.player.ObserveField("state", "OnPlaybackState")
    UpdateFeature(invalid)
    ShowLogin()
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
    if not m.externalMode then SwitchLoginMode() else ShowLogin()
end sub

sub UpdateLoginControls()
    m.usernameButton.text = "Usuario"
    if m.credentials.username <> "" then m.usernameButton.text = "Usuario: " + Left(m.credentials.username, 72)
    m.passwordButton.text = "Contraseña"
    if m.credentials.password <> "" then m.passwordButton.text = "Contraseña: ********"
    m.serverButton.text = "URL del proveedor"
    if m.credentials.server <> "" then m.serverButton.text = "URL del proveedor configurada"

    m.loginTitle.text = "Iniciar sesión"
    m.loginButton.translation = [315, 360]
    m.externalButton.text = "Usar proveedor externo"
    m.externalButton.translation = [315, 425]
    m.m3uButton.translation = [315, 481]
    if m.externalMode
        m.loginTitle.text = "Acceso IPTV"
        m.loginButton.translation = [315, 411]
        m.externalButton.text = "Volver a CMTV"
        m.externalButton.translation = [315, 479]
        m.m3uButton.translation = [635, 481]
    end if
    m.serverButton.visible = m.externalMode
    m.externalButton.visible = m.externalMode or m.offerExternal
    m.m3uButton.visible = m.externalMode
end sub

sub SwitchLoginMode()
    if m.task <> invalid then return
    m.externalMode = not m.externalMode
    m.offerExternal = false
    m.credentials = { server: "", username: "", password: "" }
    m.catalog = []
    m.visibleRows = []
    m.channels.content = CreateObject("roSGNode", "ContentNode")
    UpdateFeature(invalid)
    SetStatus("")
    ShowLogin()
end sub

sub EditUsername()
    if m.task = invalid then OpenKeyboard("username", "Usuario", false, m.credentials.username)
end sub

sub EditPassword()
    if m.task = invalid then OpenKeyboard("password", "Contraseña", true, "")
end sub

sub EditServer()
    if m.task = invalid and m.externalMode then OpenKeyboard("server", "URL del proveedor Xtream", false, m.credentials.server)
end sub

sub EditM3u()
    if m.task = invalid and m.externalMode then OpenKeyboard("m3u", "URL M3U o HLS", true, "")
end sub

sub SubmitLogin()
    if m.task <> invalid then return
    if m.credentials.username = "" or m.credentials.password = ""
        SetStatus("Escribe tu usuario y contraseña.")
        return
    end if
    if not m.externalMode
        m.credentials.password = ""
        m.offerExternal = true
        UpdateLoginControls()
        SetStatus("El acceso a cuentas CMTV aún no está disponible en esta versión.")
        m.externalButton.SetFocus(true)
        return
    end if
    LoadXtream()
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
        if m.credentials.server <> "" and server <> m.credentials.server
            m.credentials.username = ""
            m.credentials.password = ""
        end if
        m.credentials.server = server
        SetStatus("")
    else if field = "username"
        if value.Trim() <> m.credentials.username then m.credentials.password = ""
        m.credentials.username = value.Trim()
        SetStatus("")
    else if field = "password"
        m.credentials.password = value
        SetStatus("")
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
    UpdateLoginControls()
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
    m.requestId++
    task.requestId = m.requestId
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
    m.deadline.control = "start"
    task.control = "run"
end sub

sub OnPlaylistDeadline()
    if m.task = invalid then return
    CancelPlaylist()
    SetStatus("No se recibió respuesta de la lista. Puedes reintentar.")
    m.loginButton.SetFocus(true)
end sub

sub CancelPlaylist()
    m.deadline.control = "stop"
    task = m.task
    m.task = invalid
    if task <> invalid
        task.UnobserveField("result")
        task.control = "stop"
    end if
end sub

sub OnPlaylist(event as object)
    if m.task = invalid then return
    if event.GetRoSGNode().requestId <> m.task.requestId then return
    result = event.GetData()
    m.deadline.control = "stop"
    m.task = invalid
    if result.status = "ok"
        m.catalog = result.entries
        m.settingsPanel.visible = false
        m.browser.visible = true
        ShowCatalog("")
        if result.limited then SetStatus("Se cargaron " + m.catalog.Count().ToStr() + " entradas. La lista supera el límite de lectura.")
        return
    end if
    messages = {
        denied: "El proveedor rechazó el acceso. Comprueba tus datos."
        endpoint: "El servidor no ofrece esta ruta de lista. Revisa la URL base o usa Abrir URL M3U/HLS."
        network: "No se pudo abrir la lista. Comprueba el servidor y la conexión."
        timeout: "El servidor tardó demasiado. Puedes volver a cargar la lista."
        empty: "La lista no contiene entradas HLS, MP4 o MKV compatibles."
        invalid: "El servidor no devolvió una lista M3U o HLS válida."
        tooLarge: "La lista supera el límite de lectura. Solicita a tu proveedor una lista más pequeña."
    }
    message = messages.Lookup(result.status)
    if message = invalid then message = "No se pudo procesar la lista. Puedes reintentar."
    SetStatus(message)
    ShowLogin()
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

function MoveLoginFocus(key as string) as boolean
    if key <> "up" and key <> "down" and key <> "left" and key <> "right" then return false
    controls = [m.usernameButton, m.passwordButton]
    if m.serverButton.visible then controls.Push(m.serverButton)
    controls.Push(m.loginButton)
    if m.externalButton.visible then controls.Push(m.externalButton)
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
                m.channels.SetFocus(true)
                return true
            end if
            if m.externalMode
                SwitchLoginMode()
                return true
            end if
        end if
        return MoveLoginFocus(key)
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
