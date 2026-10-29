extends RefCounted
## メッシュ資源を編集せず表示先だけを交換する。境界に5mの余裕を持たせる。
const MODES := ["auto", "near", "simple"]
const ENTER_SIMPLE := 35.0
const RETURN_NEAR := 30.0
var _target: MeshInstance3D
var _near: Mesh
var _simple: Mesh
var _mode := "auto"
var _level := "near"
var _distance := 0.0
var _switches := 0
signal level_changed(level: String)

func configure(target: MeshInstance3D, simplified: Mesh) -> bool:
	if not is_instance_valid(target) or target.mesh == null or simplified == null: return false
	_target = target
	_near = target.mesh
	_simple = simplified
	return true

func set_mode(mode: String) -> bool:
	if mode not in MODES or not is_instance_valid(_target): return false
	_mode = mode
	update_distance(_distance)
	return true

func replace_meshes(near: Mesh, simplified: Mesh) -> bool:
	if near == null or simplified == null or not is_instance_valid(_target): return false
	_near = near
	_simple = simplified
	_target.mesh = _near if _level == "near" else _simple
	return true

func update_distance(distance: float) -> void:
	if not is_finite(distance) or distance < 0.0 or not is_instance_valid(_target): return
	_distance = distance
	var next := _level
	if _mode != "auto": next = _mode
	elif _level == "near" and distance >= ENTER_SIMPLE: next = "simple"
	elif _level == "simple" and distance <= RETURN_NEAR: next = "near"
	if next == _level: return
	_level = next
	_target.mesh = _near if next == "near" else _simple
	_switches += 1
	level_changed.emit(_level)

func get_stats() -> Dictionary:
	return {"mode": _mode, "level": _level, "distance_m": _distance, "enter_simple_m": ENTER_SIMPLE,
		"return_near_m": RETURN_NEAR, "switches": _switches, "leaf_triangles": _triangles(_target.mesh) if is_instance_valid(_target) else 0,
		"near_triangles": _triangles(_near), "simple_triangles": _triangles(_simple)}

func _triangles(mesh: Mesh) -> int:
	if mesh == null: return 0
	var total := 0
	for surface in mesh.get_surface_count(): total += mesh.surface_get_array_index_len(surface) / 3
	return total
