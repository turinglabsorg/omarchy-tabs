-- Magnetic snapping: dragged floating windows stick to screen edges and to
-- each other (doesn't resize them; for halves/quarters use CTRL+ALT+arrows).
hl.config({
  general = {
    snap = {
      enabled = true,
      window_gap = 12,
      monitor_gap = 16,
    },
  },
})

-- Apps that draw their own title bar with window buttons: no Omarchy titlebar
-- on top (same as Omarchy does for Chrome). Find classes with: hyprctl clients
hl.window_rule({ match = { class = "^discord$" }, ["hyprbars:no_bar"] = true })
-- Firefox draws tabs + window buttons in its own title bar (browser.tabs.inTitlebar = 1).
hl.window_rule({ match = { class = "^firefox$" }, ["hyprbars:no_bar"] = true })
-- Chrome web apps (WhatsApp, ...): Chrome's own compact frame has the buttons.
hl.window_rule({ match = { class = "^chrome-.*" }, ["hyprbars:no_bar"] = true })
-- Omarchy suppresses every app's maximize request (windows.lua); Discord's own
-- maximize button / title double-click needs it. Overrides it with a harmless one.
hl.window_rule({ match = { class = "^discord$" }, suppress_event = "fullscreenoutput" })
