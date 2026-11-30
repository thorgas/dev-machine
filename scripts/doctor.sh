#!/bin/bash
set -uo pipefail
group=${1:-core}
case "$group" in core|mobile|devices|slim|automation|all) ;; *) echo 'Unknown check group.' >&2; exit 1 ;; esac
export ANDROID_HOME=${ANDROID_HOME:-"$HOME/Library/Android/sdk"}
export PATH="$HOME/.local/bin:$ANDROID_HOME/platform-tools:$ANDROID_HOME/emulator:$ANDROID_HOME/cmdline-tools/latest/bin:/opt/homebrew/bin:/opt/homebrew/sbin:$PATH"
missing=0
check() {
  if command -v "$1" >/dev/null; then printf 'FOUND %s\n' "$1";
  else printf 'MISSING %s\n' "$1"; missing=1; fi
}
printf 'Workstation check: %s (%s/%s)\n' "$group" "$(uname -s)" "$(uname -m)"
for tool in git mise node npm npx; do check "$tool"; done
if [ "$(uname -s)" = Darwin ]; then check brew; fi
if [ "$group" = mobile ] || [ "$group" = all ]; then
  for tool in java pnpm eas watchman xcodes aria2c pod "${SDKMANAGER:-sdkmanager}" adb emulator; do check "$tool"; done
  if xcrun simctl list devices available --json | node -e 'let s="";process.stdin.on("data",x=>s+=x).on("end",()=>{const d=JSON.parse(s).devices;process.exit(Object.entries(d).some(([r,ds])=>r.includes(".iOS-")&&ds.some(d=>d.isAvailable))?0:1)})'; then
    printf 'FOUND available iOS simulator\n'
  else printf 'MISSING available iOS simulator/full Xcode selection\n'; missing=1; fi
  avds=$(emulator -list-avds) || { avds=''; missing=1; }
  if [ -n "$avds" ]; then printf 'FOUND Android virtual devices\n%s\n' "$avds";
  else printf 'MISSING Android virtual devices\n'; missing=1; fi
fi
if [ "$group" = devices ] || [ "$group" = all ]; then
  check scrcpy
  for app in 'MiniSim.app' 'Expo Orbit.app'; do
    if [ -d "/Applications/$app" ]; then printf 'FOUND %s\n' "$app";
    else printf 'MISSING %s\n' "$app"; missing=1; fi
  done
fi
if [ "$group" = slim ] || [ "$group" = all ]; then
  check simslim; check avdslim
  if ! emulator -list-avds | grep -Fxq Dev_Machine_Slim_API_36; then
    printf 'MISSING Dev_Machine_Slim_API_36\n'; missing=1
  fi
fi
if [ "$group" = automation ] || [ "$group" = all ]; then
  for tool in java bun maestro simfleet; do check "$tool"; done
  major=$(sw_vers -productVersion); major=${major%%.*}
  if [ "$major" -ge 26 ]; then check baguette; fi
fi
printf 'Prerequisite checks only: no app build, device boot or launch was performed.\n'
exit "$missing"
