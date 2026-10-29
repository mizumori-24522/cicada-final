# 第11段階：葉と細枝を風で揺らす v011

2026-10-29。追加2パートの2つ目。第10段階の距離表示を保ち、草と同じ風の強さ・向き・時計で、新版の木の葉と細枝を控えめに動かす。

## 開く・試す

`/Users/mizumori/cicada-final/godot/observation/木の風を観察する.command` をダブルクリック。Godotでは `wind_observation.tscn` を開いてF6。

1. **L／葉**で枝葉へ寄る。
2. 詳細欄の **木の風揺れ** をON/OFFして比べる。
3. 下へスクロールし、**風の強さ（草・木）** を0〜1で変える。0なら無風。
4. Spaceで止め、角度を変える。もう一度Spaceで同じ時刻から進む。Pで写真、Rで初期化。

木の風は「木と切り株：新版」「木：ゲーム用の軽量版」へ適用。旧木・原型を選んだ間はチェックを無効にする。太い幹・地面・蝉の足場は動かさない。木の揺れのON/OFFは保存せず、起動とRでONへ戻る。風の強さは従来の保存設定を共用する。

## 見た目と動き

太い幹から1cm以内の細枝の頂点は固定し、約66cmまでに揺れの重みを増やす。幹から離れた細枝・葉へ最大2.5cmの横揺れ、葉先へ最大4mmの小さな揺れを加える（風1の場合）。通常の風0.5では半分。強度2までの内部設定にも対応し、描画範囲の余白8cmを確保した。

葉は根元の小さな揺れから先端へ重みを増やす。第10段階の近表示と簡略形で全41,472枚の根元・先端の重みを照合し、誤差0を確認した。距離切替で風の時計や強さをリセットしない。

動きはGodotのシェーダーで付ける。Blenderの `Tree_Wind_v001.blend` は風の重みを保存した枝葉の部品ファイルで、Blender上に風のアニメーションを入れたものではない。環境全体の制作ファイルは引き続き `Meadow_Observation_v004.blend`。

![木の風の短いプレビュー](checks/stage11_godot/wind_preview.gif)

GIFは1280×800px、0.2秒刻み16枚の約3秒分を繰り返す抜粋。実際のゲーム内では連続して時間が進む。元の代表4枚は2880×1800pxで保存している。

- [時刻0秒](checks/stage11_godot/wind_00.png)／[1秒](checks/stage11_godot/wind_05.png)／[2秒](checks/stage11_godot/wind_10.png)／[3秒](checks/stage11_godot/wind_15.png)
- [時刻0秒と1秒の原寸比較](checks/stage11_godot/wind_time_comparison.png)：5760×1890px
- [風の中の近表示](checks/stage11_godot/wind_near.png)／[簡略表示](checks/stage11_godot/wind_simple.png)／[夕方](checks/stage11_godot/wind_evening.png)
- [全景・風OFF](checks/stage11_godot/overview_wind_off.png)／[ON](checks/stage11_godot/overview_wind_on.png)／[操作画面](checks/stage11_godot/ui.png)

GIFと比較画像は保存フレームの縮小・並べ替えで、動きや描画部分を生成・加筆していない。全16枚の中間PNGは撮影時の/tmpに出力し、再撮影すると新しいフォルダへ保存する。

## 検証

- 風の重みの独立検証5条件成功。全41,472枚の根元・先端が一致、枝の固定点と有限値を確認。
- Godotのheadless検証34項目成功。草との時計・強さの一致、停止と再開、無風、描画範囲、旧草を選んだ場合の風の参照、距離切替、太い幹・蝉・カメラ・3足場・3接触判定、Rと設定を確認。
- 第10段階の37項目を再実行して成功。メッシュ交換APIの追加は従来シーンの動作を変えていない。
- 33骨・7動作と移動10項目、木5・地面3・葉1・風1項目の検証も成功。
- MacBook内蔵screen0で1回のMetal表示。入力13項目・風8項目が成功し、errorsとwarningsは空。草と木の時計は同じ値で進み、停止中は変わらない。
- 無風の新シェーダーと従来材質の画像を比較し、RGB平均絶対差は0.133/255。完全に同じ画素にはならないが、色味の大きな変化はなかった。風の時刻0秒と1秒では、差が4/255を超える画素が565,886あり、葉・細枝と影の動きを実画像で確認。

全景・昼・風0.5で、蝉だけを止め草の時計を進めた条件を比較した。0.5秒準備後2秒ずつ採取し、OFFの平均16.691ms（120フレーム）、ONは16.666ms（121フレーム）。短い1試行で明確な時間差はなく、速度改善や全環境でのfpsを保証する測定ではない。Mobile/Metal/Apple M2、実画像2880×1800px。

[重みの検証](checks/stage11_weight_checks.json)／[風の実シーン](checks/stage11_godot/tree_wind_checks.log)／[距離表示の再確認](checks/stage11_godot/leaf_detail_regression.log)／[描画レポート](checks/stage11_godot/report.json)／[画像の確認値](checks/stage11_godot/image_checks.json)／[骨と動作](checks/stage11_godot/validate.log)。

## 保存・今後

元の枝と葉の頂点位置・接続・材質は保持し、風の重みをUVへ追加した専用GLB `tree_wind_v001.glb` を読む。元のGLB・蝉v7・地面v004・過去の観察シーンは維持。生成は `build_tree_wind_stage11.py`、重み検証は `check_tree_wind_stage11.py`、GIFと画像確認は `compose_tree_wind_checks.py`。既存の風資産を上書きしない。

風の時計にはGodotのTIMEを使わず、現在選択中の草の時計を読み、一時停止とRに連動させる。UV0が風の重み用なので、今後葉へテクスチャを付ける際は色用UVと分ける。太い幹は固定した簡易表現で、枝同士の物理連成、揺れる高い枝へ蝉を載せる追従、変形に合わせた細かな法線更新は今後の対象。

120案の064を完了。062は草・枝・葉の風を共通化したが、音が未導入なので部分完了。音素材は引き続き持ち主とClaudeの相談待ち。本編ルールは未確定。

```sh
/Applications/Godot.app/Contents/MacOS/Godot --headless --path godot \
  --script res://observation/tests/tree_wind_checks.gd
/Applications/Godot.app/Contents/MacOS/Godot --headless --path godot \
  res://observation/wind_observation.tscn -- \
  --session-settings=/tmp/semifinal-wind-validate.cfg --wind-validate
/Applications/Godot.app/Contents/MacOS/Godot --screen 0 --path godot \
  res://observation/wind_observation.tscn -- \
  --session-settings=/tmp/semifinal-wind-captures.cfg \
  --wind-captures=/絶対パス/保存先
```

画面番号は接続構成に合わせて内蔵を確認してから指定する。
