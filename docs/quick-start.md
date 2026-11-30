# Quick start

For an Apple Silicon Mac, new or already used for development. Existing tools are
reused where possible; project-specific version requirements still take priority.

See [requirements](requirements.md) for Apple download sign-in/2FA, admin access,
licenses, compatible tool versions, storage and network access. Local simulator
smoke runs do not need paid Apple membership or Expo/Google accounts.

## 1. Install or update core

Paste into Terminal:

```sh
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/thorgas/dev-machine/main/bootstrap.sh)"
```

This installs/reuses mise, Apple Command Line Tools/Git, Homebrew, Node and basic
CLI tools, and configures zsh. It updates the default checkout at `~/dev-machine`
and applies **core only**. It does not start Xcode/Android downloads, Expo Doctor
or any device. Open a **new Terminal** afterward. The checkout can be changed
with `DEV_MACHINE_DIR`; use that path instead in commands below.

For a checkout that already has working prerequisites, updating the scripts alone:

```sh
cd ~/dev-machine
git pull --ff-only
```

If Git stops because of local changes, preserve/review them before updating;
these instructions do not discard them. Updating or applying core does not remove
optional tools installed previously.

## 2. Choose groups

Each group has separate preview, apply and check operations:

```sh
cd ~/dev-machine
./setup plan mobile
./setup apply mobile
./setup doctor mobile
```

| Group | Choose it for | Dependency/order |
|---|---|---|
| `core` | Node, real Homebrew, Git/GitHub/search tools, shell setup | First-run default |
| `mobile` | Local Expo builds on iOS and Android: full Xcode/runtime, CocoaPods, Android Studio/SDK/NDK/JDK, stock devices, pnpm/EAS | After core |
| `devices` | MiniSim, Expo Orbit and scrcpy | Optional helpers; mobile supplies devices/SDKs |
| `slim` | SimSlim, avdslim and a separate slim Android AVD | Apply mobile first |
| `automation` | Maestro, Bun, Simfleet and supported Baguette | Use mobile + slim for full fleet workflows; Baguette needs macOS 26+ |
| `all` | Every workstation group | Explicit opt-in; runs dependencies in order |
| `tools` | Only the project Node default | No Mac machine provisioning |

Optional examples (run only the groups you want):

```sh
./setup plan devices
./setup apply devices
./setup plan slim
./setup apply slim
./setup plan automation
./setup apply automation
```

For everything explicitly: `./setup plan all`, then `./setup apply all`.
Without arguments, `./setup` previews core. `macos` and `macos-mobile` are aliases
for core and mobile. Native mise environments are listed in the
[private companion guide](private-companion.md); these aliases are setup-wrapper
names, not additional environment files.

Apple sign-in, administrator passwords and license review can require interaction.
Xcode, iOS runtimes and Android images are large downloads. On failure, resolve
the reported issue and rerun that group. No group boots devices or starts a fleet
server. Existing full-Xcode selection is preserved. Keep stock devices for final
compatibility checks; use slim devices separately for development.

## 3. Smoke-check a fresh Expo app on both platforms

Open a new Terminal after mobile setup:

```sh
cd ~/dev-machine
./setup check expo
```

This scaffolds a new blank app with dependencies in a fresh cache directory,
verifies the installed project-local Expo CLI, builds and launches it on iOS and
Android, and waits for its React Native view to lay out. Both platforms must pass.
Logs, `ios.png`, `android.png` and `report.json` are retained with the sample app.
The command can take time: it installs npm dependencies and performs native builds.
It does not run during setup and does not change your existing app projects.

Default devices are `Dev Machine iPhone` and `Dev_Machine_API_36` from mobile
setup. The check boots them if needed and leaves devices/apps available afterward;
it stops its own Metro and removes only its own ADB reverse mappings.
[Smoke-check details](expo-smoke.md) explain evidence and device overrides.

For a lighter existing-project check, install that app's dependencies using its
own package manager, then run:

```sh
./setup check project /absolute/path/to/your-app
```

This runs prerequisite checks and Expo Doctor, without generating native projects,
building or launching. For prerequisites alone: `./setup doctor mobile`.

## 4. Build and launch explicitly

From the app directory, following its own environment/configuration instructions:

```sh
cd /absolute/path/to/your-app
npx expo run:ios --device
```

Choose `Dev Machine iPhone` in the device selector. After checking iOS, stop that
Metro process. Boot `Dev_Machine_API_36` in Android Studio (or MiniSim from the
devices group), then:

```sh
npx expo run:android --device
```

These commands can generate native projects if absent, build/install the app and
start Metro. They are separate from the workstation smoke test and target your actual app. Verify a visible app
screen and Metro reload on both platforms. A successful Expo Doctor run alone
does not prove either build or launch.

For an already installed development build, use `npx expo start --dev-client`
and press `i` or `a`. Expo Go-compatible projects can use `npx expo start`.
See [mobile workstation details](mobile-workstation.md) for a disposable sample
app, slim-device workflows, tool decisions and version limitations.

## More options

- `./setup --help`: command overview.
- `./setup doctor core|mobile|devices|slim|automation|all`: group-specific checks.
- `./setup xcode plan|apply VERSION`: install a specific stable Xcode, e.g. `27.2.0`; this adapter does not select it automatically.
- `./setup android plan|apply`: standalone Android package adapter; this does not create AVDs or provision the full workstation.
- [Private companion](private-companion.md): private settings with a pinned public submodule. Use the private repo's native mise commands to apply private settings; public setup applies public configuration.

If a terminal cannot find `mise` or `brew` after an interrupted older setup, use
this temporary PATH and rerun step 1, then open a new Terminal:

```sh
export PATH="$HOME/.local/bin:/opt/homebrew/bin:/opt/homebrew/sbin:$PATH"
```
