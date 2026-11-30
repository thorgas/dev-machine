#!/bin/bash
set -euo pipefail
ROOT=$(cd -- "$(dirname -- "$0")/.." && pwd -P)
export ANDROID_HOME=${ANDROID_HOME:-"$HOME/Library/Android/sdk"}
export ANDROID_SDK_ROOT="$ANDROID_HOME"
export PATH="$ANDROID_HOME/cmdline-tools/latest/bin:$ANDROID_HOME/platform-tools:$ANDROID_HOME/emulator:/opt/homebrew/bin:$PATH"
command -v avdmanager >/dev/null || { echo 'Run ./setup apply mobile first.' >&2; exit 1; }
existing=$(avdmanager list avd -c)
if ! printf '%s\n' "$existing" | grep -Fxq Dev_Machine_Slim_API_36; then
  avdslim create Dev_Machine_Slim_API_36 --api=36 --device=pixel_7 --ram=2048
fi
bash "$ROOT/scripts/doctor.sh" slim
printf 'Slim tools ready. Existing iOS simulators were not changed; clone one before using simslim.\n'
