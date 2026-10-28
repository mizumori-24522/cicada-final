# 第3段階：足場と移動の観察試作 v003

2026-10-28、Codex。草原観察v002を使い、蝉を切り株・幹・地面へ姿勢付きで配置し、実際に移動する飛行・落下を確認する段階。蝉のモデル・リグ・7アクションは作り直していない。

## 起動と操作

Macでは `godot/observation/動作観察を開く.command` をダブルクリック。初回インポート後に起動する。

```sh
/Applications/Godot.app/Contents/MacOS/Godot --headless --editor --path godot --import
/Applications/Godot.app/Contents/MacOS/Godot --path godot res://observation/motion_observation.tscn
```

Godotエディタでは `motion_observation.tscn` を選んでF6。元ビューア、v001、草原観察v002もそれぞれ起動できる。

| 操作 | 内容 |
|---|---|
| 切り株／幹／地面ボタン | その足場へ配置し、接写へ切り替える |
| 全景O／接写C／見上げU | 登録した視点へ移る |
| 3またはF | 切り株→幹→地面→切り株の順に次の足場へ飛ぶ |
| 4またはD | 指定した地面の着地点へ落下し、仰向けへつなぐ |
| 1・2 | とまる／鳴く |
| 5・6・7 | 地面で仰向け／セミファイナル／動かない姿を確認 |
| ドラッグ・2本指／ホイール・ピンチ | 視点を回す／寄る・引く |

7種類の動作は従来どおり利用するが、3と4には位置移動を接続した。低い場所からの落下確認では、見える高さを確保するため体を0.9m上げて開始する。これは観察用の試験操作で、本編ルールではない。

## 変更の意図

従来のFly／Fallはその場の骨アニメーションだったため、体全体の位置移動を別の制御へ分けた。`cicada_motion.gd` は秒単位で経路を進め、飛行では弧・進行方向・到着姿勢を合わせ、到着後Idleへ戻す。落下後はOnBackへ移る。新しい配置や動作を指定すると移動を取り消し、古い到着処理を残さない。

`perch_setup.gd` は地面・切り株・軽量木の幹に各1つ、計3つの衝突形状を生成する。葉・小石・花は対象外。地面と幹はレイで接触点と法線を取得し、足裏から体中心まで約0.0163mと小さな余裕を足して配置する。切り株は従来の配置値を使用する。幹では頭が上、背中が表面の外側を向くようにする。

接写の注視点は蝉の移動量へ追従する。カメラには地面関数による高さ制限と、直前の視点から半径2cmの球を移動させるsweepを加えた。注視点が幹の中にあってもカメラを幹へ引き寄せないよう、注視点からの射線は使わない。初めから表面に重なっている場合は脱出を妨げないためsweepを省く。登録視点への切替は瞬間移動として扱い、途中の幹で止めない。この例外があるため、あらゆる配置でのカメラ衝突を解決したとは扱わない。

## 確認した範囲

- 模擬AnimationPlayerによる移動制御：**208条件成功**。30／60fpsでの到着、落下高さの単調減少、有限姿勢、取り消し、未知の足場・動作の拒否を確認。
- 実際のGLBによるheadless検証：**足場・飛行・落下の10項目成功**。3足場の位置・有限姿勢、幹への到着とIdle、地面への到着とOnBackを確認。元の33骨・7動作・寸法検証も成功。
- 描画起動：**既存13項目の入力確認成功**。別途F／Dでの移動開始・着地・OnBackの4項目も成功。
- 簡単な床・幹のfixtureでも、3足場の取得と球sweepによる壁・床での停止を確認（`checks/stage3_godot/perch_checks.log`）。
- Mac／Godot 4.6.2／Mobile・Metal。保存画像2880×1800px（論理1440×900）。この試作では性能計測を採取していないため、reportのframe_msが0でも高速化の意味ではない。

結果は [描画レポート](checks/stage3_godot/report.json)、[実モデル検証ログ](checks/stage3_godot/validate.log)。画像は同フォルダの `perch_stump.png`、`perch_trunk.png`、`perch_ground.png`、`flight_midpoint.png`、`flight_landed.png`、`fall_midpoint.png`、`fall_onback.png`、`final.png`、`dead.png`。

再確認コマンド：

```sh
/Applications/Godot.app/Contents/MacOS/Godot --headless --path godot \
  --script res://observation/tests/motion_checks.gd
/Applications/Godot.app/Contents/MacOS/Godot --headless --path godot \
  res://observation/motion_observation.tscn -- --motion-validate
/Applications/Godot.app/Contents/MacOS/Godot --path godot \
  res://observation/motion_observation.tscn -- --motion-captures=/絶対パス/保存先
```

## 残り

- 六本の脚をそれぞれ表面へ合わせるIKは未実装。幹では部品の浮き・めり込みを引き続き確認する。
- 落下は重力計算と連続衝突による自由落下ではなく、指定着地点への下降補間。飛行も途中の障害物を避ける経路探索はない。
- 鳴き声・風音は未接続。「鳴く」は姿勢の確認。
- Finalの後に自動で別状態へ進む演出は未実装。状態は確認用に切り替える。
- 木の表示切替は見た目の比較用。非表示にしても幹の衝突形状と足場は残る。
- リグ・元のGLB・Blenderの形は変更していない。既存OnBackアニメが反転するため、移動側で二重に180度回さない。
- 脚の開閉だけで実物の生死を断定しない。現在の状態名・姿勢はゲーム用の表現。

形を再確認するときは、[アブラゼミ写真の閲覧ページ](/Users/mizumori/SemiFinal/references/cicadas/aburazemi/index.html)と[不足資料](/Users/mizumori/SemiFinal/references/cicadas/aburazemi/missing_views.md)を参照。資料はリポジトリ外のこのMacにあり、他PCでは同じパスがない場合がある。写真をゲームのテクスチャへそのまま組み込んではいない。
