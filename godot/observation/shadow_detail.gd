extends RefCounted
## 接写へ影の画素を割り当て、全景では従来の65m範囲・分割へ滑らかに戻す。
const MODES := ["tuned", "previous"]
const RANGE_M := 65.0
const CLOSE_DISTANCE := 0.75
const WIDE_DISTANCE := 8.0
var _light: DirectionalLight3D
var _mode := "tuned"
var _distance := 8.0
var _previous := {}

func configure(light: DirectionalLight3D) -> bool:
	if not is_instance_valid(light): return false
	_light = light
	_previous = _snapshot()
	apply_distance(_distance)
	return true

func set_mode(value: String) -> bool:
	if value not in MODES: return false
	_mode = value
	_apply()
	return true

func apply_distance(distance: float) -> bool:
	if not is_finite(distance) or distance < 0.0: return false
	_distance = distance
	_apply()
	return true

func _apply() -> void:
	if not is_instance_valid(_light): return
	if _mode == "previous":
		for key in _previous: _light.set(key, _previous[key])
		return
	var t := smoothstep(CLOSE_DISTANCE, WIDE_DISTANCE, _distance)
	# 全景の影範囲を切り詰めず、第1分割だけでも約1mまで細かくする。
	_light.directional_shadow_max_distance = RANGE_M
	_light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	_light.directional_shadow_split_1 = lerpf(1.0 / RANGE_M, 0.1, t)
	_light.directional_shadow_split_2 = lerpf(0.1, 0.2, t)
	_light.directional_shadow_split_3 = lerpf(0.35, 0.5, t)
	_light.shadow_bias = lerpf(0.02, 0.05, t)
	_light.shadow_normal_bias = lerpf(0.8, 1.0, t)

func _snapshot() -> Dictionary:
	var result := {}
	for key in ["directional_shadow_max_distance", "directional_shadow_mode", "directional_shadow_split_1", "directional_shadow_split_2", "directional_shadow_split_3", "shadow_bias", "shadow_normal_bias"]:
		result[key] = _light.get(key)
	return result

func get_stats() -> Dictionary:
	var result := _snapshot() if is_instance_valid(_light) else {}
	result["mode"] = _mode
	result["distance_m"] = _distance
	result["first_split_m"] = float(result.get("directional_shadow_max_distance", 0.0)) * float(result.get("directional_shadow_split_1", 0.0))
	result["persisted"] = false
	return result
