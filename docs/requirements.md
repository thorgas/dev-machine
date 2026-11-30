# Workstation requirements

Researched 2026-12-01 for this repository's public/private setup and local fresh-app
Expo smoke check. This distinguishes installation access from accounts needed to
run an already-provisioned local simulator/emulator. It is not a store-release
checklist. `./setup requirements` prints this document.

## Accounts, authentication and permissions

| Requirement | Needed when | What to prepare |
|---|---|---|
| macOS user with administrator access | First Homebrew/Apple developer-tool installation, selecting Xcode, first-launch components | Run setup as your normal user; know the administrator password for sudo prompts. Routine package installs should not run as root. |
| Apple Account + access to its two-factor method | Xcodes downloads requiring Apple authentication, or installing Xcode through the Mac App Store | Be ready to sign in and enter a verification code. Xcodes authentication is separate from App Store/iCloud/Xcode Settings sign-in; already being signed into the Mac does not prove its CLI session works. Cached sessions can expire. |
| Apple developer agreement/download access | If Apple's developer portal requests registration or updated agreements | A free registration can supply developer-download access. Review requested agreements. No credentials or verification codes belong in the repository. |
| Paid Apple Developer Program | Distribution workflows such as TestFlight/App Store; not this simulator smoke check | Not a prerequisite for local iOS Simulator builds. Real-device signing/distribution is a separate workflow with its own account/team/certificate requirements. |
| Expo account/login | EAS/Expo hosted services and private artifact access, when used | Not required by this check's `expo run:ios`/`expo run:android` local compilation. `eas build --local` is a different workflow and does require Expo authentication. Installing EAS CLI alone is not logging in. |
| Google/Play Console account | Store publication, Play services that your actual app signs into | Not required to install the public Android SDK, create an AVD, or run this blank sample. A Google APIs image is not the same as requiring a Google login. |
| GitHub authentication | Cloning/updating the private companion or private dependencies | Public setup can be fetched anonymously. Private Git access must already work through your normal GitHub SSH/HTTPS credentials. |
| npm registry authentication | Private package dependencies | Not needed for the sample's public packages. An existing registry/proxy configuration still has to permit public downloads. |

Xcodes documents its Apple authentication and Keychain behavior in its
[README](https://github.com/XcodesOrg/xcodes). Apple's
[account overview](https://developer.apple.com/help/account/basics/about-your-developer-account/)
explains free registration and agreements, and
[Xcode resources](https://developer.apple.com/xcode/resources) distinguishes tool
access from paid membership. Expo documents
[local compilation](https://docs.expo.dev/guides/local-app-development/),
[local development builds without an Expo account](https://docs.expo.dev/develop/development-builds/introduction/),
and the separate authentication requirement for
[EAS local builds](https://docs.expo.dev/build-reference/local-builds/).
The script does not read passwords, verify Apple session cookies or assert that
any account is logged in. Those are conditional interactive installation steps.

## Hardware, OS, memory and storage

- This bootstrap supports an **Apple Silicon Mac (`arm64`)**. Run normal native Terminal; avoid a Rosetta shell for this setup.
- macOS must support the Xcode release being installed/selected. Apple's current matrix lists Xcode 27.2 as requiring macOS 26.6+. This is a version-specific example, not a timeless minimum. `xcodes --latest` may select a newer release; check [Apple's compatibility table](https://developer.apple.com/xcode/system-requirements/) before installing on an older OS.
- Google lists 16 GB RAM for Studio plus Emulator and recommends 32 GB. For this combined Xcode/Android workflow, 32 GB is a practical target; close unused heavy tools on smaller Macs. [Android requirements](https://developer.android.com/studio/install).
- Google's Android-only disk figures do not cover Xcode, iOS runtimes, archives, native build outputs and retained smoke projects. **Our planning recommendation is 80–100 GB free before a fresh combined installation**, not a vendor minimum or a scripted hard gate. Existing installations may need less; repeated SDK/runtime/sample installs use more. Check `df -h` and review retained sample directories.
- The Android Emulator must have usable hardware acceleration and an ARM64 image. On macOS this uses Apple's Hypervisor.Framework; check `emulator -accel-check`. Hosted/virtual Macs must support the required virtualization themselves. A provider offering macOS does not prove Android emulation works. [Google acceleration guidance](https://developer.android.com/studio/run/emulator-acceleration).
- Use a normal logged-in desktop session for interactive setup, Simulator/Android windows and permission prompts. Local Network/firewall prompts must allow the sample, Simulator/Terminal/Node tooling to communicate where macOS asks. This smoke check does not require granting unrelated Accessibility or Screen Recording permissions.

## Software and licenses

| Area | Requirement | How setup/check handles it |
|---|---|---|
| Bootstrap | System Bash/curl, writable home/checkout/cache directories, supported native Mac | First-run installs checksum-verified mise, missing CLT/Git, real Homebrew and core tools. |
| Node/Expo CLI | Current SDK 58: Node >=22.13.x; this repo supplies Node 24. Expo CLI is included in the sample's installed `expo` package. | Fresh scaffold installs dependencies; check invokes that local CLI and records its version. No global legacy `expo-cli` required. |
| Full Xcode | SDK 58 documentation requires Xcode >=26.4; active selection must point to a complete supported Xcode | Mobile setup installs Xcode when absent, selects it if only CLT was selected, and completes first launch. Existing full selection is preserved and may need updating for a newer SDK. |
| Apple licenses/components | Xcode license accepted; required first-launch components installed | Review outstanding license prompts during mobile setup. Smoke preflight runs `xcodebuild -checkFirstLaunchStatus`; it does not accept licenses. |
| iOS runtime/device | Compatible, available iOS runtime and a simulator that can run the app's deployment target (SDK 58: iOS 16.4+) | Mobile creates `Dev Machine iPhone`; check selects it by exact name/UDID and boots it if needed. Other named/busy devices are not chosen arbitrarily. |
| CocoaPods/Ruby | Working `pod` executable and the Ruby/dependencies needed by that installation | Mobile installs CocoaPods through Homebrew; check runs `pod --version`. Existing RVM/rbenv/PATH overrides can still interfere. App Gemfile pins remain authoritative. [CocoaPods guidance](https://guides.cocoapods.org/using/getting-started.html). |
| JDK | This repo's Android baseline is JDK 17; JAVA_HOME and command-line Java must agree with the app's Gradle/AGP requirements | Mise supplies Java for mobile. Check runs `java -version`; the actual Gradle build is the compatibility gate. [Android JDK guidance](https://developer.android.com/build/jdks). |
| Android SDK | Command-line tools, platform-tools/ADB, emulator, API 36 stock runtime, compile platforms 36 and 37, build-tools/NDK required by the app | Current SDK 58 compiles against API 37 and targets 36. Mobile explicitly includes compile platform 37 while retaining the API 36 stock emulator. Additional exact native dependencies may be downloaded by Gradle. |
| Android licenses | Accepted licenses for required SDK packages/images and any additional build dependencies | Mobile runs interactive `sdkmanager --licenses`; review and accept only agreements you intend to use. Check/build does not pipe unconditional yes into licenses. |
| Android environment/device | ANDROID_HOME/SDK paths valid, ADB works, named ARM64 Google APIs AVD exists and can boot | Default `Dev_Machine_API_36`; existing matching emulator is reused, otherwise booted on a free port. No physical phone, USB debugging or Play login required. |
| Local networking | Free loopback ports for Metro and readiness; ADB reverse permitted on the selected emulator | Check allocates ports and removes only its mappings. Existing conflicting mappings fail instead of being overwritten. |

Version snapshot: the real scaffold validated here installed Expo `~58.1.0`,
CLI `58.1.22`. The SDK 58 reference lists React Native 0.88, Node 22.13 minimum,
Xcode 26.4 minimum, Android compile SDK 37/target 36 and iOS 16.4 minimum.
[Expo's versioned matrix](https://docs.expo.dev/versions/v58.0.0/).
The fresh template tracks latest, so recheck that matrix as Expo changes.

## Network and workspace access

Public HTTPS download access must work for GitHub/releases, Homebrew metadata and
bottles, Apple's tools/runtime servers, npm, Google's Android SDK and Maven
repositories, Maven Central, Gradle distributions, CocoaPods/CDN and any Git-hosted
native dependencies the generated app resolves. This is a service checklist, not
a fixed firewall-host allowlist: redirects/CDNs and dependencies vary. Corporate
proxies, VPNs and TLS inspection must be configured for shell, Node and Java;
setup does not bypass TLS verification or an organization's access policy.

The user must be able to write the selected output directory, npm/Gradle/CocoaPods
caches and native build directories. Each smoke run installs a new sample and
retains its app/dependencies/logs. `--output` requires a new path; it never replaces
an existing project directory. Allow local callback/Metro traffic and target ADB
forwarding. No remote tunnel, public inbound port, physical devices, paid build
minutes, store credentials or application/backend secrets are required by the
blank sample.

## Optional groups

Core + mobile are sufficient for the smoke check. MiniSim/Orbit/scrcpy, slim tools,
Maestro/Simfleet/Bun and Baguette are optional workflows; they are not required to
prove the fresh app runs. Baguette is installed only on macOS 26+; Orbit's cask
requires macOS 14+. External taps may compile Go sources, adding time/disk needs.
Docker, Android Studio Google login, Expo cloud login and a private repo are not
universal prerequisites. Actual work apps may add secrets, backend services,
signing, private registries or other version requirements beyond this sample.

## Ready-to-run sequence

```sh
./setup requirements
./setup plan mobile
./setup apply mobile
# Open a new Terminal after setup, then:
./setup doctor mobile
./setup check expo
```

The smoke report records Node, architecture, RAM/free-disk information, Expo
SDK/CLI, per-platform status, device IDs and screenshots. Those machine checks
are not account-authentication tests. A simulator/emulator sample pass establishes
that sample's local build/launch path; it does not establish work-app acceptance,
physical-device signing, store delivery or all optional automation behavior.
