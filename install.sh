#!/bin/bash
# Install the Alt-Tab switcher and Magnet-style snapping into Omarchy.
# Safe to re-run: config snippets are appended only once, with backups.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
hypr=~/.config/hypr
plugins=~/.config/omarchy/plugins

append_once() { # file marker snippet
  local file=$1 marker=$2 snippet=$3
  grep -qF "$marker" "$file" 2>/dev/null && { echo "  $file: already set up"; return; }
  [[ -f $file ]] && cp "$file" "$file.bak.$(date +%s)"
  printf '\n' >>"$file"; cat "$snippet" >>"$file"
  echo "  $file: updated"
}

echo "Alt-Tab plugin"
mkdir -p "$plugins"
rm -rf "$plugins/sebnotseb.alttab"
cp -r "$here/plugin/sebnotseb.alttab" "$plugins/"
omarchy plugin enable sebnotseb.alttab

echo "Snap script"
install -Dm755 "$here/snap/snap-window" "$hypr/scripts/snap-window"

echo "Hyprland config"
append_once "$hypr/bindings.lua" "sebnotseb.alttab.next" "$here/hypr/bindings.lua"
append_once "$hypr/looknfeel.lua" "-- Magnetic snapping" "$here/hypr/looknfeel.lua"
install -Dm644 "$here/hypr/snapdrag.lua" "$hypr/snapdrag.lua"
if ! grep -q 'require("hypr.snapdrag")' "$hypr/hyprland.lua"; then
  cp "$hypr/hyprland.lua" "$hypr/hyprland.lua.bak.$(date +%s)"
  sed -i 's|^require("hypr.bindings")$|require("hypr.bindings")\nrequire("hypr.snapdrag")|' "$hypr/hyprland.lua"
  echo "  $hypr/hyprland.lua: updated"
fi

hyprctl reload >/dev/null
errors=$(hyprctl configerrors)
[[ -z $errors ]] && echo "Done. Try ALT+TAB and CTRL+ALT+arrows." || { echo "$errors"; exit 1; }
