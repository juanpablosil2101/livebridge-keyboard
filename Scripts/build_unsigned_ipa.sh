#!/usr/bin/env bash
# LiveBridge Keyboard - unsigned device build packaged as an IPA.
# iOS will not install it as is: it must be re-signed with an Apple ID first.
# Usage: bash Scripts/build_unsigned_ipa.sh
set -euo pipefail
cd "$(dirname "$0")/.."

command -v xcodegen >/dev/null 2>&1 || brew install xcodegen > /tmp/brew.log 2>&1
xcodegen generate --quiet

echo "==> Release build for device (no signing)"
if ! xcodebuild -project LiveBridge.xcodeproj -scheme LiveBridgeApp -configuration Release \
  -destination "generic/platform=iOS" -derivedDataPath build/ipa \
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO \
  build > /tmp/ipa.log 2>&1; then
  grep -E "error:|fatal error:|failed" /tmp/ipa.log | tail -n 40
  exit 1
fi

APP="build/ipa/Build/Products/Release-iphoneos/LiveBridgeApp.app"
test -d "$APP/PlugIns/LiveBridgeKeyboard.appex" || { echo "Keyboard extension missing in $APP"; exit 1; }
test -f "$APP/PlugIns/LiveBridgeKeyboard.appex/LiveBridgeLexicon.sqlite" || { echo "Lexicon missing in the extension"; exit 1; }

rm -rf build/Payload build/LiveBridge-unsigned.ipa
mkdir -p build/Payload
cp -R "$APP" build/Payload/
(cd build && zip -qry LiveBridge-unsigned.ipa Payload)
echo "IPA ready: $(du -h build/LiveBridge-unsigned.ipa | cut -f1)"
