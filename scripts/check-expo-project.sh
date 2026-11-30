#!/bin/bash
set -euo pipefail
ROOT=$(cd -- "$(dirname -- "$0")/.." && pwd -P)
[ "$#" -eq 1 ] || { echo 'Usage: ./setup check project /path/to/app' >&2; exit 1; }
project=$(cd -- "$1" && pwd -P)
# Require an existing installed Expo app; never scaffold/prebuild or change dependencies.
(cd "$project" && node -e '
const fs = require("node:fs");
const p = JSON.parse(fs.readFileSync("package.json", "utf8"));
if (!(p.dependencies?.expo || p.devDependencies?.expo)) throw Error("This is not an Expo project");
require.resolve("expo/package.json", { paths: [process.cwd()] });
')
status=0
bash "$ROOT/scripts/doctor.sh" mobile || status=1
printf '\nRunning Expo Doctor in %s (downloads the diagnostic CLI if needed)...\n' "$project"
(cd "$project" && npx --yes expo-doctor@latest) || status=1
printf '\nNo native project generation, build, device boot, or app launch was performed.\n'
exit "$status"
