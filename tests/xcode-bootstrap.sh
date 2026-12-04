#!/bin/bash
set -euo pipefail
ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/bin"
export CALLS="$tmp/calls" TEST_STATE="$tmp/state"
cat > "$tmp/bin/uname" <<'MOCK'
#!/bin/bash
echo Darwin
MOCK
cat > "$tmp/bin/xcodes" <<'MOCK'
#!/bin/bash
printf 'xcodes %s\n' "$*" >> "$CALLS"
case "$1" in
 installed)
  [ "${FAIL_LIST:-0}" = 0 ] || exit 1
  if [ -f "$TEST_STATE-installed" ]; then echo '27.1 (17B55)'; else printf '%s\n' "${INSTALLED:-}"; fi ;;
 install) [ "${FAIL_INSTALL:-0}" = 0 ] || exit 1; touch "$TEST_STATE-installed" ;;
 select) : ;;
esac
MOCK
cat > "$tmp/bin/xcode-select" <<'MOCK'
#!/bin/bash
echo "${SELECTED:-/Library/Developer/CommandLineTools}"
MOCK
cat > "$tmp/bin/xcodebuild" <<'MOCK'
#!/bin/bash
printf 'xcodebuild %s\n' "$*" >> "$CALLS"
if [ "$1" = -checkFirstLaunchStatus ]; then exit "${FIRST_LAUNCH_NEEDED:-0}"; fi
[ "${FAIL_COMPONENTS:-0}" = 0 ] || exit 1
if [ "$1" = -downloadPlatform ]; then touch "$TEST_STATE-runtime"; fi
MOCK
cat > "$tmp/bin/sudo" <<'MOCK'
#!/bin/bash
exec "$@"
MOCK
cat > "$tmp/bin/xcrun" <<'MOCK'
#!/bin/bash
printf 'xcrun %s\n' "$*" >> "$CALLS"
case "$3" in
 runtimes)
  available=true
  if [ "${NO_RUNTIME:-0}" = 1 ] && [ ! -f "$TEST_STATE-runtime" ]; then available=false; fi
  # A device-specific runtime of the same version must not be paired with an unsupported model.
  printf '{"runtimes":[{"identifier":"com.apple.CoreSimulator.SimRuntime.iOS-27-1-iPhone19-4","version":"27.1","isAvailable":%s,"supportedDeviceTypes":[{"name":"iPhone 19e","identifier":"iphone19e","productFamily":"iPhone"}]},{"identifier":"com.apple.CoreSimulator.SimRuntime.iOS-27-1","version":"27.1","isAvailable":%s,"supportedDeviceTypes":[{"name":"iPhone 11","identifier":"iphone11","productFamily":"iPhone","minRuntimeVersion":851968},{"name":"iPhone 17","identifier":"iphone17","productFamily":"iPhone","minRuntimeVersion":1703936}]}]}\n' "$available" "$available" ;;
 devices)
  if [ -f "$TEST_STATE-device" ]; then echo '{"devices":{"iOS":[{"name":"Dev Machine iPhone","isAvailable":true}]}}'; else echo '{"devices":{}}'; fi ;;
 devicetypes) echo '{"devicetypes":[{"name":"iPhone 17","identifier":"iphone17","minRuntimeVersion":1703936}]}' ;;
 *) touch "$TEST_STATE-device"; echo fixture-udid ;;
esac
MOCK
cat > "$tmp/bin/aria2c" <<'MOCK'
#!/bin/bash
exit 0
MOCK
chmod +x "$tmp/bin/"*
ln -s "$(command -v node)" "$tmp/bin/node"
export PATH="$tmp/bin:/usr/bin:/bin" TEST_BIN="$tmp/bin"
# Avoid any real /opt/homebrew tools when the script prepares its PATH.
for tool in xcodes xcode-select xcodebuild xcrun sudo node; do
  eval "$tool() { \"\$TEST_BIN/$tool\" \"\$@\"; }"
  export -f "$tool"
done
NO_RUNTIME=1 FIRST_LAUNCH_NEEDED=1 bash "$ROOT/scripts/install-xcode.sh" >/dev/null
grep -Fxq 'xcodes install --latest --experimental-unxip' "$CALLS"
grep -Fxq 'xcodes select 27.1' "$CALLS"
grep -Fxq 'xcodebuild -runFirstLaunch' "$CALLS"
grep -Fxq 'xcodebuild -downloadPlatform iOS' "$CALLS"
grep -Fxq 'xcrun simctl create Dev Machine iPhone iphone17 com.apple.CoreSimulator.SimRuntime.iOS-27-1' "$CALLS"
: > "$CALLS"
SELECTED=/Applications/Xcode.app/Contents/Developer bash "$ROOT/scripts/install-xcode.sh" >/dev/null
! grep -Eq '^xcodes (install |select )|simctl create|downloadPlatform|runFirstLaunch' "$CALLS"
rm "$TEST_STATE-installed"
for failure in FAIL_LIST FAIL_INSTALL FAIL_COMPONENTS; do
  : > "$CALLS"
  if env "$failure=1" FIRST_LAUNCH_NEEDED=1 bash "$ROOT/scripts/install-xcode.sh" >/dev/null 2>&1; then exit 1; fi
  if [ "$failure" = FAIL_LIST ]; then [ "$(cat "$CALLS")" = 'xcodes installed' ]; fi
done
printf 'PASS: Xcode install/reuse, selection preservation, first launch, iOS runtime/device, failures.\n'
