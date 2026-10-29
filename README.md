# 蝉Final（cicada-final）

**レビュー用の最新：観察v016**（`codex/observation-stage16`、main未統合）。`godot/observation/木々の配置を観察する.command` で木を選び、幹・枝葉・落葉を確認できます。[第16段階の変更点と追加手順](docs/development/OBSERVATION_STAGE16.md)。以下のv015はmain側の保存済み版です。

**最新は観察 v015です。** Finderで `godot/observation/風のゆらぎを観察する.command` をダブルクリック。
Gで草・Lで枝葉へ寄り、詳細欄の「ひと吹き試す」で風の強まりを確認。落ち葉にも同じ風が届き、Spaceで一緒に停止・再開します。
[最初の案内](docs/development/START_HERE.md)、[第15段階のGIFと検証](docs/development/OBSERVATION_STAGE15.md)、[引き継ぎ](HANDOFF.md)。音素材と第16段階の木の複数配置は相談待ちです。


蝉（アブラゼミ）の最期を描く PC ゲームの制作リポジトリ。タイトルは「セミファイナル」＝仰向けで死んだふりをして、近づくと暴れる蝉との掛け言葉。

- `blender/`：ローポリの3Dモデル（v1〜v7）、骨組みとアクションを作るスクリプト、Godot 用の .glb
- `godot/`：Godot 4.6 の「蝉ビューア」。7つの動きをボタンで切り替えて見られる
- `HANDOFF.md`：これまでの経緯と次の作業
- `AGENTS.md`：Codex・Claude Code 向けの作業ルール
- `docs/クラウドで作業する手順.md`：🔰 クラウドの Claude に作業を頼む手順（画面写真つき）

```bash
/Applications/Godot.app/Contents/MacOS/Godot --path godot
```

## 2026-10-28：環境付き観察試作 v001

地面・切り株・蝉を一緒に見る最初の観察シーンを追加。既存ビューアとは別に起動できる。草と大木の導入は次の段階。

Macでは `godot/observation/観察試作を開く.command` をダブルクリック。または：

```sh
/Applications/Godot.app/Contents/MacOS/Godot --path godot res://observation/observation.tscn
```

- [操作・検証結果・残り](docs/development/OBSERVATION_STAGE1.md)
- [120案の開発計画](docs/development/DEVELOPMENT_BACKLOG.md)
- [担当・競合を避ける記録](docs/development/WORK_ALLOCATION.md)

## 草原観察 v002

大木1本・草の小区画・全景／接写／見上げを追加。`godot/observation/草原観察を開く.command` をダブルクリックで起動。

[第2段階の進捗・比較結果](docs/development/OBSERVATION_STAGE2.md)。元の木と軽量木、草の表示を切り替えて確認できる。

## 動作観察 v003

切り株・幹・地面へ蝉を置き、足場の間を飛ぶ／地面へ落下する流れを追加。`godot/observation/動作観察を開く.command` をダブルクリックで起動。

[第3段階の操作・検証・残り](docs/development/OBSERVATION_STAGE3.md)。接写は移動する蝉を追い、元の7動作と既存ビューアも残しています。

## 観察 v004：撮影と一時停止

`godot/observation/蝉Final観察を開く.command` をダブルクリック。草原・大木・蝉に加え、撮影P、一時停止Space、UI非表示H、リセットRが使えます。詳細欄を開くと7動作と足場・環境設定を確認できます。

[第4段階の操作・写真の保存先・検証](docs/development/OBSERVATION_STAGE4.md)。撮影時はUIを隠し、同じ名前の写真を上書きしません。

## 観察 v005：視点のしおりと設定保存

`godot/observation/しおり付き観察を開く.command` をダブルクリック。詳細欄で構図を3つ保存し、再起動後も呼び戻せます。木・草・風などの表示設定も保存します。

[第5段階の操作・設定の場所・3分間の確認](docs/development/OBSERVATION_STAGE5.md)。撮影・停止・リセットは引き続き使えます。
