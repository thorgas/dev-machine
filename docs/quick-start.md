# Quick start

For an Apple Silicon Mac, new or already used for development. Existing tools are
reused where possible; project-specific version requirements still take priority.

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

## 3. Check an existing Expo app

Install the app's dependencies with its own package manager/lockfile first. Open
a new Terminal after mobile setup, then:

```sh
cd ~/dev-machine
./setup check expo /absolute/path/to/your-app
```

This requires an Expo project with its Expo dependency installed. It checks mobile
prerequisites and runs `npx --yes expo-doctor@latest` in that project, downloading
the diagnostic CLI into npm's cache if needed. Failures return a nonzero status.
It does not install app dependencies, run fixes, generate native projects, build,
boot or launch. For prerequisites alone: `./setup doctor mobile`.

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
start Metro. They are separate from setup and diagnostics. Verify a visible app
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
