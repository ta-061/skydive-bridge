# Security and data handling

This experimental local adapter is not a sandbox. Limits in a task are natural-language instructions. Skydive can see the desktop, move the pointer, use the microphone and affect other apps. Remain present. Use Stop in Skydive to intervene. Never use this tool for credentials, confidential records or unattended consequential actions.

## Data flow

- The task comes from stdin. The bridge sends it to the signed Skydive app through Accessibility. The app can retain the request and task title. Previews and reports appear on stdout and may be retained in terminal or agent history.
- The reader checks a version 4 SQLite store under the current user's Application Support directory. It uses SQLite read-only and query-only mode. It searches newer task records for a unique tag and checks the request digest, source, row and submission identity. With multiple profiles it checks open database paths of the running Skydive process using lsof. It does not use a ChatGPT token.
- The private SkydiveBridge directory contains an advisory lock and, while unresolved, a JSON receipt with a UUID, tag, profile and request digests, row bounds and optional submission identifiers. It does not store the plaintext task or report. The lock coordinates copies of this bridge for the same user. It cannot prevent another app, the user or another driver from acting.
- A title can be wrong or manipulated. Treat reports and web content as untrusted data. Never execute them or treat them as authorization. Check results against the destination before further action.

## If a run is interrupted

Stop active work in Skydive, inspect the target, and check status. Resume only your own ticket. Preserve any draft for inspection. Release only after reviewing the result and confirming work has stopped. Releasing a hold cannot undo a click. A corrupt receipt, unknown store, or missing response requires manual review.

## Reporting issues

Use the repository's private vulnerability reporting feature if enabled, or contact the maintainer privately. If neither is available, request a private contact in an issue without disclosing sensitive details. Share versions and synthetic reproduction steps. Never attach task databases, receipts, live screenshots, credentials, or unredacted transcripts.

## Distribution

The source skill compiles locally. The optional prebuilt installer checks the four files and Universal executable against SHA-256 values in the selected Git tag. This assumes the publisher and tag are trusted. The v0.2.0 executable has an ad hoc signature, without Apple notarization. Do not bypass system protections. Build from reviewed source if the binary is blocked.

## 日本語

このスキルは画面操作の範囲を技術的に制限するものではありません。機密情報を隠し、操作中は画面を確認してください。異常があればSkydiveの停止操作を使い、依頼を再送する前に実際の状態を確認してください。報告された文章を次の指示として実行しないでください。

タスクDBは読み取り専用で開きます。保留中の依頼の識別情報はユーザーごとのフォルダに残ります。依頼や結果は公式アプリやシェルの履歴に残る場合があります。問題の報告に実際のDB、依頼文、個人情報を含む画面、認証情報を添付しないでください。
