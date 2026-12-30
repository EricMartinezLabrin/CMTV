sub init()
    m.browser = m.top.FindNode("browser")
    m.actions = m.top.FindNode("actions")
    m.channels = m.top.FindNode("channels")
    m.player = m.top.FindNode("player")
    m.status = m.top.FindNode("status")
    m.credentials = { server: "", username: "", password: "" }
    m.catalog = []
    m.visibleEntries = []
    m.playing = false
    m.task = invalid

    actions = CreateObject("roSGNode", "ContentNode")
    titles = ["Servidor Xtream", "Usuario Xtream", "Contraseña Xtream", "Cargar Xtream", "Abrir URL M3U/HLS", "Buscar en la lista", "Borrar sesión"]
    for each title in titles
        actions.CreateChild("ContentNode").title = title
    end for
    m.actions.content = actions
    m.actions.ObserveField("itemSelected", "OnAction")
    m.channels.ObserveField("itemSelected", "OnChannel")
    m.player.ObserveField("state", "OnPlaybackState")
    m.actions.SetFocus(true)
    m.status.text = "Configura el acceso Xtream de tu proveedor o abre una URL autorizada."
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
        if m.catalog.Count() = 0
            m.status.text = "Carga una lista para buscar canales."
        else
            OpenKeyboard("search", "Buscar canales", false, "")
        end if
    else if action = 6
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
            m.status.text = "Escribe la dirección base del servidor, con su puerto si corresponde."
            return
        end if
        if server <> m.credentials.server
            ClearSession()
            m.credentials.server = server
        end if
        m.status.text = "Servidor configurado. Añade el usuario y la contraseña de ese proveedor."
    else if field = "username"
        if value.Trim() <> m.credentials.username then m.credentials.password = ""
        m.credentials.username = value.Trim()
        m.status.text = "Usuario configurado."
    else if field = "password"
        m.credentials.password = value
        m.status.text = "Contraseña configurada para esta sesión."
    else if field = "m3u"
        address = value.Trim()
        if not CmtvIsWebUrl(address)
            m.status.text = "Introduce una URL HTTP o HTTPS válida."
            return
        end if
        ConfirmConnection(address, false)
    else if field = "search"
        ShowCatalog(value)
    end if
end sub

sub LoadXtream()
    if m.credentials.server = "" or m.credentials.username = "" or m.credentials.password = ""
        m.status.text = "Completa servidor, usuario y contraseña antes de cargar Xtream."
        return
    end if
    if Len(m.credentials.username) > 256 or Len(m.credentials.password) > 256
        m.status.text = "El usuario o la contraseña supera el tamaño admitido."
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
    m.visibleEntries = []
    m.channels.content = CreateObject("roSGNode", "ContentNode")
    m.status.text = "Cargando lista…"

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
        ShowCatalog("")
        if result.limited then m.status.text = "Se cargaron " + m.catalog.Count().ToStr() + " entradas. La lista supera el límite de lectura."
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
    m.status.text = messages[result.status]
    m.actions.SetFocus(true)
end sub

sub ShowCatalog(query as string)
    term = LCase(query.Trim())
    root = CreateObject("roSGNode", "ContentNode")
    matches = []
    for each entry in m.catalog
        if term = "" or Instr(1, LCase(entry.title), term) > 0
            root.CreateChild("ContentNode").title = entry.title
            matches.Push(entry)
        end if
    end for
    m.visibleEntries = matches
    m.channels.content = root
    if matches.Count() > 0
        m.status.text = matches.Count().ToStr() + " resultados. Pulsa OK para reproducir."
        m.channels.SetFocus(true)
    else
        m.status.text = "Sin resultados. Abre Buscar en la lista para cambiar la búsqueda."
        m.actions.SetFocus(true)
    end if
end sub

sub ClearSession()
    m.credentials = { server: "", username: "", password: "" }
    m.catalog = []
    m.visibleEntries = []
    m.channels.content = CreateObject("roSGNode", "ContentNode")
    m.status.text = "Sesión borrada."
    m.actions.SetFocus(true)
end sub

sub OnChannel(event as object)
    index = event.GetData()
    if m.playing or index < 0 or index >= m.visibleEntries.Count() then return
    entry = m.visibleEntries[index]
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
    m.status.text = message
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

    if key = "right" and m.actions.HasFocus() and m.visibleEntries.Count() > 0
        m.channels.SetFocus(true)
        return true
    else if key = "left" and m.channels.HasFocus()
        m.actions.SetFocus(true)
        return true
    end if
    return false
end function
