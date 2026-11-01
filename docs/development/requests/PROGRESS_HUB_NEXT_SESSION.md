# 依頼：進捗画面「蝉Final 制作の地図（仮題）」を育てる（長時間の作業）

このファイルを読んだ Claude への依頼です。持ち主はしばらく席を外すので、**質問で止まらずに、下の順で進められるところまで進めてください**。迷ったら「元に戻せる方」「既存を壊さない方」を選び、判断は記録に残して最後に報告します。

## 0. 最初に読むもの（この順）

全体の把握は .md と JSON で行う。HTML・JS（`index.html`・`hub.js`・`hub.css`）は、全部を読むと時間がかかるので最初は読まなくてよい。**作業に必要になったら、必要な部分だけ見てよい**（例：5番の保存ボタンを作るときの `hub.js`）。

1. `AGENTS.md`（ルール。特に 2026-10-29〜31 の項目）
2. `HANDOFF.md` の冒頭の「最新」欄（進捗画面・v035・ゲームの方向性）
3. `docs/progress_hub/README.md`（**進捗画面の本体の説明**。画面の作り・データの持ち方・更新の仕方・まだ無いもの）
4. `docs/development/PROGRESS.json`（完了・一部完了・試作の**唯一の正**）
5. `docs/development/DEVELOPMENT_BACKLOG.md`（120案の番号・内容・完成条件）
6. `docs/development/WORK_ALLOCATION.md` の先頭数件（誰が何をしているか）
7. 参考：`docs/試作/制作の入口_しくみ解説.md`（最初の考え方。9ページ構成・プロのやり方）

画面を見たいときだけ `docs/progress_hub/screenshots/` の画像を見る。例：案042 は `index.html#item-042` で開くマス（「繰り返しと一回動作を分ける」、完了）。

## 1. 始める前の確認

- 作業場所は `~/cicada-final`（main）。`git pull` してから、新しいブランチ `claude/progress-hub-next` を作って作業する
- `~/cicada-preview` は古い PR のブランチの作業場所。**使わない・消さない**
- `git status` で他人の未コミットの変更があれば触らない

## 2. やること（上から順に。1つ終わるたびに commit）

| 順 | 内容 | できたの条件 |
|---|---|---|
| 1 | **データの点検**：`python3 docs/progress_hub/build_hub_data.py --check` が通るか。通らなければ作り直して原因を記録 | `--check` が終了コード0 |
| 2 | **「残り」と「前提」を埋める**：完了以外の案（一部・未着手）について、PROGRESS.json・段階記録（`OBSERVATION_STAGE*.md`）・BACKLOG から、今できている範囲・残り・前提を `hub_settings.json` に書く。**記録に無いことは書かず「未確認」** | 一部完了の28案すべてに「残り」がある |
| 3 | **画像の無い完了案に画像**：`docs/development/checks/` の確認画像から合うものを `item_media.json` に割り当てる。合う画像が無ければ無いまま（理由をメモ） | 割り当てた案の一覧を記録 |
| 4 | **記録の「自動」リンクの誤りを直す**：段階記録と案の対応を見直し、確かなものを `hub_settings.json` の `links` へ | 見直した段階の範囲を記録 |
| 5 | **選択・決定をファイルに書き出す**：今はブラウザの中（localStorage）だけ。「決めたことを保存」ボタンで JSON をダウンロードし、`docs/progress_hub/decisions/` に置けばスクリプトが読み込んで画面と依頼文に反映する仕組み | 書き出し → 置く → 作り直す → 反映、を確認 |
| 6 | 余力があれば：道のり（段階1〜35＋今後）を見る小さな画面、または README の「まだ無いもの」の残り | — |

## 3. 守ること

- 完了・一部完了は **PROGRESS.json だけ**に書く（画面側の都合で状態を変えない）。この依頼では PROGRESS.json の状態は**変えない**
- `hub_data.js`・`hub_records.js`・`thumbs/` は手で直さない。データを直したらスクリプトで作り直し、一緒に commit
- Godot・Blender・音には触らない（Codex の担当、音は保留中）。観察アプリも起動しない
- 確認は headless で（Chrome：`--headless=new --use-angle=swiftshader --enable-unsafe-swiftshader --hide-scrollbars --window-size=1440,900 --virtual-time-budget=15000 --screenshot=… "file://…/index.html"`）。画面サイズは 1440×900（MacBook）と 3008×1692（6K）
- 文書と返事は日本語

## 4. 終わったら（途中で止まっても同じ）

- `docs/progress_hub/README.md` の「確認したこと」「まだ無いもの」を更新
- `HANDOFF.md` の最新欄と `WORK_ALLOCATION.md` に、やったこと・残り・判断したことを短く
- commit して `git push`（ブランチ `claude/progress-hub-next`）。main への統合は持ち主が決めるので、PR を作るところまで
- 最後の報告：やったこと、スクリーンショット、持ち主が見て決めること
