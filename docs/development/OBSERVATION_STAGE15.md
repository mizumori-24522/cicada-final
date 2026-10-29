# 第15段階：風にゆらぎを加える（観察 v015）

2026-10-29。穏やかな風が時折少し強まり、草・枝葉・落ち葉が同じ風に反応するようにした。第16段階の木の部品化・複数配置は、持ち主とClaudeの相談待ちで未着手。

## 試し方

Finderで `/Users/mizumori/cicada-final/godot/observation/風のゆらぎを観察する.command` をダブルクリック。

1. Gで足元の草、Lで枝葉へ寄る。
2. 詳細欄の **ひと吹き試す** を押す。約7秒で風が強まり、穏やかな風へ戻る。
3. **風にゆらぎを加える** をOFFにすると、約1.5秒かけて一定の風へ戻る。ONも滑らかに切り替わる。
4. 下へスクロールして **風の強さ（基準）** を変える。0なら波が来ても無風。上の「今の風」で一時的な強さを確認できる。
5. 「一枚落として見る」で落ち葉を追う。その状態で「ひと吹き試す」を押してもよい。Spaceで停止・再開、Pで撮影、Oで全景へ戻る。
6. Rで時計と葉を片付け、昼・基準風0.5・ゆらぎONの初期状態へ戻す。

停止中に「ひと吹き試す」を押したときは、Spaceで再開すると風の波が進む。ゆらぎのON/OFFは次回へ保存せず、基準風量は従来の設定保存を使う。

## プレビュー

![ひと吹きの実描画](checks/stage15_godot/gust_preview.gif)

0.2秒ごとの実描画40枚、約8秒、1280×800px。基準0.5から手動のひと吹きを試した抜粋。画像の縮小・減色だけを行い、動きを生成・加筆していない。連続再生の継ぎ目は抜粋のループ。

- [草：一定風／ひと吹きのピーク（5760×1890px）](checks/stage15_godot/grass_comparison.png)
- [枝葉：同じ比較（5760×1890px）](checks/stage15_godot/leaves_comparison.png)
- [風に流れる落ち葉](checks/stage15_godot/leaf_in_gust.png)／[夕方](checks/stage15_godot/grass_evening.png)／[操作画面](checks/stage15_godot/ui.png)

原寸画像は2880×1800px。同位相の比較は時刻3.5秒・基準0.5を固定し、実効風量0.5／0.95だけを切り替えた。GIFの代表3枚は `grass_00.png`・`grass_17.png`・`grass_35.png`。中間40枚は撮影時の/tmpに保存した。

## 仕組みと保存

新しい `wind_gust.gd` が草の時計と基準風量を読み、描画へ渡す実効風量を求める。

- 自動の波は最初が約4秒後、以後24秒おき。1回7秒のsin²の曲線で、倍率1〜1.9倍。基準0.5なら最大0.95、全体の上限は既存の風量2。
- 「ひと吹き」は同じ7秒の波を始め、その後の自動の波は24秒後へ送る。連打でもその瞬間の風量から補間し、急に跳ねない。
- 草の `wind_strength` プロパティと保存設定には基準値だけを残し、草のシェーダーへ実効値を渡す。草を混合・各種類・従来版へ切り替えたときも同じ波を使う。
- 第15段階だけの `gust_tree_wind.gd` で、枝葉の風も同じ実効値へ合わせる。落ち葉は既存の仕組みで木の風量を読むため、同じ値で流れる。
- 草の時計→ゆらぎ→枝葉→落ち葉の順に更新。GodotのTIMEや独立した時計は追加しない。一時停止中は波の位相も止まり、再開で続きから進む。
- 新規の `gust_observation.gd/.tscn` が第14段階を継承する。元の草・枝葉・落ち葉ヘルパーとシェーダー、旧シーン、モデルは変更していない。Blender作業・素材の差し替えもない。

太い幹と足場は静止。木の風揺れをOFFにすれば枝葉だけ静止し、草や落ち葉の風は継続する。

## 確認結果

- [headless40項目](checks/stage15_godot/wind_gust_checks.log)：60秒の曲線の連続性・周期・範囲・無風、草5モードでの一致、基準風量の保存、ON/OFF・ボタン連打、実際の落ち葉の流れ、停止再開、距離表示、足場、Rを確認。
- 落ち葉は同じ位置・乱数・4秒間で比較し、ひと吹きのある方が一定風よりX方向へ約0.229m多く流れた。個別の軌跡を再現する簡易演出の確認値。
- [統合検証](checks/stage15_godot/validate.log)：33骨・7動作・3足場と既存の移動・樹皮・影等を確認。エラー・警告なし。
- [実表示](checks/stage15_godot/report.json)：入力13・風9項目成功。草と枝葉の風量一致、落ち葉の流れ、無風、停止再開、リセットを確認。エラー・警告なし。
- MacBook内蔵screen 0で**1回だけ**の表示起動。[直前の画面構成](checks/stage15_godot/display_setup.json)。昼夕・草・葉・落ち葉を同じ起動へ集約した。
- [画像6条件](checks/stage15_godot/image_checks.json)：原寸・保存・全検証・一定風との描画差を確認。差の量は画質の点数ではない。速度計測は行っていない。

120案の065は見た目の部分を実装。音の反応が未導入なので、065・062は部分完了のまま記録する。音素材は持ち主とClaudeの相談待ち。第15段階の依頼範囲は完了。

実装のコミットはHANDOFF冒頭に記載する。

```sh
/Applications/Godot.app/Contents/MacOS/Godot --headless --editor --path godot --import
/Applications/Godot.app/Contents/MacOS/Godot --headless --path godot --script res://observation/tests/wind_gust_checks.gd
/Applications/Godot.app/Contents/MacOS/Godot --headless --path godot res://observation/gust_observation.tscn -- --session-settings=/tmp/semifinal-gust-check.cfg --gust-validate
```

描画の再記録は `--gust-captures=絶対パス`。内蔵の画面番号を確認し、Godot側へ `--screen N` を指定する。GIFと比較画像は `blender/scripts/compose_gust_checks.py` で組み立てる。テスト設定は通常の設定と分ける。

## 残る点

風向きは従来通りで、風量の波だけを追加した。風の塊が木から草へ空間的に移動する流体計算ではなく、風の強まりを共通に渡す簡易表現。周期と強さは今後の美術調整候補。実際の風速m/sを示す数値ではない。

落ち葉の接触や寿命など、第14段階の簡略化は継続。音は未導入。第16段階の木の形・種類・本数・配置方針は相談してから選び、今回は変更していない。
