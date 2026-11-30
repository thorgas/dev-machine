# Optional private companion

Use a separate private Git repository with this public repo pinned as a Git
submodule named `public`. Do not put private files in a public branch or rely
solely on `.gitignore` to protect them.

```text
private-repo/
  .gitmodules            # Only the public upstream URL
  public/                # Pinned public commit
  mise.toml              # include = ["public/mise.toml"]
  mise.macos-mobile.toml # include = ["public/mise.macos.toml", "public/mise.macos-mobile.toml"]
  dotfiles/              # Selected non-secret personal configuration
```

Clone the private companion with `git clone --recurse-submodules URL`. The private
config can add packages and dotfiles, but should not redefine public tasks unless
intentional. Preview from the private repo after reviewing and trusting its config:

```sh
mise trust
mise -E macos-mobile bootstrap --dry-run
mise --yes -E macos-mobile bootstrap
```

Private settings stay in the private repository; the public repo never fetches
it, executes its hooks, or needs private authentication. Update the public
submodule intentionally, review its diff, then commit the new pointer privately.
Keep credentials and signing materials outside both repositories.
