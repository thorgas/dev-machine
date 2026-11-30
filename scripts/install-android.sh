#!/bin/bash
set -euo pipefail
export ANDROID_HOME=${ANDROID_HOME:-"$HOME/Library/Android/sdk"}
export ANDROID_SDK_ROOT="$ANDROID_HOME"
export PATH="$ANDROID_HOME/cmdline-tools/latest/bin:$ANDROID_HOME/platform-tools:$ANDROID_HOME/emulator:/opt/homebrew/bin:$PATH"
sdkmanager=${SDKMANAGER:-sdkmanager}
command -v "$sdkmanager" >/dev/null || { echo 'Missing sdkmanager.' >&2; exit 1; }
printf 'Review any outstanding Android SDK licenses.\n'
"$sdkmanager" --sdk_root="$ANDROID_HOME" --licenses
"$sdkmanager" --sdk_root="$ANDROID_HOME" --install 'cmdline-tools;latest' platform-tools emulator 'platforms;android-36' 'build-tools;36.0.0' 'ndk;28.2.13676358' 'system-images;android-36;google_apis;arm64-v8a'
command -v avdmanager >/dev/null
existing=$(avdmanager list avd -c)
if ! printf '%s\n' "$existing" | grep -Fxq Dev_Machine_API_36; then
  printf 'no\n' | avdmanager create avd --name Dev_Machine_API_36 --package 'system-images;android-36;google_apis;arm64-v8a' --device pixel_7
fi
if ! printf '%s\n' "$existing" | grep -Fxq Dev_Machine_Slim_API_36; then
  avdslim create Dev_Machine_Slim_API_36 --api=36 --device=pixel_7 --ram=2048
fi
printf 'Android stock and slim AVDs are ready; neither was booted.\n'
