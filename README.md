# omarchy-tabs

Two quality-of-life additions for [Omarchy](https://omarchy.org) floating workspaces:

1. **Alt-Tab window switcher**: see at a glance everything that's open.
2. **Magnet-style snapping**: halves, quarters, and thirds from the keyboard, plus magnetic edges when dragging.

## Install

```bash
git clone https://github.com/turinglabsorg/omarchy-tabs.git
cd omarchy-tabs
./install.sh
```

The installer copies the plugin to `~/.config/omarchy/plugins/sebnotseb.alttab/` and the script to `~/.config/hypr/scripts/snap-window`. It then appends the snippets in `hypr/` to your `bindings.lua` and `looknfeel.lua`, backing up both files first. Run it again to update; it won't duplicate anything.

## Alt-Tab switcher

An Omarchy shell overlay plugin (QML) listing every open window, most recent first. Each row shows the app icon, name, window title, and its workspace. Minimized windows (Omarchy's `SUPER+M`) are listed too, marked *Minimized*.

| Keys | Action |
|---|---|
| `ALT+TAB` (hold Alt) | Open on the previous window; press Tab again to move on |
| release `Alt` | Switch to the selected window |
| `ALT+SHIFT+TAB`, `↑`/`↓` | Move back / forward |
| `Enter`, click | Switch |
| type | Filter by app or title |
| `Esc` | Close |

Picking a minimized window brings it back to the current workspace. The plugin also exposes IPC: `omarchy-shell sebnotseb.alttab next|prev|toggle|open|close`.

It replaces Omarchy's default `ALT+TAB` and `ALT+SHIFT+TAB` (cycle windows and bring them to the top).

## Snapping

`snap/snap-window <position>` resizes and moves the active window inside the usable area of the focused monitor, excluding the bar and respecting `gaps_out`. Tiled windows are floated first, and maximized or fullscreen windows are restored first.

| Keys | Position |
|---|---|
| `CTRL+ALT+←` / `→` | Left / right half |
| `CTRL+ALT+↑` / `↓` | Top / bottom half |
| `CTRL+ALT+Enter` | Maximize (usable area) |
| `CTRL+ALT+C` | Center (2/3 × 3/4) |
| `CTRL+ALT+U` `I` `J` `K` | Top-left, top-right, bottom-left, bottom-right quarter |
| `CTRL+ALT+D` `F` `G` | First, middle, last third |
| `CTRL+ALT+E` / `T` | Left / right two thirds |

### Drag to an edge

Like Magnet, drag a floating window and release it with the pointer on a screen edge. While you drag, a translucent box in the theme's accent color previews where the window will land (plugin `sebnotseb.snappreview`).

| Release on | Result |
|---|---|
| left / right edge | left / right half |
| top edge | maximize |
| bottom edge | bottom half |
| a corner | that quarter |

`hypr/snapdrag.lua` does this inside Hyprland with non-consuming left-button press/release binds, so clicks still reach apps. While the button is held on a floating window, a 30 ms Lua timer tracks the pointer. A process is started only when the snap zone changes (to show or hide the preview) and when the window is released on an edge. Tune `EDGE`, `CORNER` and `MOVED` at the top of the file.

`hypr/looknfeel.lua` also turns on Hyprland's `general.snap`, so dragged windows stick to screen edges and to each other.

## Full-size new windows

`hypr/floatopen.lua` opens every new window on a floating workspace at the full usable area (under the bar), instead of Omarchy's 1100×760 cascade. They stay ordinary floating windows rather than "maximized", so opening another window doesn't shrink them. Dialogs and apps with their own float rules are left alone.

## Omarchy titlebars and self-framed apps

`hypr/looknfeel.lua` gives Omarchy's titlebar only to apps that ask the compositor for one: terminals and Qt/Omarchy apps. Apps that draw their own title bar with buttons get none; this covers Electron apps such as Discord and Antigravity, Chrome and its web apps, Firefox, and GTK header bars. Omarchy already does this for Chrome, and this extends it to every app. It also re-allows apps' own maximize buttons. Omarchy suppresses them for every app; they stay suppressed only for Chromium browsers.

Snapping and full-size opening leave room for the titlebar only for apps that have one (list in `snap/snap-window` and `hypr/floatopen.lua`).

For compact browsers, with tabs and window buttons on one row:
- **Firefox:** `user_pref("browser.tabs.inTitlebar", 1);` in the profile's `user.js`.
- **Chrome:** turn off *Use system title bar and borders*.
- **Both:** `gsettings set org.gnome.desktop.wm.preferences button-layout ':minimize,maximize,close'`. Omarchy leaves it empty, which hides their buttons.

## Requirements

Omarchy with the Quickshell-based shell and Lua Hyprland config (Hyprland 0.57+), `jq`.
