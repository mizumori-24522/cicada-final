# 第27段階：根元と道端の小物（v027）

2026-10-31。枯れ葉・小枝・小石をそれぞれ2種類ずつ作り、木の根元と道端の6か所へ偏らせて配置した。全面を均一に埋めず、土の見える場所も残す。

![地面の小物](checks/stages27_30/native/litter_on.png)

[小物なし](checks/stages27_30/native/litter_off.png)／[Blenderの素材見本](checks/stages27_30/blender_details.png)。Godot画像は2880×1800px。

最新のまとめ版は [v030](OBSERVATION_STAGE30.md)。観察開始後、詳細→観察→**地面の小物へ寄る**。詳細→木と風→**根元と道端の枯れ葉・小枝・小石**で切り替える。単独の確認版は `/Users/mizumori/cicada-final/godot/observation/地面の小物を観察する.command`。

小物は80個、6つのMultiMeshへまとめ、5,224三角形。生成seedは27031で再起動しても同じ配置になる。元の地面の形とUVは変更しない。地面へのレイで置き、切り株の直近と地面の生体足場は空けた。小物に衝突形状を追加せず、カメラや蝉が細かな枝に引っ掛かる挙動は加えていない。描画速度の比較は未計測。

素材は `/Users/mizumori/cicada-final/blender/environment/Meadow_Details_v001.blend`。`Export_Details` は原点・縮尺1の原寸素材、`Preview_Showcase` は並べて見るための見本。見本の抜け殻だけ3倍表示で、ゲームへの書き出しは実寸。形・色・葉脈は自作し、外部の写真やモデルは使用していない。

生成は `blender/scripts/build_meadow_details.py`、配置は `godot/observation/ground_details.gd`。資産は `godot/models/environment/details/`。今は少数の静止した飾りで、以前の「時折落ちる葉」とは別。小物を拾う遊び、季節による増減、風での移動は未実装。
