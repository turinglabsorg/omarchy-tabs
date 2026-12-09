-- Magnet-style drag snapping: drag a floating window and let go with the
-- pointer on a screen edge to resize it there.
--   left / right edge  -> left / right half
--   top edge           -> maximize (usable area)
--   bottom edge        -> bottom half
--   corners            -> quarters
-- Runs inside Hyprland on left-button press/release (non-consuming, so clicks
-- still reach apps); it only spawns the snap script when a snap happens.

local snap = os.getenv("HOME") .. "/.config/hypr/scripts/snap-window "
local EDGE = 6      -- px from the edge that counts as "on the edge"
local CORNER = 120  -- px along an edge, from a corner, that counts as the corner
local MOVED = 20    -- px a window must have moved to count as dragged

local pressed = nil

local function on_press()
  local w = hl.get_active_window()
  pressed = nil
  if not w or not w.floating or (w.fullscreen or 0) ~= 0 then return end
  pressed = { address = w.address, x = w.at.x, y = w.at.y }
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

local function on_release()
  local p = pressed
  pressed = nil
  if not p then return end
  local w = hl.get_active_window()
  if not w or w.address ~= p.address or not w.floating then return end
  if math.abs(w.at.x - p.x) < MOVED and math.abs(w.at.y - p.y) < MOVED then return end
  local m = hl.get_monitor_at_cursor()
  if not m then return end
  local where = zone(hl.get_cursor_pos(), m)
  if where then hl.dispatch(hl.dsp.exec_cmd(snap .. where)) end
end

local opts = { non_consuming = true, transparent = true, ignore_mods = true }
hl.bind("mouse:272", on_press, opts)
hl.bind("mouse:272", on_release, { non_consuming = true, transparent = true, ignore_mods = true, release = true })
