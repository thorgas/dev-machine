#!/bin/bash
# Integration test: pass a real mise binary; installs no packages or tools.
set -euo pipefail
ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)
MISE_BIN=${1:?Usage: shell-startup.sh /absolute/path/to/mise}
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export HOME="$tmp/home" MISE_CONFIG_DIR="$tmp/config" MISE_DATA_DIR="$tmp/data"
export MISE_CACHE_DIR="$tmp/cache" MISE_STATE_DIR="$tmp/state"
export MISE_TRUSTED_CONFIG_PATHS="$tmp/project" MISE_TASK_RUN_AUTO_INSTALL=false
unset ZDOTDIR MISE_ENV ANDROID_HOME ANDROID_SDK_ROOT
mkdir -p "$HOME/.local/bin" "$tmp/project"
cp "$ROOT/mise.macos.toml" "$tmp/project/mise.toml"
cp "$ROOT/mise.shell.toml" "$tmp/project/mise.shell.toml"
cp "$ROOT/mise.shell-mobile.toml" "$tmp/project/mise.shell-mobile.toml"
printf '# existing user setting\n' > "$HOME/.zshenv"
for run in 1 2; do
  "$MISE_BIN" --cd "$tmp/project" -E shell,shell-mobile --yes dotfiles apply >/dev/null
  "$MISE_BIN" --cd "$tmp/project" --yes bootstrap --only mise-shell-activate >/dev/null
done
grep -Fq '/opt/homebrew/bin/brew shellenv' "$HOME/.zprofile"
[ "$(grep -c '/opt/homebrew/bin/brew shellenv' "$HOME/.zprofile")" -eq 1 ]
grep -q '^# existing user setting$' "$HOME/.zshenv"
[ "$(grep -Fc 'export PATH="$HOME/.local/bin:$PATH"' "$HOME/.zshenv")" -eq 1 ]
# Stub activation's output while proving both startup blocks can resolve mise.
cat > "$HOME/.local/bin/mise" <<'MOCK'
#!/bin/bash
exit 0
MOCK
chmod +x "$HOME/.local/bin/mise"
PATH=/usr/bin:/bin /bin/zsh -lic 'command -v mise; print -r -- "$ANDROID_HOME"; print -r -- "$PATH"' > "$tmp/result" 2> "$tmp/errors"
grep -Fxq "$HOME/.local/bin/mise" "$tmp/result"
grep -Fxq "$HOME/Library/Android/sdk" "$tmp/result"
grep -Fq "$HOME/Library/Android/sdk/platform-tools" "$tmp/result"
! grep -q 'command not found: mise' "$tmp/errors"
printf 'PASS: native dotfiles and shell activation, preserved settings, idempotent rerun, fresh login shell.\n'
