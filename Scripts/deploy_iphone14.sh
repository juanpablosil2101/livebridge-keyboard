#!/usr/bin/env bash
# LiveBridge Keyboard - physical iPhone 14 deployment via xcrun devicectl.
# Usage: DEVELOPMENT_TEAM=XXXXXXXXXX bash Scripts/deploy_iphone14.sh
set -uo pipefail
cd "$(dirname "$0")/.."

: "${DEVELOPMENT_TEAM:?Set DEVELOPMENT_TEAM to your Personal Team ID (Xcode > Settings > Accounts)}"
BUNDLE_SUFFIX="${BUNDLE_SUFFIX:-$(whoami | tr -cd 'a-z0-9')}"

echo "==> Detecting connected iPhone"
xcrun devicectl list devices 2>/dev/null | grep -iE "iphone" || { echo "No iPhone detected. Connect via USB, unlock and tap 'Trust'."; exit 1; }
DEVICE_ID=$(xcrun devicectl list devices 2>/dev/null | grep -iE "iphone" | grep -iE "connected|available" | head -n 1 | grep -oE '[0-9A-F]{8}-[0-9A-F]{4}-[0-9A-F]{4}-[0-9A-F]{4}-[0-9A-F]{12}')
[ -z "$DEVICE_ID" ] && { echo "Device not ready (enable Developer Mode)."; exit 1; }
echo "Device: $DEVICE_ID"

echo "==> xcodegen generate"
xcodegen generate --quiet || exit 1

echo "==> Build for device (Personal Team, unique bundle IDs)"
if ! xcodebuild -project LiveBridge.xcodeproj -scheme LiveBridgeApp -configuration Debug \
  -destination "id=$DEVICE_ID" -derivedDataPath build/device -allowProvisioningUpdates \
  DEVELOPMENT_TEAM="$DEVELOPMENT_TEAM" \
  build > /tmp/build.log 2>&1; then
  grep -E "error:|fatal error:|failed|TEST FAILED" /tmp/build.log | tail -n 40
  echo "Tip: if the bundle ID is taken, change bundleIdPrefix in project.yml (e.g. com.$BUNDLE_SUFFIX.livebridge)."
  exit 1
fi

APP_PATH="build/device/Build/Products/Debug-iphoneos/LiveBridgeApp.app"
echo "==> Installing $APP_PATH"
xcrun devicectl device install app --device "$DEVICE_ID" "$APP_PATH" > /tmp/install.log 2>&1 || { tail -n 20 /tmp/install.log; exit 1; }
echo "==> Launching"
xcrun devicectl device process launch --device "$DEVICE_ID" com.livebridge.keyboard > /tmp/launch.log 2>&1 \
  || echo "Launch blocked: trust the developer in Settings > General > VPN & Device Management, then reopen."
echo "DONE. Follow the smoke test checklist in QA_REPORT.md."
