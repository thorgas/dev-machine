# Dev Machine

A small, public developer-machine baseline with optional private configuration.
Designed first for an Apple Silicon Mac running React Native/Expo projects.
It uses existing mise, Homebrew, Xcodes and Android SDK tools; no custom package manager.

## Try it on another Mac

Paste one command into Terminal on an Apple Silicon Mac:

```sh
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/thorgas/dev-machine/main/bootstrap.sh)"
```

This **installs** the baseline: it reuses a compatible mise or downloads a pinned,
checksum-verified release, asks mise to install missing Apple Command Line Tools
(which include Git), installs the real Homebrew CLI if missing, then fetches this
repo and applies `macos-mobile`. No manual
Git, Homebrew, Node or Java installation is needed. It may ask for your Mac admin
password or vendor interaction. It does not silently accept Apple/Android licenses.
The bootstrap uses Homebrew's official installer and reuses an existing CLI.
Mise and Homebrew can both manage installed packages.

The initial script is fetched from public `main`; read
[bootstrap.sh](bootstrap.sh) first or replace `main` in the URL with a reviewed
commit. The binary checksum verifies the selected mise release, not this script.

For a no-change outline, download the script and pass `--plan`. Use the first-run
command above even when mise is installed: it also ensures Homebrew is available.
The Homebrew installer is fetched from the official `Homebrew/install` repository;
it is not covered by the pinned mise binary checksum.

To inspect an existing checkout rather than installing:

```sh
cd ~/dev-machine
./setup plan macos-mobile
./setup doctor
```

Profiles: `tools` installs the shared Node/Java defaults; `macos` also adds basic
CLI packages; `macos-mobile` also adds Watchman, aria2, Xcodes, Android Studio and
Android command-line tools. The Node 24 and Java 17 defaults are examples: each
project's required versions remain authoritative. Tool requests use version
series and packages track latest; this starter is not an exact reproducible image.

The `tools` profile can be tried from a POSIX shell on macOS/Linux. Android tasks
support both platforms. Windows and complete Linux provisioning are not tested
or implemented. Local iOS builds require macOS and full Xcode.

Mise merges applicable user/system configuration too: inspect `mise config`
from this directory before applying, especially on an existing machine.
The script temporarily trusts this checkout for its invocation; review the code
and use a reviewed commit. It never adds a permanent trusted root.

## Mobile workstation

The `macos-mobile` bootstrap now provisions full Xcode and an iOS Simulator,
Android SDK packages and stock/slim ARM64 AVDs, CocoaPods, and device-management
and automation tools. See [the full tool list and Expo launch steps](docs/mobile-workstation.md).
Apple sign-in, passwords and license review can require interaction. Existing
Xcode selection and devices are preserved; no device is booted automatically.

For project-specific Xcode versions or the standalone Android package adapter:

```sh
./setup xcode plan 27.2.0
./setup xcode apply 27.2.0
./setup android plan
./setup android apply
```

The standalone adapters do not replace the full workstation bootstrap. Project
SDK/NDK/runtime versions remain authoritative. Simulator/device app acceptance
must be performed on the target Mac after provisioning.

## Public and private separation

Colleagues need only this public repo. It contains no personal dotfiles or
credentials. Your private companion can include a pinned checkout of this repo
and add its own mise configuration, apps and dotfiles. See
[private companion design](docs/private-companion.md).

Neither repo should contain plaintext tokens, SSH keys, signing certificates,
keystores or downloaded third-party installers. Private Git is configuration
storage, not a credential vault. Use your existing password/secret manager and
vendor sign-in flows. This starter never reads or exports your home settings.

## Status and checks

```sh
bash tests/smoke.sh
bash tests/bootstrap.sh
bash -n bootstrap.sh setup scripts/doctor.sh tests/smoke.sh tests/bootstrap.sh
```

Tests use mocked installers to verify preview behavior, argument validation,
Xcode selection policy and SDK paths containing spaces. No actual installation,
iOS/Android build, simulator boot or second-Mac acceptance is claimed.
`doctor` checks command presence and simulator tooling, returns nonzero for
missing prerequisites, and does not change anything.

Worktree helpers, GUI app preferences, container-runtime changes and
hosted-provider adapters remain follow-up modules.
See [research and reuse](docs/research.md). This is an independently authored
starter; no third-party setup scripts were copied.

Runtime selection is scoped to the current mise project. After installation,
use `mise exec -- node --version` in this checkout, or activate mise in a shell
with `eval "$(mise activate zsh)"`. Review existing nvm/fnm/Volta initialization
before changing global runtime ownership. The macOS profile adds native mise activation blocks to zsh startup files for
future terminals. It does not remove older runtime managers; review overlapping
initialization before relying on global runtime selection. Open a new Terminal
after bootstrap so the activation takes effect.

Install/apply commands automatically accept mise package confirmations with `--yes`.
Administrator passwords, vendor sign-in, and license acceptance may still require interaction.

The macOS profile adds `~/.local/bin` to PATH in `~/.zshenv` before the
activation blocks run. Rerunning the first-run command fast-forwards its reused
checkout so published setup fixes take effect (local changes are not discarded).

To install another GUI app:

```sh
brew install --cask raycast
```

Homebrew shell setup is added to `~/.zprofile`. Open a new login terminal after
bootstrap. To also record an app in your global mise config, use
`mise --yes bootstrap packages use --global brew-cask:raycast`.
