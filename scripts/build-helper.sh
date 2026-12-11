#!/bin/bash
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
APP_NAME="Notification Settings Helper"
APP="$ROOT/build/$APP_NAME.app"
PRODUCT="NotificationSettingsHelper"
ICON="$ROOT/apps/NotificationSettingsHelper/AppIcon.icns"

find_identity() {
	for candidate in "Aural Code Signing" "NCSettingsHelper Code Signing"; do
		if security find-identity -v -p codesigning 2>/dev/null | grep -q "$candidate"; then
			printf '%s\n' "$candidate"
			return
		fi
	done
	printf '%s\n' "-"
}

IDENTITY=$(find_identity)

swift build --package-path "$ROOT" -c release --product "$PRODUCT"
BIN_DIR=$(swift build --package-path "$ROOT" -c release --show-bin-path)

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN_DIR/$PRODUCT" "$APP/Contents/MacOS/$PRODUCT"
cp "$ROOT/apps/NotificationSettingsHelper/Info.plist" "$APP/Contents/Info.plist"
cp "$ICON" "$APP/Contents/Resources/AppIcon.icns"
codesign --force --sign "$IDENTITY" "$APP"

printf 'built %s\n' "$APP"
printf 'signed with %s\n' "$IDENTITY"
