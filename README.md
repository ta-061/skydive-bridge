# Skydive Bridge

[日本語](docs/ja.md) · [简体中文](docs/zh.md) · [한국어](docs/ko.md) · [Español](docs/es.md)

Skydive Bridge lets Codex ask OpenAI Skydive to operate a Mac app and get a report back as JSON.

In Starhop, Skydive collected three stars, saved the score and exported a ZIP. Here, the interactive Codex CLI replays that recording, reads **300 points** back from the local server and checks the original ZIP.

![Prompt typed in the Codex CLI on the right, replay of the Skydive playtest on the left, then score and archive checks](.github/media/starhop-codex.gif)

[Codex CLI · build and replay · 43 s](https://github.com/ta-061/skydive-bridge/releases/download/v0.2.0/starhop-codex.mp4) · [Phone version](https://github.com/ta-061/skydive-bridge/releases/download/v0.2.0/starhop-codex-social.mp4) · [Original live run · 32 s](https://github.com/ta-061/skydive-bridge/releases/download/v0.2.0/starhop.mp4)

<details>
<summary>What ran in each recording?</summary>

The 43-second video starts with a prompt typed into Codex CLI. Codex adds a floating +100 effect and rebuilds the game. In a second session, it previews the original task with `bridge preview`, plays a recording of an earlier build and checks that run’s saved data. Playback uses a separate local video player. The GIF starts with the second prompt.

The 32-second video shows the original handoff via `bridge run`. Its terminal displays selected events from `codex exec --json`. This was the task in `play.txt`.

> In Starhop, click all 3 gold stars, then Save score. Read the score. Click View builds and Export ZIP once. Report the score and ZIP filename. Use only Starhop.

The game draws a larger pointer at the input position. The recordings trim waits and adjust typing and playback speed. The score went to Workers KV running locally under Wrangler. The app exported a ZIP on the Mac. Nothing was deployed.

Starhop, the display setup and the verification commands are specific to the demo. The skill only handles the handoff and report. A virtual display still shares the Mac’s input devices.

</details>

<details>
<summary>Try a reproducible example with QuoteLab</summary>

Codex fixes a discount bug. Skydive selects three seats and applies the discount without being told the expected price. A local check compares the screen, the report and the expected **$288**.

![Codex corrects a $336 quote, Skydive checks the rebuilt app, and the terminal verifies $288](.github/media/quotelab.gif)

[Reproduce the demo](examples/QuoteLab) · [English video](https://github.com/ta-061/skydive-bridge/releases/download/v0.2.0/quotelab-en.mp4) · [日本語動画](https://github.com/ta-061/skydive-bridge/releases/download/v0.2.0/quotelab-ja.mp4)

The clip uses a demo app with an intentional bug. Terminal output is condensed and wait times are shortened. QuoteLab and its verifier are separate from the skill.

</details>

**Experimental · MIT** · Independent macOS project. No affiliation with OpenAI. Skydive operates the visible desktop and uses your account.

## Install with one prompt

Paste this into a local Codex chat on macOS 26 or later.

> Install https://github.com/ta-061/skydive-bridge for my local Codex account using INSTALL.md. Keep existing skills. Check setup without launching Skydive or sending a task.

[Installation guide](INSTALL.md) · [Source skill on main](https://github.com/ta-061/skydive-bridge/tree/main/skills/skydive-bridge) · [Published release v0.2.0](https://github.com/ta-061/skydive-bridge/releases/tag/v0.2.0)

With Swift available, Codex can install the source from `main` for automatic quit and recovery. Without the compiler, the published v0.2.0 prebuilt option installs **five files** including a Universal CLI for Apple Silicon and Intel. It is ad hoc signed and has not been notarized. Neither route installs the example app, demo media, tests or a background service.

If you used the GitHub skill installer directly and the source launcher lost its executable bit, follow [the source install check](INSTALL.md#instructions-for-the-installing-agent).

## Try it safely

Open a new local Codex session. Try one of these requests.

> Use $skydive-bridge to check readiness only. Do not launch Skydive.

> Use $skydive-bridge to preview a request to calculate 246 + 137 in Calculator. Do not submit.

For live work, set up [Skydive in ChatGPT for Mac](https://help.openai.com/en/articles/20001745-using-skydive-on-mac-and-windows) first. The bridge checks the signed app in `~/.codex/skydive/` or inside `/Applications/ChatGPT.app`. The calling host needs macOS Accessibility permission. Check from the host you actually use. Skydive needs its own permissions and account access. Hide sensitive windows, check the microphone and stay present. This source version can reveal the text composer and normally quits the same idle Skydive process after its own matching report. Use `--keep-open` to keep it running. Opening it can start listening and consume usage.

> Use $skydive-bridge to open Calculator, add 246 and 137, and leave the result on screen. Use only Calculator.

The skill supports automatic selection when the user prefers Skydive. To express that preference across projects, optionally add “Use $skydive-bridge for authorized macOS GUI tasks. If a submission might already have happened, check its outcome before proceeding.” to your Codex instructions. The installer never edits them.

## Commands on main

To check which features are installed, run `scripts/bridge --help`. The updated CLI lists `--keep-open` and `finish ID --checked`.

Run `scripts/bridge` from the skill folder. Tasks are a single line of UTF-8 from stdin, up to 800 UTF-16 units. Use a literal heredoc as above. Use only one desktop driver at a time.

| Command | Effect |
| --- | --- |
| `status` | Check app signature, running state, host permission, compatible store, outstanding work and visible input. Does not launch the app. |
| `preview` | Print an unsent request with a sample marker. |
| `run` | Send once to an open app. Wait up to about 180 seconds for a matching title. |
| `run --launch` | Permit opening the app if closed. Add `--keep-open` to either run mode to skip automatic quit. |
| `resume ID` | Check a pending request without sending it again. |
| `finish ID --checked` | Settle an independently checked, terminal task in the same idle app. Never resends. |
| `release ID --reviewed` | Clear that local hold only after manually inspecting the result and confirming work stopped. This does not cancel anything. |

JSON commands return 0 on readiness, preview, reported success or release, and 2 when attention is needed. Build and OS errors may exit separately. Use `state`, `submission` and the optional `id`, not localized text, to drive recovery.

- **reported** means the recorded task claims success. Verify the outcome separately. For the example, check that Calculator shows 383. The CLI always sets `verified` to false.
- **pending / uncertain / review** mean work may have happened. Check `status`, use `resume` for your own pending ID, inspect the result and avoid replay. A crash just before Return may also leave a hold.
- **busy / draft / controls** mean you should check for another session, a draft or unsupported interface. Check `submission` too. If a draft remains, review it manually. Unknown focus or labels block submission.

Brief pointer movement can pause Skydive. Let it return to the same task. The bridge waits for quiet before submitting, can refocus the same unchanged composer, and polls the existing ticket through transient pauses. A live request covers routine startup and recovery within scope. The agent checks progress first and may continue only clearly unfinished, reversible work after confirming the original task ended. It never approves consent prompts or restarts an explicit stop.

For a matching report, `cleanup` describes the result. Only `quit` confirms exit. The process must match the dispatch PID and launch time, including when already running at dispatch. Another task, active input, a draft or an unverifiable session prevents shutdown. The bridge never force-quits. `status` and `preview` never quit. These changes apply to this source checkout. The previously published v0.2.0 binary still uses manual shutdown.

## Compatibility and privacy

Set `SKYDIVE_LANG` to `en`, `ja`, `zh`, `ko` or `es`. The default follows the first macOS preferred language with English fallback. Messages and the reporting instruction are translated. The original task text is preserved. Machine fields and the OK/NO markers stay fixed. Accessibility labels are matched separately across five candidate vocabularies. Localized labels may differ by release. **Tested on a Japanese-language Mac with English Skydive controls.** The other label sets are provisional.

The CLI uses macOS Accessibility and a read-only connection to the local Skydive task database. It depends on an undocumented schema (version 4), a unique active profile, and Skydive honoring a title format. Client changes can break this. No direct network calls, clipboard access or screenshot collection by the bridge. ChatGPT, Codex and Skydive may process and retain tasks and results. See [data handling and recovery](SECURITY.md).

## Development and removal

Run `./tests/run.sh` for offline tests and `./package.sh` to build a Universal binary and checksums in `dist/`. See [contributing](CONTRIBUTING.md). The [MIT license](LICENSE) includes attribution for the adapted [Wangnov task store](skills/skydive-bridge/NOTICE).

Before updating or removing, finish outstanding work and inspect any hold. Move the installed skill outside the skills directory and start a new chat. Reinstall from the new checkout to update. State lives separately under `~/Library/Application Support/SkydiveBridge/`. Do not discard it during recovery.
