# Contributing

Run `./tests/run.sh` on macOS with Apple developer tools. The suite creates a temporary SQLite fixture and throwaway install. CI must never launch Skydive, use a live profile or request Accessibility permission. Run `./package.sh` and inspect the source archive before release.

For a new language, update Language.swift, the report format in Store.swift, the locale checks in tests, and the language guides. Keep the OK/NO protocol, exact user text and JSON codes stable. Record which Accessibility labels were observed, the app version and language. Mark proposed translations as unverified. Never match arbitrary text areas.

For an optional live test, use an isolated desktop with no sensitive windows. Confirm status, preview a Calculator example, then explicitly authorize one run. Compare the number on screen with the reported number. Record only the app version, language, test result and error code. Do not claim live support from offline fixtures alone.

Keep the upstream copyright notice and include license information for any new dependencies. Submit focused changes with reproduction steps and test results.

## Release checklist

1. Keep versions aligned in the CLI, installer, tag links, install guide and README files. Run the offline suite and build the QuoteLab example.
2. Run `./package.sh` on macOS. It compiles both slices, verifies them and produces one Universal CLI. A local build uses ad hoc signing by default. For a trusted distribution, set DEVELOPER_ID_APPLICATION to a valid signing identity and follow Apple's notarization process before preparing checksums.
3. Run `./tests/prebuilt.sh`. Review the exact files in `dist/SHA256SUMS`, then copy that file to `release.sha256`. The checksums refer to installed paths. Commit that manifest with the matching skill files and tag the commit. Never rebuild between hashing and upload.
4. Upload only the matching `dist/skydive-bridge-macos-universal` executable and reviewed demo assets to that release. Do not upload the entire output folder. Check the published installer in a temporary skills directory. No workflow automatically publishes releases.
