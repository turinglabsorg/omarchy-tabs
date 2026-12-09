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
