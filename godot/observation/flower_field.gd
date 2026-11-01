extends Node3D
## 夏の花を並べる部品（案126・第38段階）。花の形は blender/scripts/build_flowers.py が作った flowers_v001.glb。
## - 種類ごとに MultiMesh 1つ（ひまわり・ヒメジョオン・ツユクサ）。時期（つぼみ・満開・しおれ）は形を差し替えるだけ
## - 置き場所は下の PLACEMENT の数値で決める（乱数の種つき・毎回同じ配置）。水の中・急な斜面・木の根元には置かない
## - 草と同じ風の時計・強さで揺れる（flower_wind.gdshader）

const MODEL := "res://models/environment/flowers/flowers_v001.glb"
const SHADER := preload("res://observation/flower_wind.gdshader")
const KINDS := ["sunflower", "himejoon", "tsuyukusa"]
const STATES := ["bud", "bloom", "wilt"]
const STATE_NAMES := {"bud": "つぼみ", "bloom": "満開", "wilt": "しおれ"}
const KIND_NAMES := {"sunflower": "ひまわり", "himejoon": "ヒメジョオン", "tsuyukusa": "ツユクサ"}
# 種類ごとの揺れ・見える距離・影
const LOOK := {
	"sunflower": {"sway_height": 1.5, "sway_amount": 0.05, "response": 0.35, "visible_m": 70.0, "shadow": true, "scale": Vector2(0.85, 1.15)},
	"himejoon": {"sway_height": 0.6, "sway_amount": 0.035, "response": 0.9, "visible_m": 24.0, "shadow": false, "scale": Vector2(0.75, 1.2)},
	"tsuyukusa": {"sway_height": 0.2, "sway_amount": 0.012, "response": 0.5, "visible_m": 14.0, "shadow": false, "scale": Vector2(0.8, 1.25)},
}
# 置き場所（x, z の範囲と本数）。near_water は水際 0.9m 以内だけ
const PLACEMENT := [
	{"kind": "sunflower", "center": Vector2(-1.3, 2.2), "radius": 0.8, "count": 9, "spacing": 0.32, "seed": 38},
	{"kind": "himejoon", "rect": Rect2(-6.5, -6.5, 10.0, 11.0), "count": 100, "spacing": 0.10, "seed": 381},
	{"kind": "himejoon", "rect": Rect2(8.0, -9.0, 3.6, 18.0), "count": 60, "spacing": 0.10, "seed": 382},
	{"kind": "tsuyukusa", "rect": Rect2(8.8, -9.5, 4.2, 19.0), "count": 240, "spacing": 0.06, "seed": 383, "near_water": true},
]
const KEEP_CLEAR := [Vector3(-3.0, 0.0, -2.9), Vector3(0.0, 0.0, 0.8)]   # 主木の根元・操作の出発点（x, 半径, z）
const KEEP_CLEAR_RADIUS := [1.1, 0.45]

var state := "bloom"
var enabled := true
var _world: Node3D
var _meshes: Dictionary = {}          # "kind_state" -> Mesh
var _instances: Dictionary = {}       # kind -> MultiMeshInstance3D
var _materials: Dictionary = {}       # kind -> ShaderMaterial
var _placed: Dictionary = {}          # kind -> Array[Transform3D]
var _wind_time := 0.0
var _rejected := {"water": 0, "slope": 0, "not_ground": 0, "clear_zone": 0, "spacing": 0}


func configure(world: Node3D) -> bool:
	_world = world
	var packed := load(MODEL) as PackedScene
	if packed == null: return false
	var source := packed.instantiate()
	for kind in KINDS:
		for s in STATES:
			var node := source.find_child("Flower_%s_%s" % [kind, s], true, false) as MeshInstance3D
			if node == null:
				source.free()
				return false
			_meshes["%s_%s" % [kind, s]] = node.mesh
	source.free()
	for kind in KINDS:
		var material := ShaderMaterial.new()
		material.shader = SHADER
		material.set_shader_parameter("sway_height", LOOK[kind]["sway_height"])
		material.set_shader_parameter("sway_amount", LOOK[kind]["sway_amount"])
		_materials[kind] = material
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "Flowers_" + kind
		mmi.material_override = material
		mmi.visibility_range_end = LOOK[kind]["visible_m"]
		mmi.visibility_range_end_margin = 3.0
		mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if LOOK[kind]["shadow"] else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mmi)
		_instances[kind] = mmi
	rebuild()
	return true


func rebuild() -> void:
	"""地面に合わせて置き直す（川の表示を切り替えたときにも呼ぶ）"""
	for k in _rejected: _rejected[k] = 0
	_placed = {}
	for kind in KINDS: _placed[kind] = []
	for rule in PLACEMENT: _place(rule)
	for kind in KINDS: _fill(kind)
	set_state(state)


func set_state(value: String) -> bool:
	if value not in STATES: return false
	state = value
	for kind in KINDS: _instances[kind].multimesh.mesh = _meshes["%s_%s" % [kind, state]]
	return true


func set_enabled(value: bool) -> void:
	enabled = value
	visible = value


func get_stats() -> Dictionary:
	var counts := {}
	var triangles := 0
	for kind in KINDS:
		counts[kind] = _placed[kind].size()
		var mesh: Mesh = _meshes["%s_%s" % [kind, state]]
		var tris := 0
		for surface in mesh.get_surface_count():
			tris += int(mesh.surface_get_arrays(surface)[Mesh.ARRAY_INDEX].size() / 3) if mesh.surface_get_arrays(surface)[Mesh.ARRAY_INDEX] != null else 0
		triangles += tris * _placed[kind].size()
	return {"enabled": enabled, "state": state, "counts": counts, "triangles": triangles, "rejected": _rejected.duplicate(),
		"wind_time": _wind_time}


func positions(kind: String) -> Array:
	return _placed.get(kind, [])


func _process(_delta: float) -> void:
	if not is_instance_valid(_world) or not _world.get("_grass"): return
	var grass: Node = _world.get("_grass")
	if not is_instance_valid(grass) or not grass.has_method("get_stats"): return
	var wind: Dictionary = grass.get_stats()
	_wind_time = float(wind.get("wind_time", 0.0))
	for kind in _materials:
		_materials[kind].set_shader_parameter("wind_time", float(wind.get("wind_time", 0.0)))
		_materials[kind].set_shader_parameter("wind_strength", float(wind.get("wind_strength", 0.5)))


func _place(rule: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(rule["seed"])
	var kind: String = rule["kind"]
	var wanted: int = rule["count"]
	var placed: Array = _placed[kind]
	var start := placed.size()
	var tries := 0
	while placed.size() - start < wanted and tries < wanted * 30:
		tries += 1
		var p: Vector2
		if rule.has("center"):
			var a := rng.randf() * TAU
			p = Vector2(rule["center"]) + Vector2(cos(a), sin(a)) * sqrt(rng.randf()) * float(rule["radius"])
		else:
			var r: Rect2 = rule["rect"]
			p = Vector2(r.position.x + rng.randf() * r.size.x, r.position.y + rng.randf() * r.size.y)
		var hit := _ground(p)
		if hit.is_empty(): continue
		var origin: Vector3 = hit["position"]
		if not _clear(origin):
			_rejected["clear_zone"] += 1
			continue
		if rule.get("near_water", false) and not _near_water(origin):
			_rejected["water"] += 1
			continue
		var too_close := false
		for t in placed:
			if Vector2(t.origin.x - origin.x, t.origin.z - origin.z).length() < float(rule["spacing"]):
				too_close = true
				break
		if too_close:
			_rejected["spacing"] += 1
			continue
		var yaw := rng.randf() * TAU
		if kind == "sunflower": yaw = deg_to_rad(-90.0) + rng.randf_range(-0.45, 0.45)   # ひまわりはだいたい同じ向き（+Z＝出発点の側）
		var s := rng.randf_range(LOOK[kind]["scale"].x, LOOK[kind]["scale"].y)
		var basis := Basis(Vector3.UP, yaw).scaled(Vector3.ONE * s)
		placed.append(Transform3D(basis, origin))


func _fill(kind: String) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = _meshes["%s_%s" % [kind, state]]
	var list: Array = _placed[kind]
	mm.instance_count = list.size()
	var rng := RandomNumberGenerator.new()
	rng.seed = 900 + KINDS.find(kind)
	for i in list.size():
		mm.set_instance_transform(i, list[i])
		mm.set_instance_custom_data(i, Color(rng.randf(), rng.randf_range(0.9, 1.08), LOOK[kind]["response"], 0.0))
	_instances[kind].multimesh = mm


func _ground(p: Vector2) -> Dictionary:
	var setup: Node = _world.get("_perch_setup")
	if not is_instance_valid(setup): return {}
	var hit: Dictionary = setup._ray(Vector3(p.x, 6.0, p.y), Vector3(p.x, -4.0, p.y))
	if hit.is_empty(): return {}
	var label: String = setup._hit_mesh_name(hit).to_lower()
	if not label.contains("ground"):
		_rejected["not_ground"] += 1
		return {}
	if Vector3(hit["normal"]).dot(Vector3.UP) < 0.82:
		_rejected["slope"] += 1
		return {}
	if _in_water(hit["position"]):
		_rejected["water"] += 1
		return {}
	return hit


func _in_water(point: Vector3) -> bool:
	return _world.has_method("pilot_surface_allowed") and not bool(_world.pilot_surface_allowed(point))


func _near_water(point: Vector3) -> bool:
	for d in [Vector3(0.45, 0, 0), Vector3(-0.45, 0, 0), Vector3(0.9, 0, 0), Vector3(-0.9, 0, 0), Vector3(0, 0, 0.6), Vector3(0, 0, -0.6)]:
		if _in_water(point + d): return true
	return false


func _clear(point: Vector3) -> bool:
	for i in KEEP_CLEAR.size():
		if Vector2(point.x - KEEP_CLEAR[i].x, point.z - KEEP_CLEAR[i].z).length() < KEEP_CLEAR_RADIUS[i]: return false
	return true
