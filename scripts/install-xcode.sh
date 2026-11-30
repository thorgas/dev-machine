#!/bin/bash
set -euo pipefail
SCRIPT_DIR=$(cd -- "$(dirname -- "$0")" && pwd -P)
[ "$(uname -s)" = Darwin ] || { echo 'Xcode requires macOS.' >&2; exit 1; }
export PATH="$HOME/.local/bin:/opt/homebrew/bin:/opt/homebrew/sbin:$PATH"
command -v xcodes >/dev/null || { echo 'Missing xcodes; apply macos-mobile first.' >&2; exit 1; }
installed=$(xcodes installed)
if ! printf '%s\n' "$installed" | grep -Eq '^[[:space:]]*[0-9]+\.[0-9]+'; then
  command -v aria2c >/dev/null || { echo 'Missing aria2c.' >&2; exit 1; }
  printf 'Installing latest stable Xcode; Apple sign-in may be required.\n'
  xcodes install --latest --experimental-unxip
  installed=$(xcodes installed)
fi
# Preserve an existing full-Xcode selection; replace CLT-only selection.
selected=$(xcode-select -p 2>/dev/null || true)
case "$selected" in
  *.app/Contents/Developer) ;;
  *)
    version=$(printf '%s\n' "$installed" | awk '/^[[:space:]]*[0-9]+\.[0-9]+/ {print $1; exit}')
    [ -n "$version" ] || { echo 'No installed Xcode reported after installation.' >&2; exit 1; }
    xcodes select "$version" ;;
esac
if ! xcodebuild -checkFirstLaunchStatus >/dev/null 2>&1; then
  # Show the license for review if Xcode still requires acceptance.
  sudo xcodebuild -license
  sudo xcodebuild -runFirstLaunch
fi
runtimes=$(xcrun simctl list runtimes --json)
if ! printf '%s' "$runtimes" | node -e 'let s="";process.stdin.on("data",x=>s+=x).on("end",()=>{const r=JSON.parse(s).runtimes;process.exit(r.some(x=>x.isAvailable&&x.identifier.includes(".iOS-"))?0:1)})'; then
  xcodebuild -downloadPlatform iOS
fi
# Keep a named stock iPhone available even when runtime installation creates none.
node "$SCRIPT_DIR/ensure-ios-device.cjs"
