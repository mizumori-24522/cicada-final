# 第16段階：木の部品化と複数配置（観察 v016）

2026-10-30。将来の樹種追加に向けた土台を実装・検証。既存クスノキ1種類を、位置・向き・大きさを変えて3本配置した。新しい樹種の造形はまだ行っていない。レビュー対象は `codex/observation-stage16`。mainへの統合前にClaudeへ確認を依頼できる状態。

## 試し方

`godot/observation/木々の配置を観察する.command` を開く。

1. 上の選択欄で主木・西の木・東の木を選ぶ。「この幹へ」「ここへ飛ぶ」「枝葉を見る」で確認する。
2. 詳細の「選んだ木の設定」で1本／3本を切り替える。風・落ち葉・葉の距離表示は選んだ木へ適用する。
3. 「この木の一枚を追う」で落ち葉を追う。Oで全景へ戻る。
4. Spaceで共通時計と蝉を停止／再開。Rで3本・主木選択・初期の効果へ戻す。
5. 追加木に蝉がいる時、または向かって飛んでいる時に1本表示へ戻すと、蝉は切り株へ戻る。

既存のT/B/L、樹皮と部位の比較は主木を対象とする。追加木は上の選択欄から観察する。停止中は「この幹へ」「ここへ飛ぶ」を使えない。木の選択・本数・木別設定は保存せず、再起動時は3本から始める。

## 画像と検証

![3本を配置した昼の全景](checks/stage16_godot/three_noon.png)

全景では西の小さい木が主木の後ろに重なる。3本の独立した状態は選択欄から各幹・枝葉へ寄って確認する。配置と全景の構図は今後の美術調整対象。

- [操作画面](checks/stage16_godot/ui.png)／[主木1本](checks/stage16_godot/one_noon.png)／[夕方](checks/stage16_godot/three_evening.png)
- 幹：[主木](checks/stage16_godot/trunk_0.png)／[西](checks/stage16_godot/trunk_1.png)／[東](checks/stage16_godot/trunk_2.png)
- 枝葉：[主木](checks/stage16_godot/leaves_0.png)／[西](checks/stage16_godot/leaves_1.png)／[東](checks/stage16_godot/leaves_2.png)
- [headless105項目](checks/stage16_godot/tree_instances_checks.log)：木別材質・LOD・乱数・落葉、共通風・草切替・停止再開、回転縮尺した幹の足場、蝉の大きさ維持、追加木への飛行、非表示時の衝突無効化、R、旧v015、欠損定義の拒否、別名パーツの定義差し替えを確認。
- [統合検証](checks/stage16_godot/validate.log)：既存の33骨・7動作・3足場と移動等を確認。エラー・警告なし。
- [実表示の報告](checks/stage16_godot/report.json)：入力13項目、木の確認8項目成功。MacBook内蔵screen 1で1回の表示起動に集約。2880×1800pxの11画像。描画ログにもエラー・警告なし。
- 表示の再設定だけで追加木の落葉が初期化される問題、樹皮片のOFFが次フレームで戻る問題、部品移動時のowner警告を修正した。

別名パーツの試験は既存メッシュを使った契約テストであり、別樹種を制作した証拠ではない。速度・大量配置の計測は行っていない。

## 構成と追加手順

| ファイル | 責務 |
|---|---|
| `godot/observation/trees/tree_definition.gd` | 樹種ID、3資産、部位パス、資産原点、足場探査線、樹皮・葉の基準点を記すResource |
| `godot/observation/trees/kusunoki.tres` | 既存クスノキの定義。共有データであり実行時に書き換えない |
| `godot/observation/trees/tree_instance.gd` | 木1本の見た目・風材質・LOD・樹皮・落葉・幹衝突・足場を所有 |
| `godot/observation/trees/tree_context.gd` | 草、共通風、停止状態を木別ヘルパーへ渡す |
| `godot/observation/trees/tree_bark_detail.gd` / `tree_falling_leaves.gd` | 木ごとの座標・乱数・縮尺を既存効果へ接続 |
| `godot/observation/tree_layout_v016.json` | 木のID、定義のパス、幹基部の位置、Y軸回転、均等縮尺 |
| `godot/observation/trees_observation.gd` | v015と新部品をつなぎ、選択・本数・蝉の配置を管理 |

別の樹種を加える場合：

1. 元ファイルを残して新しい資産を出力する。幹・細枝・葉、風用の枝・近景葉・簡略葉、接写樹皮片を用意する。
2. `kusunoki.tres` を別名で複製し、ID・表示名・資産・NodePath・原点・探査線・基準点・樹皮画像を設定する。
3. `tree_layout_v016.json` のtreesへ一意のIDと定義パス、配置を追加する。先頭だけは既存の主木を採用し、それ以外を部品から作る。現行の検証は3本の見本を期待するため、本数を変更した際は期待値も更新する。
4. headlessで足場・効果を検証後、実描画を確認する。

配置原点は幹基部。既存GLBの全パーツに含まれる `(-3, 0.0414125063, -4)` を補正してから配置する。追加木のYは地面の物理形状へ合わせる。木の縮尺は葉の大きさへ反映し、蝉の足裏補正と姿勢は世界単位で維持する。

現段階の資産契約：風用部位は単一surfaceとBaseMaterial3D、近景・簡略葉は同じ座標系、簡略葉は1枚が索引付き2三角形。UVは既存風シェーダーの重み形式を用いる。枝葉と樹皮片・樹皮画像は必須。任意のGLBを無加工で受け入れる仕組みではない。針葉樹、葉なし、複数材質などは書き出し対応やアダプタの拡張を検討する。

部品はconfigureを一度だけ呼ぶ。初期配置は正の均等縮尺のみ対応。動的な植え替え・配置編集・足場の再登録は未対応。メッシュは共有し、変更する材質と状態は各木が所有する。落葉は最大8枚/本、3本で最大24枚。時計は草からの共通時計、風量はv015の実効風量。木IDから決まる乱数と初回落下時刻で同時発生を避ける。

旧3足場は保持し、追加足場は `tree:<ID>:trunk` として既存motionへ登録する。旧版にAPIを追加しないため、この接続層は既存motionの内部辞書へ書き込む。今後の本編化では公開の足場登録APIへ移す候補。

## レビューで見てほしい点・残り

- 定義と配置の分離が、次に増やしたい樹種の資産形式に合うか。
- 旧版の長い継承関係を接続層で保持した。主木は旧UIからも操作できるため、新旧UIの整理は次の課題。
- 足場探査は幹の一か所。6脚個別の接地、飛行の障害物回避、追加木から真下への落下地点は未対応。Dの落下先は従来の地面足場。
- 落葉の追従カメラは枝に遮られる場合がある。樹皮は世界軸の三方向投影で、原点を木ごとに移した分、主木の模様の位相も旧版と異なる。木目の枝方向への追従は今後。
- 枝葉の観察視点は現在のクスノキ向け。異なる樹形ではカメラの基準点も定義へ移す余地がある。
- 切り株等の小物の部品化まで完了していないので、バックログ020は部分完了を維持する。
- 音・本編ルール・新樹種の造形は対象外。Blender原本、蝉v7、v015までのコード・シーンは変更していない。

```sh
/Applications/Godot.app/Contents/MacOS/Godot --headless --editor --path godot --import
/Applications/Godot.app/Contents/MacOS/Godot --headless --path godot --script res://observation/tests/tree_instances_checks.gd
/Applications/Godot.app/Contents/MacOS/Godot --headless --path godot res://observation/trees_observation.tscn -- --session-settings=/tmp/semifinal-trees-validate.cfg --trees-validate
```

描画採取は `--trees-captures=絶対パス`。内蔵画面番号を確認して `--screen N` を指定する。今回の内蔵画面は1だった。通常の設定と検証用設定を分ける。
