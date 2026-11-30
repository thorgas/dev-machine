# Initial delivery

Public baseline is independently authored; no local settings were exported.
Validated with bash syntax checks, mocked installer tests, and an isolated
native `mise v2026.11.16 bootstrap --dry-run` on Apple Silicon macOS.
The official temporary mise binary matched its published SHA-256 manifest.

The native preview parsed the macos-mobile includes and reported intended
package/tool changes. It did not install them. Mock tests do not establish
actual vendor installation behavior. No second-Mac, clean-machine install,
app build or simulator acceptance has been performed.

Next gate: clone onto the second Mac, run `./setup plan macos-mobile`, review
project versions, apply intentionally, and verify representative iOS/Android
builds and app launches. Add a lockfile and expand device-fleet integration only
after choosing the actual project version matrix. Windows is not implemented.

No new skill was created: the workflow uses existing implementation-delivery
and commit guidance; there was no demonstrated reusable skill gap.
