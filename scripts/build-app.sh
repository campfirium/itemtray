#!/bin/sh
# Build, test and package ItemTray.app.
# BUILD_DIR: build output (default .build). SIGN_IDENTITY: codesign identity (default ad hoc).
# SPARKLE_PUBLIC_KEY: update signing key (default ours). Set it empty to build without updates.
# APP_VERSION, APP_BUILD: override the version and build number.
# SIGN_FLAGS: codesign options (default no timestamp; releases need a timestamp and hardened runtime).
# SPARKLE_FEED_URL: update feed (default the appcast attached to the latest GitHub release).
# Extra arguments go to every swift command.
set -eu
cd "$(dirname "$0")/.."
build=${BUILD_DIR:-.build}
public_key=${SPARKLE_PUBLIC_KEY-tMHP49ynN1I5xNTW/Cy8l+H5mTNz1+oq6nnycaZilc4=}
feed=${SPARKLE_FEED_URL:-https://github.com/campfirium/itemtray/releases/latest/download/appcast.xml}
swift test --scratch-path "$build" "$@"
swift build -c release --scratch-path "$build" "$@"
app="$build/ItemTray.app"
rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp packaging/Resources/* "$app/Contents/Resources/"
cp packaging/Info.plist "$app/Contents/Info.plist"
bin=$(swift build -c release --scratch-path "$build" "$@" --show-bin-path)
cp "$bin/ItemTray" "$app/Contents/MacOS/"
mkdir -p "$app/Contents/Frameworks"
ditto "$bin/Sparkle.framework" "$app/Contents/Frameworks/Sparkle.framework"
if [ -n "${APP_VERSION:-}" ]; then
    plutil -replace CFBundleShortVersionString -string "$APP_VERSION" "$app/Contents/Info.plist"
fi
if [ -n "${APP_BUILD:-}" ]; then
    plutil -replace CFBundleVersion -string "$APP_BUILD" "$app/Contents/Info.plist"
fi
if [ -n "$public_key" ]; then
    plutil -insert SUFeedURL -string "$feed" "$app/Contents/Info.plist"
    plutil -insert SUPublicEDKey -string "$public_key" "$app/Contents/Info.plist"
fi
sign() {
    codesign --force ${SIGN_FLAGS:---timestamp=none} --sign "${SIGN_IDENTITY:--}" "$@"
}
# Sparkle's helpers are signed from the inside out; --deep would break their entitlements.
sparkle="$app/Contents/Frameworks/Sparkle.framework"
sign "$sparkle/Versions/B/XPCServices/Installer.xpc"
sign --preserve-metadata=entitlements "$sparkle/Versions/B/XPCServices/Downloader.xpc"
sign "$sparkle/Versions/B/Autoupdate"
sign "$sparkle/Versions/B/Updater.app"
sign "$sparkle"
sign "$app"
echo "built $app"
