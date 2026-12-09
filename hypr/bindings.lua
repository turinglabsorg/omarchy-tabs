-- Alt-Tab switcher (plugin sebnotseb.alttab): every open window, most recent
-- first, minimized ones included. Replaces Omarchy's ALT+TAB (cycle next
-- window + bring to top) and ALT+SHIFT+TAB (cycle previous / reveal on top).
o.rebind("ALT + TAB", "Window switcher", { ipc = "sebnotseb.alttab.next" })
o.rebind("ALT + SHIFT + TAB", "Window switcher (back)", { ipc = "sebnotseb.alttab.prev" })

-- Magnet-style window snapping (script: ~/.config/hypr/scripts/snap-window).
local snap = os.getenv("HOME") .. "/.config/hypr/scripts/snap-window "
o.bind("CTRL + ALT + LEFT", "Snap left half", snap .. "left")
o.bind("CTRL + ALT + RIGHT", "Snap right half", snap .. "right")
o.bind("CTRL + ALT + UP", "Snap top half", snap .. "top")
o.bind("CTRL + ALT + DOWN", "Snap bottom half", snap .. "bottom")
o.bind("CTRL + ALT + RETURN", "Snap maximize", snap .. "max")
o.bind("CTRL + ALT + C", "Snap center", snap .. "center")
o.bind("CTRL + ALT + U", "Snap top-left quarter", snap .. "tl")
o.bind("CTRL + ALT + I", "Snap top-right quarter", snap .. "tr")
o.bind("CTRL + ALT + J", "Snap bottom-left quarter", snap .. "bl")
o.bind("CTRL + ALT + K", "Snap bottom-right quarter", snap .. "br")
o.bind("CTRL + ALT + D", "Snap first third", snap .. "third1")
o.bind("CTRL + ALT + F", "Snap middle third", snap .. "third2")
o.bind("CTRL + ALT + G", "Snap last third", snap .. "third3")
o.bind("CTRL + ALT + E", "Snap left two thirds", snap .. "twothirds-left")
o.bind("CTRL + ALT + T", "Snap right two thirds", snap .. "twothirds-right")
