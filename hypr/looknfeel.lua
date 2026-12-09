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

-- Omarchy titlebar only for apps that ask the compositor for one (terminals,
-- Qt apps). Apps that draw their own title bar with buttons (Electron apps like
-- Discord/Antigravity, Chrome + web apps, Firefox, GTK header bars) get none.
-- Omarchy already does this for Chrome; this extends it to every app.
hl.window_rule({ match = { class = ".*" }, ["hyprbars:no_bar"] = "csd" })

-- Omarchy suppresses every app's maximize request (windows.lua), so an app's
-- own maximize button / title double-click does nothing. Allow it again (by
-- overriding with a harmless suppression), except for Chromium browsers, whose
-- spurious maximize after leaving fullscreen is why Omarchy suppresses it.
hl.window_rule({ match = { class = ".*" }, suppress_event = "fullscreenoutput" })
hl.window_rule({ match = { class = o.chromium_browsers }, suppress_event = "maximize" })
