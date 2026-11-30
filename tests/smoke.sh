#!/bin/bash
set -euo pipefail
ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/bin" "$tmp/home"
export CALLS="$tmp/calls"
cat > "$tmp/bin/uname" <<'MOCK'
#!/bin/bash
printf 'Darwin\n'
MOCK
cat > "$tmp/bin/mise" <<'MOCK'
#!/bin/bash
printf '%s\n' "$@" >> "$CALLS"
MOCK
cat > "$tmp/bin/xcodes" <<'MOCK'
#!/bin/bash
printf '%s\n' "$@" >> "$CALLS"
MOCK
cat > "$tmp/bin/aria2c" <<'MOCK'
#!/bin/bash
exit 0
MOCK
cat > "$tmp/bin/sdkmanager" <<'MOCK'
#!/bin/bash
printf '%s\n' "$@" >> "$CALLS"
MOCK
chmod +x "$tmp/bin/"*
export PATH="$tmp/bin:$PATH"
export HOME="$tmp/home"
unset MISE_ENV ANDROID_HOME SDKMANAGER
bash "$ROOT/setup" > /dev/null
grep -q -- '--dry-run' "$CALLS"
! grep -Fqx -- '--yes' "$CALLS"
grep -Fqx -- 'macos' "$CALLS"
: > "$CALLS"
bash "$ROOT/setup" apply tools > /dev/null
grep -Fqx -- '--yes' "$CALLS"
if grep -q -- '--dry-run' "$CALLS"; then exit 1; fi
for mapping in mobile:macos,macos-mobile devices:macos,devices slim:macos,slim automation:macos,automation all:macos,macos-mobile,devices,slim,automation; do
  : > "$CALLS"
  bash "$ROOT/setup" plan "${mapping%%:*}" >/dev/null
  grep -Fxq -- "${mapping#*:}" "$CALLS"
  grep -Fxq -- '--dry-run' "$CALLS"
done
: > "$CALLS"
bash "$ROOT/setup" xcode plan 27.2.0 > /dev/null
[ ! -s "$CALLS" ]
bash "$ROOT/setup" android plan > /dev/null
[ ! -s "$CALLS" ]
if bash "$ROOT/setup" apply unknown > /dev/null 2>&1; then exit 1; fi
if bash "$ROOT/setup" xcode apply '--select' > /dev/null 2>&1; then exit 1; fi
[ ! -s "$CALLS" ]
bash "$ROOT/setup" xcode apply 27.2.0 > /dev/null
grep -q -- '--experimental-unxip' "$CALLS"
if grep -q -- '--select' "$CALLS"; then exit 1; fi
: > "$CALLS"
export ANDROID_HOME="$tmp/sdk with spaces"
bash "$ROOT/setup" android apply > /dev/null
grep -Fqx -- "--sdk_root=$ANDROID_HOME" "$CALLS"
grep -Fqx -- 'ndk;28.2.13676358' "$CALLS"
printf 'PASS: previews, explicit apply, argument rejection, Xcode selection, SDK paths with spaces.\n'
