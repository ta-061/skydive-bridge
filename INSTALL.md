# Install Skydive Bridge for a local Codex session

Paste this in Codex on your Mac.

> Install https://github.com/ta-061/skydive-bridge for my local Codex account using INSTALL.md. Keep existing skills. Check the installation without launching Skydive or sending any tasks.

## Instructions for the installing agent

1. Check macOS 26+ and the selected local Codex skills directory. Respect a user-specified location. The default is `${CODEX_HOME:-$HOME/.codex}/skills`. Check for an existing `skydive-bridge` there and in `~/.agents/skills`. Leave existing versions untouched. Do not install two copies or change AGENTS.md, shell profiles, macOS privacy permissions or user configuration.
2. Use the **source skill** when Swift is already available. Check `xcode-select -p` before `xcrun --find swiftc`. For automatic quit and recovery, use the Codex skill installer with the [source skill on main](https://github.com/ta-061/skydive-bridge/tree/main/skills/skydive-bridge). If unavailable, check out the same source in a temporary directory, inspect the script and run `./install.sh --source` there. If the user requests the [v0.2.0 release](https://github.com/ta-061/skydive-bridge/tree/v0.2.0/skills/skydive-bridge), use the tagged version instead. Do not put the repository itself in the skills folder.

   The Codex ZIP downloader can drop Unix executable bits. **Only for a new source install**, run the following from the installed skill folder before the version check. The guard excludes the prebuilt Mach-O binary and symlinks.

   ```sh
   if [ -f scripts/src/main.swift ] && [ -f scripts/bridge ] && [ ! -L scripts/bridge ] && [ ! -x scripts/bridge ]; then
       chmod u+x scripts/bridge
   fi
   ```


3. **Without Swift**, use the prebuilt path below. This installs the published v0.2.0 build, which still requires manual shutdown and lacks the new recovery options. Download and inspect the tagged installer before running it. Do not install Xcode, Git, Homebrew or other dependencies. A checksum mismatch, blocked executable or unavailable release is a stop condition. Do not disable Gatekeeper or remove quarantine attributes.
4. From the installed folder run `scripts/bridge --version`, `printf '%s\n' 'Check installation' | scripts/bridge preview` and `scripts/bridge status`. Both builds currently report version 0.2.0. For the updated source, check that `scripts/bridge --help` lists `--keep-open` and `finish ID --checked`. Expect a preview with submission none. Status can exit 2 when setup is incomplete. Report installation and readiness separately. Never run a live task during setup.
5. In the user's language, report the selected path and version. If installed is false, check the official ChatGPT desktop app and Skydive setup. If accessibility is false, tell the user which calling host needs Accessibility. The updated source can start the app and reveal a hidden composer during authorized live work. Leave active voice sessions alone. Leave pending work and drafts alone. Start a fresh Codex chat after installation.

## Minimal prebuilt install

For Apple Silicon and Intel Macs. The installer fetches four metadata and license files from the version tag and a single Universal CLI from the matching GitHub Release. It checks all five against the tag's manifest before executing the CLI. Review the script from a trusted source. The manifest protects against a mismatched download, not a compromised publisher.

```sh
work=$(mktemp -d)
curl -fLsS https://raw.githubusercontent.com/ta-061/skydive-bridge/v0.2.0/install.sh -o "$work/install.sh"
less "$work/install.sh"
bash "$work/install.sh" --prebuilt
```

The binary is ad hoc signed. It is not Developer ID signed or notarized. If your Mac blocks it, use the source path with Apple developer tools. The installer only checks the version and an offline preview. It opens no apps. Pass an absolute skills directory as the final argument to use an alternate destination.

## From a checkout

```sh
./install.sh --source
```

This path builds locally using the included Swift sources. No GitHub release download is needed. Use the [README](README.md) for usage, privacy and removal.
