#!/bin/bash
set -euo pipefail
ROOT=$(cd -- "$(dirname -- "$0")/.." && pwd -P)
export PATH="$HOME/.local/bin:/opt/homebrew/bin:/opt/homebrew/sbin:$PATH"
for entry in node:node@24 java:java@temurin-17 pnpm:pnpm@latest eas:npm:eas-cli@latest; do
  binary=${entry%%:*}; tool=${entry#*:}
  if ! mise --cd "$HOME" which "$binary" >/dev/null 2>&1; then
    mise --yes --cd "$HOME" use --global "$tool"
  fi
done
bash "$ROOT/scripts/install-xcode.sh"
bash "$ROOT/scripts/install-android.sh"
bash "$ROOT/scripts/doctor.sh" mobile
printf '\nMobile build tools ready. Open a new Terminal, then run ./setup check expo /path/to/app\n'
