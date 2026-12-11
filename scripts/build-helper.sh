#!/bin/bash
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
APP_NAME="Notification Settings Helper"
APP="$ROOT/build/$APP_NAME.app"
SOURCE="$ROOT/apps/NotificationSettingsHelper/main.swift"
ICON="$ROOT/apps/NotificationSettingsHelper/AppIcon.icns"

find_sdk() {
	if [ -n "${SDKROOT:-}" ] && [ -f "$SDKROOT/usr/lib/swift/Swift.swiftmodule" ]; then
		printf '%s\n' "$SDKROOT"
		return
	fi
	for candidate in /Library/Developer/CommandLineTools/SDKs/MacOSX*.sdk; do
		if [ -f "$candidate/usr/lib/swift/Swift.swiftmodule" ]; then
			printf '%s\n' "$candidate"
			return
		fi
	done
	xcrun --show-sdk-path
}

find_identity() {
	for candidate in "Aural Code Signing" "NCSettingsHelper Code Signing"; do
		if security find-identity -v -p codesigning 2>/dev/null | grep -q "$candidate"; then
			printf '%s\n' "$candidate"
			return
		fi
	done
	printf '%s\n' "-"
}

SDK=$(find_sdk)
ARCH=$(uname -m)
VERSION=$(sw_vers -productVersion | awk -F. '{print $1"."$2".0"}')
TARGET="$ARCH-apple-macosx$VERSION"
IDENTITY=$(find_identity)

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"

swiftc -sdk "$SDK" -target "$TARGET" -O "$SOURCE" \
	-o "$APP/Contents/MacOS/NotificationSettingsHelper" \
	-framework AppKit -framework ApplicationServices

cp "$ROOT/apps/NotificationSettingsHelper/Info.plist" "$APP/Contents/Info.plist"
cp "$ICON" "$APP/Contents/Resources/AppIcon.icns"
codesign --force --sign "$IDENTITY" "$APP"

printf 'built %s\n' "$APP"
printf 'signed with %s\n' "$IDENTITY"
