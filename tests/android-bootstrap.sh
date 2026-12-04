#!/bin/bash
set -euo pipefail
ROOT=$(cd -- "$(dirname -- "$0")/.." && pwd -P)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/bin"
export CALLS="$tmp/calls" TEST_STATE="$tmp/state" ANDROID_HOME="$tmp/sdk with spaces"
cat > "$tmp/bin/sdkmanager" <<'MOCK'
#!/bin/bash
printf 'sdkmanager\n'; printf '%s\n' "$@" >> "$CALLS"
case "$2" in --licenses) exit "${FAIL_LICENSES:-0}" ;; --install) exit "${FAIL_PACKAGES:-0}" ;; esac
MOCK
cat > "$tmp/bin/avdmanager" <<'MOCK'
#!/bin/bash
printf 'avdmanager %s\n' "$*" >> "$CALLS"
if [ "$1" = list ]; then
  if [ -f "$TEST_STATE-stock" ]; then echo Dev_Machine_API_36; fi
  if [ -f "$TEST_STATE-slim" ]; then echo Dev_Machine_Slim_API_36; fi
else
  touch "$TEST_STATE-stock"
fi
MOCK
cat > "$tmp/bin/avdslim" <<'MOCK'
#!/bin/bash
printf 'avdslim %s\n' "$*" >> "$CALLS"
touch "$TEST_STATE-slim"
MOCK
chmod +x "$tmp/bin/"*
export PATH="$tmp/bin:/usr/bin:/bin" TEST_BIN="$tmp/bin"
for tool in sdkmanager avdmanager avdslim; do
  eval "$tool() { \"\$TEST_BIN/$tool\" \"\$@\"; }"
  export -f "$tool"
done
bash "$ROOT/scripts/install-android.sh" >/dev/null
grep -Fxq -- "--sdk_root=$ANDROID_HOME" "$CALLS"
grep -Fxq 'system-images;android-36;google_apis;arm64-v8a' "$CALLS"
grep -Fxq 'ndk;28.2.13676358' "$CALLS"
grep -Fxq 'platforms;android-37.0' "$CALLS"
grep -q '^avdmanager create avd --name Dev_Machine_API_36' "$CALLS"
! grep -q '^avdslim' "$CALLS"
mkdir -p "$tmp/project/scripts"
cp "$ROOT/scripts/slim-workstation.sh" "$tmp/project/scripts/"
printf '#!/bin/bash\nexit 0\n' > "$tmp/project/scripts/doctor.sh"
bash "$tmp/project/scripts/slim-workstation.sh" >/dev/null
grep -Fxq 'avdslim create Dev_Machine_Slim_API_36 --api=36 --device=pixel_7 --ram=2048' "$CALLS"
: > "$CALLS"
bash "$ROOT/scripts/install-android.sh" >/dev/null
bash "$tmp/project/scripts/slim-workstation.sh" >/dev/null
! grep -Eq '^avdmanager create|^avdslim create' "$CALLS"
for failure in FAIL_LICENSES FAIL_PACKAGES; do
  : > "$CALLS"
  if env "$failure=1" bash "$ROOT/scripts/install-android.sh" >/dev/null 2>&1; then exit 1; fi
  ! grep -Eq '^avdmanager|^avdslim' "$CALLS"
done
printf 'PASS: Android packages, paths with spaces, stock/slim AVDs, reuse and failure propagation.\n'
