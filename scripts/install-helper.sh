#!/bin/bash
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
APP_NAME="Notification Settings Helper"
SOURCE="$ROOT/build/$APP_NAME.app"
DEST="$HOME/Applications/$APP_NAME.app"
LSREGISTER=/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister

"$ROOT/scripts/build-helper.sh"
mkdir -p "$HOME/Applications"
rm -rf "$DEST"
cp -R "$SOURCE" "$DEST"
"$LSREGISTER" -f "$DEST"
open "$DEST"

cat <<'TEXT'
Installed the helper at ~/Applications/Notification Settings Helper.app.

Enable "Notification Settings Helper" in:
System Settings > Privacy & Security > Accessibility

Relaunch the app after you enable the toggle.
TEXT
