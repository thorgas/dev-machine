#!/bin/bash
# Fresh-Mac entry point. Uses only tools that ship with macOS.
set -euo pipefail
MISE_RELEASE=2026.11.16
REPOSITORY=https://github.com/thorgas/dev-machine.git
checkout=${DEV_MACHINE_DIR:-"$HOME/dev-machine"}
case "${1:-}" in
  --plan)
    [ "$#" -eq 1 ] || { echo 'Unexpected arguments.' >&2; exit 1; }
    printf 'Would reuse/install mise %s or newer, install missing Apple Command Line Tools and Homebrew CLI, then fetch and apply macos-mobile.\n' "$MISE_RELEASE"
    printf 'Checkout: %s\nNo commands run, no files downloaded, no software installed.\n' "$checkout"
    exit 0 ;;
  '') [ "$#" -eq 0 ] || { echo 'Unexpected arguments.' >&2; exit 1; } ;;
  *) echo 'Usage: bootstrap.sh [--plan]' >&2; exit 1 ;;
esac
[ "$(uname -s)" = Darwin ] || { echo 'This first-run installer supports macOS only.' >&2; exit 1; }
[ "$(uname -m)" = arm64 ] || { echo 'The mobile baseline currently supports Apple Silicon Macs only.' >&2; exit 1; }
[ "$(id -u)" -ne 0 ] || { echo 'Run as your normal user; administrator prompts appear only when needed.' >&2; exit 1; }
export PATH="$HOME/.local/bin:$PATH:/opt/homebrew/bin:/opt/homebrew/sbin"
version_at_least() {
  local actual=$1 minimum=$2 ay am ad my mm md
  [[ "$actual" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || return 1
  IFS=. read -r ay am ad <<< "$actual"
  IFS=. read -r my mm md <<< "$minimum"
  (( 10#$ay > 10#$my || (10#$ay == 10#$my && 10#$am > 10#$mm) || (10#$ay == 10#$my && 10#$am == 10#$mm && 10#$ad >= 10#$md) ))
}
existing_version=''
if command -v mise >/dev/null; then
  existing_version=$(mise --version)
  existing_version=${existing_version%% *}
fi
if ! version_at_least "$existing_version" "$MISE_RELEASE"; then
  tmp=$(mktemp -d)
  trap 'rm -rf "$tmp"' EXIT
  asset="mise-v$MISE_RELEASE-macos-arm64"
  printf 'Installing mise %s (verified release binary)...\n' "$MISE_RELEASE"
  curl -fL --retry 3 "https://github.com/jdx/mise/releases/download/v$MISE_RELEASE/$asset" -o "$tmp/mise"
  # SHA-256 from the official release manifest, pinned with the release version.
  expected=da2c930d2d1b11577496bc6ea366473f3096bcf6e9b3ffa8738491904d5f5234
  actual=$(shasum -a 256 "$tmp/mise")
  actual=${actual%% *}
  [ "$actual" = "$expected" ] || { echo 'Mise checksum mismatch; nothing installed.' >&2; exit 1; }
  chmod 755 "$tmp/mise"
  mkdir -p "$HOME/.local/bin"
  # Do not follow a pre-existing mise symlink into an unrelated installation.
  if [ -L "$HOME/.local/bin/mise" ]; then
    echo 'Existing ~/.local/bin/mise is a symlink. Update its owning installation first.' >&2
    exit 1
  fi
  mv "$tmp/mise" "$HOME/.local/bin/mise"
fi
printf 'Installing Apple Command Line Tools if missing (Git is included)...\n'
mise --yes bootstrap macos command-line-tools apply
# Reuse Homebrew when present; install its real CLI before package provisioning.
if ! command -v brew >/dev/null; then
  printf 'Installing Homebrew CLI (administrator access may be required)...\n'
  tmp=${tmp:-$(mktemp -d)}
  trap 'rm -rf "$tmp"' EXIT
  curl -fL --retry 3 https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh -o "$tmp/homebrew-install.sh"
  # Authenticate interactively once; NONINTERACTIVE skips installer confirmations.
  sudo -v
  NONINTERACTIVE=1 /bin/bash "$tmp/homebrew-install.sh"
  command -v brew >/dev/null || { echo 'Homebrew CLI is still unavailable; stopping setup.' >&2; exit 1; }
fi
if [ -n "${tmp:-}" ]; then rm -rf "$tmp"; trap - EXIT; fi
printf 'Fetching and applying the mobile baseline...\n'
exec mise --yes -E macos,macos-mobile bootstrap --from "$REPOSITORY" --update --from-dir "$checkout"
