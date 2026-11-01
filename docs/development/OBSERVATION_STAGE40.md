# 第40段階：驚きのきっかけ・セミファイナル（川辺の観察 v040）

2026-11-02、Claude。案124「驚き・疲れへ切り替わるきっかけ」。疲れて力尽きた蝉が仰向けになり、J で暴れて（セミファイナル）、最後の力で驚いて飛ぶ流れを作りました。題名『蝉Final』の場面です。

## 試し方

`godot/observation/川辺の観察v040を開く.command`（Godot.app が必要）。詳細→観察→「蝉を操作する」ON。

1. J で飛び立ち、しばらく飛ぶ（「ふつう」は40秒、「驚いて」は12秒で疲れる。すぐ試すなら「飛び方の型」で「疲れて飛ぶ」を選ぶ）
2. 疲れると沈んでいき、地面の近くで力尽きて**仰向け**になる（脚を上に向けて、ゆっくり動かす）。歩けない
3. **J** で**セミファイナル**：仰向けのまま回りながら翅を打ちつけて暴れる（1.3秒）
4. **最後の力**で驚いて飛ぶ（速い・ジグザグ・体力8秒）。尽きるとまた疲れて、仰向けに戻る
5. 仰向けのまま J を押さずに25秒たつと、**動かなくなる**（脚を縮めて閉じる）。「操作の出発点へ戻る」でやり直し。詳細→観察「仰向けのまま25秒で動かなくなる（仮）」で OFF にできる

ふつうに J で降りたときは、仰向けにならず立って止まります。

## 作ったもの

| ファイル | 中身 |
|---|---|
| `godot/observation/cicada_pilot_v040.gd` | v037 を引き継ぎ、仰向け（onback）・セミファイナル（final）・動かない（dead）の3つの状態を追加 |
| `godot/observation/flight_profiles/abura_final.tres` | 「最後の力」の型（驚きより荒く、体力8秒）。「飛び方の型」の欄には出さない |
| `godot/observation/riverside_final_observation.gd`・`riverside_v040.tscn`・`川辺の観察v040を開く.command` | 場面と起動。「動かなくなる」の ON／OFF |
| `godot/observation/cicada_pilot_v037.gd`（修正） | ① 飛行の下限を「地面からの高さ」に（固定の 0.045m だと、地面が低い所で浮いたまま降りられなかった）② 区画の端でも上下の動きは続ける ③ 真下が「地面」と認識されない所でも、平らなら力尽きて降りる |
| `godot/observation/tests/final_checks.gd`・`final_capture.gd` | 点検と撮影 |

秒数は `cicada_pilot_v040.gd` の `FINAL_TIME`（暴れる時間）・`dead_after`（動かなくなるまで）で変えられます。

## 画像（MacBook 本体の画面で1回描画）

| 力尽きて仰向け | セミファイナル | 最後の力で飛ぶ |
|---|---|---|
| ![](checks/stage40_final/1_on_back.jpg) | ![](checks/stage40_final/2_semi_final.jpg) | ![](checks/stage40_final/3_burst.jpg) |

## 確かめたこと

- [セミファイナルの点検 28項目](checks/stage40_final/final_checks.log)：ふつうの着地は立つ、疲れて力尽きると仰向け（OnBack）、仰向けでは歩けない、J で Final・暴れている間の J は無視、1.3秒で最後の力（FlyFast・速さ約70cm/秒）、回数を数える、尽きるとまた仰向け、放っておくと Dead・Dead では J も歩きも効かない・出発点へ戻ると生き返る、0秒設定なら動かなくならない、v040 の場面（ON／OFF の欄、追うカメラと花はそのまま）
- 前の段階：[飛び方46](checks/stage40_final/flight_checks_regression.log)・[追うカメラ14](checks/stage40_final/follow_checks_regression.log)・[花25](checks/stage40_final/flower_checks_regression.log)・[歩く32](checks/stage40_final/walk_checks_regression.log)・[場面14](checks/stage40_final/riverside_walk_checks_regression.log)・[v035操作40](checks/stage40_final/pilot_checks_regression.log)項目、すべて通る

## まだのこと・決めてほしいこと

- **持ち主の方針（2026-11-02）**：『蝉Final』はもともと「蝉の最期」の意味。**動かなくなる（Dead）は入れる方向**で、仰向け・セミファイナル・Dead などの状態はそれぞれあってよい。25秒という秒数と、最期の見せ方（終わりの画面など）は未定
- 「近づかれたら驚いて飛ぶ」きっかけ（観察のカメラや他の生き物が近づく）は未作成。今のきっかけはセミファイナルだけ
- 仰向けから自分で起き上がる（実物はできることもある）は入れていない
