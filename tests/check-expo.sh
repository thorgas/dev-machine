#!/bin/bash
set -euo pipefail
ROOT=$(cd -- "$(dirname -- "$0")/.." && pwd -P)
tmp=$(mktemp -d)
tmp=$(cd "$tmp" && pwd -P)
trap 'rm -rf "$tmp"' EXIT
export CALLS="$tmp/calls"
mkdir -p "$tmp/setup/scripts" "$tmp/app with spaces/node_modules/expo"
cp "$ROOT/scripts/check-expo-project.sh" "$tmp/setup/scripts/"
printf '#!/bin/bash\necho "doctor $*" >> "$CALLS"\nexit "${FAIL_DOCTOR:-0}"\n' > "$tmp/setup/scripts/doctor.sh"
printf '{"dependencies":{"expo":"*"}}\n' > "$tmp/app with spaces/package.json"
printf '{"name":"expo","version":"0.0.0"}\n' > "$tmp/app with spaces/node_modules/expo/package.json"
npx() { printf 'npx %s in %s\n' "$*" "$PWD" >> "$CALLS"; return "${FAIL_EXPO:-0}"; }
export -f npx
bash "$tmp/setup/scripts/check-expo-project.sh" "$tmp/app with spaces" >/dev/null
grep -Fxq 'doctor mobile' "$CALLS"
grep -Fxq "npx --yes expo-doctor@latest in $tmp/app with spaces" "$CALLS"
for failure in FAIL_DOCTOR FAIL_EXPO; do
  : > "$CALLS"
  if env "$failure=1" bash "$tmp/setup/scripts/check-expo-project.sh" "$tmp/app with spaces" >/dev/null; then exit 1; fi
  grep -q '^npx' "$CALLS"
done
: > "$CALLS"
printf '{}\n' > "$tmp/app with spaces/package.json"
if bash "$tmp/setup/scripts/check-expo-project.sh" "$tmp/app with spaces" >/dev/null 2>&1; then exit 1; fi
[ ! -s "$CALLS" ]
[ ! -e "$tmp/app with spaces/ios" ] && [ ! -e "$tmp/app with spaces/android" ]
printf 'PASS: Expo check working directory, diagnostics, failures, non-Expo rejection, no native generation.\n'
