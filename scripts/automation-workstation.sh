#!/bin/bash
set -euo pipefail
ROOT=$(cd -- "$(dirname -- "$0")/.." && pwd -P)
export PATH="$HOME/.local/bin:/opt/homebrew/bin:/opt/homebrew/sbin:$PATH"
for entry in java:java@temurin-17 bun:bun@latest simfleet:npm:simfleet@latest; do
  binary=${entry%%:*}; tool=${entry#*:}
  if ! mise --cd "$HOME" which "$binary" >/dev/null 2>&1; then
    mise --yes --cd "$HOME" use --global "$tool"
  fi
done
major=$(sw_vers -productVersion); major=${major%%.*}
if [ "$major" -ge 26 ]; then
  if ! command -v baguette >/dev/null; then brew install baguette; fi
else
  printf 'Skipping Baguette: requires macOS 26+. Simfleet iOS streaming needs it.\n'
fi
bash "$ROOT/scripts/doctor.sh" automation
printf 'Automation tools ready; no fleet server or agent integration was started.\n'
