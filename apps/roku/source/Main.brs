sub Main(args as dynamic)
    screen = CreateObject("roSGScreen")
    port = CreateObject("roMessagePort")
    screen.SetMessagePort(port)
    input = CreateObject("roInput")
    input.SetMessagePort(port)
    scene = screen.CreateScene("PlayerScene")
    screen.Show()
    if CmtvIsDeepLinkRequest(args) then scene.deepLink = args
    scene.restoreSession = true

    while true
        message = wait(0, port)
        if type(message) = "roSGScreenEvent"
            if message.IsScreenClosed() then return
        else if type(message) = "roInputEvent"
            if message.IsInput()
                parameters = message.GetInfo()
                if CmtvIsDeepLinkRequest(parameters) then scene.deepLink = parameters
            end if
        end if
    end while
end sub
