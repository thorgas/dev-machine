# Expo workstation smoke check

Review [requirements](requirements.md), including Apple download authentication,
licenses and version compatibility. `./setup requirements` prints the checklist.

After applying core/mobile and opening a new Terminal:

```sh
cd ~/dev-machine
./setup check expo
```

This is an explicit end-to-end workstation check. It does not run as part of setup.
It creates its own fresh sample; it does not accept or modify an existing app path.
For the private companion, run `public/setup check expo` instead.

## What must pass

1. Node/npm/npx, Java, CocoaPods, full Xcode, ADB and emulator tools work; the named stock iOS simulator/Android AVD exist.
2. `create-expo-app` creates a fresh blank project and installs its dependencies.
3. The sample's **installed project-local Expo CLI** exists and returns a version. Modern Expo CLI comes with `expo`; no global legacy `expo-cli` is required.
4. A dedicated Metro server starts on an unused port.
5. The iOS app builds, installs and launches on the selected simulator, then its React Native root view reports a layout callback to this run's local readiness server.
6. The Android app builds, installs and launches on the selected AVD, reports the same platform-specific callback, and has a running app process.
7. Both platform screenshots are captured as PNG files.

The sample displays **Workstation smoke ready** and the platform name. Readiness
includes a per-run token so a previous app/run cannot satisfy this run. An app
installation, process launch, Metro response or successful build alone does not
pass the check. Both platform statuses must pass; a failure returns a nonzero
exit status. An iOS failure still allows the Android check to report its result.
This verifies sample UI layout, not every capability or any existing app's logic.
Inspect the screenshots for the sample screen when reviewing target-Mac evidence.

Native builds may download Gradle/Maven, npm or CocoaPods dependencies and can take
considerable time and disk space. The template tracks the current Expo release;
its requirements can exceed an older Xcode/macOS installation. Build logs retain
those failures. Each native build has a 45-minute timeout; boot/layout waits are
bounded too. Local Simulator/emulator builds need no store submission or cloud
build service.

## Device and output options

```sh
./setup check expo --help
./setup check expo --ios-device SIMULATOR_UDID --android-avd My_Stock_AVD
./setup check expo --output "$HOME/expo-workstation-evidence"
```

`--output` must name a **new directory** whose parent exists; an existing directory
is rejected. The default is a unique directory under
`~/Library/Caches/dev-machine/expo-smoke-*`.

The default iOS target is exactly `Dev Machine iPhone`; `--ios-device` can specify
an exact name or UDID. Ambiguous/missing matches fail rather than picking another
device. Available IDs can be found with `xcrun simctl list devices available`.
The default Android AVD is `Dev_Machine_API_36`; list names with
`emulator -list-avds`. A matching running emulator is reused. Otherwise the check
starts that AVD on an unused emulator port; physical phones and unrelated running
AVDs are not selected. Use stock devices you are not actively testing elsewhere.

Devices are booted if needed and left booted. The fresh sample uses a unique
bundle/package ID. It remains installed for inspection; the sample project and
its dependencies remain in the output directory. Review/remove retained evidence
manually when no longer needed.

The check stops its own Metro/unfinished foreground commands and removes only its
own ADB reverse mappings, including after failure/interruption. It does not stop
other Metro servers, shut down devices, reset AVDs, erase simulator data, remove
other apps, or stop the ADB server. Metro stops when the check ends: the rendered
sample stays available, but reload/hot refresh requires restarting Metro from the
retained sample project with `npx expo start --localhost --port PORT`, using
`network.metroPort` from `report.json`. No fleet servers or automation group are required.

## Evidence

The output path is printed when the check starts and finishes. It contains:

- `report.json`: overall/per-platform status, CLI version, device IDs, timestamps, failure details and screenshot paths.
- `ios.png` and `android.png`: captured only after that platform's app-layout readiness check.
- Numbered command logs, including scaffold/native-build/Metro output.
- `app/`: the fresh sample, its native projects and installed dependencies.

A failed run can have partial evidence. Do not treat a single platform's screenshot
or a build log as success for both. The automated repository regression suite mocks
builds/devices and tests the real loopback transport/process adapter; it is not a
record of an actual target-Mac native build or app run.

## Existing-project diagnostic

The previous diagnostic is available separately:

```sh
./setup check project /absolute/path/to/your-app
```

Install that app's dependencies first. This checks prerequisites and invokes
Expo Doctor in that app, downloading the diagnostic CLI if needed. It does not
scaffold, prebuild, build, boot or launch. See [Expo CLI](https://docs.expo.dev/more/expo-cli/),
[create-expo-app](https://docs.expo.dev/more/create-expo/), and
[Expo Doctor](https://docs.expo.dev/develop/tools/#expo-doctor).
