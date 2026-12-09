import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// Translucent rectangle showing where a dragged window will land.
// Driven over IPC by ~/.config/hypr/snapdrag.lua:
//   omarchy-shell sebnotseb.snappreview show <x> <y> <w> <h>   (monitor-local px)
//   omarchy-shell sebnotseb.snappreview hide
Item {
  id: root

  property var shell: null
  property var manifest: null

  property bool opened: false
  property rect target: Qt.rect(0, 0, 0, 0)

  function clampInt(v) { var n = parseInt(v); return isNaN(n) ? 0 : Math.max(0, Math.min(20000, n)) }

  function show(x, y, w, h) {
    root.target = Qt.rect(clampInt(x), clampInt(y), clampInt(w), clampInt(h))
    root.opened = root.target.width > 0 && root.target.height > 0
  }
  function hide() { root.opened = false }
  function close() { root.opened = false }
  function toggle() { root.opened = false }

  ShellIpc {
    target: "sebnotseb.snappreview"
    function show(x: string, y: string, w: string, h: string): string { root.show(x, y, w, h); return "ok" }
    function hide(): string { root.hide(); return "ok" }
    function close(): string { root.hide(); return "ok" }
  }

  OverlayWindow {
    id: panel
    shown: root.opened
    shownKeyboardFocus: WlrKeyboardFocus.None
    WlrLayershell.namespace: "sebnotseb-snappreview"
    // Visual only: never take clicks or the drag.
    mask: Region {}

    Rectangle {
      id: box
      readonly property int inset: Style.space(6)
      x: root.target.x + inset
      y: root.target.y + inset
      width: Math.max(0, root.target.width - inset * 2)
      height: Math.max(0, root.target.height - inset * 2)
      radius: Math.max(Style.cornerRadius, Style.space(10))
      color: Util.alpha(Commons.Color.accent, 0.22)
      border.width: Math.max(2, Style.space(2))
      border.color: Util.alpha(Commons.Color.accent, 0.85)

      Behavior on x { NumberAnimation { duration: Style.duration(140); easing.type: Easing.OutCubic } }
      Behavior on y { NumberAnimation { duration: Style.duration(140); easing.type: Easing.OutCubic } }
      Behavior on width { NumberAnimation { duration: Style.duration(140); easing.type: Easing.OutCubic } }
      Behavior on height { NumberAnimation { duration: Style.duration(140); easing.type: Easing.OutCubic } }
    }
  }
}
