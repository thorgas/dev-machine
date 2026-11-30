#!/bin/bash
set -euo pipefail
ROOT=$(cd -- "$(dirname -- "$0")/.." && pwd -P)
exec node "$ROOT/scripts/expo-smoke.cjs" "$@"
