# v030：Shiftで視点を平行移動

2026-10-31。持ち主が推奨操作を採用したため追加した。第31段階はまだ始めていない。[第31〜35段階の提案](NEXT_STAGES.md)。

| 操作 | 動き |
|---|---|
| 右ドラッグ／2本指 | 視点を回転 |
| **Shift＋右ドラッグ／Shift＋2本指** | **画面を掴む感覚で上下左右へ平行移動** |
| ホイール／ピンチ | 寄る・引く |
| O・Cなどの視点ボタン／R | 平行移動した構図から、登録した構図へ戻る |

平行移動後も蝉の接写追従は維持し、視点のしおりにはずらした構図を保存できる。落ち葉を自動で追っている最中に平行移動した場合は追従を離れる。UI上で始めた操作は視点を動かさず、風景の右ドラッグをUI上で離した時はドラッグを終了する。タイトル・終了画面では背後を動かさない。

移動量はカメラ距離・画角・画面高から計算する。Retina倍率を補正し、全景では大きく接写では小さく動く。これはカメラの構図をずらす操作で、蝉を動かす操作ではない。

新しいMac版：
`/Users/mizumori/SemiFinal/builds/macOS/v030-pan/SemiFinal_Observation_v030_pan.app`

追加前の `/Users/mizumori/SemiFinal/builds/macOS/v030/SemiFinal_Observation_v030.app` は保存してある。**追加前から開いている画面には反映されないため、新しいappを開く。** ソース起動は従来の `godot/observation/蝉Finalのタイトルから開く.command` で使える。

再ビルドは `python3 tools/build_macos_observation_v030.py --revision pan --output <新しい出力先>`。既存appは上書きしない。写真・選択・表示設定の通常保存先は継続する。

検証：平行移動21項目（方向・倍率・Retina・修飾キー・UI・重複ジェスチャー・しおり・リセット等）と、既存の観察58項目。MacBook側のapp表示で、以前の13入力にShiftの4項目を加えた17項目を確認した。[平行移動21項目](checks/camera_pan/pan_checks.log)／[既存58項目](checks/camera_pan/regression.log)／[実表示17入力](checks/camera_pan/native/report.json)。Shiftの17入力は合成イベントによる配送確認で、実際の指の触り心地は本人の使用感に合わせて調整する。
