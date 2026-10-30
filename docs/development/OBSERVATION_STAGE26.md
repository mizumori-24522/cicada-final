# 第26段階：Mac用の観察試作アプリ（v026）

2026-10-30。第22〜25段階をまとめ、Godotエディタを開かず起動できるMacアプリへ書き出した。ローカルで試すための版。音の導入は保留、本編の遊び方と結末は引き続き試作。

## 開く

Finderで次をダブルクリック。

`/Users/mizumori/SemiFinal/builds/macOS/v026/SemiFinal_Observation_v026.app`

- 「詳細 → 木と風」：画質、翅のまだら、遠くの草の表示を切り替える。
- Pで写真。「詳細 → 記録」で写真を選び「この写真を思い出の1枚にする」。
- 「詳細 → 観察」で3分の見守りを開始。区切りには記録タブへ移る。写真がなくても続けられる。
- 右ドラッグ・2本指で回転、ピンチでズーム、Spaceで停止、Hで操作表示、Rで観察をリセット。

ソースから開く場合：`/Users/mizumori/cicada-final/godot/observation/蝉Finalの観察試作を開く.command`。

## このまとまりでできたこと

| 段階 | できること |
|---|---|
| [22：設定と画面](OBSERVATION_STAGE22.md) | 画質などを保存、旧表示設定を読み継ぐ、小さい画面で基本操作も縦スクロール |
| [23：翅の模様](OBSERVATION_STAGE23.md) | 翅脈・茶色・造形を残し、自作のまだら模様を切り替えて比較 |
| [24：遠景の草](OBSERVATION_STAGE24.md) | 10〜28mで草の描画量を減らす。根の位置と風の時計は維持 |
| [25：思い出の1枚](OBSERVATION_STAGE25.md) | 写真から1枚を選んで保存し、次回にも振り返る |
| 26：Mac版 | 自立したappに書き出し、署名の検証・実機表示・保存を確認 |

## 保存先

Godotの `user://` は、このMacでは `/Users/mizumori/Library/Application Support/Godot/app_userdata/蝉Final ビューア/`。既存の写真・メモの場所を継続して使う。

- 写真：`screenshots/`
- 観察メモ：`observation_journal.json`
- 選んだ写真：`observation_keepsake.json`（元画像の場所・メモ・状態を保存。画像を削除しない）
- 新しい表示設定：`observation_v022.cfg`（旧版の `observation_session.cfg` は保持）

## 確認と画像

- [新規39項目](checks/stages22_26/journey_checks.log)：設定の保存と別の観察インスタンスでの再読込、翅6面と翅脈4面、草の送出数、写真選択の再読込・欠損・破損、見守りの区切り。
- [既存観察55項目](checks/stages22_26/experience_regression.log)。
- [書き出したappの統合検証](checks/stages22_26/exported_validate.log)：33骨・7動作、環境と足場、エラーなし。
- [実表示と草の比較計測](checks/stages22_26/report.json)：MacBook内蔵screen 1、入力13項目と撮影・写真選択・小さい画面・区切りの4項目。
- [仕上げの操作画面](checks/stages22_26/ui_final/keepsake_ui.png)／[小さい画面](checks/stages22_26/ui_final/small_window.png)／[区切り](checks/stages22_26/ui_final/watch_finished.png)。通常画像は2880×1800px、小さい画面は1440×1080px。
- [翅：変更前](checks/stages22_26/wing_plain.png)／[変更後](checks/stages22_26/wing_pattern.png)。
- [草：全量](checks/stages22_26/grass_overview_full.png)／[遠景を削減](checks/stages22_26/grass_overview_lod.png)。

### 草の計測

同じ画角と停止状態で、0.7秒準備後に2秒採取。通常のVSyncで1試行ずつ。送出量はカメラによるカリング前の値。

| 構図 | 表示 | 草の送出本数 | 三角形 | 平均ms | 遅い側の95%点ms |
|---|---|---:|---:|---:|---:|
| 足元 | 全量 | 2,055 | 24,495 | 16.73 | 16.67 |
| 足元 | 距離に応じる | 2,055 | 24,495 | 16.92 | 16.95 |
| 全景 | 全量 | 2,055 | 24,495 | 16.90 | 18.06 |
| 全景 | 距離に応じる | 891 | 10,683 | 16.95 | 18.06 |

遠景の草の送出本数は約57%減った。**今回の測定では速度向上は確認できない。** 草原を広げたときや別の機種への効果は未確認。

### 表示確認の回数と修正

初回の実表示は、初期化中の材質切替でMetalのpipeline待ちになり停止。新しい草の材質と保存画質は初回描画後に適用するよう修正した。その後の正常起動1回で比較と撮影をまとめた。そこで写真保存先の長いパスが操作欄を圧迫し、写真選択ボタンが見つけにくい点を見つけたため、案内と配置を修正し、UIだけもう1回表示確認した。合計は初回失敗1回・正常表示2回。最後の確認で草の計測は繰り返していない。

写真・メモ・設定・選択記録は試験用の保存先へ分離。ユーザーの既存データへ試験写真を追加していない。MetalからRGB8画像をRGBA8へ変換するハードウェア警告が出るが、保存とプレビューは成功している。

## 書き出しを再現する

[ビルドスクリプト](../../tools/build_macos_observation.py)で、Godotプロジェクトを一時フォルダへコピーしてv026を起動画面に設定する。原本の `godot/project.godot` と旧 `main.tscn` は変更しない。

```sh
cd /Users/mizumori/cicada-final
python3 tools/build_macos_observation.py --output /Users/mizumori/SemiFinal/builds/macOS/v026-rebuild
```

既存アプリへの上書きは行わない。Godot 4.6.2公式テンプレートのmacOS分を使用。実行ファイルとPCKの内部名を英数字に揃え、macOSのcodesignでad-hoc署名して検証する。表示名は「蝉Final 観察 v026」。[ビルド記録](checks/stages22_26/build.json)。公証・第三者配布・別Mac・Windowsでの動作確認は未実施。

## 残ること

鳴き声、全脚IK、障害物回避飛行、実際のゲームの目的と結末、複数の写真を選ぶアルバムや共有機能はこれから。小さい画面では縦スクロールが必要。翅の模様はGodotでの見た目の試作で、Blender原本を更新したものではない。
