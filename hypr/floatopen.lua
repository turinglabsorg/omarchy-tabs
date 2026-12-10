-- New windows on a floating workspace open filling the usable area (under the
-- bar) instead of Omarchy's 1100x760 cascade. They stay ordinary floating
-- windows, not "maximized", so opening another window doesn't shrink them and
-- drag/keyboard snapping keeps working. Dialogs and apps with their own float
-- rules aren't touched: only windows Omarchy's floating mode opened are.

local OPENED_TAG = "omarchy-mode-opened"
-- Apps that get Omarchy's titlebar (they ask the compositor for one): terminals
-- and Qt/Omarchy apps. Everything else draws its own (see looknfeel.lua).
local TITLEBAR_APPS = { "^foot", "^[Aa]lacritty$", "^kitty$", "ghostty", "omarchy",
  "^folio$", "^plain$", "^omacalc$", "^omawrite$", "^omaview$", "^omacut$", "^monologue$" }
local function has_titlebar(class)
  class = class or ""
  for _, p in ipairs(TITLEBAR_APPS) do
    if class:match(p) then return true end
  end
  return false
end

local function fill(window)
  local m = window.monitor
  if not m or not m.width then return end
  local r = m.reserved or {}
  local g = hl.get_config("general:gaps_out")
  g = type(g) == "table" and (g.top or 0) or 0
  local w = math.floor(m.width / m.scale) - (r.left or 0) - (r.right or 0) - 2 * g
  local h = math.floor(m.height / m.scale) - (r.top or 0) - (r.bottom or 0) - 2 * g
  -- Omarchy's titlebar sits above the window: leave room for it under the bar.
  local tb = 0
  if hl.plugin and hl.plugin.hyprbars and has_titlebar(window.class) then
    local ok, v = pcall(hl.get_config, "plugin.hyprbars.bar_height")
    tb = (ok and tonumber(v)) or 30
  end
  hl.dispatch(hl.dsp.window.resize({ x = w, y = h - tb, relative = false, window = window }))
  hl.dispatch(hl.dsp.window.move({ x = m.x + (r.left or 0) + g, y = m.y + (r.top or 0) + g + tb, relative = false, window = window }))
end

-- Windows that must keep their own size: untitled ones (menus, dropdowns and
-- popups some toolkits open as windows).
local function is_prompt(window)
  return (window.title or "") == ""
end

-- Omarchy's own window.open handler (workspace-modes.lua) registers when the
-- floating mode starts, which after a cold boot is after this file loads, so
-- it runs after us and puts the window back at its 1100x760 cascade. Fill once
-- every handler has run (next tick), and again once apps like Chrome have
-- restored their own size. Timers are kept referenced until they fire.
local pending = {}

local function fill_later(address, delay)
  local key = address .. ":" .. delay
  pending[key] = hl.timer(function()
    pending[key] = nil
    pcall(function()
      for _, w in ipairs(hl.get_windows()) do
        if w.address == address and w.floating and (w.fullscreen or 0) == 0 then fill(w) end
      end
    end)
  end, { timeout = delay, type = "oneshot" })
end

hl.on("window.open", function(window)
  pcall(function()
    if window and window.floating and o.has_tag(window, OPENED_TAG) and not is_prompt(window) then
      fill(window)
      fill_later(window.address, 1)
      fill_later(window.address, 400)
    end
  end)
end)
