# Expo mobile workstation

Read [requirements](requirements.md) for hardware, versions, accounts and licenses.

For the shortest install-to-launch walkthrough, start with [Quick start](quick-start.md).

Run the README's one-command bootstrap for **core only**. Then choose groups:

```sh
cd ~/dev-machine
./setup plan mobile
./setup apply mobile
# Optional, separately:
./setup apply devices
./setup apply slim
./setup apply automation
# Check a fresh app on both platforms, separately:
./setup check expo
# Optional existing-project diagnostic, after installing its dependencies:
./setup check project /path/to/app
```

| Group | Tools and behavior |
|---|---|
| `core` | Node 24, real Homebrew, Git/GitHub/search tools, zsh configuration |
| `mobile` | Xcodes/aria2, full stable Xcode if absent, CocoaPods, first-launch components, iOS runtime and stock iPhone; Studio, JDK 17, compile APIs 36/37, build-tools 36, NDK 28.2, ARM64 Google APIs image and stock AVD; pnpm and EAS CLI |
| `devices` | MiniSim for iOS/Android launch, Expo Orbit for Expo build installation, scrcpy for Android viewing |
| `slim` | SimSlim for iOS, avdslim for Android; separate `Dev_Machine_Slim_API_36`; requires `mobile` first |
| `automation` | Maestro, Bun, Simfleet; Baguette for Simfleet iOS streaming on macOS 26+ |

`all` is an explicit opt-in to every group. `./setup` defaults to previewing
`core`; applying core never starts mobile installers or an Expo check.
`./setup check expo` creates a fresh sample, verifies its installed Expo CLI,
builds/launches on both platforms and records runtime evidence. See
[smoke-check options](expo-smoke.md). The optional
`./setup check project PATH` runs Expo Doctor for an existing app without builds.
Run `./setup doctor GROUP` for a narrower prerequisite check.

An existing Xcode install is reused; a full-Xcode selection is preserved. If only
Command Line Tools are selected, the script selects an installed full Xcode.
Selected groups supply missing global mise defaults: core Node; mobile
Node/Java/pnpm/EAS; automation Java/Bun/Simfleet. Existing mise selections are preserved. Projects can override these.
Apple authentication/passwords and outstanding Android/Apple licenses need user
interaction. Downloads can take considerable time and disk space. Installation
errors stop bootstrap; rerun after resolving them. `--latest` Xcode requires a
macOS version supported by that release; use `./setup xcode apply VERSION` to
install an older project-compatible version before rerunning on an older OS.

No emulator, simulator or fleet server is started by bootstrap. Slim tools are
installed without changing existing devices. When the slim group is applied, its dedicated Android AVD is
tuned at creation; guest slimming happens when launched through avdslim/Simfleet.
Keep the stock devices for final compatibility checks. Slimming changes available
services; verify push, StoreKit, links, media and other capabilities your app uses.

## Run an app

Open a new Terminal after bootstrap. From the setup checkout:

```sh
./setup doctor mobile
./setup check expo
./setup check project /path/to/app
```

For an existing app, install its dependencies using its lockfile/package manager
and follow its documented environment/signing setup. From its project directory:

```sh
npx expo run:ios --device
npx expo run:android --device
```

Choose `Dev Machine iPhone` for iOS. For Android, open Studio (or MiniSim from the devices group) and boot
`Dev_Machine_API_36` before running the Android command. These commands create
native projects if missing, build/install the local app and start Metro. Run one
platform at a time; use the app's documented scripts if it customizes the workflow.
For an already installed development build, use `npx expo start --dev-client`
and press `i` or `a`. Expo Go-compatible projects can use `npx expo start` instead.
No store submission or paid cloud build is required for local simulator runs.

To try a separate throwaway app (do not run inside another app's repository):

```sh
npx create-expo-app@latest expo-workstation-check
cd expo-workstation-check
npx expo run:ios --device
# After the iOS check, stop Metro and boot the stock Android AVD, then:
npx expo run:android --device
```

## Device management and slim development

MiniSim and Expo Orbit are available in Applications. CLI examples:

```sh
simslim list
avdslim doctor
avdslim run Dev_Machine_Slim_API_36
maestro --help
```

For an iOS slim device, use SimSlim's clone workflow on a simulator you own, then
`simslim on CLONE_UDID`; leave `Dev Machine iPhone` stock. Simfleet is installed
but each app needs its real bundle IDs/schemes configured:

```sh
cd path/to/your-app
simfleet init
simfleet serve
```

Review the generated project config before using its lanes. Bootstrap does not
write app configs, install agent skills, add login services, or take ownership of
shared running devices. Baguette is skipped on macOS below 26; other local Expo
tools remain available there.

## Choices from the earlier research

Mise owns runtime selection; fnm/Volta/rbenv/SDKMAN are not added as overlapping
defaults. FBM is not required for provisioning. Real Homebrew is installed for
standard `brew` commands. Docker is optional for app-specific backend services;
this script neither installs nor removes it. Fastlane/Appium/idb and extra SDK/NDK
versions belong to projects that require them. Worktree helpers, hosted Macs,
Daytona/Scaleway adapters, and experimental mise-android are not prerequisites
for local Expo builds. Simfleet is the chosen coordination tool for parallel
mobile worktrees; it does not replace Git.

## Acceptance and sources

Provisioning is not app acceptance. On the target Mac, build and launch the same
app on the stock iOS and Android devices, confirm a visible screen and Metro
reload, then repeat on slim devices if wanted. `doctor` checks prerequisites and
device inventories; it cannot prove an app builds, authenticates, or runs.

- [Expo local development environment](https://docs.expo.dev/get-started/set-up-your-environment/)
- [Xcodes](https://github.com/XcodesOrg/xcodes)
- [Apple simulator components](https://developer.apple.com/documentation/xcode/downloading-and-installing-additional-xcode-components)
- [Google sdkmanager](https://developer.android.com/tools/sdkmanager) and [avdmanager](https://developer.android.com/tools/avdmanager)
- [Simfleet requirements](https://github.com/entropyconquers/simfleet)
- [SimSlim](https://github.com/MobAI-App/simslim) and [avdslim](https://github.com/kdbhalala/avdslim)
- [Maestro installation](https://docs.maestro.dev/maestro-cli/how-to-install-maestro-cli)
