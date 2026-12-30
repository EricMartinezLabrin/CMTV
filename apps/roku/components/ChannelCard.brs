sub OnContent()
    entry = m.top.itemContent
    if entry = invalid then return
    label = m.top.FindNode("channelTitle")
    label.text = entry.title
    palette = ["0x142e3fff", "0x25304aff", "0x1b3b3bff", "0x312b45ff"]
    surface = m.top.FindNode("surface")
    surface.color = palette[m.top.rowIndex mod palette.Count()]
end sub

sub OnFocus()
    outline = m.top.FindNode("outline")
    if m.top.itemHasFocus
        outline.color = "0x75e6c5ff"
    else
        outline.color = "0x25374bff"
    end if
end sub
