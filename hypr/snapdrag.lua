-- Magnet-style drag snapping: drag a floating window and let go with the
-- pointer on a screen edge to resize it there. While dragging, a preview
-- (plugin sebnotseb.snappreview) shows where the window will land.
--   left / right edge  -> left / right half
--   top edge           -> maximize (usable area)
--   bottom edge        -> bottom half
--   corners            -> quarters
-- Left-button press/release binds are non-consuming, so clicks still reach
-- apps. A 30ms timer runs only while the button is held on a floating window,
-- and processes are spawned only when the snap zone changes.

local snap = os.getenv("HOME") .. "/.config/hypr/scripts/snap-window "
local preview = "omarchy-shell sebnotseb.snappreview "
local EDGE = 6      -- px from the edge that counts as "on the edge"
local CORNER = 120  -- px along an edge, from a corner, that counts as the corner
local MOVED = 20    -- px a window must have moved to count as dragged
local TICK = 30     -- ms between pointer checks while dragging
local MAX_TICKS = math.floor(60000 / TICK) -- give up after a minute held
-- The release event can arrive while the drag is still going (touchpad,
-- client-side drags), so finish only once the window has stopped moving.
local STILL_TICKS = 6 -- ~180ms without movement after release

local pressed = nil -- { address, x, y, zone, ticks }
local timer = nil

local function run(cmd)
  hl.dispatch(hl.dsp.exec_cmd(cmd))
end

local function gap()
  local ok, v = pcall(hl.get_config, "general:gaps_out")
  if not ok or v == nil then return 0 end
  if type(v) == "number" then return math.floor(v) end
  if type(v) == "table" then return math.floor(tonumber(v.top or v[1] or 0) or 0) end
  return math.floor(tonumber(tostring(v):match("%d+")) or 0)
end

local function zone(c, m)
  local left, right = m.x, m.x + m.width / m.scale
  local top, bottom = m.y, m.y + m.height / m.scale
  local atL, atR = c.x <= left + EDGE, c.x >= right - EDGE - 1
  local atT, atB = c.y <= top + EDGE, c.y >= bottom - EDGE - 1
  local nearL, nearR = c.x <= left + CORNER, c.x >= right - CORNER
  local nearT, nearB = c.y <= top + CORNER, c.y >= bottom - CORNER

  if (atL and nearT) or (atT and nearL) then return "tl" end
  if (atR and nearT) or (atT and nearR) then return "tr" end
  if (atL and nearB) or (atB and nearL) then return "bl" end
  if (atR and nearB) or (atB and nearR) then return "br" end
  if atL then return "left" end
  if atR then return "right" end
  if atT then return "max" end
  if atB then return "bottom" end
  return nil
end

-- Same layout as scripts/snap-window, in monitor-local pixels.
local function rect(where, m)
  local r = m.reserved or {}
  local g = gap()
  local mw, mh = math.floor(m.width / m.scale), math.floor(m.height / m.scale)
  local ax, ay = (r.left or 0) + g, (r.top or 0) + g
  local aw = mw - (r.left or 0) - (r.right or 0) - 2 * g
  local ah = mh - (r.top or 0) - (r.bottom or 0) - 2 * g
  local hw, hh = math.floor((aw - g) / 2), math.floor((ah - g) / 2)
  local R = {
    left   = { ax, ay, hw, ah },
    right  = { ax + hw + g, ay, aw - hw - g, ah },
    max    = { ax, ay, aw, ah },
    bottom = { ax, ay + hh + g, aw, ah - hh - g },
    tl     = { ax, ay, hw, hh },
    tr     = { ax + hw + g, ay, aw - hw - g, hh },
    bl     = { ax, ay + hh + g, hw, ah - hh - g },
    br     = { ax + hw + g, ay + hh + g, aw - hw - g, ah - hh - g },
  }
  return R[where]
end

local function stop()
  if timer then timer:set_enabled(false) end
  if pressed and pressed.zone then run(preview .. "hide") end
  pressed = nil
end

-- The window being dragged: the active one (a click focuses it) that has moved
-- away from where it was when the button went down.
local function dragged(w)
  if not (w and pressed and w.floating and (w.fullscreen or 0) < 2) then return false end
  local start = pressed.starts[w.address]
  if not start then return false end
  return math.abs(w.at.x - start.x) >= MOVED or math.abs(w.at.y - start.y) >= MOVED
end

local function tick()
  if not pressed then return stop() end
  pressed.ticks = pressed.ticks + 1
  if pressed.ticks > MAX_TICKS then return stop() end

  local w = hl.get_active_window()
  if w and (w.address ~= pressed.last or w.at.x ~= pressed.lx or w.at.y ~= pressed.ly) then
    pressed.still = 0
    pressed.last, pressed.lx, pressed.ly = w.address, w.at.x, w.at.y
  else
    pressed.still = pressed.still + 1
  end
  if pressed.released and pressed.still >= STILL_TICKS then
    local finish = pressed.zone
    stop()
    if finish then run(snap .. finish) end
    return
  end
  local where, m = nil, nil
  if dragged(w) then
    m = hl.get_monitor_at_cursor()
    if m then where = zone(hl.get_cursor_pos(), m) end
  end
  if where == pressed.zone then return end
  pressed.zone = where
  if where then
    local b = rect(where, m)
    run(string.format("%sshow %d %d %d %d", preview, b[1], b[2], b[3], b[4]))
  else
    run(preview .. "hide")
  end
end

local function on_press()
  stop()
  local starts, n = {}, 0
  for _, w in ipairs(hl.get_windows()) do
    if w.floating and w.at then
      starts[w.address] = { x = w.at.x, y = w.at.y }
      n = n + 1
    end
  end
  if n == 0 then return end
  pressed = { starts = starts, zone = nil, ticks = 0, released = false, still = 0, last = nil, lx = nil, ly = nil }
  if not timer then
    timer = hl.timer(tick, { timeout = TICK, type = "repeat" })
  else
    timer:set_enabled(true)
  end
end


local function on_release()
  if not pressed then return end
  pressed.released = true
  pressed.still = 0
end

hl.bind("mouse:272", on_press, { non_consuming = true, transparent = true, ignore_mods = true })
hl.bind("mouse:272", on_release, { non_consuming = true, transparent = true, ignore_mods = true, release = true })
