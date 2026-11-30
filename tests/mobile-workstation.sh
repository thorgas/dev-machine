#!/bin/bash
set -euo pipefail
ROOT=$(cd -- "$(dirname -- "$0")/.." && pwd -P)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export CALLS="$tmp/calls" HOME="$tmp/home"
mkdir -p "$tmp/project with spaces/scripts" "$HOME" "$tmp/bin"
cp "$ROOT/scripts/mobile-workstation.sh" "$tmp/project with spaces/scripts/"
for platform in xcode android; do
  printf '#!/bin/bash\nprintf "%s\\n" >> "$CALLS"\n' "$platform" > "$tmp/project with spaces/scripts/install-$platform.sh"
done
mise() {
  printf 'mise %s\n' "$*" >> "$CALLS"
  if [[ "$*" = *'which '* ]]; then return "${NO_GLOBAL:-0}"; fi
}
sw_vers() { echo "${MACOS_VERSION:-26.0}"; }
brew() { printf 'brew %s\n' "$*" >> "$CALLS"; }
# Always exercise missing Baguette regardless of the host installation.
command() { if [ "$*" = '-v baguette' ]; then return 1; else builtin command "$@"; fi; }
export -f mise sw_vers brew command
printf '#!/bin/bash\nexit "${FAIL_DOCTOR:-0}"\n' > "$tmp/project with spaces/scripts/doctor.sh"
NO_GLOBAL=1 bash "$tmp/project with spaces/scripts/mobile-workstation.sh" >/dev/null
[ "$(grep -c 'use --global' "$CALLS")" -eq 4 ]
grep -Fxq 'xcode' "$CALLS"
grep -Fxq 'android' "$CALLS"
! grep -q '^brew install' "$CALLS"
: > "$CALLS"
MACOS_VERSION=15.0 bash "$tmp/project with spaces/scripts/mobile-workstation.sh" >/dev/null
! grep -Eq 'use --global|brew install' "$CALLS"
if FAIL_DOCTOR=1 bash "$tmp/project with spaces/scripts/mobile-workstation.sh" > "$tmp/failed" 2>&1; then exit 1; fi
! grep -q 'Mobile build tools ready' "$tmp/failed"
cp "$ROOT/scripts/core-workstation.sh" "$tmp/project with spaces/scripts/"
: > "$CALLS"
NO_GLOBAL=1 bash "$tmp/project with spaces/scripts/core-workstation.sh" >/dev/null
[ "$(grep -c 'use --global' "$CALLS")" -eq 1 ]
! grep -Eq '^xcode$|^android$|^brew install' "$CALLS"
cp "$ROOT/scripts/automation-workstation.sh" "$tmp/project with spaces/scripts/"
: > "$CALLS"
NO_GLOBAL=1 bash "$tmp/project with spaces/scripts/automation-workstation.sh" >/dev/null
[ "$(grep -c 'use --global' "$CALLS")" -eq 3 ]
grep -Fxq 'brew install baguette' "$CALLS"
: > "$CALLS"
MACOS_VERSION=15.0 bash "$tmp/project with spaces/scripts/automation-workstation.sh" >/dev/null
! grep -Eq 'use --global|brew install' "$CALLS"
printf 'PASS: workstation orchestration, default runtimes, existing selections, supported/older macOS.\n'
