#!/usr/bin/env bash
# LiveBridge Keyboard - macOS QA pipeline (Agente 4).
# Usage: [STAGES="unit ui keyboard"] [CONFIG=Debug|Release] [SIM_OS=18.6] bash Scripts/mac_qa_pipeline.sh [simulator-name]
# Never prints full xcodebuild logs: everything goes to /tmp/*.log and only errors are shown.
set -uo pipefail

cd "$(dirname "$0")/.."
SIM_NAME="${1:-iPhone 14}"
PROJECT="LiveBridge.xcodeproj"
SCHEME="LiveBridgeApp"
FAIL=0
STAGES="${STAGES:-unit ui keyboard}"
CONFIG="${CONFIG:-Debug}"
BUILD_FLAGS=(-project "$PROJECT" -scheme "$SCHEME" -configuration "$CONFIG" ONLY_ACTIVE_ARCH=YES COMPILER_INDEX_STORE_ENABLE=NO)

has_stage() { [[ " $STAGES " == *" $1 "* ]]; }
step() { printf '\n==> %s\n' "$1"; }
filter() { grep -E "error:|fatal error:|failed|TEST FAILED" "$1" | tail -n 40; }

step "0. Toolchain audit"
sw_vers 2>/dev/null | tr '\n' ' '; echo
# Captured first: piping to `head` can kill xcodebuild with SIGPIPE and look like a failure.
XCODE_VERSION=$(xcodebuild -version 2>/dev/null) || { echo "Xcode not found"; exit 1; }
echo "${XCODE_VERSION%%$'\n'*}"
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
  RUNTIME=$(xcrun simctl list runtimes | grep -E "iOS (18|19|2[0-9])" | grep -E "${SIM_OS:+iOS $SIM_OS}" | tail -n 1 | grep -oE 'com\.apple\.CoreSimulator\.SimRuntime\.iOS-[0-9-]+')
  echo "Creating '$SIM_NAME' on $RUNTIME"
  SIM_UDID=$(xcrun simctl create "$SIM_NAME" "com.apple.CoreSimulator.SimDeviceType.iPhone-14" "$RUNTIME")
fi
echo "Simulator UDID: $SIM_UDID"
defaults write com.apple.iphonesimulator ConnectHardwareKeyboard -bool false
xcrun simctl boot "$SIM_UDID" >/dev/null 2>&1 || true
DEST="platform=iOS Simulator,arch=$(uname -m),id=${SIM_UDID}"

step "4. Build app and tests ($CONFIG, simulator)"
if xcodebuild "${BUILD_FLAGS[@]}" -destination "$DEST" build-for-testing > /tmp/build.log 2>&1; then
  echo "BUILD SUCCEEDED"
  WARN=$(grep -c "warning:" /tmp/build.log || true)
  echo "Warnings: $WARN (see /tmp/build.log)"
else
  filter /tmp/build.log; echo "QA PIPELINE FAILED - see /tmp/*.log"; exit 1
fi

if has_stage unit; then
step "5. Unit tests (LiveBridgeCoreTests)"
if xcodebuild "${BUILD_FLAGS[@]}" -destination "$DEST" -only-testing:LiveBridgeCoreTests test-without-building > /tmp/unit.log 2>&1; then
  echo "UNIT TESTS PASSED: $(grep -cE "Test Case .* passed" /tmp/unit.log)"
else
  filter /tmp/unit.log; FAIL=1
fi

fi

if has_stage ui; then
step "6. UI tests (LiveBridgeUITests on $SIM_NAME)"
if xcodebuild "${BUILD_FLAGS[@]}" -destination "$DEST" -only-testing:LiveBridgeUITests/LiveBridgeUITests test-without-building > /tmp/uitest.log 2>&1; then
  echo "UI TESTS PASSED: $(grep -cE "Test Case .* passed" /tmp/uitest.log)"
else
  filter /tmp/uitest.log; FAIL=1
fi

step "7. Memory sample of host app on simulator"
APP_PATH=$(find ~/Library/Developer/Xcode/DerivedData -path "*$CONFIG-iphonesimulator/LiveBridgeApp.app" -maxdepth 6 2>/dev/null | head -n 1)
if [ -n "$APP_PATH" ]; then
  xcrun simctl install "$SIM_UDID" "$APP_PATH" >/dev/null 2>&1
  xcrun simctl launch "$SIM_UDID" com.livebridge.keyboard >/dev/null 2>&1
  sleep 4
  PID=$(xcrun simctl spawn "$SIM_UDID" launchctl list 2>/dev/null | grep com.livebridge.keyboard | awk '{print $1}' | head -n 1)
  if [ -n "$PID" ] && [ "$PID" != "-" ]; then
    footprint "$PID" > /tmp/host_footprint.log 2>/dev/null
  fi
  HOST_MB=$(awk '/phys_footprint:/ {print $2; exit}' /tmp/host_footprint.log 2>/dev/null)
  if [ -z "$HOST_MB" ]; then echo "FAILED: host footprint could not be measured"; FAIL=1
  elif [ "$HOST_MB" -ge 35 ]; then echo "FAILED: host footprint $HOST_MB MB, must stay < 35 MB"; FAIL=1
  else echo "Host footprint: $HOST_MB MB (< 35 MB) PASSED"; fi
  echo "Note: keyboard extension RAM (< 35 MB) must be confirmed on the physical iPhone: long-press the bar position button."
fi

fi

if has_stage keyboard; then
step "8. Real keyboard extension on $SIM_NAME"
xcrun simctl bootstatus "$SIM_UDID" -b >/dev/null 2>&1

# What iOS says about the extension while the test runs.
xcrun simctl spawn "$SIM_UDID" log stream --level debug --style compact --predicate \
  '(process == "LiveBridgeKeyboard" OR eventMessage CONTAINS[c] "com.livebridge.keyboard.extension") AND NOT process BEGINSWITH "LiveBridgeUITests"' \
  > /tmp/keyboard_syslog.log 2>&1 &
SYSLOG=$!
# Simulator processes are host processes: sample the extension while the test types.
( while true; do
    footprint LiveBridgeKeyboard > /tmp/keyboard_footprint.tmp 2>&1
    if grep phys_footprint: /tmp/keyboard_footprint.tmp; then mv /tmp/keyboard_footprint.tmp /tmp/keyboard_footprint.log
      # Once, after a few samples: which allocations are ours.
      SAMPLES=$((${SAMPLES:-0} + 1)); [ "$SAMPLES" -eq 2 ] && heap LiveBridgeKeyboard 2>&1 | head -n 70 > /tmp/keyboard_heap.log
    fi
    sleep 2
  done ) > /tmp/keyboard_memory.log 2>/dev/null &
SAMPLER=$!

rm -rf /tmp/keyboard.xcresult /tmp/keyboard-shots; mkdir -p /tmp/keyboard-shots
xcodebuild "${BUILD_FLAGS[@]}" -destination "$DEST" -resultBundlePath /tmp/keyboard.xcresult -only-testing:LiveBridgeUITests/KeyboardExtensionUITests test-without-building > /tmp/keyboard.log 2>&1
KB_STATUS=$?
if [ "$KB_STATUS" -eq 0 ]; then
  echo "KEYBOARD TEST PASSED: $(grep -cE "Test Case .* passed" /tmp/keyboard.log)"
else
  filter /tmp/keyboard.log; FAIL=1
fi
kill "$SAMPLER" "$SYSLOG" 2>/dev/null; wait "$SAMPLER" "$SYSLOG" 2>/dev/null
xcrun simctl spawn "$SIM_UDID" pluginkit -m -v -p com.apple.keyboard-service > /tmp/keyboard_plugins.log 2>&1
xcrun simctl spawn "$SIM_UDID" defaults read -g AppleKeyboards > /tmp/keyboard_prefs.log 2>&1
cp ~/Library/Logs/DiagnosticReports/LiveBridge* /tmp/keyboard-shots/ 2>/dev/null
echo "Keyboard extension footprint (simulator, indicative): $(sort -u /tmp/keyboard_memory.log | tr '\n' ' ')"
xcrun xcresulttool export attachments --path /tmp/keyboard.xcresult --output-path /tmp/keyboard-shots/attachments > /tmp/attachments.log 2>&1 || tail -n 5 /tmp/attachments.log
fi

step "RESULT"
if [ "$FAIL" -eq 0 ]; then echo "QA PIPELINE GREEN"; else echo "QA PIPELINE FAILED - see /tmp/*.log"; fi
exit "$FAIL"
