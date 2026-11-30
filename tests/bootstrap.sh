#!/bin/bash
set -euo pipefail
ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/bin"
export TEST_BIN="$tmp/bin" TEST_BREW_MARKER="$tmp/brew-installed"
# Hide even a real host Homebrew when exercising the missing-CLI path.
command() {
  if [ "$*" = '-v brew' ] && [ "${TEST_BREW_MISSING:-0}" = 1 ] && [ ! -f "$TEST_BREW_MARKER" ]; then return 1; fi
  builtin command "$@"
}
export -f command
cat > "$tmp/bin/brew" <<'MOCK'
#!/bin/bash
exit 0
MOCK
cat > "$tmp/bin/sudo" <<'MOCK'
#!/bin/bash
printf 'sudo %s\n' "$*" >> "$CALLS"
exit "${TEST_SUDO_FAILURE:-0}"
MOCK
export CALLS="$tmp/calls"
cat > "$tmp/bin/uname" <<'MOCK'
#!/bin/bash
case "$1" in -s) echo "${TEST_OS:-Darwin}" ;; -m) echo "${TEST_ARCH:-arm64}" ;; esac
MOCK
cat > "$tmp/bin/id" <<'MOCK'
#!/bin/bash
echo 501
MOCK
cat > "$tmp/bin/mise" <<'MOCK'
#!/bin/bash
if [ "$1" = --version ]; then echo "${TEST_MISE_VERSION:-0.0.0}"; exit; fi
printf 'mise %s\n' "$*" >> "$CALLS"
MOCK
cat > "$tmp/bin/curl" <<'MOCK'
#!/bin/bash
if [[ "$*" = *Homebrew/install* ]]; then
  printf 'curl-homebrew\n' >> "$CALLS"
  for arg in "$@"; do output=$arg; done
  cat > "$output" <<'INSTALLER'
#!/bin/bash
printf 'homebrew-installer NONINTERACTIVE=%s\n' "${NONINTERACTIVE:-}" >> "$CALLS"
[ "${TEST_INSTALL_FAILURE:-0}" = 0 ] || exit 1
touch "$TEST_BREW_MARKER"
INSTALLER
  exit 0
fi
printf 'curl\n' >> "$CALLS"
for arg in "$@"; do output=$arg; done
cat > "$output" <<'BINARY'
#!/bin/bash
printf 'downloaded-mise %s\n' "$*" >> "$CALLS"
BINARY
MOCK
cat > "$tmp/bin/shasum" <<'MOCK'
#!/bin/bash
echo "${TEST_DIGEST:-da2c930d2d1b11577496bc6ea366473f3096bcf6e9b3ffa8738491904d5f5234}  binary"
MOCK
chmod +x "$tmp/bin/"*
export PATH="$tmp/bin:/usr/bin:/bin"
export HOME="$tmp/plan-home"
bash "$ROOT/bootstrap.sh" --plan >/dev/null
[ ! -e "$HOME" ] && [ ! -e "$CALLS" ]
if bash "$ROOT/bootstrap.sh" --plan extra >/dev/null 2>&1; then exit 1; fi
export TEST_MISE_VERSION=2026.11.16
export HOME="$tmp/existing-home"
bash "$ROOT/bootstrap.sh" >/dev/null
! grep -q '^curl' "$CALLS"
grep -q '^mise --yes bootstrap macos command-line-tools apply' "$CALLS"
grep -q '^mise --yes -E macos,macos-mobile bootstrap --from https://github.com/thorgas/dev-machine.git --update' "$CALLS"
for version in 0.0.0 2026.9.9; do
  export TEST_MISE_VERSION=$version
  export HOME="$tmp/install-$version"
  : > "$CALLS"
  bash "$ROOT/bootstrap.sh" >/dev/null
  [ -x "$HOME/.local/bin/mise" ]
  grep -q '^downloaded-mise --yes -E macos,macos-mobile bootstrap --from' "$CALLS"
  grep -q '^curl' "$CALLS"
  grep -q '^downloaded-mise --yes bootstrap macos command-line-tools apply' "$CALLS"
done
# Missing CLI: CLT first, official installer without confirmation, then baseline.
export TEST_MISE_VERSION=2026.11.16 TEST_BREW_MISSING=1
export HOME="$tmp/homebrew-home"
: > "$CALLS"
bash "$ROOT/bootstrap.sh" >/dev/null
cat > "$tmp/expected" <<'EXPECTED'
mise --yes bootstrap macos command-line-tools apply
curl-homebrew
sudo -v
homebrew-installer NONINTERACTIVE=1
EXPECTED
head -n 4 "$CALLS" > "$tmp/actual"
diff -u "$tmp/expected" "$tmp/actual"
grep -q 'bootstrap --from' "$CALLS"
# Rerun reuses the installed CLI without downloading or invoking sudo.
: > "$CALLS"
bash "$ROOT/bootstrap.sh" >/dev/null
! grep -Eq 'curl-homebrew|sudo|homebrew-installer' "$CALLS"
rm "$TEST_BREW_MARKER"
for failure in TEST_SUDO_FAILURE TEST_INSTALL_FAILURE; do
  : > "$CALLS"
  if env "$failure=1" bash "$ROOT/bootstrap.sh" >/dev/null 2>&1; then exit 1; fi
  ! grep -q 'bootstrap --from' "$CALLS"
done
unset TEST_BREW_MISSING
export HOME="$tmp/bad-checksum" TEST_DIGEST=bad TEST_MISE_VERSION=0.0.0
: > "$CALLS"
if bash "$ROOT/bootstrap.sh" >/dev/null 2>&1; then exit 1; fi
[ ! -e "$HOME/.local/bin/mise" ]
! grep -q '^downloaded-mise' "$CALLS"
unset TEST_DIGEST
export TEST_OS=Linux
: > "$CALLS"
if bash "$ROOT/bootstrap.sh" >/dev/null 2>&1; then exit 1; fi
[ ! -s "$CALLS" ]
unset TEST_OS
export TEST_ARCH=x86_64
if bash "$ROOT/bootstrap.sh" >/dev/null 2>&1; then exit 1; fi
[ ! -s "$CALLS" ]
printf 'PASS: first-run outline, compatible reuse, missing/old mise, Homebrew install/reuse/failures, checksum failure, unsupported hosts.\n'
