# 🪲 蝉Final 引き継ぎメモ（2026-10-13 時点・v7 まで）

Claude Code / Codex どちらが読んでも作業を続けられるように、ここまでの経緯・ルール・次の作業をまとめたもの。

## 1. プロジェクト概要
- タイトル：**蝉Final**（「セミファイナル」＝仰向けで死んだふりをして、近づくと暴れる蝉、との掛け言葉）
- 内容：蝉（アブラゼミ）の最期を描く PC ゲーム。蝉は 3DCG で、動きが見えることが主役
- 方針：**プレイヤーは蝉を直接操作しない**（観察・見守り・環境への間接操作などを検討中）
- 進め方：先に構成要素（🔊鳴き声／🌀蝉の動き／🪶翅の稼働）を作り、全体のゲームデザインは後で決める
- ゲームエンジン：Godot 4.6（蝉ビューアを `godot/` に作成済み）
- 雰囲気の参考：日本の夏の坂道、電柱、入道雲、自転車（アニメ調の背景）

### ゲームアイデア候補（未決定）
- A. セミファイナル判定：道に落ちた蝉が生きているか死んでいるかを見極め、近づく／避ける／木に戻す
- B. 観察型：カメラ・時間・天気だけを操作し、蝉の最期を見届ける
- C. 環境の間接操作：風・木陰・雨で最期の数時間を変える（結末を分岐）
- D. 一夏の図鑑：アブラゼミ → ミンミンゼミ → ツクツクボウシ → ヒグラシと季節が移る

### まだ決めていないこと
- カメラの距離（遠景か、マクロ視点か）→ モデルの作り込み度合いが変わる
- 絵柄（リアル寄りか、アニメ調・トゥーン調か）
- プレイヤーの役割、プレイ時間、終わり方、雰囲気（切なさ寄りかドッキリ寄りか）
- 虫が苦手な人への配慮

## 2. ファイルの場所
- リポジトリ：`/Users/mizumori/cicada-final/`（GitHub の非公開リポジトリ `mizumori-24522/cicada-final`）
  - 2026-10-28 に3か所からここへ集めた。元の場所にはリンクを残してあるので、古いパスでも開ける
    （`~/Documents/Blender/Aburazemi` → `blender/`、`~/godot-projects/semi-final` → `godot/`、`~/box_free🍀/蝉Final/HANDOFF_蝉Final.md` → この `HANDOFF.md`）
  - .blend の参照画像は古いパス（`~/Documents/Blender/Aburazemi/reference/`）で記録されている。リンクがあるのでこの Mac では表示される
```
blender/
├─ Aburazemi_LowPoly.blend      v1（Codex・素材なし。蜂っぽい）
├─ Aburazemi_LowPoly_v2.blend   v2（写真を参照。翅をたたむ、配色修正）
├─ Aburazemi_LowPoly_v3.blend   v3（体を平たく縮めた。脚を腹側中央へ。頭が箱になってしまった）
├─ Aburazemi_LowPoly_v4.blend   v4（頭・前胸・中胸を写真の輪郭から作り直し。レビュー済み → 3章）
├─ Aburazemi_LowPoly_v5.blend   v5（Claude。形は v4 のまま、骨組みと7つのアクションを追加。Cube 削除）
├─ Aburazemi_LowPoly_v6.blend   v6（Claude。**v2 の体と翅 + v4 の脚**。骨組みなし）
├─ Aburazemi_LowPoly_v7.blend   v7（Claude。v6 に骨組みと7つのアクションを入れたもの）← **いまの最新**
├─ scripts/
│   ├─ combine_v2_body_v4_legs.py  v2 と v4 から v6 を作る
│   ├─ rig_and_animate.py       骨組み・ウェイト・アクションを作り、.blend と .glb を出力する
│   └─ render_check.py          静止4方向とアクション一覧の確認画像を出力する（骨組みなしの版は4方向だけ）
├─ export/Aburazemi_v5.glb, Aburazemi_v7.glb   Godot 用の書き出し（アニメーション7本入り）
├─ reference/                   参照写真（英数字の名前に変更したコピー）
│   ├─ ref_top.jpg / ref_top_angle.jpg / ref_side.jpg / ref_side_tree.png
│   └─ ref_underside_male.jpg / ref_underside_female.jpg   ← 仰向けシーンの重要資料
└─ renders/v2 〜 v7/            各版の4方向レンダー。v5 と v7 には actions_*.png（行=アクション、列=時間）と
                                godot_viewer/（ビューアの画面）、v6 には v4 との比較画像もある

godot/    Godot 4.6 の「蝉ビューア」
├─ main.gd / main.tscn / project.godot
└─ models/aburazemi.glb         export/Aburazemi_v7.glb のコピー（差し替えるときは上書きコピー）
元の写真：/Users/mizumori/セミの写真/（ファイル名に日本語や♀♂が含まれる）
```
- 写真の一部（例：WILDE NATUR の透かし入り）はネット由来と思われる。**形の参考のみに使い、テクスチャとしてゲームに入れない**
- ビューアの注意点（2026-10-13 に実測して直した）
  - 描画方式は **Mobile（Metal）**。GL Compatibility（OpenGL）は Retina の大きさ（2880×1800）だと 60fps を保てず、10秒に43回フレームが遅れた。Metal では1〜2回
  - この Mac は1ポイント=2ピクセル。ウィンドウと文字は起動時に2倍にし、マウスの移動量はポイント単位で扱う
  - 視点の回る速さは既定 0.5°/ポイント（Godot エディタと同じ）。パネルのスライダーで変えられ、次回も覚えている
  - 操作：ドラッグか2本指スワイプで回す、ホイールかピンチで寄る・引く。地面より下まで回して腹側も見られる
  - `Godot --path . -- --screenshots=<フォルダ>` で、ドラッグの模擬・フレーム時間の計測・全アクションの画面保存をまとめて行う

## 3. モデルの現状（v7 時点）
- **v2 に戻って作り直した**。持ち主の感想「v2 はかなり出来が良かった」を受けて各版を測り直した結果：
  - v3 は体を平たく縮めていた（腹は幅0.8倍・厚み0.75倍、翅もそれに合わせて下げた）。頭と胸は箱形に作り直して崩れた
  - 翅の屋根型は v2 の時点ですでに約39°あり、v3 の40°とほぼ同じ（「v3 で屋根型にした」は実質変わっていない）
  - v3 以降で本当に良くなったのは**脚**（腹側の中央から生えて体の下にたたむ）だけ
  - そこで v6 = v2 の Head / Thorax / Abdomen / Operculum / Wing + v4 の脚（1.25倍に戻して足裏を v2 と同じ高さに）
- 部品構成：Head, Thorax, Abdomen, Wing_FL/FR/HL/HR, Leg_L1-3/R1-3, Operculum_L/R（v4 の Pronotum は無い。前胸は Thorax と Head に含まれる）
  - 親子関係は Empty「Aburazemi」→ 骨組み「Aburazemi_Rig」→ 各部品
- フラットな陰影のローポリ
- 向きと大きさ：頭が +Y、背中が +Z、蝉の左が -X。全長（翅の先まで）約80mm で、実物の約1.35倍。足裏は原点より 16.3mm 下
- 参照画像は Empty（Reference_Top / Reference_Right）として配置済み。レンダーには写らない
- `Cube` は v5 で削除済み

### v4 の形のレビュー結果（v6 で v2 の体に戻したことで 1〜4 は解消）
1. **複眼が大きすぎ、茶色い球が頭の横に飛び出している**。写真では頭の両端に収まる黒っぽい半球
2. **頭と前胸のあいだに隙間があり、黒い棒でつながって見える**。写真では頭の後ろが前胸にぴったり付く
3. **前胸が帽子のつばのように横へ張り出し、中胸より広い（幅28mm 対 24mm）**。写真では中胸とほぼ同じ幅で、後ろへ少し広がるだけ
4. **横から見ると体が平たい**。写真では胸が背中側へ丸く盛り上がり、頭は前下がり
5. 脚（腹側中央から出て体の下にたたむ）は良い。翅・腹・腹弁は v2 を平たく縮めたもの（→ v6 で v2 に戻した）

### 骨組みとアクション（v5・v7 共通）
- 骨は33本：Root → Body（胸）→ Head / Abdomen_1〜4 / Operculum_L,R / Wing_FL,FR,HL,HR / 各脚（前脚4節、中・後脚3節）
- アクション（60fps、Dead 以外は繰り返し再生用。.blend ではミュートした NLA トラックに入っている）

  | 名前 | 長さ | 内容 |
  |---|---|---|
  | Idle | 4.0秒 | とまる。お腹の呼吸と、ときどき脚がぴくっと動く |
  | Sing | 3.0秒 | 鳴く。お腹を下げて震わせ、腹弁が開き、翅が少し浮いて共振する |
  | Fly | 0.4秒 | 翅を横に広げて羽ばたく（1周に6回）。脚はたたむ |
  | Fall | 1.0秒 | 体が1回転しながら、左右ばらばらに羽ばたいてもがく |
  | OnBack | 4.0秒 | 仰向け（生きている）。**脚を開いたまま**ゆっくり動く |
  | Final | 2.0秒 | セミファイナル。仰向けで1回転しながら翅を地面に打ちつけて暴れる |
  | Dead | 1.0秒 | 仰向け（死んでいる）。**脚を縮めて閉じ**、動かない |

- 「脚が開いていれば生きている、閉じていれば死んでいる」という見分け方を OnBack と Dead に入れてある（アイデアAの判定にそのまま使える）
- 位置の移動は入れていない（その場で動くだけ）。飛ぶ・落ちるの高さや移動はゲーム側で付ける
- **形を直したら骨組みは作り直す**。部品名さえ同じなら、次のコマンドで骨・ウェイト・アクション・.glb がすべて再生成される：
  ```
  /Applications/Blender.app/Contents/MacOS/Blender -b <形を直した.blend> --python scripts/rig_and_animate.py -- <出力.blend> <出力.glb>
  /Applications/Blender.app/Contents/MacOS/Blender -b <出力.blend> --python scripts/render_check.py -- renders/vN
  ```
  - 前提：脚は6頂点の輪が並んだ筒、翅は膜がマテリアルの1番目・翅脈が2番目、腹の節の境目は y=-14, -22, -30mm。ここを変えるとスクリプトの調整が必要（Pronotum はあってもなくてもよい）
  - 動きの調整は `rig_and_animate.py` の `act_idle` 〜 `act_dead` の数値を変える
- 維持するもの：翅の色（不透明の茶色）、翅脈の線、白いX字、口吻、ローポリの雰囲気
- 未対応：翅のクリーム色のまだら模様（後でテクスチャにする予定）

## 4. 作業ルール
- **作業の前に `git pull`、区切りがついたら commit して `git push`**。Codex と Claude のどちらが作業しても、GitHub の内容を正とする
- .blend は中身を混ぜ合わせ（マージ）できない。**同じ .blend を2人が同時に変えない**。新しい版を作るときは、先に push されている最新を取り込んでから
- **版ごとに新しいファイル名で保存し、過去の版は上書きしない**（v4 → v5 …）
- Codex と Claude は**同じファイルを同時に触らない**。版単位で交代する
- 毎回 `renders/vN/` に top / side / three_quarter / bottom の4方向と、写真との比較画像を出力し、自分でチェックしてから報告する
  - ※ v6・v7 は写真との比較画像をまだ作っていない（v4 との比較画像だけ）
- 写真と照らした解剖学的なポイント：
  - 翅はとまっている時に屋根型（外側へ下がる）。前翅はお腹の先より長い
  - 頭は横長のそら豆形で、両端に複眼が半球状に突き出す
  - 前胸は後ろへ広がる台形、中胸は盾形
  - 脚は腹側の中央から生え、体の下に折りたたむ
  - 腹側は白っぽく節がある。オスには腹弁がある
  - **鳴き声は翅ではなく、お腹の発音膜から出る** → 鳴くときはお腹を震わせる

## 5. 役割分担（案）
- Codex（Blender MCP 設定済み、`~/.codex/config.toml` の `mcp_servers.blender`）：形づくり
- Claude：骨組み（リグ）、アニメーション、Godot への書き出し、各版のチェック
  - Claude Code はこの Mac の Blender 5.0.1 をコマンドラインで動かして .blend を編集・レンダーできる（v5〜v7 はこれで作成）
  - Godot は 4.6.2（/Applications/Godot.app）

## 5.5 クラウド環境（Claude Code on the web）での作業メモ（2026-10-28・作業途中）
- `$BPY_PYTHON`（/opt/tools/bpy/bin/python）は bpy が入っていなかった → `uv pip install --python /opt/tools/bpy/bin/python bpy==5.0.1` で入れて動いた（コンテナが作り直されると消える）
- `$GODOT`（/opt/tools/godot）は存在しない。GitHub から Godot 4.6.2 を取ってくる操作は許可されなかったので未確認
- GPU が無い（/dev/dri も無い）。EEVEE はソフトウェア描画で動くが1枚目に約43秒かかる
- `render_check.py` を直した：`--engine=auto|eevee|cycles|workbench`（環境変数 `CHECK_ENGINE` でも可）。auto は Mac と GPU のある Linux で EEVEE、GPU の無い Linux で Cycles（CPU・32サンプル）。失敗したら EEVEE → Cycles → Workbench の順に切り替える。bpy モジュールからは `$BPY_PYTHON scripts/render_check.py <.blend> <出力フォルダ>` で動く
  - v7 を Cycles で全部描いて EEVEE 版とほぼ同じ見た目になることを確認（約8分）。renders/v7 の既存画像は差し替えていない
- **作業中**：`scripts/reference_compare.py`（写真と v7 を同じ縮尺にそろえ、部品ごとの輪郭を写真に重ねる）。書いたが**まだ一度も動かしていない**。次はこれを動かして `renders/v7/` に比較画像を出し、形の気になる点を報告する
  - 目で測った途中結果（ref_top.jpg、全長80mm にそろえた値）：頭の幅 写真17mm／v7 30mm、中胸の幅 写真19mm／v7 27mm、翅の左右の幅 写真35mm／v7 33mm。**頭と胸が写真の約1.4〜1.8倍太い**。翅は写真より短く、付け根が後ろ寄り

## 6. 次にやること
1. ビューアで7つのアクションを見て、動きの直したいところを決める
   ```
   /Applications/Godot.app/Contents/MacOS/Godot --path /Users/mizumori/cicada-final/godot
   ```
2. v7 の形で進めてよいか決める。さらに形を直すなら v8 として修正 → スクリプトで骨組みを入れ直して v9
   - 気になりそうな点：脚が細め（v2 の前脚にあった太い腿節は無くなった）、上から見ると脚がほとんど体に隠れる
3. 鳴き声の素材を用意する（ライセンスを確認）。`godot/sounds/sing.ogg` に置くと、ビューアの「鳴く」「セミファイナル」で流れる
4. その後：翅のまだら模様のテクスチャ、ゲームデザインの決定（カメラの距離、絵柄、プレイヤーの役割）
