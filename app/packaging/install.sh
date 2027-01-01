#!/bin/bash
# Puts omarchy-roster and its window in your home folder. Nothing here needs sudo.
set -e
here=$(cd "$(dirname "$0")" && pwd)
data=${XDG_DATA_HOME:-$HOME/.local/share}
lib=$HOME/.local/lib/omarchy-roster
bin=$HOME/.local/bin
entry=$data/applications/omarchy-roster.desktop
icon=$data/icons/hicolor/scalable/apps/omarchy-roster.svg

if [[ $1 == --remove ]]; then
  rm -rf "$lib"
  rm -f "$bin/omarchy-roster" "$bin/omarchy-roster-app" "$entry" "$icon"
  echo "Removed. Your settings and backups are still in ~/.config, ~/.local/share and ~/.local/state, in folders named omarchy-roster."
  exit
fi

# install replaces a file instead of writing into it, so a running copy is safe.
install -Dm755 "$here/omarchy-roster" "$bin/omarchy-roster"
install -Dm755 -t "$lib" "$here/omarchy-roster-app" "$here/libwgpu_native.so" "$here/install.sh"
install -Dm644 -t "$lib" "$here/LICENSE" "$here/THIRD-PARTY-NOTICES.md"
ln -sfn "$lib/omarchy-roster-app" "$bin/omarchy-roster-app"
install -Dm644 "$here/omarchy-roster.svg" "$icon"
mkdir -p "$(dirname "$entry")"
sed "s|@APP@|$lib/omarchy-roster-app|" "$here/omarchy-roster.desktop" > "$entry"
echo "Installed. Open Omarchy Roster from the app launcher."
