#!/bin/bash
set -euo pipefail
ROOT=$(cd -- "$(dirname -- "$0")/.." && pwd -P)
MISE_BIN=${1:?Usage: config-composition.sh /absolute/path/to/mise}
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export HOME="$tmp/home" MISE_CONFIG_DIR="$tmp/config" MISE_DATA_DIR="$tmp/data"
export MISE_CACHE_DIR="$tmp/cache" MISE_STATE_DIR="$tmp/state"
export MISE_TRUSTED_CONFIG_PATHS="$tmp" MISE_TASK_RUN_AUTO_INSTALL=false
unset MISE_ENV
mkdir -p "$HOME" "$tmp/public setup" "$tmp/private"
cp "$ROOT"/mise*.toml "$tmp/public setup/"
cat > "$tmp/private/mise.toml" <<'CONFIG'
include = ["../public setup/mise.toml"]
[vars]
dev_machine_root = "{{ config_root }}/../public setup"
CONFIG
cat > "$tmp/private/mise.macos-mobile.toml" <<'CONFIG'
include = ["../public setup/mise.macos-mobile.toml"]
CONFIG
for environment in macos devices slim automation; do
  printf 'include = ["../public setup/mise.%s.toml"]\n' "$environment" > "$tmp/private/mise.$environment.toml"
done
"$MISE_BIN" --cd "$tmp/public setup" -E macos,macos-mobile,devices,slim,automation bootstrap --only final-hook --dry-run > "$tmp/public-preview" 2>&1
"$MISE_BIN" --cd "$tmp/private" -E macos,macos-mobile,devices,slim,automation bootstrap --only final-hook --dry-run > "$tmp/private-preview" 2>&1
for preview in "$tmp/public-preview" "$tmp/private-preview"; do
  grep -Fq 'public setup/scripts/mobile-workstation.sh' "$preview"
  grep -Fq -- '-E shell,shell-mobile dotfiles apply' "$preview"
done
[ ! -e "$HOME/.zshenv" ]
printf 'PASS: native public/private config composition, hook paths with spaces, side-effect-free preview.\n'
"$MISE_BIN" --cd "$tmp/public setup" -E macos bootstrap --only final-hook --dry-run > "$tmp/core-preview" 2>&1
grep -Fq 'scripts/core-workstation.sh' "$tmp/core-preview"
! grep -Eq 'install-xcode|install-android|mobile-workstation|slim-workstation|automation-workstation' "$tmp/core-preview"
for script in core mobile slim automation; do
  grep -Fq "scripts/$script-workstation.sh" "$tmp/public-preview"
  grep -Fq "scripts/$script-workstation.sh" "$tmp/private-preview"
done
