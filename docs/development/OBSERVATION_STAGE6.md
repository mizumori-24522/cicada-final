# 第6段階：同じ構図で昼と夕方を比べる v006

2026-10-28、Codex。しおり付き観察v005を使い、光だけを昼／夕方に切り替える比較版を追加した。背景や絵柄を完成形として固定せず、同じ蝉・同じ場所が光でどう見えるか確かめる段階。

初めて開く場合は [最初の案内](START_HERE.md) から進められる。

## 起動と操作

Macでは `/Users/mizumori/cicada-final/godot/observation/光を比べる観察を開く.command` をダブルクリック。Godotエディタでは `godot/observation/light_compare.tscn` を開いてF6。

- 基本パネルの「昼」「夕方」で切り替える。停止中も光を変えられる。
- 起動時とRのリセット後は昼に戻る。光の選択は設定ファイルへ保存しない。
- O／C／U、Space、P、H、R、3つのしおりは従来どおり。操作の詳細は [第4段階](OBSERVATION_STAGE4.md) と [第5段階](OBSERVATION_STAGE5.md) を参照。
- 「表示設定を初期値へ」は従来の木・草・風・詳細欄を戻す操作。昼へ戻すには「昼」またはRを使う。

初心者の練習は「Cで接写→Spaceで停止→昼／夕方を交互に押す→好きな光でP」。頭と胸の境目、翅脈、脚の影がどう変わるか、一つずつ見比べる。

## 光の設定

`light_compare.gd` の2つのプリセットで、太陽に相当するDirectionalLight3Dと背景・環境光を変更する。色はRGBの0〜1値。夕方でも陰の部分が読めるよう、環境光を残している。

| 項目 | 昼 | 夕方 |
|---|---|---|
| Sunの角度（度、X／Y／Z） | −48／−30／0 | −18／−95／0 |
| Sunの色 | (1.00, 0.91, 0.76) | (1.00, 0.67, 0.44) |
| Sunの強さ | 1.70 | 1.35 |
| 背景色 | (0.69, 0.80, 0.88) | (0.70, 0.61, 0.67) |
| 環境光の色 | (0.85, 0.91, 1.00) | (0.73, 0.80, 0.95) |
| 環境光の強さ | 0.65 | 0.70 |

環境リソースは起動時に専用の複製を作ってから変更する。継承元と共有したEnvironmentを書き換えず、旧シーンの設定を保つ。蝉や地面の形、GLB、Blenderの原本はこの比較のために作り直していない。

v006の太陽だけ、Shadow Biasを0.05、Normal Biasを1.0へ調整した。低い光で地面・切り株に出ていた自己影の縞を抑えるための設定で、[Godot公式の影調整の説明](https://docs.godotengine.org/en/stable/tutorials/3d/lights_and_shadows.html#tweaking-shadow-bias)を参照し、実画像で比較した。[調整前の地面](checks/stage6_godot/shadow_before_ground_evening.png)と[調整後](checks/stage6_godot/ground_evening.png)を残している。旧シーンの影設定は変更していない。

## 同じ条件の比較画像

切り株・幹・地面の接写と全景を、それぞれ昼／夕方で撮影した。各組ではカメラと体の位置・向きを固定し、Idleを同じ時刻へ合わせ、骨アニメーションと草の時計を停止している。光以外の表示設定が変わっていないことも自動確認した。

元の8枚はそれぞれ **2880×1800px**、UIなし。写真保存処理は `photos/` に日時・時刻値・連番を含む名前で保存し、比較用に分かりやすい名前のコピーも置いた。

| 場所 | 昼 | 夕方 |
|---|---|---|
| 全景 | [overview_noon.png](checks/stage6_godot/overview_noon.png) | [overview_evening.png](checks/stage6_godot/overview_evening.png) |
| 切り株 | [stump_noon.png](checks/stage6_godot/stump_noon.png) | [stump_evening.png](checks/stage6_godot/stump_evening.png) |
| 幹 | [trunk_noon.png](checks/stage6_godot/trunk_noon.png) | [trunk_evening.png](checks/stage6_godot/trunk_evening.png) |
| 地面 | [ground_noon.png](checks/stage6_godot/ground_noon.png) | [ground_evening.png](checks/stage6_godot/ground_evening.png) |

一覧は **2880×3872px**。左が昼、右が夕方。上から全景・切り株・幹・地面。

![同じ構図の昼と夕方を4か所で比較](checks/stage6_godot/light_comparison.png)

幹の2枚を原寸で横に並べた [大きな幹の比較画像](checks/stage6_godot/trunk_comparison_full.png) は **5760×1890px**。拡大して頭・胸・翅・脚を確認するときに使う。比較用の並置画像はPillowで作り、元のPNGは変更していない。ゲームの描画に加筆や色補正を加えて見せたものではない。

## 確認結果と見た目の残り

- **光の63項目＋既存13入力が成功**。専用Environment、初期の昼、未知プリセットの拒否、各8枚の保存・カメラ・体・草時計・表示設定の固定、ボタン同期、Rで昼へ戻ることを確認。レポートの `errors` と `warnings` は空。
- 写真・停止・リセットなど第4段階の操作は、このシーンでも**観察ツール25項目＋既存13入力の回帰確認**を行い、別レポートに残した。
- Mac／Godot 4.6.2／Mobile・Metal。今回は光と操作の確認で、性能測定は採取していない。レポートの `sample_count: 0` は処理が速いという意味ではない。

目視では、夕方の陰でも頭・胸・翅・脚の境界を追える。夕方は長い影と暖色の直射光が入り、昼より全体が落ち着いた色になる。地面・切り株の自己影の縞は調整で軽減した。一方で、幹の色ベイクの粗さ、全景の地面色に見える渦状の模様、遠景まで草が広がっていないことは残っている。小さな蝉の足元と遠い木を同時に扱う影は引き続き調整が必要。光の比較だけで、材質や影まで完成したとは扱わない。

記録は [描画レポート](checks/stage6_godot/report.json)、[描画起動ログ](checks/stage6_godot/capture.log)、[観察ツールの回帰確認](checks/stage6_godot/tools_regression_report.json)。写真の元ファイルとコピーの対応はレポートの `lighting.photos` に記録した。

再確認する場合は、リポジトリのルートを作業フォルダにして実行する。自動確認では専用の設定ファイルを指定し、通常の表示設定へ混ざらないようにする。

```sh
/Applications/Godot.app/Contents/MacOS/Godot --headless --editor --path godot --import
/Applications/Godot.app/Contents/MacOS/Godot --path godot \
  --screen 1 res://observation/light_compare.tscn -- \
  --session-settings=/tmp/semifinal-light-check.cfg \
  --light-captures=/絶対パス/保存先
```

## 120案との対応と次の候補

- **061：完了。** 同じ配置で昼／夕方を切り替え、3足場と全景の画像を残した。
- **066：部分。** 幹の接写で蝉を読めることは確認したが、全配置の木陰・日なたと影の品質を整え切っていない。
- **070：部分。** 光と背景色の2プリセットはできた。草の色・影の設定まで統合した見た目のプリセットは残る。
- 進捗表を監査し、**011・016・017を部分完了へ訂正**した。木の負荷は部位ごとの時間計測がまだなく、草は現在1種類の草束に大きさ・向き・明度の変化を付けている。草の種類の作成・選択は残る。
- **078：部分のまま。** 表示設定としおりは保存するが、音量・画質は未導入。音源・ゲームルールも未確定。

次は、草束の種類を増やして配置で選べるようにする、木の部位ごとの負荷を測る、短い本編の遊び方を比較して選ぶ、といった候補がある。音源の条件整理や本編案は別担当で進める場合も、[担当表](WORK_ALLOCATION.md)で編集範囲を分ける。

元ビューアと観察v001〜v005は残っている。カメラ衝突の例外、6脚の個別接地、物理的な自由落下、音の接続など、前段階で記録した制限も続く。

## 自動入力の混入対策と表示画面

このMacの表示テストはMacBook本体へ出す。現在はLGがscreen 0、本体がscreen 1。`--screen 1` で起動し、[MacBookでの描画レポート](checks/stage6_godot/macbook_report.json)でも、13入力・63光の検査、画面番号1と位置[6414, 212]を確認した。通常起動ファイルの既定表示先を変える仕様ではなく、表示テストの実行条件としてAGENTS.mdに残している。

最終確認でドラッグの自動試験が不安定になったため、同じフレームに届く実入力を記録した。[Godot 4.6の公式実装](https://github.com/godotengine/godot/blob/4.6-stable/core/input/input_event.cpp)ではマウス移動の合成時にdeltaが加算される。タグ付き試験入力へタグなしの移動が混ざり、期待10度が11.5度になる再現試験を作った。

自動入力の判定区間だけ合成を止め、試験用入力のタグを確認する。開始・終了時にbufferを配送し、終わったら元の合成設定へ戻す。通常の観察では実入力を従来どおり受け付ける。期待値や感度を調整して試験を通したものではない。

[修正前](checks/stage6_godot/input_isolation_before.log)は30回すべて失敗。[修正後](checks/stage6_godot/input_isolation_checks.log)は30回成功し、通常入力の受付と合成設定の復帰も確認。実ViewportへInput.parse_input_eventを配送する試験で、描画可能な起動を使う。

`Godot --screen 1 --path godot --script res://observation/tests/input_isolation_checks.gd`
