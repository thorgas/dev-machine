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

Fresh-Mac flow: `bootstrap.sh` now supplies mise and delegates Command Line Tools
installation and repository checkout to native mise. Homebrew CLI is not a
prerequisite. Tests cover missing/old/current mise, checksum rejection, unsupported
hosts, and a no-side-effect outline. Actual clean-Mac installation remains untested.

The macOS profile declares zsh activation and login-shell shims through native
mise blocks so the installed runtime manager is available in future terminals.

Routine mise package confirmations are now accepted with `--yes` in first-run
bootstrap and `setup apply`. Preview commands remain dry runs. Regression tests
check both reused and downloaded mise paths. Second-Mac completion remains unverified.

Fixed fresh-terminal mise lookup with a native dotfile line in .zshenv, before
.zprofile/.zshrc activation. First-run reruns now fast-forward the reused checkout
with --update. Homebrew CLI remains optional; documented mise Raycast install.
Native integration: `bash tests/shell-startup.sh /path/to/mise` applies only
dotfiles and shell activation in a temporary HOME twice, preserves user content,
and checks fresh zsh lookup using a stub activation executable. Passed on macOS.

Homebrew CLI is now installed by the first-run bootstrap after CLT and before
package provisioning, using the official installer with NONINTERACTIVE=1 after
interactive sudo authentication. Existing brew is reused. The macOS profile
adds guarded /opt/homebrew/bin/brew shellenv to .zprofile; doctor checks brew.
Mock tests cover install order, reuse/rerun, and sudo/installer failure stopping
the baseline. Native isolated dotfile tests check the shellenv line is not
duplicated. No actual Homebrew installation was run on this host; clean-Mac
installation and second-Mac brew usage remain the user-side acceptance gate.
No new skill needed; this extends the existing bootstrap workflow.


Mobile workstation expansion (supersedes the initial adapter-only baseline):
- Native final hook provisions missing full Xcode, preserves existing full selection,
  prompts for outstanding Apple license review, completes first launch, supplies an
  iOS runtime and named stock iPhone. Uses aria2 and experimental unxip via Xcodes.
- Android licenses/packages/image, stock AVD and separate avdslim AVD are provisioned.
- Adds CocoaPods, MiniSim, Orbit, SimSlim, avdslim, scrcpy, Maestro, Bun, pnpm,
  Simfleet/EAS and conditional Baguette; no devices/services started.
- Global mise defaults are set only when resolution from HOME is missing.
- Shell dotfiles moved to direct profiles: mise rejects dotfiles inside includes.
  Private companion overrides vars.dev_machine_root to point hooks at its public
  submodule. Native public/private previews verify paths with spaces.
- Doctor checks CLI/app presence and device inventories, then bootstrap reports
  provisioning complete. No app build/launch is claimed by this diagnostic.

Checks: tests/bootstrap.sh, tests/smoke.sh, tests/xcode-bootstrap.sh,
tests/android-bootstrap.sh, tests/mobile-workstation.sh, native
`tests/shell-startup.sh MISE_BINARY` and `tests/config-composition.sh MISE_BINARY`,
plus Bash/Node syntax and diff checks. Installer/device behavior is mocked except
native mise config parsing and temporary shell-file edits. Follow
`docs/mobile-workstation.md` on the second Mac to build/launch an Expo app on stock
iOS/Android, confirm its screen and Metro reload, then test slim devices.
No host software installation or device boot was performed here. Vendor auth,
licenses, target macOS compatibility and app-specific settings remain target-side
gates. No new reusable skill was needed; existing delivery/Expo guidance suffices.

Live native previews also passed for the full package and tool declarations using
isolated caches and a clean PATH. An initial package preview hit this host's RVM
Ruby being blocked by Homebrew's evaluator sandbox; clean PATH resolved that
host-specific issue. Some external-tap formulae may build Go sources rather than
use bottles. These previews did not install software.


Grouped setup refinement (supersedes all-in-one first-run behavior above):
- First-run bootstrap and bare `./setup` now select core only. Java moved out
  of root tools. Optional groups are mobile, devices, slim and automation; all
  is explicitly opt-in. Legacy macos/macos-mobile aliases remain.
- Mobile creates stock devices only. Slim creates its separate AVD and installs
  SimSlim/avdslim. Automation adds Bun/Simfleet/Maestro and conditional Baguette.
- `./setup check expo PATH` separately validates an installed Expo app, checks
  mobile prerequisites and invokes Expo Doctor. It downloads only the diagnostic
  CLI through npx; it does not install app dependencies, prebuild, build, boot or
  launch. A diagnostic pass cannot establish app runtime acceptance.
- Doctor checks are group-specific. Private profiles now mirror group boundaries
  and use macos,macos-mobile together for mobile. No implicit optional groups.
- Tests cover dispatch, core-only hooks, combined public/private group hooks,
  separate stock/slim creation, Expo check cwd and failure handling.
Target-side app builds/launches remain unverified. No new user-only blocker was
introduced; passwords/licenses and the second-Mac acceptance remain external gates.

Documentation quick start added: core installation/update, opt-in group table,
preview/apply/doctor/check command reference, separate Expo diagnostics and
explicit iOS/Android launch steps. Public/private update instructions preserve
local changes and private submodule pins. Documentation commands checked against
setup help and existing smoke tests; no installers or app builds run for this edit.


Fresh-app runtime smoke check and researched requirements (2026-12-01):
- `./setup check expo` now takes no existing-app path. It creates a unique retained
  sample, verifies project-local Expo CLI, owns a separate Metro/loopback readiness
  server, builds/launches both platforms, waits for platform-specific RN onLayout
  callbacks and records PNGs/report/logs. Both platforms must pass. Missing tools,
  native build failures, missing callbacks, bad screenshots and cleanup errors fail.
- It targets exact stock names/IDs; reuses only a matching Android emulator or boots
  it on unused ports. Cleanup stops only owned commands/Metro and owned ADB mappings;
  it leaves devices/sample apps for inspection. Existing reverse mappings are not
  overwritten. SIGINT/SIGTERM clean up owned foreground work.
- Old diagnostic moved to `./setup check project PATH`; existing app projects are
  never edited by the new smoke check. Optional automation tools are not required.
- Added `./setup requirements` and sourced docs/requirements.md covering accounts,
  admin/2FA/license interactions, version matrix, RAM/storage, hardware acceleration,
  network/caches and optional groups. No account-cookie/password probes are made.
- Actual fresh scaffold validation passed in temporary
  expo-scaffold-validation-4JLsCG/app: Expo ~58.1.0, installed CLI 58.1.22. Both native
  CLI help commands confirmed flags. No native build or device run was performed.
- SDK 58 needs compile API 37: mobile SDK adapter now installs platforms 36 and 37;
  stock runtime stays API 36. Node 24 satisfies SDK 58's documented Node >=22.13.
- Native device/build orchestration tests are mocked. Loopback HTTP and real child
  process capture/timeout cleanup are tested separately. The readiness transport
  test requires local listening permission; rerun outside the restricted sandbox.
Next target-Mac gate: update, apply mobile for the extra compile platform, then
`./setup check expo`; inspect report.json and both screenshots. These repository
checks do not establish actual iOS/Android native runtime acceptance. No new skill
was created; existing implementation-delivery and Expo guidance cover this flow.
