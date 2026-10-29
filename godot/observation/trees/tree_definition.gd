extends Resource
## 資産の配置原点と部位の契約。木の実行時状態は TreeInstance 側に置く。
@export var definition_id := ""
@export var display_name := ""
@export var visual_scene: PackedScene
@export var wind_scene: PackedScene
@export var bark_scene: PackedScene
@export var wood_path := NodePath("TreeWoodGame")
@export var branches_path := NodePath("TreeBranchesGame")
@export var leaves_path := NodePath("TreeLeavesGame")
@export var wind_branches_path := NodePath("TreeBranchesGame")
@export var wind_near_path := NodePath("TreeLeavesGame")
@export var wind_simple_path := NodePath("TreeLeavesSimple")
@export var flakes_path := NodePath("BarkFlakesCloseup")
@export var asset_origin := Vector3.ZERO
@export var bark_color: Texture2D
@export var bark_normal: Texture2D
@export var bark_patch_local := Vector3(0, 1.3, 1)
@export var leaf_preview_local := Vector3(0, 7.5, 3.5)
@export var perch_ray_from := Vector3(0, 1.3, 5)
@export var perch_ray_to := Vector3(0, 1.3, -2)
@export var perch_retry_heights := PackedFloat32Array([0, 0.5, 0.9])
@export var leaf_seed := 16029

func validate() -> Array[String]:
	var errors: Array[String] = []
	if definition_id.strip_edges().is_empty(): errors.append("definition_id が空です")
	if display_name.strip_edges().is_empty(): errors.append("display_name が空です")
	if visual_scene == null: errors.append("visual_scene がありません")
	if wind_scene == null: errors.append("wind_scene がありません")
	if bark_scene == null: errors.append("bark_scene がありません")
	if bark_color == null or bark_normal == null: errors.append("樹皮の色・法線画像がありません")
	for point in [asset_origin, bark_patch_local, leaf_preview_local, perch_ray_from, perch_ray_to]:
		if not point.is_finite(): errors.append("定義の基準座標が有限値ではありません")
	if perch_ray_from.is_equal_approx(perch_ray_to): errors.append("足場の探査線の長さが0です")
	if perch_retry_heights.is_empty(): errors.append("足場の探査高さがありません")
	for height in perch_retry_heights:
		if not is_finite(height): errors.append("足場の探査高さが有限値ではありません")
	for path in [wood_path, branches_path, leaves_path, wind_branches_path, wind_near_path, wind_simple_path, flakes_path]:
		if path.is_empty() or path.is_absolute(): errors.append("部位パスは空でない相対パスが必要です")
	return errors
