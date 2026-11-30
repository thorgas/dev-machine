# Broader provisioning research

Searches on 2026-11-30 included generic workstation bootstrap, Mac setup,
configuration management, mobile development environments, and cross-platform
provisioning. They were not restricted to mise. Repository metadata and selected
READMEs were inspected; these projects were not installed or benchmarked.

| Project | Fit and decision |
|---|---|
| [Strap](https://github.com/MikeMcQuaid/strap) | Mature Mac bootstrap with Brewfile/dotfile conventions. Useful reference; its full machine policy is broader than this starter. MIT. |
| [thoughtbot/laptop](https://github.com/thoughtbot/laptop) | Repeatable developer setup with a local customization hook. Useful lifecycle reference; does not provide our entire mobile toolchain. MIT. |
| [zero.sh](https://github.com/zero-sh/zero.sh) | Simple inherited workspaces, Brewfiles and dotfiles. API's last push was 2023; reference rather than chosen foundation. MIT. |
| [Dotbot](https://github.com/anishathalye/dotbot) | Focused dotfile bootstrap; suitable if file deployment needs outgrow native mise. |
| [Installomator](https://github.com/Installomator/Installomator) | Mac app deployment, especially managed fleets; separate from language/SDK provisioning. |
| [Segment mobile-devtools](https://github.com/segment-integrations/mobile-devtools) | Particularly relevant Android/iOS/React Native environments, device commands and diagnostics. Requires Nix/Devbox; iOS still requires Mac/Xcode. Apache-2.0. Evaluate as a project-environment alternative, not a drop-in laptop configuration. |
| [devenv Android integration](https://devenv.sh/integrations/android/) | Declarative Android/React Native/Flutter environments using Nix. Strong candidate when cross-project isolation outweighs migration cost. Docs flag Android Studio AVD issues with immutable SDK paths. |
| [TechDufus dotfiles](https://github.com/TechDufus/dotfiles) | Native mise modules, profile separation, dry-run and checks. Architecture reference; Apache-2.0. |
| [eggplants/mb](https://github.com/eggplants/mb) | Compact native mise packages, files, apps and services. Configuration reference; MIT. |
| [mise-android](https://github.com/mnalmahmud/mise-android) | Direct SDK/NDK/image declarations. Experimental mise settings and shared emulator/platform-tools versions warrant a separate pilot. MIT. |
| [Cirrus image templates](https://github.com/cirruslabs/macos-image-templates) | Reusable base/Xcode/runner layers, cached Xcode installers and explicit Android toolchains. Image-building reference; avoid applying CI-only policies to laptops. |

Decision: use existing native mise bootstrap primitives, plus thin Xcodes and
Google SDK adapters. No need to introduce an additional provisioning framework.
Nix/Devbox remains a genuine alternative for per-project mobile isolation. The
private companion supplies personal choices without making the public baseline
dependent on private data. Preserve upstream licenses if code is copied later.

First-run correction: rechecked Strap and thoughtbot Laptop installers plus mise's
native Command Line Tools and `bootstrap --from` commands. Prerequisites belong in
the bootstrap flow. The entry script only installs/reuses mise; native mise owns
Apple tool installation, Git-backed checkout, and package application.
