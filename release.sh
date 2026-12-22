#!/bin/bash
# Makes the files for a release in build/release: the zip, the signed appcast and the Homebrew cask.
# Publishes nothing. Raise MARKETING_VERSION and CURRENT_PROJECT_VERSION in the project first.
set -euo pipefail
cd "$(dirname "$0")"

REPO="nadermasri/lamlem"
export SPARKLE_KEY="${SPARKLE_KEY:-$HOME/.lamlem/sparkle_private_key}"
[ -f "$SPARKLE_KEY" ] || { echo "Missing update key at $SPARKLE_KEY. See scripts/update-key.swift."; exit 1; }

./build.sh
APP="build/Lamlem.app"
info() { /usr/libexec/PlistBuddy -c "Print $1" "$APP/Contents/Info.plist"; }
if [ "$(info SUPublicEDKey)" != "$(swift scripts/update-key.swift public)" ]; then
    echo "The app does not trust the key at $SPARKLE_KEY. Installed copies would refuse this update."
    exit 1
fi

VERSION=$(info CFBundleShortVersionString)
OUT="build/release"
ZIP="Lamlem-$VERSION.zip"
rm -rf "$OUT"
mkdir -p "$OUT"
if [[ "${NOTARY_PROFILE:-}" ]]; then
    ditto -c -k --sequesterRsrc --keepParent "$APP" "$OUT/notarize.zip"
    xcrun notarytool submit "$OUT/notarize.zip" --keychain-profile "$NOTARY_PROFILE" --wait
    xcrun stapler staple "$APP"
    rm "$OUT/notarize.zip"
else
    echo "warning: not notarized, so macOS will block the first launch on other Macs"
fi
ditto -c -k --sequesterRsrc --keepParent "$APP" "$OUT/$ZIP"

SIGN=build/DerivedData/SourcePackages/artifacts/sparkle/Sparkle/bin/sign_update
SIGNATURE=$("$SIGN" --ed-key-file "$SPARKLE_KEY" "$OUT/$ZIP")
cat > "$OUT/appcast.xml" <<XML
<?xml version="1.0" encoding="utf-8"?>
<rss version="2.0" xmlns:sparkle="http://www.andymatuschak.org/xml-namespaces/sparkle">
  <channel>
    <title>Lamlem</title>
    <sparkle:bundleIdentifier>$(info CFBundleIdentifier)</sparkle:bundleIdentifier>
    <item>
      <title>Lamlem $VERSION</title>
      <pubDate>$(LC_ALL=C date -u "+%a, %d %b %Y %H:%M:%S +0000")</pubDate>
      <sparkle:version>$(info CFBundleVersion)</sparkle:version>
      <sparkle:shortVersionString>$VERSION</sparkle:shortVersionString>
      <sparkle:minimumSystemVersion>$(info LSMinimumSystemVersion)</sparkle:minimumSystemVersion>
      <enclosure url="https://github.com/$REPO/releases/download/v$VERSION/$ZIP" type="application/octet-stream" $SIGNATURE />
    </item>
  </channel>
</rss>
XML
"$SIGN" --ed-key-file "$SPARKLE_KEY" "$OUT/appcast.xml"
"$SIGN" --verify --ed-key-file "$SPARKLE_KEY" "$OUT/appcast.xml"

SHA=$(shasum -a 256 "$OUT/$ZIP" | cut -d' ' -f1)
sed -e "s/__VERSION__/$VERSION/" -e "s/__SHA256__/$SHA/" packaging/homebrew/lamlem.rb.template > "$OUT/lamlem.rb"

echo "Release files are in $OUT. To publish:"
echo "  1. gh release create v$VERSION $OUT/$ZIP $OUT/appcast.xml --repo $REPO --title \"Lamlem $VERSION\""
echo "  2. Copy $OUT/lamlem.rb to Casks/lamlem.rb in the homebrew-lamlem repo, then commit and push it."
