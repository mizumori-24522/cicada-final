# 第21段階：3分の見守り（v021）

2026-10-30。第17〜20段階を含む観察画面に、短い場面の始まりから区切りまでを追加した。本編ルールや結末の決定ではなく、見守る時間を試すための場面。

## 開く

Finderで `/Users/mizumori/cicada-final/godot/observation/3分の見守りを開く.command` をダブルクリック。詳細→観察→「3分の見守りを始める」。

待機、鳴く動作、短い幹への飛行、夕方への光の変化をつなぐ。カメラと写真は自由に使える。Spaceで風・動作・見守り時計を一緒に止め、再開で続きへ進む。「途中で終える」で通常の観察へ戻れる。Rは初期化する。観察中の手動の配置・動作変更は止めている。

3分で一時停止し、区切りのメモを残す。写真やメモを振り返れる。「もう一度」で繰り返せる。終わりに蝉を死なせたり、正解や得点を示したりする演出は入れていない。鳴き声の素材は引き続き保留。

## このまとまりで加えたこと

| 段階 | できること |
|---|---|
| [17：画面の整理](OBSERVATION_STAGE17.md) | 観察／木と風／点検、蝉をクリックして接写 |
| [18：画質の比較](OBSERVATION_STAGE18.md) | 3段階の草密度と影、1本／3本の計測 |
| [19：蝉のしぐさと足先](OBSERVATION_STAGE19.md) | 待機の間合い、限定した足先の回転補正 |
| [20：写真とメモ](OBSERVATION_STAGE20.md) | 撮影と記録を結び付け、一覧から振り返る |
| 21：見守り | 開始・変化・3分の区切り、中断・再開・再試行 |

## 確認

- [新しい55項目](checks/stages17_21/experience_checks.log)：UI配置・選択、画質、足先、待機、記録の再読込と異常、見守りの遷移・停止・再開・中断・R。
- [第16段階105項目の回帰](checks/stages17_21/tree_regression.log)。
- [33骨・7動作と既存機能の統合検証](checks/stages17_21/validate.log)。
- [実表示の結果と画質計測](checks/stages17_21/report.json)。入力13項目、撮影・足先・実時間3分・木ごとの落ち葉上限・文字入力の確認。
- [操作画面](checks/stages17_21/organized_ui.png)／[写真とメモ](checks/stages17_21/journal_ui.png)／[見守りの区切り](checks/stages17_21/watch_end.png)。画像は2880×1800px。

表示は型指定不備で1回起動を失敗し、修正後に内蔵screen 1で1回の正常起動へまとめた。[画面構成](checks/stages17_21/display_setup.json)。正常起動の中で画質6条件・接写3方向・写真保存・3分の実時間確認まで実施した。再表示の理由を隠して1回だけとは数えていない。

通常の設定と写真・記録の試験先は別。第16段階までのシーン、蝉の元GLB、Blender原本、過去の版は変更していない。実装保存コミットはHANDOFFの最新欄へ記録する。

```sh
/Applications/Godot.app/Contents/MacOS/Godot --headless --editor --path godot --import
/Applications/Godot.app/Contents/MacOS/Godot --headless --path godot --script res://observation/tests/experience_checks.gd
/Applications/Godot.app/Contents/MacOS/Godot --headless --path godot res://observation/watch_observation.tscn -- --session-settings=/tmp/semifinal-watch-check.cfg --journal-path=/tmp/semifinal-watch-journal.json --experience-validate
```

実描画の再採取は `--experience-captures=絶対パス`。通常の記録と分けた上でその時点の内蔵画面番号を確認し `--screen N` を指定する。採取は3分以上かかる。

## 次に確かめたいこと

「3分見ていたくなるか」は本人が触って判断する点で、テスト成功を面白さの証明にはしない。時間配分、カメラ、しぐさの数、終わり方は今後変えられる。音、別樹種、全脚のIK、障害物を避ける飛行、配布用アプリはまだ。
