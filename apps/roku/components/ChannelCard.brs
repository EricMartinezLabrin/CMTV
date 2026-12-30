sub OnContent()
    entry = m.top.itemContent
    if entry = invalid then return
    label = m.top.FindNode("channelTitle")
    label.text = entry.title
    palette = ["0x17382dff", "0x232825ff", "0x2b3530ff", "0x3c2126ff"]
    surface = m.top.FindNode("surface")
    surface.color = palette[m.top.rowIndex mod palette.Count()]
end sub

sub OnFocus()
    outline = m.top.FindNode("outline")
    if m.top.itemHasFocus
        outline.color = "0x64d5aaff"
    else
        outline.color = "0x3d4a42ff"
    end if
end sub
