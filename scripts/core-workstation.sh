#!/bin/bash
set -euo pipefail
ROOT=$(cd -- "$(dirname -- "$0")/.." && pwd -P)
if ! mise --cd "$HOME" which node >/dev/null 2>&1; then
  mise --yes --cd "$HOME" use --global node@24
fi
bash "$ROOT/scripts/doctor.sh" core
printf '\nCore ready. Choose optional groups: ./setup apply mobile|devices|slim|automation\n'
