#!/bin/sh
# Build, test and package ItemTray.app.
# BUILD_DIR: build output (default .build). SIGN_IDENTITY: codesign identity (default ad hoc).
# Extra arguments go to every swift command.
set -eu
cd "$(dirname "$0")/.."
build=${BUILD_DIR:-.build}
swift test --scratch-path "$build" "$@"
swift build -c release --scratch-path "$build" "$@"
app="$build/ItemTray.app"
rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp packaging/Resources/* "$app/Contents/Resources/"
cp packaging/Info.plist "$app/Contents/Info.plist"
cp "$(swift build -c release --scratch-path "$build" "$@" --show-bin-path)/ItemTray" "$app/Contents/MacOS/"
codesign --force --timestamp=none --sign "${SIGN_IDENTITY:--}" "$app"
echo "built $app"
