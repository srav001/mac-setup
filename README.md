# mac-setup

Sets up a Mac the way I use it. Safe to re-run.

```sh
git clone https://github.com/srav001/mac-setup.git ~/mac-setup
~/mac-setup/setup.sh
```

On first install, choose a separate signing password when prompted for the TinyMic Dev keychain. Do not reuse your Mac password.

Enter the administrator password once, sign in to GitHub in the browser when asked, and click **Change** on each file-type dialog. Progress goes to `setup.log`. An agent can watch it: see [AGENTS.md](AGENTS.md).

1. `1-tools.sh`: Command Line Tools, Homebrew and the `Brewfile` tools, OpenCode first.
2. `2-github.sh`: links the git config and SSH config, creates any missing SSH key for the personal and work GitHub accounts, and adds it to GitHub.
3. `3-repos.sh`: clones the Neovim config and [hush-macos](https://github.com/srav001/hush-macos), then runs its installer.
4. `4-agents.sh`: links the Claude Code and Codex instructions and settings, copies the basic Codex `config.toml` if none exists, and installs or updates Claude Code, Codex and OpenCode.
5. `5-rex-neovim.sh`: builds `~/Applications/Rex Neovim.app` and makes it the default app for text/code files. Each file opens in its own Rex session/window and is selected automatically when Remote Control is enabled (see `MANUAL.md`).
6. `6-macos.sh`: turns Spotlight indexing off, deletes its index, and sets the wallpaper.
7. `7-tinycast.sh`: installs Tinycast if missing and registers a per-user login job. It opens Tinycast in the background once per login, so you can still quit it.
8. `8-tinymic.sh`: installs [TinyMic](https://github.com/srav001/tiny-mic) on Apple silicon with macOS 26 or later. It exports the offline Nano model using the pinned engine and runs TinyMic’s installer. Existing installations and complete models are left alone. At login, TinyMic opens once in the background if the app is present and executable. Login never builds or installs it.

Files under `home/` are linked, not copied, so editing them on the Mac edits this repo. Commit those changes.

## File opening

Text, code, Markdown, JSON, logs and configuration files open in Neovim in Rex from Finder or a terminal file link. The launcher uses Rex's installed current-version CLI, clears inherited terminal targeting, and selects the new file's session by its returned ID. It does not depend on a terminal's `PATH` or default Rex session.

Images (including SVG), audio, video, PDFs, Office documents, archives, apps and other binary files keep their normal applications. The setup only claims text types, never generic `public.data`. Text extensions are resolved with text conformance: `.ts` selects TypeScript, not the MPEG transport-stream video type that shares that extension. Truly unknown/extensionless files are not blanket-assigned to an editor because macOS cannot distinguish arbitrary text from binary data by extension alone.

Preview the text-type changes without changing defaults:

```sh
swift launcher/text-defaults.swift --dry-run
```

## A new SSH key

To replace a key, delete it (`rm ~/.ssh/github_personal*` or `~/.ssh/github_work*`), remove the old key at github.com/settings/keys, and re-run `./setup.sh`. It creates a new key and adds it to the right account.

See [MANUAL.md](MANUAL.md) for what a script cannot do.

## Tinycast updates

Tinycast 0.17.0 is signed by its developer and notarized by Apple; it does not need to be self-signed or have quarantine removed. Check a future release before changing its security settings:

```sh
codesign -dv --verbose=2 /Applications/Tinycast.app
spctl --assess --type execute --verbose /Applications/Tinycast.app
```

Pin the installed Homebrew cask with `brew pin --cask tinycast`. To update it deliberately, run `brew unpin --cask tinycast`, `brew upgrade --cask tinycast`, then pin it again. A Homebrew pin does not stop Tinycast's own updater; disable automatic update checks in Tinycast settings too.

Older releases such as 0.11.19 were self-signed, rather than Apple-notarized. If a trusted release cannot open and you deliberately accept the risk, its developer's documented workaround is `xattr -dr com.apple.quarantine /Applications/Tinycast.app`. This removes macOS's quarantine protection; it does not sign the app or verify it is safe. Check the download and release details before using it.
