# Skydive Bridge 日本語ガイド

[English](../README.md) · [简体中文](zh.md) · [한국어](ko.md) · [Español](es.md)

Skydive Bridgeは、CodexからMacのSkydiveに画面操作を依頼し、結果をJSONで受け取れる非公式のスキルです。

右のCodex CLIに依頼文を入力すると、左でSkydiveがゲームを操作したときの録画が再生されます。続けてCodexが当時の保存先から**300点**を読み出し、書き出したZIPにエラーがないかを検査します。

![右のCodex CLIに依頼文を入力し、左でSkydiveのプレイ録画を再生した後、スコアとZIPを確認する様子](../.github/media/starhop-codex.gif)

[対話型Codexでのビルドと録画の再生（43秒）](https://github.com/ta-061/skydive-bridge/releases/download/v0.2.0/starhop-codex.mp4) · [スマホ向け縦版](https://github.com/ta-061/skydive-bridge/releases/download/v0.2.0/starhop-codex-social.mp4) · [Skydiveに操作を依頼したときの実演（32秒）](https://github.com/ta-061/skydive-bridge/releases/download/v0.2.0/starhop.mp4)

<details>
<summary>2本の映像の違いと撮影方法</summary>

43秒版は、Macの仮想ディスプレイで対話型のCodex CLIを起動するところから始まります。最初の依頼で、Codexがゲームに「+100」が浮かぶ演出を追加し、ビルドします。次のセッションでは、`bridge preview` で依頼内容を確認し、以前のビルドで成功したプレイテストの録画を再生します。保存結果とZIPはその場で再検査しました。GIFは2つ目の依頼から始まります。

32秒版は、実際にCodexが `bridge run` でSkydiveに以下の依頼を送ったときの記録です。こちらのターミナルは `codex exec --json` の出力を抜粋して表示しています。

> In Starhop, click all 3 gold stars, then Save score. Read the score. Click View builds and Export ZIP once. Report the score and ZIP filename. Use only Starhop.

ゲームは入力位置に合わせて大きなカーソルを表示します。映像は待ち時間を短縮し、文字入力と再生の速度を調整しました。再生には撮影用のローカルプレーヤーを使用しています。

スコアはWranglerでローカル実行したCloudflare WorkersのKVに保存しました。ZIPもMac内に書き出し、外部へのデプロイは行っていません。ゲームや検証処理、撮影環境はスキルに含まれません。仮想ディスプレイでもマウスやキーボードはMac本体と共有します。

</details>

<details>
<summary>手元で試せる別の例を見る（見積もりアプリの割引計算）</summary>

![Codexが割引計算を修正し、Skydiveが操作した画面の金額とテストの期待値が一致する様子](../.github/media/quotelab-ja.gif)

[日本語動画](https://github.com/ta-061/skydive-bridge/releases/download/v0.2.0/quotelab-ja.mp4) · [サンプルのコードと再現手順](../examples/QuoteLab)

デモでは、見積もりアプリに意図的に入れた不具合をCodexが修正します。Skydiveには正解を伝えず、3席を選び20％割引を適用するように依頼しました。最後にサンプル用の検証コードが、画面から直接取得した金額、Skydiveの回答、期待値がすべて288ドルで一致するかを確認します。映像では待ち時間を短縮し、ターミナルの出力を抜粋しています。

</details>

## Codexに一度頼むだけで導入

macOS 26以降のローカルCodexで、以下の文を貼り付けてください。

> https://github.com/ta-061/skydive-bridge の INSTALL.md に従って、このMacのCodexに導入してください。既存のスキルは上書きせず、Skydiveの起動やタスクの送信はせずに動作確認してください。

Swiftが使える場合は[スキル本体](https://github.com/ta-061/skydive-bridge/tree/v0.2.0/skills/skydive-bridge)を直接導入します。開発ツールがない場合は、Apple SiliconとIntelの両方で動くビルド済みCLIを含む5ファイルだけを導入できます。ビルド済み版はアドホック署名で、Appleの公証は受けていません。macOSが実行を止めた場合は、開発ツールを使うソース版を選んでください。

どちらもデモ、テスト、紹介動画、常駐ソフトは入りません。[手動で導入する手順](../INSTALL.md)もあります。

GitHubのスキルフォルダを直接指定した場合、展開時に起動スクリプトの実行権限が外れることがあります。[導入ガイド](../INSTALL.md)では、新規導入したソース版だけを対象に、この点を確認してから動作検証します。

## 使い方

新しいCodexの会話で、まず次のように依頼します。

> $skydive-bridge で利用できる状態か確認してください。アプリは起動しないでください。

実行には[公式のSkydive初期設定](https://help.openai.com/en/articles/20001745-using-skydive-on-mac-and-windows)と、実行元のアクセシビリティ権限が必要です。機密情報を画面から隠し、マイクの状態を確認して入力欄を開きます。操作中は画面を確認してください。起動すると利用枠を消費する場合があります。終了は手動です。

> $skydive-bridge で電卓を開き、246 + 137 を計算してください。電卓だけを操作し、結果を画面に残してください。

普段から使う場合は、任意でAGENTS.mdに「許可されたMacのGUI操作には $skydive-bridge を優先する。送信済みの可能性があれば、結果を確認するまで再実行しない」と追記できます。インストーラは設定を書き換えません。

## 結果を確認する

スキルのフォルダから `scripts/bridge` に以下の引数を渡します。依頼は標準入力からUTF-8の1行で指定します。上限はUTF-16換算で800単位です。

| 引数 | 動作 |
| --- | --- |
| `status` | 起動せずに署名、権限、タスクDB、保留中の依頼、入力欄を確認 |
| `preview` | 送信予定の文面を表示 |
| `run` | 起動中のSkydiveに1回だけ送信し、約90秒待機 |
| `run --launch` | 閉じている場合は起動も許可 |
| `resume ID` | 保留中の依頼を再送せずに照会 |
| `release ID --reviewed` | 操作が止まったことと結果を人が確認した後に保留だけを解除。操作のキャンセルは不可 |

`reported` はSkydiveから完了報告を受け取った状態です。上の例では電卓に383が表示されたかを別途確認します。`pending`、`uncertain`、`review` では実行済みの可能性があります。他の手段への切り替えや再送を避け、まず自分の依頼IDで照会してください。

本ツールはSkydiveの非公開のDB形式と画面のラベルに依存します。日本語を含む5言語のメッセージと報告指示に対応していますが、実際の送信を確認したのは、日本語設定のMacでSkydiveが英語の操作名を返す環境です。ほかの言語の画面ラベルは未検証です。認識できない場合は送信を止めます。依頼や結果が公式アプリに残ることがあります。詳細は[データの扱い](../SECURITY.md)をご覧ください。

削除や更新の前に、保留中の依頼を確認してください。導入したスキルのフォルダをスキル検索先の外へ移動し、新しい会話を開きます。更新する場合は新版から再度インストールします。
