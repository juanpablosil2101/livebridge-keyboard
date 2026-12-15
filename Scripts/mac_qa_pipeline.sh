#!/usr/bin/env bash
# LiveBridge Keyboard - macOS QA pipeline (Agente 4).
# Usage: bash Scripts/mac_qa_pipeline.sh [simulator-name]
# Never prints full xcodebuild logs: everything goes to /tmp/*.log and only errors are shown.
set -uo pipefail

cd "$(dirname "$0")/.."
SIM_NAME="${1:-iPhone 14}"
PROJECT="LiveBridge.xcodeproj"
SCHEME="LiveBridgeApp"
FAIL=0

step() { printf '\n==> %s\n' "$1"; }
filter() { grep -E "error:|fatal error:|failed|TEST FAILED" "$1" | tail -n 40; }

step "0. Toolchain audit"
sw_vers 2>/dev/null | tr '\n' ' '; echo
xcodebuild -version 2>/dev/null | head -n 1 || { echo "Xcode not found"; exit 1; }
if ! command -v xcodegen >/dev/null 2>&1; then
  echo "xcodegen missing -> installing with Homebrew"
  brew install xcodegen >/tmp/brew.log 2>&1 || { tail -n 20 /tmp/brew.log; exit 1; }
fi
python3 --version

step "1. Lexicon + static audit"
python3 Scripts/audit_project.py || FAIL=1

step "2. xcodegen generate"
xcodegen generate --quiet || { echo "xcodegen failed"; exit 1; }

step "3. Resolve simulator: $SIM_NAME"
SIM_UDID=$(xcrun simctl list devices available | grep -E "^\s+${SIM_NAME} \(" | head -n 1 | grep -oE '[0-9A-F-]{36}')
if [ -z "${SIM_UDID}" ]; then
  RUNTIME=$(xcrun simctl list runtimes | grep -E "iOS (18|19|2[0-9])" | tail -n 1 | grep -oE 'com\.apple\.CoreSimulator\.SimRuntime\.iOS-[0-9-]+')
  echo "Creating '$SIM_NAME' on $RUNTIME"
  SIM_UDID=$(xcrun simctl create "$SIM_NAME" "com.apple.CoreSimulator.SimDeviceType.iPhone-14" "$RUNTIME")
fi
echo "Simulator UDID: $SIM_UDID"
xcrun simctl boot "$SIM_UDID" >/dev/null 2>&1 || true
DEST="platform=iOS Simulator,id=${SIM_UDID}"

step "4. Build (Debug, simulator)"
if xcodebuild -project "$PROJECT" -scheme "$SCHEME" -destination "$DEST" -configuration Debug build > /tmp/build.log 2>&1; then
  echo "BUILD SUCCEEDED"
  WARN=$(grep -c "warning:" /tmp/build.log || true)
  echo "Warnings: $WARN (see /tmp/build.log)"
else
  filter /tmp/build.log; FAIL=1
fi

step "5. Unit tests (LiveBridgeCoreTests)"
if xcodebuild -project "$PROJECT" -scheme "$SCHEME" -destination "$DEST" -only-testing:LiveBridgeCoreTests test > /tmp/unit.log 2>&1; then
  echo "UNIT TESTS PASSED: $(grep -cE "Test Case .* passed" /tmp/unit.log)"
else
  filter /tmp/unit.log; FAIL=1
fi

step "6. UI tests (LiveBridgeUITests on $SIM_NAME)"
if xcodebuild -project "$PROJECT" -scheme "$SCHEME" -destination "$DEST" -only-testing:LiveBridgeUITests test > /tmp/uitest.log 2>&1; then
  echo "UI TESTS PASSED: $(grep -cE "Test Case .* passed" /tmp/uitest.log)"
else
  filter /tmp/uitest.log; FAIL=1
fi

step "7. Memory sample of host app on simulator"
APP_PATH=$(find ~/Library/Developer/Xcode/DerivedData -path "*Debug-iphonesimulator/LiveBridgeApp.app" -maxdepth 6 2>/dev/null | head -n 1)
if [ -n "$APP_PATH" ]; then
  xcrun simctl install "$SIM_UDID" "$APP_PATH" >/dev/null 2>&1
  xcrun simctl launch "$SIM_UDID" com.livebridge.keyboard >/dev/null 2>&1
  sleep 4
  PID=$(xcrun simctl spawn "$SIM_UDID" launchctl list 2>/dev/null | grep com.livebridge.keyboard | awk '{print $1}' | head -n 1)
  if [ -n "$PID" ] && [ "$PID" != "-" ]; then
    footprint "$PID" 2>/dev/null | grep -E "phys_footprint:|Footprint" | head -n 2 || echo "footprint tool unavailable (use Instruments on device)"
  fi
  echo "Note: keyboard extension RAM (< 35 MB) must be confirmed on the physical iPhone 14 via Xcode > Debug Navigator."
fi

step "RESULT"
if [ "$FAIL" -eq 0 ]; then echo "QA PIPELINE GREEN"; else echo "QA PIPELINE FAILED - see /tmp/*.log"; fi
exit "$FAIL"
