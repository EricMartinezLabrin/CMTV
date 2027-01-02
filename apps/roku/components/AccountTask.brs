sub init()
    m.top.functionName = "LoadAccountExpiry"
end sub

sub LoadAccountExpiry()
    session = m.top.session
    m.top.session = {}
    expiry = ""
    transfer = CreateObject("roUrlTransfer")
    try
        expiry = FetchAccountExpiry(transfer, session)
    catch error
        transfer.AsyncCancel()
    end try
    m.top.expiry = expiry
end sub

function FetchAccountExpiry(transfer as object, session as object) as string
    transfer.SetCertificatesFile("common:/certs/ca-bundle.crt")
    transfer.EnablePeerVerification(true)
    transfer.EnableHostVerification(true)
    transfer.RetainBodyOnError(false)
    transfer.SetUrl(session.address + "/player_api.php?username=" + transfer.Escape(session.username) + "&password=" + transfer.Escape(session.password))
    port = CreateObject("roMessagePort")
    transfer.SetMessagePort(port)
    if not transfer.AsyncGetToString() then return ""
    event = wait(5000, port)
    if type(event) <> "roUrlEvent"
        transfer.AsyncCancel()
        return ""
    end if
    if event.GetResponseCode() <> 200 then return ""
    body = event.GetString()
    if Len(body) > 65536 then return ""
    return CmtvXtreamExpiry(body)
end function
