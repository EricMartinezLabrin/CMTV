function CmtvIsDeepLinkRequest(args as dynamic) as boolean
    if type(args) <> "roAssociativeArray" then return false
    if args.Lookup("type") = "transport" then return false
    for each key in args
        name = LCase(key)
        if name = "contentid" or name = "mediatype" then return true
    end for
    return false
end function

function CmtvParseDeepLink(args as dynamic) as dynamic
    if type(args) <> "roAssociativeArray" then return invalid

    contentId = invalid
    mediaType = invalid
    for each key in args
        name = LCase(key)
        if name = "contentid" then contentId = args.Lookup(key)
        if name = "mediatype" then mediaType = args.Lookup(key)
    end for
    if not CmtvValidLinkId(contentId) or CmtvLinkSection(mediaType) = "" then return invalid
    return { contentId: contentId, mediaType: LCase(mediaType) }
end function

function CmtvValidLinkId(value as dynamic) as boolean
    if not CmtvLinkString(value) then return false
    return CreateObject("roRegex", "^[A-Za-z0-9][A-Za-z0-9_-]{0,127}$", "").IsMatch(value)
end function

function CmtvLinkString(value as dynamic) as boolean
    return type(value) = "String" or type(value) = "roString"
end function

function CmtvLinkSection(mediaType as dynamic) as string
    if not CmtvLinkString(mediaType) then return ""
    kind = LCase(mediaType)
    if kind = "livefeed" then return "tv"
    if kind = "movie" then return "movies"
    if kind = "episode" then return "series"
    return ""
end function

function CmtvResolveDeepLink(catalog as object, link as object) as dynamic
    section = CmtvLinkSection(link.mediaType)
    if section = "" then return invalid
    selected = invalid
    for each entry in catalog
        if entry.contentId = link.contentId and entry.section = section
            if selected <> invalid then return invalid
            selected = entry
        end if
    end for
    return selected
end function
