# Expo mobile workstation

Run the README's one-command bootstrap. The `macos-mobile` environment installs:

| Area | Tools and behavior |
|---|---|
| JavaScript | Node 24, pnpm, Bun, project-local Expo CLI through `npx`, EAS CLI |
| iOS | Xcodes + aria2, full stable Xcode if absent, CocoaPods, first-launch components, an available iOS runtime and `Dev Machine iPhone` |
| Android | Studio, command-line tools, JDK 17, API 36/build-tools 36, NDK 28.2.13676358, platform-tools, emulator, ARM64 Google APIs image |
| Devices | MiniSim for iOS/Android launch; Expo Orbit for Expo build installation; scrcpy for Android viewing |
| Slim development | SimSlim for iOS, avdslim for Android; stock `Dev_Machine_API_36` and separate `Dev_Machine_Slim_API_36` |
| Automation | Maestro for UI flows; Simfleet for device/Metro/build coordination; Baguette for Simfleet iOS streaming on macOS 26+ |

An existing Xcode install is reused; a full-Xcode selection is preserved. If only
Command Line Tools are selected, the script selects an installed full Xcode.
Missing global mise defaults are supplied for Node, Java, pnpm, Bun, EAS and
Simfleet. Existing mise selections are preserved. Projects can override these.
Apple authentication/passwords and outstanding Android/Apple licenses need user
interaction. Downloads can take considerable time and disk space. Installation
errors stop bootstrap; rerun after resolving them. `--latest` Xcode requires a
macOS version supported by that release; use `./setup xcode apply VERSION` to
install an older project-compatible version before rerunning on an older OS.

No emulator, simulator or fleet server is started by bootstrap. Slim tools are
installed without changing existing devices. The dedicated slim Android AVD is
tuned at creation; guest slimming happens when launched through avdslim/Simfleet.
Keep the stock devices for final compatibility checks. Slimming changes available
services; verify push, StoreKit, links, media and other capabilities your app uses.

## Run an app

Open a new Terminal after bootstrap. From the setup checkout:

```sh
./setup doctor
```

For an existing app, install its dependencies using its lockfile/package manager
and follow its documented environment/signing setup. From its project directory:

```sh
npx expo run:ios --device
npx expo run:android --device
```

Choose `Dev Machine iPhone` for iOS. For Android, open MiniSim/Studio and boot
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
