#!/bin/bash
set -uo pipefail
export ANDROID_HOME=${ANDROID_HOME:-"$HOME/Library/Android/sdk"}
export PATH="$HOME/.local/bin:$ANDROID_HOME/platform-tools:$ANDROID_HOME/emulator:$ANDROID_HOME/cmdline-tools/latest/bin:/opt/homebrew/bin:/opt/homebrew/sbin:$PATH"
missing=0
check() {
  if command -v "$1" >/dev/null; then printf 'FOUND %s\n' "$1";
  else printf 'MISSING %s\n' "$1"; missing=1; fi
}
printf 'Developer prerequisites (%s/%s)\n' "$(uname -s)" "$(uname -m)"
for tool in git mise node npm npx java pnpm bun; do check "$tool"; done
if [ "$(uname -s)" = Darwin ]; then
  check brew
  for tool in xcodes aria2c pod simslim avdslim scrcpy maestro simfleet eas; do check "$tool"; done
  for app in 'MiniSim.app' 'Expo Orbit.app' 'Android Studio.app'; do
    if [ -d "/Applications/$app" ]; then printf 'FOUND %s\n' "$app";
    else printf 'MISSING %s\n' "$app"; missing=1; fi
  done
  if xcode-select -p >/dev/null 2>&1; then
    printf 'FOUND selected developer directory\n'
    if xcrun --find simctl >/dev/null 2>&1; then printf 'FOUND simctl\n';
    else printf 'MISSING full Xcode simulator tools\n'; missing=1; fi
  else printf 'MISSING selected developer directory\n'; missing=1; fi
fi
check "${SDKMANAGER:-sdkmanager}"
check adb
check emulator
if command -v emulator >/dev/null; then
  avds=$(emulator -list-avds) || { avds=''; missing=1; }
  if [ -n "$avds" ]; then printf 'FOUND Android virtual devices\n%s\n' "$avds";
  else printf 'MISSING Android virtual devices\n'; missing=1; fi
fi
if command -v node >/dev/null && [ "$(uname -s)" = Darwin ]; then
  if xcrun simctl list devices available --json | node -e 'let s="";process.stdin.on("data",x=>s+=x).on("end",()=>{const d=JSON.parse(s).devices;process.exit(Object.entries(d).some(([r,ds])=>r.includes(".iOS-")&&ds.some(d=>d.isAvailable))?0:1)})'; then
    printf 'FOUND available iOS simulator\n'
  else printf 'MISSING available iOS simulator\n'; missing=1; fi
fi
printf 'Presence checks only: no builds, emulator boots, authentication checks or permission checks performed.\n'
exit "$missing"
