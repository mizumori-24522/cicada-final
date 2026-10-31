# 蝉Final 制作の地図（仮題）— 進捗画面の最初の雛型

2026-10-31、Claude Code（クラウド）が `docs/development/requests/PROGRESS_HUB_CLOUD.md` の依頼で作成。
**名前は未決定**。「蝉Final 制作の地図」は仮題で、候補5つは画面の「名前の候補」と `hub_settings.json` にある。

## 開き方

Finderで **`docs/progress_hub/index.html`** をダブルクリック（ブラウザで開く）。サーバーは不要。

```bash
open ~/cicada-final/docs/progress_hub/index.html
```

画像はリポジトリ内の `docs/development/checks/` を相対パスで読むので、リポジトリ全体を取り込んだ状態で開く。
ネット接続も不要（外部のフォントやライブラリは使っていない）。

## 画面の中身

| 画面 | できること |
|---|---|
| 入口 | いまの状態、持ち主の確認待ち、次に優先したいもの、できたもの（v035の画像）、120案の地図（12区分×10案のマス）、番号の見分け方、最近のgit記録 |
| 120案 | 番号・言葉で検索、状態・区分で絞り込み、☆で優先したい案を選ぶ。押すと右に詳細（完成条件・今できている範囲・残り・前提・記録と画像・状態の根拠） |
| 依頼にする | 選んだ案の順番を入れ替え、AIへの依頼文を作ってコピー |
| 記録と画像 | 第1〜35段階の記録と試作メモを、最初の画像つきで一覧 |
| 名前の候補 | 5候補の一覧。「試しに表示」はこのブラウザでの見え方だけ変わる |

状態は文字と印の両方で区別する：✓完了／½一部できた／▶作業中／◆確認待ち／Ⅱ保留／○未着手／？未分類・要確認。
「完了件数÷120」の完成率は出さない。採用の可否（101以降・試作）と実装の完了は別に表示する。

## データの持ち方（二重管理しない）

```text
docs/development/PROGRESS.json ─┐  完了・一部完了・試作・次の候補（唯一の正）
DEVELOPMENT_BACKLOG.md ─────────┤  120案の番号・内容・完成条件
docs/development/*.md ──────────┤  段階記録の見出し・最初の画像・本文中の案番号
hub_settings.json ──────────────┘  画面だけの補足（仮題・作業中・保留・前提・追加リンク）
        │  python3 docs/progress_hub/build_hub_data.py
        ▼
hub_data.js（自動生成。手で編集しない）→ index.html が読む
```

- 完了・一部完了は **PROGRESS.json だけ** に書く。`hub_settings.json` には書かない。
- `hub_settings.json` の「作業中」「保留」に、PROGRESS.json で完了・一部の番号が入っていると、スクリプトはエラーで止まる（終わった案の消し忘れ防止）。
- 状態の決め方：completed→完了、partial→一部、作業中・保留は hub_settings、experiments で採用「未決定」→確認待ち、それ以外は100までが未着手（PROGRESS.json の other_items）、101以降は未分類・要確認。
- 「記録と画像」の関連づけは、記録の本文に出てくる番号を自動で拾っている。取りこぼし・誤りがあり得るので、確かなものは `hub_settings.json` の `links` に足す。

## 更新の仕方（Codex・Claude共通）

1. いつも通り `docs/development/PROGRESS.json`（必要なら `hub_settings.json`）を更新する
2. `python3 docs/progress_hub/build_hub_data.py` を実行する（Python 3 の標準機能だけで動く）
3. `hub_data.js` も一緒に commit する
4. ブラウザで index.html を再読込する

作業を始めた案を「作業中」にしたいときは `hub_settings.json` の `in_progress.items` に `"番号": "メモ"` を足し、終わったら PROGRESS.json へ移して消す。
名前が決まったら `title` を書き換え、`title_is_provisional` を `false` にして再生成する。

## ブラウザでの選択はどこに残るか

- ☆の選択・順番・明暗・「試しに表示」の名前は、**このブラウザの localStorage だけ** に残る。再読込しても消えないが、別のブラウザ・別のMac・GitHub・PROGRESS.json には反映されない。
- ☆を付けても進捗の記録は変わらない。AIへ伝えるときは「依頼にする」の依頼文をコピーして送る。
- プライベートウィンドウやサイトデータ削除では選択が消えることがある。

## 確認したこと（2026-10-31、クラウドのChromium＋Playwright）

- `file://` で直接開いて表示。JavaScriptのエラーなし、画像の読み込み切れなし
- 入口の地図→詳細、検索「風」で11件、☆の選択→依頼文の生成、再読込後も選択3件が残る
- 黒（既定）と明るい表示、幅390pxのスマホ幅で横のはみ出しなし
- スクリーンショット：`screenshots/01_home_dark.png`〜`06_phone.png`

Macの実機のSafari／Chromeでは未確認。クリップボードへのコピーは、ブラウザの設定で拒否された場合に選択コピーへ切り替える。

## まだ無いもの（次の候補）

- 元の試作にあった9画面のうち、道のり・作るもの×工程・ゲームの設計・資料・AIと引き継ぎ・用語集
- 「残り」の具体的な文章（いまは部分完了の範囲メモから読む形）と、前提の網羅
- 3Dの蝉の表示（試作の model-viewer）
- 選択をファイルへ書き出して共有する仕組み（いまはコピーした依頼文で伝える）
