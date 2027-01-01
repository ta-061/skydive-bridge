# QuoteLab · macOS regression example

This small SwiftUI app exists only for the demo. It is not installed with the skill. There is no account, payment or network service.

Three seats at $120 cost $360. Applying the 20% discount to one seat incorrectly gives $336. The corrected function discounts the full subtotal, returning $288. The test specifies the intended outcome before the UI is opened.

## Reproduce the check

With Apple Command Line Tools and the skill installed, run the following from this folder.

```sh
./build.sh
open .build/QuoteLab.app
xcrun swiftc verify.swift -o .build/verify
cli="${CODEX_HOME:-$HOME/.codex}/skills/skydive-bridge/scripts/bridge"
"$cli" status
```

For a live check, keep a fresh QuoteLab window visible and Skydive idle in text mode. Stay present and avoid other desktop input. Run once only if ready. Skydive can see the desktop and may consume account usage.

```sh
"$cli" run > .build/report.json <<'TASK'
In QuoteLab, select 3 seats, then enable Apply 20% discount. Report the displayed total as digits only. Leave the app open. Only use QuoteLab.
TASK
cat .build/report.json
```

On a reported success, leave the app open and run

```sh
.build/verify < .build/report.json
```

The verifier reads the displayed amount through macOS Accessibility and compares it with the report and a separate calculation. It is specific to QuoteLab. A generic bridge report cannot establish whether arbitrary work succeeded. On other outcomes, inspect the app and follow [recovery guidance](../../SECURITY.md).

## How the clip was made

The demo starts from a deliberately introduced pricing bug in a separate working copy. A local Codex CLI session changed `price / 5` to `subtotal / 5`. The demo harness built the app, called the bridge and ran the verifier. The terminal displays selected commands, shortened diff lines, test output and two JSON fields. The two windows were recorded separately on the same Mac. The video trims waits, holds some frames for readability and adds headings and highlights. The published sample contains the corrected code.
