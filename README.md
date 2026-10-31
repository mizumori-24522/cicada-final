# 蝉Final（cicada-final）

**最新は平行移動対応の観察 v030です。** このMacでは `/Users/mizumori/SemiFinal/builds/macOS/v030-pan/SemiFinal_Observation_v030_pan.app` をFinderでダブルクリック。
Shift＋右ドラッグ／Shift＋2本指で視点の平行移動ができます。枯れ葉・小枝・小石、幹の抜け殻、ゆっくり移る木漏れ日を追加。タイトルから木陰の観察へ入り、選んだ写真を振り返って区切れます。以前のv026も保存。
[最初の案内](docs/development/START_HERE.md)、[第27〜30段階・確認画像・検証](docs/development/OBSERVATION_STAGE30.md)、[現在の状況](HANDOFF.md)。ソースからは `godot/observation/蝉Finalのタイトルから開く.command`。音の導入は一旦保留。[再開メモ・素材配置パス・ClaudeとCodexの分担](docs/audio/README.md)。


**追加試作：小川 v001。** `godot/observation/小川の比較を開く.command` で、4視点と元の草原との切替を試せます。Blenderは `blender/environment/River_Prototype_v001.blend`。[画像・操作・今後の改良計画](docs/development/RIVER_PROTOTYPE.md)。川は専用シーンで、上記v026のappには未収録。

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
