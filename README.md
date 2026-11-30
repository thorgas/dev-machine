# Dev Machine

Public Apple Silicon Mac setup for React Native/Expo work, with optional private
configuration. Uses mise, real Homebrew, Xcodes and Google's Android SDK tools.

## Quick start

Read [requirements and account/sign-in prerequisites](docs/requirements.md) first,
or run `./setup requirements` from an existing checkout.

```sh
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/thorgas/dev-machine/main/bootstrap.sh)"
```

This installs/reuses mise, Apple Command Line Tools (including Git), Homebrew,
Node 24 and basic GitHub/search CLI tools. It configures zsh and stops there.
Xcode, Android SDKs, simulators and automation are explicit optional groups.
Administrator passwords may be required. No manual prerequisite installation
is needed. Existing Homebrew and existing global mise selections are reused.

Open a **new Terminal**, then choose the mobile build environment:

```sh
cd ~/dev-machine
./setup plan mobile
./setup apply mobile
```

Run the separate smoke check to test a fresh Expo app on both platforms:

```sh
./setup check expo
```

To build and launch, switch to your app directory and run one platform at a time:

```sh
cd /absolute/path/to/your-app
npx expo run:ios --device
# For Android, boot Dev_Machine_API_36 in Android Studio first:
npx expo run:android --device
```

The smoke check creates its own app, verifies project-local Expo CLI, builds and
launches both platforms, and saves logs/screenshots. Your existing app is untouched.
Core/mobile setup does not install the
optional GUI helpers, slim tools or automation. See [the full quick start](docs/quick-start.md)
for optional groups, updating an existing Mac, and private configuration.

The script is fetched from public `main`; review [bootstrap.sh](bootstrap.sh) or
replace `main` in the URL with a reviewed commit. The downloaded mise binary is
pinned and checksum-verified; Homebrew uses its official installer. Download the
script and pass `--plan` for a no-change outline. Rerunning fast-forwards its
reused checkout without discarding local changes.

## Setup options

```sh
cd ~/dev-machine
./setup plan mobile
./setup apply mobile
```

| Group | Installs/configures |
|---|---|
| `core` (default) | mise, Git/basic CLI tools, Node, Homebrew shell setup; first-run script also ensures Homebrew/CLT |
| `mobile` | Full Xcode/iOS runtime and stock iPhone, Android Studio/SDK/NDK/JDK and stock ARM64 AVD, Watchman, CocoaPods, pnpm, EAS CLI |
| `devices` | MiniSim, Expo Orbit, scrcpy |
| `slim` | SimSlim, avdslim, separate slim Android AVD; apply `mobile` first |
| `automation` | Maestro, Bun, Simfleet; Baguette on macOS 26+; use with `mobile` and `slim` for fleet workflows |
| `all` | Every group above, explicitly |
| `tools` | Project Node default only; no Mac machine provisioning |

Use `./setup plan GROUP` before `./setup apply GROUP`. With no arguments,
`./setup` previews `core`. The legacy names `macos` and `macos-mobile` map to
`core` and `mobile`. Neither previews nor first-run core setup run Expo checks.
Groups install packages and run their own prerequisite checks. They do not boot
devices, launch apps or start fleet services. Apple sign-in, passwords and license
review may require interaction. Routine mise package confirmations use `--yes`.

Command reference:

| Command | Purpose |
|---|---|
| `./setup` or `./setup plan GROUP` | Preview; no installation |
| `./setup apply GROUP` | Apply that group, reusing existing installations |
| `./setup doctor GROUP` | Check installed prerequisites for that group |
| `./setup check expo` | Fresh Expo project: verify CLI, build, launch and verify mounted UI on iOS + Android |
| `./setup check project /path/to/app` | Expo Doctor plus prerequisites for an existing app; no build/launch |
| `./setup requirements` | Hardware, tool versions, accounts, licenses and network prerequisites |
| `./setup --help` | Show supported commands |

For an existing public checkout, update without changing selected groups:

```sh
cd ~/dev-machine
git pull --ff-only
./setup plan mobile
```

Rerunning the first-run command also updates the checkout and applies core only.
It does not uninstall optional tools you installed previously.

Node 24, JDK 17, Android API 36/NDK 28.2 are starter defaults; project requirements
remain authoritative. Package requests track version series/latest, so this is
not an exact reproducible image. Complete Windows/Linux provisioning is outside
this baseline. Local iOS builds require macOS and full Xcode.

## Check separately with Expo

After `mobile` finishes, open a new Terminal, then:

```sh
cd ~/dev-machine
./setup check expo
```

This creates a fresh blank Expo app in a new cache directory, checks its installed
project-local CLI, boots/reuses the named stock iOS/Android devices, builds and
launches the app on both, waits for a React Native layout callback, and saves
screenshots. It passes only if **both platforms** succeed. It does not need the
old global `expo-cli` or the optional automation group.

The report, logs and sample app are retained under
`~/Library/Caches/dev-machine/expo-smoke-*`. Only the check's own Metro/foreground
commands and ADB reverse mappings are cleaned up. Devices and installed smoke
apps remain available. Existing app projects are not changed. See
[smoke-check options and evidence](docs/expo-smoke.md).

For the earlier, lighter Expo Doctor diagnostic on your existing project (install
its dependencies first):

```sh
./setup check project /absolute/path/to/your-app
```

That command does not build or launch. Neither kind of check runs automatically
during setup. [Mobile launch instructions](docs/mobile-workstation.md) cover
running your actual app after the workstation check.

`./setup doctor GROUP` checks only the selected group; its default is `core`.
For extra project-specific installation adapters:

```sh
./setup xcode plan 27.2.0
./setup xcode apply 27.2.0
./setup android plan
./setup android apply
```

## Private settings and runtime ownership

Colleagues need only this public repo. An optional private companion pins it as
a submodule; see [private companion](docs/private-companion.md). Keep credentials,
SSH keys, signing materials and keystores in your vault/vendor tools. The public
repo never fetches private settings, and setup does not export your home files.

Mise merges applicable user/system config: review `mise config` before applying.
The wrapper trusts its checkout only for the invocation. Missing global mise
runtime defaults are supplied by selected groups; existing choices are preserved.
Projects can override them. Review overlapping fnm/nvm/Volta/SDKMAN initialization.
Shell paths are managed through native mise dotfile profiles; open a new login
terminal after setup. Standard commands then work normally:

```sh
brew install --cask raycast
```

## Verification

Mock installer tests cover group routing, preview safety, fresh/repeated setup,
Xcode selection/runtime/device logic, Android stock/slim separation, failures and
Expo diagnostics and fresh-app smoke orchestration. Native mise tests check shell setup and public/private
config composition in temporary directories. See [handoff](docs/HANDOFF.md).
No clean-Mac installation or Expo app build/launch is claimed by these tests.

[Research and reuse](docs/research.md) records the existing solutions considered.
