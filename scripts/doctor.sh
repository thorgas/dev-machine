#!/bin/bash
set -uo pipefail
missing=0
check() {
  if command -v "$1" >/dev/null; then printf 'FOUND %s\n' "$1";
  else printf 'MISSING %s\n' "$1"; missing=1; fi
}
printf 'Developer prerequisites (%s/%s)\n' "$(uname -s)" "$(uname -m)"
for tool in git mise node java; do check "$tool"; done
if [ "$(uname -s)" = Darwin ]; then
  check brew
  check xcodes
  if xcode-select -p >/dev/null 2>&1; then
    printf 'FOUND selected developer directory\n'
    if xcrun --find simctl >/dev/null 2>&1; then printf 'FOUND simctl\n';
    else printf 'MISSING full Xcode simulator tools\n'; missing=1; fi
  else printf 'MISSING selected developer directory\n'; missing=1; fi
fi
check "${SDKMANAGER:-sdkmanager}"
check adb
printf 'Presence checks only: no builds, emulator boots, authentication checks or permission checks performed.\n'
exit "$missing"
