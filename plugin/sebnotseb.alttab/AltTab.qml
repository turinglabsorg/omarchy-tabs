import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Wayland
import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// Alt-Tab window switcher. ALT+TAB (bound to `omarchy-shell sebnotseb.alttab next`)
// opens it on the previous window; further presses move on, and releasing Alt
// switches. Lists every window, most recently used first, with its workspace,
// and minimized windows too, which it brings back to the current workspace.
Item {
  id: root

  property var shell: null
  property var manifest: null
  readonly property var appLibrary: shell ? shell.appLibrary : null

  property bool opened: false
  property string filterText: ""
  property int selectedIndex: 0
  property var windows: []
  property var filtered: []
  property bool loaded: false
  // Set when opened from the Alt+Tab binding: releasing Alt switches.
  property bool commitOnAltRelease: false
  // Steps requested before the window list arrived.
  property int pendingStep: 0

  property color background: Commons.Color.menu.background
  property color foreground: Commons.Color.menu.text
  property color border: Commons.Color.menu.border
  property var borderSpec: Border.surfaceSpec("menu", "border", border, Math.max(1, Style.space(2)))
  property color scrim: Commons.Color.menu.scrim
  property color selectedBackground: Commons.Color.menu.selectedBackground
  property color selectedText: Commons.Color.menu.selectedText
  readonly property int cornerRadius: Style.cornerRadius
  property string fontFamily: Style.font.menuFamily
  property int contentMargin: Style.spacing.panelPadding
  property int rowHeight: Math.max(Style.space(52), Style.font.heading * 2 + Style.spacing.md)
  property int iconSize: Math.round(rowHeight * 0.62)
  property int headerHeight: Math.max(Style.space(30), Style.font.heading + Style.spacing.controlPaddingY * 2)
  property int footerHeight: Style.font.bodySmall + Style.spacing.md
  property int maxRows: 10
  property int cardWidth: Math.min(Style.space(760), panel.width - Style.gapsOut * 2)
  property int cardHeight: Math.min(
    panel.height - Style.gapsOut * 2,
    contentMargin * 2 + headerHeight + footerHeight + Style.spacing.md * 2
      + rowHeight * Math.max(2, Math.min(maxRows, filtered.length)))

  Commons.Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  // ---- data -------------------------------------------------------------

  function entryFor(appClass) {
    if (!appClass) return null
    return DesktopEntries.heuristicLookup(appClass)
  }

  function iconFor(appClass) {
    var entry = entryFor(appClass)
    var names = []
    if (entry && entry.icon) names.push(entry.icon)
    if (appClass) {
      names.push(appClass)
      names.push(appClass.toLowerCase())
      if (appClass.indexOf("org.omarchy.") === 0) names.push("omarchy")
    }
    if (root.appLibrary) return root.appLibrary.iconSource(names)
    for (var i = 0; i < names.length; i++) {
      var p = Quickshell.iconPath(names[i], true)
      if (p.length > 0) return p
    }
    return Quickshell.iconPath("application-x-executable", true)
  }

  function parseClients(raw) {
    var list = []
    try { list = JSON.parse(raw) } catch (e) { list = [] }
    if (!Array.isArray(list)) list = []
    var out = []
    for (var i = 0; i < list.length && out.length < 200; i++) {
      var c = list[i]
      if (!c || !c.mapped || c.hidden) continue
      var ws = c.workspace || {}
      var minimized = ws.name === "special:minimized"
      if (!(ws.id > 0) && !minimized) continue
      var address = String(c.address || "")
      if (!/^0x[0-9a-f]+$/i.test(address)) continue
      var appClass = String(c["class"] || c.initialClass || "").slice(0, 200)
      var entry = entryFor(appClass)
      out.push({
        address: address,
        appClass: appClass,
        appName: String(entry && entry.name ? entry.name : (appClass || "?")).slice(0, 80),
        title: String(c.title || "").slice(0, 300),
        workspaceId: ws.id,
        workspaceName: String(ws.name || "").slice(0, 40),
        minimized: minimized,
        floating: !!c.floating,
        history: typeof c.focusHistoryID === "number" ? c.focusHistoryID : 9999,
        icon: iconFor(appClass)
      })
    }
    // Minimized windows after the visible ones, each group most recent first.
    out.sort(function(a, b) {
      if (a.minimized !== b.minimized) return a.minimized ? 1 : -1
      return a.history - b.history
    })
    return out
  }

  function rebuild() {
    var q = root.filterText.toLowerCase()
    root.filtered = !q ? root.windows : root.windows.filter(function(w) {
      return (w.appName + " " + w.appClass + " " + w.title).toLowerCase().indexOf(q) !== -1
    })
    if (root.filtered.length === 0) root.selectedIndex = 0
    else if (root.selectedIndex >= root.filtered.length) root.selectedIndex = root.filtered.length - 1
    else if (root.selectedIndex < 0) root.selectedIndex = 0
    Qt.callLater(function() { if (root.filtered.length > 0) list.positionViewAtIndex(root.selectedIndex, ListView.Contain) })
  }

  Process {
    id: clientsProc
    command: ["hyprctl", "clients", "-j"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        root.windows = root.parseClients(text)
        root.loaded = true
        root.filterText = ""
        // Start on the previous window, like every Alt-Tab.
        root.selectedIndex = 0
        root.rebuild()
        var step = root.pendingStep
        root.pendingStep = 0
        if (step !== 0) root.move(step)
      }
    }
  }

  // ---- open / close -----------------------------------------------------

  function open(payloadJson) {
    var payload = {}
    try { payload = payloadJson ? JSON.parse(payloadJson) : {} } catch (e) { payload = {} }
    root.commitOnAltRelease = payload && payload.altTab === true
    root.loaded = false
    root.windows = []
    root.filtered = []
    root.filterText = ""
    root.selectedIndex = 0
    root.pendingStep = payload && typeof payload.step === "number" ? payload.step : 0
    root.opened = true
    clientsProc.running = true
    Qt.callLater(function() { keyCatcher.forceActiveFocus() })
  }

  function close() { root.opened = false }

  function dismiss() {
    root.opened = false
    if (root.shell && typeof root.shell.hide === "function")
      root.shell.hide((root.manifest && root.manifest.id) || "sebnotseb.alttab")
  }

  function toggle() {
    if (root.opened) root.dismiss()
    else root.open("{}")
  }

  // Alt+Tab / Alt+Shift+Tab: open on the next/previous window, or move on.
  function step(delta) {
    if (!root.opened) {
      root.open(JSON.stringify({ altTab: true, step: delta }))
      return
    }
    if (!root.loaded) { root.pendingStep += delta; return }
    root.move(delta)
  }

  function move(delta) {
    var count = root.filtered.length
    if (count === 0) return
    root.selectedIndex = ((root.selectedIndex + delta) % count + count) % count
    list.positionViewAtIndex(root.selectedIndex, ListView.Contain)
  }

  function activateIndex(index) {
    if (index < 0 || index >= root.filtered.length) { root.dismiss(); return }
    var w = root.filtered[index]
    root.dismiss()
    var target = "window = \"address:" + w.address + "\""
    if (w.minimized) {
      var monitor = Hyprland.focusedMonitor
      var workspace = monitor && monitor.activeWorkspace ? monitor.activeWorkspace.id : -1
      if (workspace >= 1)
        Hyprland.dispatch("hl.dsp.window.move({ workspace = \"" + workspace + "\", " + target + " })")
    }
    Hyprland.dispatch("hl.dsp.focus({ " + target + " })")
    Hyprland.dispatch("hl.dsp.window.alter_zorder({ mode = \"top\", " + target + " })")
  }

  ShellIpc {
    target: "sebnotseb.alttab"
    function open() { root.open("{}") }
    function show() { root.open("{}") }
    function close() { root.dismiss() }
    function hide() { root.dismiss() }
    function toggle() { root.toggle() }
    function next() { root.step(1) }
    function prev() { root.step(-1) }
  }

  // ---- UI ---------------------------------------------------------------

  OverlayWindow {
    id: panel
    shown: root.opened
    WlrLayershell.namespace: "sebnotseb-alttab"

    Rectangle { anchors.fill: parent; color: root.scrim }
    MouseArea { anchors.fill: parent; onClicked: root.dismiss() }

    BorderSurface {
      id: card
      width: root.cardWidth
      height: root.cardHeight
      radius: root.cornerRadius
      anchors.centerIn: parent
      color: root.background
      borderSpec: root.borderSpec
      padding: root.contentMargin

      MouseArea { anchors.fill: parent; onClicked: {} }

      Item {
        id: keyCatcher
        anchors.fill: parent
        focus: true

        Keys.priority: Keys.BeforeItem
        Keys.onReleased: function(event) {
          if (root.commitOnAltRelease && (event.key === Qt.Key_Alt || event.key === Qt.Key_AltGr || event.key === Qt.Key_Meta)) {
            event.accepted = true
            root.activateIndex(root.selectedIndex)
          }
        }
        Keys.onPressed: function(event) {
          if (event.key === Qt.Key_Escape) {
            if (root.filterText) { root.filterText = ""; root.rebuild() }
            else root.dismiss()
            event.accepted = true
          } else if (event.key === Qt.Key_Tab || event.key === Qt.Key_Down) {
            root.move(1); event.accepted = true
          } else if (event.key === Qt.Key_Backtab || event.key === Qt.Key_Up) {
            root.move(-1); event.accepted = true
          } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            root.activateIndex(root.selectedIndex); event.accepted = true
          } else if (Util.editsFilter(event, root.filterText)) {
            root.filterText = Util.editedFilter(event, root.filterText)
            root.selectedIndex = 0
            root.rebuild()
            event.accepted = true
          } else if (!(event.modifiers & (Qt.AltModifier | Qt.ControlModifier | Qt.MetaModifier))
                     && event.text && event.text.length === 1
                     && event.text.charCodeAt(0) >= 32 && event.text.charCodeAt(0) !== 127) {
            root.commitOnAltRelease = false
            root.filterText += event.text
            root.selectedIndex = 0
            root.rebuild()
            event.accepted = true
          }
        }
      }

      Column {
        anchors.fill: parent
        anchors.topMargin: card.contentTopInset
        anchors.rightMargin: card.contentRightInset
        anchors.bottomMargin: card.contentBottomInset
        anchors.leftMargin: card.contentLeftInset
        spacing: Style.spacing.md

        Item {
          width: parent.width
          height: root.headerHeight

          Text {
            textFormat: Text.PlainText
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            text: root.filterText ? root.filterText
                                  : strings.tn("title", root.windows.length).arg(Commons.I18n.formatNumber(root.windows.length))
            color: root.foreground
            opacity: root.filterText ? 1 : 0.7
            font.family: root.fontFamily
            font.pixelSize: Style.font.heading
            font.bold: !root.filterText
            elide: Text.ElideRight
          }
        }

        Item {
          width: parent.width
          height: parent.height - root.headerHeight - root.footerHeight - Style.spacing.md * 2

          ListView {
            id: list
            anchors.fill: parent
            model: root.filtered
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            delegate: Rectangle {
              id: row
              required property int index
              required property var modelData
              readonly property bool selected: index === root.selectedIndex

              width: list.width
              height: root.rowHeight
              radius: root.cornerRadius
              color: selected ? root.selectedBackground : "transparent"

              Image {
                id: icon
                anchors.left: parent.left
                anchors.leftMargin: Style.spacing.md
                anchors.verticalCenter: parent.verticalCenter
                width: root.iconSize
                height: root.iconSize
                sourceSize.width: root.iconSize * 2
                sourceSize.height: root.iconSize * 2
                source: row.modelData.icon
                asynchronous: true
                smooth: true
                opacity: row.modelData.minimized ? 0.55 : 1
              }

              Rectangle {
                id: badge
                anchors.right: parent.right
                anchors.rightMargin: Style.spacing.md
                anchors.verticalCenter: parent.verticalCenter
                height: badgeText.implicitHeight + Style.space(6)
                width: badgeText.implicitWidth + Style.space(14)
                radius: height / 2
                color: "transparent"
                border.width: 1
                border.color: row.selected ? root.selectedText : root.foreground
                opacity: 0.75

                Text {
                  id: badgeText
                  textFormat: Text.PlainText
                  anchors.centerIn: parent
                  text: row.modelData.minimized ? strings.t("minimized")
                                                : strings.t("workspace").arg(row.modelData.workspaceName || row.modelData.workspaceId)
                  color: row.selected ? root.selectedText : root.foreground
                  font.family: root.fontFamily
                  font.pixelSize: Style.font.bodySmall
                }
              }

              Column {
                anchors.left: icon.right
                anchors.leftMargin: Style.spacing.md
                anchors.right: badge.left
                anchors.rightMargin: Style.spacing.md
                anchors.verticalCenter: parent.verticalCenter
                spacing: Style.space(2)

                Text {
                  textFormat: Text.PlainText
                  width: parent.width
                  text: row.modelData.appName
                  color: row.selected ? root.selectedText : root.foreground
                  font.family: root.fontFamily
                  font.pixelSize: Style.font.subtitle
                  font.bold: true
                  elide: Text.ElideRight
                }
                Text {
                  textFormat: Text.PlainText
                  width: parent.width
                  text: row.modelData.title
                  color: row.selected ? root.selectedText : root.foreground
                  opacity: 0.7
                  font.family: root.fontFamily
                  font.pixelSize: Style.font.bodySmall
                  elide: Text.ElideRight
                  visible: text.length > 0
                }
              }

              MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onEntered: root.selectedIndex = row.index
                onClicked: root.activateIndex(row.index)
              }
            }
          }

          Text {
            textFormat: Text.PlainText
            anchors.centerIn: parent
            visible: root.loaded && root.filtered.length === 0
            text: root.filterText ? strings.t("noMatches").arg(root.filterText) : strings.t("empty")
            color: root.foreground
            opacity: 0.7
            font.family: root.fontFamily
            font.pixelSize: Style.font.title
          }
        }

        Text {
          textFormat: Text.PlainText
          width: parent.width
          height: root.footerHeight
          verticalAlignment: Text.AlignVCenter
          horizontalAlignment: Text.AlignHCenter
          text: strings.t("hint")
          color: root.foreground
          opacity: 0.45
          font.family: root.fontFamily
          font.pixelSize: Style.font.bodySmall
          elide: Text.ElideRight
        }
      }
    }
  }
}
