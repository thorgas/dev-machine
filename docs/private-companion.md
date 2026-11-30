# Optional private companion

Use a separate private Git repository with this public repo pinned as a Git
submodule named `public`. Do not put private files in a public branch or rely
solely on `.gitignore` to protect them.

```text
private-repo/
  .gitmodules            # Only the public upstream URL
  public/                # Pinned public commit
  mise.toml              # include = ["public/mise.toml"]
  mise.macos.toml        # include = ["public/mise.macos.toml"]
  mise.macos-mobile.toml # include = ["public/mise.macos-mobile.toml"]
  dotfiles/              # Selected non-secret personal configuration
```

Clone the private companion with `git clone --recurse-submodules URL`. The private
config can add packages and dotfiles, but should not redefine public tasks unless
intentional. Preview from the private repo after reviewing and trusting its config:

```sh
mise trust
mise -E macos bootstrap --dry-run
mise --yes -E macos bootstrap
# Optional mobile build environment:
mise -E macos,macos-mobile bootstrap --dry-run
mise --yes -E macos,macos-mobile bootstrap
```

Private settings stay in the private repository; the public repo never fetches
it, executes its hooks, or needs private authentication. Update the public
submodule intentionally, review its diff, then commit the new pointer privately.
Keep credentials and signing materials outside both repositories.

The private `mise.toml` must override the public root used by provisioning hooks:

```toml
[vars]
dev_machine_root = "{{ config_root }}/public"
```

Shell dotfiles live in direct `mise.shell*.toml` profiles and are applied by the
public hooks. They cannot be put into config includes. This keeps private
composition valid and shares the public shell settings without copying them.

Optional `mise.devices.toml`, `mise.slim.toml` and `mise.automation.toml` can each
include the matching public profile. Select those environments explicitly; apply
mobile before slim. `public/setup check expo` runs the separate fresh-app iOS/Android smoke test.
`public/setup check project /path/to/app` runs the existing-project diagnostic. No optional group runs on a core-only setup.
