# 第13段階：接写の光と影（観察 v013）

6cm程度の蝉の足元へ影の画素を多く割り当て、昼・夕方で幹・切り株・地面と全景を比較した。第12段階の樹皮・風・距離表示を含む最新の起動口。

## 開き方

Finderで `godot/observation/光と影を観察する.command` をダブルクリックする。

Tで幹、Bで切り株。詳細欄の「接写に合わせた影」をON/OFFして比べる。OFFは第11段階までの影設定へ戻る。昼／夕方、Spaceで停止、右ドラッグ・2本指で回転、Pで撮影。根元・太枝も詳細欄から確認できる。Rと起動時は昼・新版樹皮・影ON。今回の影と樹皮の選択は次回へ保存しない。

## 変更

従来は全景も蝉の接写も影の最初の区間が約6.5mで、短い脚の影が失われやすかった。到達範囲65mを残したまま、接写では最初の区間を約1mにする。実際のカメラと注視点の距離0.75〜8mでなだらかに補間し、ズーム・しおり・衝突回避後のカメラにも追従する。

| 項目 | 接写（0.75m以下） | 遠景（8m以上） |
|---|---:|---:|
| 影の到達範囲 | 65m | 65m |
| 4分割の位置 | 1/65・0.1・0.35 | 0.1・0.2・0.5 |
| Shadow Bias | 0.02 | 0.05 |
| Normal Bias | 0.8 | 1.0 |

昼夕の太陽の向き・色・強さ、環境光、蝉の材質は従来通り。旧シーンの設定は変更せず、新しい継承シーン内だけに適用する。Mobile/Metalで使用できる通常の影を調整し、SSAOなどは追加していない。

## 比較結果

- [幹・昼：従来／調整後（5760×1890px）](checks/stage13_godot/trunk_shadow_comparison.png)
- [切り株・夕方：従来／調整後（5760×1890px）](checks/stage13_godot/stump_shadow_comparison.png)
- [操作画面](checks/stage13_godot/ui.png)
- 樹皮の比較は [第12段階](OBSERVATION_STAGE12.md) にある。

接写で蝉と脚の影が見え、夕方でも翅脈と腹側の白を区別できることを目視確認した。幹の低い光で大きな自己影の縞は確認されなかった。全景は影の旧新が昼夕とも**画素一致**し、木陰の範囲を維持。これは今回の固定2視点・停止時刻の比較で、あらゆる構図の保証ではない。

## 検証

- [影54項目](checks/stage13_godot/shadow_detail_checks.log)：有限値、分割の順序・連続性、距離、旧値復帰、昼夕・リセット、実カメラ距離、3足場・時計維持。
- [実表示34項目・入力13項目](checks/stage13_godot/report.json)：全36比較＋画像凹凸OFF／立体片OFFの計38枚を2880×1800pxで保存。姿勢・カメラ・風の時計を固定して比較し、エラー・警告なし。
- [画像5条件](checks/stage13_godot/image_checks.json)：全写真、寸法、全景の昼夕一致、接写の影の差。差の量は画質の点数ではない。
- [骨・7動作・10移動条件などの統合検証](checks/stage13_godot/validate.log)：33骨、3足場を維持。エラー・警告なし。
- [風34項目の旧版回帰](checks/stage13_godot/tree_wind_regression.log)／[葉37項目の旧版回帰](checks/stage13_godot/leaf_detail_regression.log)。
- 第12・13段階の表示を**1回のGUI起動へ集約**。直前に画面構成を読み、[内蔵screen 0](checks/stage13_godot/display_setup.json)へ明示してMetalで実行。LG側では起動していない。

066を今回の観察試作の範囲で完了。音は保留、062は部分完了。本編のルールや結末は未確定。今回は描画速度の比較をしていない。

## 保存と再現

`shadow_observation.gd/.tscn` が `bark_observation` を継承する。新しい `.blend` は第12段階の幹と細片のみで、第13段階の光調整はGodot側にある。

```sh
/Applications/Godot.app/Contents/MacOS/Godot --headless --editor --path godot --import
/Applications/Godot.app/Contents/MacOS/Godot --headless --path godot --script res://observation/tests/bark_detail_checks.gd
/Applications/Godot.app/Contents/MacOS/Godot --headless --path godot --script res://observation/tests/shadow_detail_checks.gd
```

描画比較の再作成は `shadow_observation.tscn -- --session-settings=/tmp/任意の専用.cfg --shadow-captures=絶対パス`。テスト時はその時点の内蔵画面番号を調べ `--screen N` をGodot側の引数に付ける。比較画像は `blender/scripts/compose_stage12_13_checks.py` で保存済みのPNGを並べている。

脚の一部と影の間には元モデルの姿勢による隙間がある。6脚それぞれの接地IKは別作業。距離を連続的に変えると影の細部も変化するため、動くカメラでの全角度の調整は今後も必要。透明な葉や物理的な間接照明は追加していない。
