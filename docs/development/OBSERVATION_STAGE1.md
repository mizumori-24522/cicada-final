# 第1段階：地面・切り株・蝉の観察試作 v001

2026-10-28、Codex。120案のうち、最初の「小さな素材をBlender→Godotへ通す」区切り。

## 起動

Macでは `godot/observation/観察試作を開く.command` をダブルクリックする。Godot.appがApplicationsにある前提。

または、リポジトリのルートで：

```sh
/Applications/Godot.app/Contents/MacOS/Godot --path godot res://observation/observation.tscn
```

Godotエディタでは `godot/project.godot` を開き、`observation/observation.tscn` を選んでF6（現在のシーンを実行）。F5はこれまでの動作ビューア。

- 全景／蝉の接写：左のボタン、またはO／C。
- ドラッグ・2本指：視点を回す。ホイール・ピンチ：寄る／引く。
- 数字1〜7：動作を確認。左のスライダー：回転感度を保存。
- 飛ぶ／落ちるは従来のその場の動作で、まだ移動経路はない。

## できたもの

- 36mの原草原から約8m区画の地面、切り株、4本の年輪を抽出。地面の実際の境界は元格子に合わせ7.92×7.56m。
- 小道と草地の手続き型の**色**を1024px画像にベイク。照明や影は焼き込まず、Godotで照明する。
- 環境GLB約562KBと、新しい `blender/environment/Observation_Environment_v001.blend`。原本v003と蝉v7の形・リグ・動作は未変更。
- 既存蝉GLBを読み込む別シーン。環境・蝉・ライト・カメラをGodotエディタでも確認できる。
- マニフェストにm単位の寸法、軸変換、配置、2視点、7動作の秒数を記録。
- 骨33本、7動作それぞれ3時刻の全骨変換の有限性、動作秒数、環境の境界、蝉の大きさを自動検査。
- 描画起動でマウス・ホイール・ピンチ・2本指・キーの入力経路を確認し、結果を保存。

## 120案との対応

| ID | 状態 | 根拠・残り |
|---|---|---|
| 001 | 部分 | 原本のオブジェクト一覧・寸法・面数・動作、出力先とハッシュを記録。全素材の材質まで網羅する台帳は残り |
| 002 | 部分 | 元ビューア7状態、新環境2視点＋7状態、Blender2視点。元草原3視点の再撮影は残り |
| 003 | この区切りで完了 | 原本と別のblend／GLB／確認画像。専用作業ブランチで制作 |
| 004 | 最小区画で完了 | Export_Observation_Environmentコレクション。参照写真・蝉・カメラは環境GLBに含めない |
| 005 | 部分 | Blender→Godotの軸・配置・実寸境界が一致。全素材と1mの物理目印の検査は残り |
| 006 | 完了 | 地面区画・切り株をGLBへ出し、Godotで確認 |
| 007 | 部分 | 小道の色ベイクと単純材質を移植。大木の樹皮サンプル・凹凸・粗さの検討は第2段階 |
| 008 | 部分 | 新環境版は60fpsで元蝉の秒数と対応。草は含めず、元草原24fpsの草と蝉の個別調整は残り |
| 009 | 部分 | 抽出・ベイク・出力・原本ハッシュ確認をスクリプト化。全素材の検査と新しい版へのGodot参照切替は残り |
| 010 | 部分 | リポジトリの現在地・起動手順を更新。原本草原側の古いREADMEの整理は残り |
| 021 | 完了 | 従来mainとは別のobservationシーン |
| 022 | 最小区画で完了 | 地面・蝉モデル・ライト・カメラをエディタ配置で見られる。実行時にmanifestから配置値を設定 |
| 023 | 完了 | 地面・切り株・蝉の7動作が一緒に動く |
| 031 | 部分 | 全景・接写。大木の見上げは第2段階 |
| 034 | 部分 | 最小区画用near=.003m、far=100m、距離.08〜20m。全36mと大木の確認は第2段階 |

残りを完了扱いにしない。この区切りで作品全体や第1段階の全項目を完成させたわけではない。

## 素材と再制作

- 元：`/Users/mizumori/SemiFinal/assets/meadow/SemiFinal_Meadow_Kusunoki_v003.blend`（リポジトリ外。原本ハッシュはmanifestとsource_inventoryに保存）。
- 蝉：リポジトリの `blender/Aburazemi_LowPoly_v7.blend`（Blender比較用）と `godot/models/aburazemi.glb`（実行用）。
- 環境版：`blender/environment/Observation_Environment_v001.blend`。
- ゲーム素材：`godot/models/environment/`。
- 点検：`docs/development/checks/`。

新しい環境版を作るとき：

```sh
/Applications/Blender.app/Contents/MacOS/Blender -b --disable-autoexec \
  --python blender/scripts/export_observation_environment.py -- \
  --source /Users/mizumori/SemiFinal/assets/meadow/SemiFinal_Meadow_Kusunoki_v003.blend \
  --version v002 --render
```

既存のblendへ上書きする指定は拒否する。新しい版を使う際はobservation.gdのmanifestと環境パス、tscnの環境参照を変更する。原本がない別PCでも、保存済み環境GLBとblend・Godot観察シーンは使用できる。Blender版にはベイク画像を内包。

比較画像の再描画（blendを変更しない）：

```sh
/Applications/Blender.app/Contents/MacOS/Blender -b --disable-autoexec \
  --python blender/scripts/render_observation_checks.py -- \
  --blend blender/environment/Observation_Environment_v001.blend
```

この比較コマンドはv001向け。Godotと同じ縦画角、1440×900、Idle時刻0。初回保存したblendのビューとは画角調整が異なる。色・影・トーンマッピングは両エンジンでまだ同一ではない。

## 確認

```sh
/Applications/Godot.app/Contents/MacOS/Godot --headless --editor --path godot --import
/Applications/Godot.app/Contents/MacOS/Godot --headless --path godot \
  res://observation/observation.tscn -- --observation-validate
/Applications/Godot.app/Contents/MacOS/Godot --path godot \
  res://observation/observation.tscn -- --observation-captures=/絶対パス/保存先
```

構造検査はheadless、画面と入力の検査は描画可能な起動が必要。骨変換が有限でも、解剖学的な正確さや全フレームでの接地を保証するものではない。確認した画像・数値はchecks内のreport.jsonと検証ログへ保存。

## 残りと次の担当

- 次：大木1本・草の小区画を入れ、表示／非表示の同条件で計測してから軽量版を比較する。
- 鳴き声なし。草の揺れ、大木、地形に沿うカメラ衝突、実際の飛行移動は未実装。
- カメラは高度とピッチ制限のみ。地形や切り株の中へ入れる場合があり、035は完了していない。
- 陰影・露出は暫定。形・寸法の受け渡しが目的で、絵柄の完成版ではない。
- OnBack／Deadの脚の開閉は現行アニメの表現で、実物の生死を脚だけで判定する基準にしない。
- Claudeは `docs/audio/` や `docs/gameplay/` を別担当として進められる。共通の観察シーンや環境素材へ触る場合は最新の担当表を確認する。

Blenderの練習はひとつだけ：新環境blendを開き、アウトライナーの `Export_Observation_Environment` を非表示にしてから戻す。環境と蝉が別のまとまりであることを確認する。

## 入力の二重反映への対処

描画試験で、ピンチと2本指スワイプが二重に反映されることを検出した。Godot 4.6.2の公式ソース `core/input/input.cpp` ではGestureの配送と末尾の共通配送があり、この環境では同一元イベントが2回届いた。Window.window_inputで元イベントIDごとに一度だけ適用し、Viewport側の変換コピーは消費する。別々の同じ値の操作は両方有効にする。UI上の操作では視点を動かさない。テストの期待値を半分にして回避してはいない。

参照：[Godot 4.6.2のInput実装](https://github.com/godotengine/godot/blob/4.6.2-stable/core/input/input.cpp)。既存main.gdは今回の担当外なので変更していない。

## 最終確認と統合

2026-10-28、普段の `/Users/mizumori/cicada-final` へ統合後、ダブルクリック用commandと同じ実行経路で初回インポート→描画起動→13項目の入力確認→9画像保存を再確認。終了コード0、errors/warningsは空。結果は `checks/canonical_launch_v001.json`。元の動作ビューアでも7画像の撮影とドラッグ解除確認が成功した。

このMac（Apple M2、Godot 4.6.2、Mobile/Metal）では2880×1800pxの画像を保存。レポートのviewport_pixelsは論理サイズ1440×900。実測フレーム時間の平均は約18.8ms、p95は約17.5msで、固定60fpsの達成宣言ではない。大木・草の負荷を含まない基準値として使う。
