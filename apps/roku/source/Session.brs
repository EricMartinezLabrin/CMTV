function CmtvSessionFromJson(body as string) as dynamic
    session = ParseJson(body)
    if type(session) <> "roAssociativeArray" then return invalid
    if type(session.address) <> "roString" and type(session.address) <> "String" then return invalid
    if not CmtvIsWebUrl(session.address) then return invalid
    if not CmtvIsSecureUrl(session.address) and session.allowHttp <> true then return invalid
    if session.kind = "m3u" then return session
    if session.kind <> "xtream" or CmtvXtreamBase(session.address) <> session.address then return invalid
    if type(session.username) <> "roString" and type(session.username) <> "String" then return invalid
    if type(session.password) <> "roString" and type(session.password) <> "String" then return invalid
    if Len(session.username) = 0 or Len(session.username) > 256 then return invalid
    if Len(session.password) = 0 or Len(session.password) > 256 then return invalid
    return session
end function

function CmtvReadSession() as dynamic
    registry = CreateObject("roRegistrySection", "cmtv-player-session-v1")
    if not registry.Exists("session") then return invalid
    crypto = CreateObject("roDeviceCrypto")
    if crypto = invalid then return invalid
    bytes = CreateObject("roByteArray")
    bytes.FromBase64String(registry.Read("session"))
    plain = crypto.Decrypt(bytes, "device")
    if plain = invalid then return invalid
    return CmtvSessionFromJson(plain.ToAsciiString())
end function

function CmtvSaveSession(session as object) as boolean
    crypto = CreateObject("roDeviceCrypto")
    if crypto = invalid then return false
    plain = CreateObject("roByteArray")
    plain.FromAsciiString(FormatJson(session))
    sealed = crypto.Encrypt(plain, "device")
    if sealed = invalid then return false
    if sealed.Count() = 0 then return false
    registry = CreateObject("roRegistrySection", "cmtv-player-session-v1")
    if not registry.Write("session", sealed.ToBase64String()) then return false
    return registry.Flush()
end function

function CmtvForgetSession() as boolean
    registry = CreateObject("roRegistrySection", "cmtv-player-session-v1")
    if registry.Exists("session")
        if not registry.Delete("session") then return false
    end if
    return registry.Flush()
end function

function CmtvXtreamExpiry(body as string) as string
    data = ParseJson(body)
    if type(data) <> "roAssociativeArray" then return ""
    info = data.user_info
    if type(info) <> "roAssociativeArray" then return ""
    authKind = type(info.auth)
    if authKind <> "Integer" and authKind <> "roInt" and authKind <> "String" and authKind <> "roString" then return ""
    if authKind = "String" or authKind = "roString"
        if info.auth <> "1" then return ""
    else if info.auth <> 1
        return ""
    end if
    if not info.DoesExist("exp_date") then return ""
    expiry = info.exp_date
    if expiry = invalid then return "never"
    kind = type(expiry)
    if kind = "Integer" or kind = "LongInteger" or kind = "roInt" or kind = "roLongInteger" then expiry = expiry.ToStr()
    if type(expiry) <> "String" and type(expiry) <> "roString" then return ""
    pattern = CreateObject("roRegex", "^[1-9][0-9]{0,11}$", "")
    if pattern.IsMatch(expiry) then return expiry
    return ""
end function

function CmtvExpiryLabel(expiry as dynamic, now as longinteger) as string
    if expiry = "never" then return "Sin fecha de vencimiento"
    if type(expiry) <> "String" and type(expiry) <> "roString" then return "Vencimiento no disponible"
    pattern = CreateObject("roRegex", "^[1-9][0-9]{0,11}$", "")
    if not pattern.IsMatch(expiry) then return "Vencimiento no disponible"
    remaining = Val(expiry) - now
    if remaining <= 0 then return "Suscripción vencida"
    days = -Int(-remaining / 86400.0)
    if days = 1 then return "Queda 1 día"
    return "Quedan " + days.ToStr() + " días"
end function
