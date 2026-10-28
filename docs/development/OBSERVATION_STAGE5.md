# 第5段階：視点のしおりと表示設定の保存 v005

2026-10-28、Codex。写真・一時停止を備えたv004へ、構図を3つ保存する「視点のしおり」と、表示設定の保存を追加した。再起動後にも観察しやすい状態を戻せるようにし、実描画で3分間の反復確認も行った。

## 起動と使い方

Macでは `/Users/mizumori/cicada-final/godot/observation/しおり付き観察を開く.command` をダブルクリックする。Godotエディタでは `godot/observation/observation_session.tscn` を開いてF6。

O／C／Uの視点切替、Spaceで一時停止、Pで撮影、HでUI表示、Rでリセットは[第4段階](OBSERVATION_STAGE4.md)と同じ。

1. 好きな構図へカメラを動かす。
2. 「詳細を開く」→「視点のしおり」で、1〜3のいずれかの「ここを保存」を押す。
3. 別の構図へ移ったら「視点1へ」などを押して戻る。まだ保存していない枠の移動ボタンは無効になっている。

しおりが戻すものは、カメラの注視点・向き・距離・画角と、接写の追従／見上げのモード。**しおりを呼び出しても蝉は動かない。** 接写のしおりは現在の蝉へ追従するため、切り株で保存した接写を幹で呼び出しても、現在の幹の蝉を眺められる。見上げのしおりは呼び出し後も下から見上げる操作範囲を保つ。

![詳細欄に追加した3つの視点しおり](checks/stage5_godot/bookmarks_ui.png)

初心者の練習は「Cで接写→Spaceで停止→詳細欄の1へ保存→Oで全景→視点1へ」の順に。気に入った向きでPを押すと、写真も別に残せる。

## 何を保存するか

| 保存するもの | 保存しないもの |
|---|---|
| 3枠の視点しおり | 現在再生中の動作・飛行や落下の途中経過 |
| 木の軽量版／比較版、木の表示ON／OFF | 蝉の現在位置・足場・一時停止状態 |
| 草の表示ON／OFF、風の強さ | 保存ボタンを押していない現在のカメラ構図 |
| 詳細欄を開いているか | 音量・画質設定（今回は未導入） |

通常の保存先は `user://observation_session.cfg`。このMacでは次の場所になる。

```text
/Users/mizumori/Library/Application Support/Godot/app_userdata/蝉Final ビューア/observation_session.cfg
```

Finderでは「移動」→「フォルダへ移動…」へ上のパスのフォルダ部分を貼り付ける。写真は同じ `蝉Final ビューア` フォルダ内の `screenshots/` にあり、設定ファイルとは別。

回転感度は従来の `observation.cfg` に分けて保存する。文字列やboolを数値へ変換せず、有限な数値だけを0.1〜1.5の範囲で読む。不正値・欠損・読み取り失敗では既定値0.5に戻す。今回の表示設定保存で、元の感度設定を上書きしない。

表示設定の変更は0.25秒まとめてから保存し、しおりの保存はすぐに書き込む。通常のウィンドウ終了時には、待機中の変更も保存してから閉じる。「表示設定を初期値へ」とRのリセットは、保存したしおりを消さない。

## 保存の異常への対処

`observation_preferences.gd` は設定値の型と範囲を確認してから使用する。しおりは必ず3枠を返し、不正な枠だけを空にする。注視点は原点から100m以内、距離は0.08〜80m、上下角は±85°、画角は15〜90°を受け付ける。古い形式の既知項目を読み、対応していない将来の版では既定値を使用する。

保存は同じフォルダの一時ファイルへ書き終えてから、設定ファイルへ置き換える。保存できなかった場合は画面に説明を出し、以前の設定を残す。強制終了・電源断や、書き込み直前の変更まで必ず復元できると保証するものではない。

## 確認した範囲

- 実描画で**既存13入力＋しおり・設定の11項目成功**。3枠の保存、構図の復元、蝉を動かさないこと、足場変更後の接写追従、見上げ操作範囲、初期値やRでしおりが残ること、保存失敗の表示を確認。
- 保存後に**別のGodotプロセスで4項目成功**。表示設定と3つのしおりを読み直し、追従を確認。起動時は停止せず、切り株のIdleから始まる。
- 実GLBのheadless検証で**足場・飛行・落下の10項目成功**。33骨・7動作・寸法の既存検査も成功。
- 設定保存fixtureは**41条件成功**。初回・往復・型・範囲・旧形式・将来版・構文異常・保存失敗からの復帰を確認。回転感度のfixtureは**42条件成功**。詳細は各ログに記録。
- 第4段階の写真・停止・リセットも、しおり付きシーン上で**観察ツール25項目＋既存13入力が成功**。結果は `tools_regression_report.json` に分けて残した。

設定保存と回転感度のfixtureは、それぞれ意図的に構文を壊した設定を1回読む。その際のGodot自身のparse errorは、既定値へ復帰できることを確認するための出力。実シーンのレポートは `errors: []`。

記録：[描画レポート](checks/stage5_godot/report.json)、[実モデル検証](checks/stage5_godot/validate.log)、[描画ログ](checks/stage5_godot/capture.log)、[設定保存fixture](checks/stage5_godot/preferences_checks.log)、[回転感度fixture](checks/stage5_godot/orbit_settings_checks.log)、[別プロセスでの再読込](checks/stage5_godot/reopen.log)、[観察ツールの回帰確認](checks/stage5_godot/tools_regression_report.json)。自動確認はテスト専用の設定パスを使い、通常の利用者設定を変更しない。

## 3分間の実描画確認

Mac／Godot 4.6.2／Mobile・Metal／VSyncあり／2880×1800pxで、**180.034秒**動かした。30秒ごとの6区間で飛行→落下→リセットを繰り返し、区間ごとのフレーム時間と資源数を採取した。

| 測定項目 | 結果 |
|---|---|
| 区間ごとの平均フレーム時間 | 16.70〜16.83ms |
| ノード数 | 全6回で477 |
| 孤立ノード数 | 全6回で0 |
| リソース数 | 全6回で703 |
| Godotの静的メモリ値 | 87,237,628→87,252,664 bytes（+15,036 bytes） |
| 終了時 | 切り株のIdle、シーンのエラーなし |

これは同一場面の短い反復測定で、速度の保証ではない。静的メモリはGodotのmonitor値であり、GPU・OS全体のメモリや、無期限の動作で漏れが起きないことまでは判定していない。

詳しい6回分の値は [測定レポート](checks/stage5_godot/soak_report.json) と [測定ログ](checks/stage5_godot/soak.log) にある。通常の確認レポートで `sample_count: 0` となる項目とは別の測定。

## 再確認する場合

リポジトリのルートを作業フォルダにして実行する。`--session-settings` は自動確認用の別ファイルを指定するもので、通常起動では不要。

```sh
/Applications/Godot.app/Contents/MacOS/Godot --headless --editor --path godot --import
/Applications/Godot.app/Contents/MacOS/Godot --headless --path godot \
  --script res://observation/tests/preferences_checks.gd
/Applications/Godot.app/Contents/MacOS/Godot --headless --path godot \
  --script res://observation/tests/orbit_settings_checks.gd
/Applications/Godot.app/Contents/MacOS/Godot --path godot \
  res://observation/observation_session.tscn -- \
  --session-settings=/tmp/semifinal-session-check.cfg \
  --session-captures=/絶対パス/保存先
/Applications/Godot.app/Contents/MacOS/Godot --headless --path godot \
  res://observation/observation_session.tscn -- \
  --session-settings=/tmp/semifinal-session-check.cfg --session-read-check
/Applications/Godot.app/Contents/MacOS/Godot --path godot \
  --script res://observation/tests/soak_observation.gd -- \
  --soak-output=/絶対パス/3分確認の保存先
```

## 残りと引き継ぎ

- 設定保存（078）は部分実装。音量・画質はまだ設定項目に含めていない。
- 昼／夕方の照明比較（061）と見た目のプリセット（070）は未着手。今回の「表示設定を初期値へ」は、それらの照明や色を戻す機能ではない。
- 音源の候補・利用条件の整理やゲームルールの比較案は、別担当が進めやすい候補。担当ファイルは先に [WORK_ALLOCATION.md](WORK_ALLOCATION.md) で確認する。
- 写真のアルバム、音の停止、6脚の個別接地、障害物回避や自由落下など、[第3段階](OBSERVATION_STAGE3.md)・[第4段階](OBSERVATION_STAGE4.md)の残りは続く。
- 元ビューアと観察v001〜v004は残している。蝉v7・環境のBlender原本は変更していない。
