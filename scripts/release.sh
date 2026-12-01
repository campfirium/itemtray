#!/bin/sh
# Package a release: a signed and notarized DMG plus the appcast that offers it.
# Usage: SIGN_IDENTITY="Developer ID Application: ..." sh scripts/release.sh 1.2.3 [swift options]
# APPLE_API_KEY (path to the .p8), APPLE_API_KEY_ID, APPLE_API_ISSUER: notarization.
# SPARKLE_PRIVATE_KEY: update signing key (default the one in the login keychain).
# DRY_RUN=1: build and sign the DMG only; skip notarization and the appcast.
set -eu
cd "$(dirname "$0")/.."
version=${1:?usage: release.sh <version> [swift options]}
shift
: "${SIGN_IDENTITY:?set SIGN_IDENTITY to a Developer ID Application identity}"
if [ -z "${DRY_RUN:-}" ]; then
    : "${APPLE_API_KEY:?}" "${APPLE_API_KEY_ID:?}" "${APPLE_API_ISSUER:?}"
fi
build=${BUILD_DIR:-.build}
out="$build/release"

# Sparkle compares build numbers, so every release needs a higher one.
APP_VERSION=$version APP_BUILD=$(git rev-list --count HEAD) SIGN_FLAGS="--timestamp --options runtime" \
    BUILD_DIR=$build sh scripts/build-app.sh "$@"

rm -rf "$out" "$build/dmg"
mkdir -p "$out" "$build/dmg"
ditto "$build/ItemTray.app" "$build/dmg/ItemTray.app"
ln -s /Applications "$build/dmg/Applications"
dmg="$out/ItemTray-$version.dmg"
hdiutil create -volname ItemTray -srcfolder "$build/dmg" -format UDZO "$dmg"
codesign --force --timestamp --sign "$SIGN_IDENTITY" "$dmg"
if [ -n "${DRY_RUN:-}" ]; then
    echo "dry run: $dmg is neither notarized nor listed in an appcast"
    exit 0
fi
xcrun notarytool submit "$dmg" --wait \
    --key "$APPLE_API_KEY" --key-id "$APPLE_API_KEY_ID" --issuer "$APPLE_API_ISSUER"
# Fails when notarization was rejected, so nothing unnotarized gets published.
xcrun stapler staple "$dmg"

appcast() {
    "$build/artifacts/sparkle/Sparkle/bin/generate_appcast" "$@" \
        --download-url-prefix "https://github.com/campfirium/itemtray/releases/download/v$version/" "$out"
}
if [ -n "${SPARKLE_PRIVATE_KEY:-}" ]; then
    printf '%s' "$SPARKLE_PRIVATE_KEY" | appcast --ed-key-file -
else
    appcast
fi
echo "released files are in $out"
