# 第14段階：時折、葉が落ちる（観察 v014）

2026-10-29。落ち葉の依頼をこのチャットで実装。樹冠から少数の葉がひらひら落ち、草と同じ風に流される演出を追加した。第13段階までの樹皮・光・風・蝉の動作を引き継ぐ。

## 起動して試す

Finderで `/Users/mizumori/cicada-final/godot/observation/落ち葉を観察する.command` をダブルクリックする。Godotでは `falling_leaf_observation.tscn` を実行する。

1. 「詳細を開く」→ **一枚落として見る**。葉の近くへカメラが移り、その一枚を追う。
2. Spaceで停止・再開。止めたまま右ドラッグ・2本指で角度を変え、Pで写真を撮れる。
3. Oで全景へ戻る。「時折、葉が落ちる」で演出をON/OFFできる。
4. 風の強さ（草・木）を変える。0でも重力で落ち、横へ流れる動きがなくなる。昼／夕方も試せる。
5. Rで葉を片付け、通常の観察状態へ戻す。起動とRは落ち葉ON。選択は次回へ保存しない。

「一枚落として見る」は演出の確認用。停止中に押した場合はSpaceで再開すると葉が動き始める。葉が消えた後はカメラがその場に留まり、Oなどで別の視点へ戻せる。

## プレビュー

![落ち葉の実描画](checks/stage14_godot/falling_leaf_preview.gif)

1280×800px、0.4秒ごとの実描画40枚、約16秒の抜粋。カメラは同じ一枚を追っている。GIFは保存したGodotの画像を縮小・減色したもので、動きを生成・加筆していない。

- [落下中と着地の原寸比較：5760×1890px](checks/stage14_godot/falling_leaf_comparison.png)
- [発生時](checks/stage14_godot/leaf_00.png)／[4秒](checks/stage14_godot/leaf_10.png)／[8秒](checks/stage14_godot/leaf_20.png)／[12秒](checks/stage14_godot/leaf_30.png)／[15.6秒・着地後](checks/stage14_godot/leaf_39.png)
- [夕方](checks/stage14_godot/leaf_evening.png)／[全景](checks/stage14_godot/overview.png)／[操作画面](checks/stage14_godot/ui.png)

原寸PNGは2880×1800px。GIFと静止画は同じ実装で進めた確認用の葉。中間40枚は撮影時の/tmpに出し、代表5枚をリポジトリへ保存した。

## 追加した内容

- 新しい `falling_leaves.gd` が、実際の葉の位置から間引いた1,804箇所を発生候補として読む。元の葉・枝・幹のメッシュと材質は変更しない。
- 1枚4三角形の折り目のある葉をコードで作り、緑〜黄土寄りの3色を使用。写真や外部素材の追加はない。Blenderファイルの変更もない。
- 最初は約2.5秒後、その後は6〜10秒おきに1枚ずつ。最大8枚の枠を再利用する（最大32三角形、各葉は個別描画）。確認ボタンで追加した葉も同じ上限に含む。
- 草の風の時計の経過差を読み、1/60秒刻みで重力・回転・風による流れを計算する。木と同じ風の強さ・向きを使う。停止中は位置・回転・寿命・発生間隔も進まない。
- 既存の地面・切り株・幹の衝突へ短い線分を当て、触れた面へ沿わせて止める。約4秒残り、続く2秒で小さくなって枠を返す。長時間積もらせない。
- 木／葉を非表示にした時、旧環境／原型へ切り替えた時は演出も隠して停止。戻すと続きから再開する。演出OFFは出ている葉を片付ける。
- ON/OFFと確認ボタン、葉への追従は新しい継承シーン内だけに追加した。

## 検証

- [headlessの40項目](checks/stage14_godot/falling_leaves_checks.log)：無風でも落下、横流れなし、風向反転、回転、時間刻みの違い、発生間隔、50秒の上限・着地・消去、満杯、旧環境／葉の非表示、近／簡略、停止・再開・R、元メッシュ・蝉・足場維持。
- [統合検証](checks/stage14_godot/validate.log)：33骨・7動作と既存の移動、3足場、木・地面・葉・風・影を確認。エラー・警告なし。
- [MacBookの実表示](checks/stage14_godot/report.json)：入力13項目と落ち葉8項目が成功。落下、地面への接触、消去、停止と再開を確認。エラー・警告なし。
- 表示は**内蔵screen 0で1回**。直前に[画面構成](checks/stage14_godot/display_setup.json)を読み、LG側では起動していない。
- [画像5条件](checks/stage14_godot/image_checks.json)も成功。今回は速度計測をしていない。

## 保存・引き継ぎ

新しい起動口は `落ち葉を観察する.command`、シーンは `falling_leaf_observation.gd/.tscn`。`shadow_observation` を継承する。原本、蝉、樹皮、葉の距離表示と風のコード、旧版シーンは保持している。

120案へ追加した演出として進捗JSONの `additional_features` に記録した。111の「地面の小物セット」全体の完成には数えていない。音は引き続き持ち主とClaudeの相談待ち、本編のルールと結末は未確定。

実装の保存コミットはHANDOFF冒頭の第14段階に記載する。

```sh
/Applications/Godot.app/Contents/MacOS/Godot --headless --editor --path godot --import
/Applications/Godot.app/Contents/MacOS/Godot --headless --path godot --script res://observation/tests/falling_leaves_checks.gd
/Applications/Godot.app/Contents/MacOS/Godot --headless --path godot res://observation/falling_leaf_observation.tscn -- --session-settings=/tmp/semifinal-falling-check.cfg --falling-validate
```

再撮影は `--falling-captures=絶対パス`。その時点の内蔵画面番号を調べGodot側の `--screen N` も指定する。画像の組立は `blender/scripts/compose_falling_leaf_checks.py`（保存済みPNGだけを使用）。テスト設定は通常の利用者の設定と分ける。

## 残っていること

装飾用の葉を発生させる方法で、樹冠の元の葉を一枚ずつ削除しているわけではない。発生位置の木の揺れは近似で、元の一枚と完全な形・姿勢・動きを接続するものではない。樹冠の枚数は減らない。

軽い演出として、空気抵抗・揚力・枝への引っ掛かりは簡略化している。草・花・小石や細枝には衝突がなく、葉の中心の線分で接触を調べるので、端が面へ少し入る場合がある。処理が1秒以上止まった復帰時は一度の進行を1秒までに抑える。

落ち葉の大きさ・色・頻度、着地後の消し方は今後の美術調整候補。カメラは1フレーム前の葉位置へ追従する。今回の木1本向けの試作で、複数の木の発生範囲・上限・観察カメラの統合はこれから。
