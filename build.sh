#!/bin/bash
# Builds a release copy of Lamlem.app into ./build. Pass --run to open it afterwards.
# SIGN_IDENTITY picks the signing identity. Public releases need "Developer ID Application: ...".
set -euo pipefail
cd "$(dirname "$0")"

DERIVED="build/DerivedData"
APP="build/Lamlem.app"
xcodebuild -project Lamlem.xcodeproj -scheme Lamlem -configuration Release \
    -destination 'generic/platform=macOS' -derivedDataPath "$DERIVED" -quiet build
rm -rf "$APP"
ditto "$DERIVED/Build/Products/Release/Lamlem.app" "$APP"
cp LICENSE "$APP/Contents/Resources/LICENSE.txt"
cp THIRD_PARTY_NOTICES.md "$APP/Contents/Resources/ThirdPartyNotices.txt"

IDENTITY="${SIGN_IDENTITY:-Lamlem Local Signing}"
if ! security find-identity -v -p codesigning | grep -qF "\"$IDENTITY\""; then
    echo "warning: signing identity '$IDENTITY' not found, using ad-hoc signing"
    IDENTITY="-"
fi

ENTITLEMENTS="build/release.entitlements"
codesign -d --entitlements - --xml "$APP" > "$ENTITLEMENTS" 2>/dev/null
plutil -remove 'com\.apple\.security\.get-task-allow' "$ENTITLEMENTS" 2>/dev/null || true
OPTS=(--force --sign "$IDENTITY" --options runtime)
if [[ "$IDENTITY" == "Developer ID Application"* ]]; then
    OPTS+=(--timestamp)
else
    # Without an Apple team, macOS refuses to load Sparkle unless this check is off.
    OPTS+=(--timestamp=none)
    plutil -insert 'com\.apple\.security\.cs\.disable-library-validation' -bool true "$ENTITLEMENTS"
fi

SPARKLE="$APP/Contents/Frameworks/Sparkle.framework"
codesign "${OPTS[@]}" "$SPARKLE/Versions/B/XPCServices/Installer.xpc"
# The only part that goes online. Sparkle ships it without a sandbox, so it gets one here.
codesign "${OPTS[@]}" --entitlements Config/Downloader.entitlements "$SPARKLE/Versions/B/XPCServices/Downloader.xpc"
codesign "${OPTS[@]}" "$SPARKLE/Versions/B/Autoupdate"
codesign "${OPTS[@]}" "$SPARKLE/Versions/B/Updater.app"
codesign "${OPTS[@]}" "$SPARKLE"
codesign "${OPTS[@]}" --entitlements "$ENTITLEMENTS" "$APP"
codesign --verify --deep --strict "$APP"

echo "Built $APP (signed with: $IDENTITY)"
if [[ "${1:-}" == "--run" ]]; then open "$APP"; fi
