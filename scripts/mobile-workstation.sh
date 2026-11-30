#!/bin/bash
set -euo pipefail
ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)
export PATH="$HOME/.local/bin:/opt/homebrew/bin:/opt/homebrew/sbin:$PATH"
# Supply defaults outside this checkout while preserving existing mise choices.
for entry in node:node@24 java:java@temurin-17 bun:bun@latest pnpm:pnpm@latest simfleet:npm:simfleet@latest eas:npm:eas-cli@latest; do
  binary=${entry%%:*}; tool=${entry#*:}
  if ! mise --cd "$HOME" which "$binary" >/dev/null 2>&1; then
    mise --yes --cd "$HOME" use --global "$tool"
  fi
done
bash "$ROOT/scripts/install-xcode.sh"
bash "$ROOT/scripts/install-android.sh"
# Baguette's supported macOS baseline is 26; Expo itself also works on older Macs.
major=$(sw_vers -productVersion); major=${major%%.*}
if [ "$major" -ge 26 ]; then
  if ! command -v baguette >/dev/null; then brew install baguette; fi
else
  printf 'Skipping Baguette: requires macOS 26+. Simfleet iOS streaming needs it.\n'
fi
bash "$ROOT/scripts/doctor.sh"
printf '\nMobile workstation provisioned. Open a new Terminal, then follow docs/mobile-workstation.md to run an Expo app.\n'
