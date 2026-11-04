extends RefCounted
## 素材がない場合は、不足したファイル・骨・動作を名前で返す。
const REQUIRED_ACTIONS := ["Idle", "Sing", "Fly", "Fall", "OnBack", "Final", "Dead"]
const REQUIRED_FILES := ["res://models/aburazemi.glb", "res://models/aburazemi_v8.glb", "res://models/aburazemi_v9.glb", "res://models/environment/meadow_base_v003.glb", "res://models/environment/meadow_manifest_v003.json", "res://models/environment/tree_wind_v001.glb", "res://models/environment/flowers/flowers_v001.glb", "res://observation/expansion/assets/environment_additions_v001.glb"]

static func missing_files(paths: Array) -> Array[String]:
	var errors: Array[String] = []
	for path in paths:
		if not FileAccess.file_exists(str(path)) and not ResourceLoader.exists(str(path)):
			errors.append("素材が見つかりません: " + str(path))
	return errors

static func model_errors(model: Node) -> Array[String]:
	var errors: Array[String] = []
	if not is_instance_valid(model):
		errors.append("蝉のモデルを組み立てられません")
		return errors
	var skeletons := model.find_children("*", "Skeleton3D", true, false)
	var players := model.find_children("*", "AnimationPlayer", true, false)
	if skeletons.is_empty(): errors.append("蝉の Skeleton3D がありません")
	elif (skeletons[0] as Skeleton3D).find_bone("Root") < 0: errors.append("蝉の骨 Root がありません")
	if players.is_empty(): errors.append("蝉の AnimationPlayer がありません")
	else:
		for action in REQUIRED_ACTIONS:
			if not (players[0] as AnimationPlayer).has_animation(action): errors.append("蝉の動作がありません: " + action)
	return errors
