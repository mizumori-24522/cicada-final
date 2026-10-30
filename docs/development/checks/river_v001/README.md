# 小川 v001 の確認資料

2026-10-30〜31。[使い方と次の計画](../../RIVER_PROTOTYPE.md)。

- `godot_refined/`：岸の模様とGodotカメラの調整後。最終の4視点、元の草原、操作欄。画像は2880×1800px。
- `godot/`：調整前の実表示。格子状に見えた岸と、広い構図を残した比較資料。
- `blender_*.png`：形の確認用4視点、1920×1200px。Godotとは材質・照明・カメラが異なる。
- `river_flow.mp4`：調整後の水面12フレームを6fpsへまとめた約2秒の動画。2880×1800px。原寸の先頭・末尾コマも `godot_refined/` に保存し、中間PNGは整理した。
- `river_checks.log`：小川31項目。
- `journey_regression.log`：通常のv026、39項目。
- `validate.log`：最終ソースの構造確認。33骨7動作、エラー・警告なし。
- `import.log`：Godot素材取り込み。
- `canonical_import.log` / `canonical_validate.log`：main統合後、普段の作業先での取り込みと構造確認。
- `build.log`：Blender別版の生成・4視点描画。

実表示はMacBook内蔵screen 1。各 `report.json` はその実行時の記録を保持している。`benchmark_note` / `comparison_note` に継承元の説明が残っているが、`sample_count=0` で川の性能比較は行っていない。最終ソースの説明文は `validate.log` のレポートで更新済み。フレーム時間0を実測値として使わない。

設定・記録は `/tmp/semifinal-river-*` に分け、既存のユーザー設定・写真選択を試験で上書きしていない。実表示の撮影先はこのフォルダ。ユーザー写真Pの自動撮影は実行していない。

このMacで再確認する例（どちらも画面を出さない）：

```sh
cd /Users/mizumori/cicada-final
/Applications/Godot.app/Contents/MacOS/Godot --headless --path godot --script res://observation/tests/river_checks.gd -- --session-settings=/tmp/river-check.cfg --journal-path=/tmp/river-check-journal.json --keepsake-path=/tmp/river-check-keepsake.json
/Applications/Godot.app/Contents/MacOS/Godot --headless --path godot res://observation/river_observation.tscn -- --river-validate --session-settings=/tmp/river-validate.cfg --journal-path=/tmp/river-validate-journal.json --keepsake-path=/tmp/river-validate-keepsake.json
```
