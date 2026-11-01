# 第37段階：飛び方の型（川辺の観察 v037）

2026-11-01、Claude。[飛び方の計画](FLIGHT_PATTERNS_PLAN.md)の 1〜2・4 を作りました。飛び方を「型」（数値の組）にして、型を選ぶと飛び方が変わります。v036（歩く・登る）はそのまま使えます。

## 試し方

`godot/observation/川辺の観察v037を開く.command` をダブルクリック（Godot.app が必要。.app は未書き出し）。
観察をはじめる → **詳細 → 観察** の下の方 → **蝉を操作する** を ON → その下の **飛び方の型** で選ぶ → **J** で飛び立つ。

| 操作 | 動き |
|---|---|
| J（地面・幹で） | 脚で踏ん張って体を押し上げ、翅を開いて飛び立つ（0.45秒） |
| WASD／矢印 | 押した方へ曲がる。曲がると体が内側へ傾く。急に曲がると遅くなる |
| E／Q | 上昇・下降 |
| J（飛行中） | 地面へ降りる。近づくと脚を前に構え、着いたら翅をたたむ。幹の近くなら幹にとまる |
| 飛び方の型 | 飛び立つときに使う型。飛んでいる最中に変えるとすぐ切り替わる |

## 型（`godot/observation/flight_profiles/*.tres`）

| 型 | 羽ばたき | 最高速 | 曲がる速さ | 特徴 |
|---|---|---|---|---|
| ふつう（アブラゼミ） | Fly | 40 cm/秒 | 138°/秒 | なめらかに加速。40秒飛ぶと疲れる |
| 驚いて飛ぶ（アブラゼミ） | FlyFast（速く大きく） | 75 cm/秒 | 206°/秒 | 急発進、ジグザグ、大きく傾く。12秒で疲れる |
| 疲れて飛ぶ（アブラゼミ） | FlyTired（小さく不ぞろい・脚が垂れる） | 18 cm/秒 | 69°/秒 | 何もしなくても沈み、地面の近くで自分から降りる |
| 仮：小回りの効く小型の蝉 | Fly（1.5倍速） | 55 cm/秒 | 258°/秒 | 種類を足すときの例。モデルはアブラゼミのまま |

- 「ふつう」「驚いて」は、体力が尽きると「疲れて」に移る。降りて休むと選んだ型に戻る
- 型に入っている数値：羽ばたきの動きと速さ、曲がるときの傾き（強さ・上限）、上下の揺れ、最高速、加速、曲がる速さ、上昇の速さ、沈む速さ、ふらつき（強さ・速さ）、体力、疲れたら移る型
- **新しい種類や状態は、.tres を1つ足して `cicada_pilot_v037.gd` の `PROFILE_PATHS` に1行足せば選べる**（種類ごとの別モデルへの切り替えは未対応。`species` の欄だけ用意）

## 作ったもの

| ファイル | 中身 |
|---|---|
| `blender/scripts/rig_and_animate.py` | 動きを4本追加：**FlyFast**（驚き 0.3秒）・**FlyTired**（疲れ 0.6秒）・**TakeOff**（飛び立ち 0.5秒・1回だけ）・**Land**（着地 0.6秒・1回だけ）。既存の11本は変えていない |
| `blender/Aburazemi_LowPoly_v9.blend`・`export/Aburazemi_v9.glb`・`renders/v9/` | v9 = 同じ形に動き15本 |
| `godot/models/aburazemi_v9.glb` | 写し（既存の `aburazemi.glb` は差し替えていない） |
| `godot/observation/flight_profile.gd` | 型の入れ物（FlightProfile） |
| `godot/observation/flight_profiles/*.tres` | 型4つ |
| `godot/observation/cicada_pilot_v037.gd` | v036 を引き継ぎ、飛行を型で動かす。飛び立ち・着地のつなぎ、体力 |
| `godot/observation/riverside_flight_observation.gd`・`riverside_v037.tscn`・`川辺の観察v037を開く.command` | 型を選ぶ欄つきの場面 |
| `godot/observation/tests/flight_checks.gd`・`flight_capture.gd` | 点検と撮影 |
| `godot/observation/cicada_pilot_v036.gd` | 動きを借りる部分を共通化。**動きを足した直後に今の動きを再生し直す**修正（下の「気づいたこと」） |

## 画像（MacBook 本体の画面で1回描画）

| 飛び立つ | 左へ曲がって傾く（後ろから） | 驚いて飛ぶ |
|---|---|---|
| ![](checks/stage37_flight/1_takeoff.jpg) | ![](checks/stage37_flight/2_bank_left.jpg) | ![](checks/stage37_flight/3_startled.jpg) |

| 疲れて飛ぶ（脚が垂れる） | 着地の構え（脚を前へ） |
|---|---|
| ![](checks/stage37_flight/4_tired.jpg) | ![](checks/stage37_flight/5_landing.jpg) |

動きの一覧（Blender）：`blender/renders/v9/actions_side_FlyFast_FlyTired_TakeOff_Land.png`

## 確かめたこと

- [飛び方の点検 46項目](checks/stage37_flight/flight_checks.log)：動き8本の追加と繰り返し設定、型4つ、飛び立ちが少しずつ上がる、加速（0.1秒で 9 cm/秒 → 1.6秒で 40 cm/秒）、まっすぐ飛ぶと水平、曲がる速さの上限、左へ曲がると左へ傾く（約25°）・まっすぐに戻ると戻る、驚き（75 cm/秒・横に約5cm ふらつく・羽ばたき速い）、小型の型は ふつう の約1.9倍速く曲がる、体力が尽きると疲れた型へ（選んだ型は保持）、疲れると沈んで自分で降りる・Land を再生して Idle に戻る・降りたら選んだ型へ、J で着地、高さの上限、停止、幹にとまる → 登れる → 幹から飛び立つ、終了時の復元、v037 の場面の型の欄（4つ・選ぶと切り替わる）
- 第36段階の点検（[32](checks/stage37_flight/walk_checks_regression.log)・[14](checks/stage37_flight/riverside_walk_checks_regression.log)項目）と [v035 の操作 40項目](checks/stage37_flight/pilot_checks_v035_regression.log) も通る

## 気づいたこと・まだのこと

- **Godot 4.6.2 の落ちる不具合を避けた**：動きを足して全部で15本ほどになると、Godot が動きの一覧を作り直し、再生中の動きへの参照が古くなる。そのまま再生位置を指定（seek）すると落ちる。動きを足した直後に今の動きを再生し直すことで避けた（`cicada_pilot_v036.gd` の `_add_actions`）。点検中にこの不具合で Godot が何度か落ち、macOS のクラッシュの記録が出た
- 型の数値は仮。特に種類ごとの違いは、参考動画で確かめてから決める（計画の 3章）
- 飛行中のカメラ（後ろから追う視点）は未着手（計画の 4-3）
- 「驚き」に自動で切り替わるきっかけ（近づかれた・セミファイナル）は未実装。今は型の欄で選ぶ
- 種類ごとのモデル切り替えは未対応（型に `species` の欄だけある）
- 曲がるときの傾きは体全体を回している。翅の左右差（内側の翅を小さく打つ）は入れていない
- `PROGRESS.json` は未記入（第36段階と同じ理由）

## 決めずに進めたこと（計画の 5章の仮の答え）

- 操作の感じ：中くらい（なめらかに加速・減速するが、すぐ応える）
- 最初の状態：「驚き」と「疲れ」
- 種類：アブラゼミのみ。小型の型は数値だけの仮
