extends Node3D
## 見た目だけの季節比較。衝突・時刻・蝉の動作を変更しない。
const PRESETS := {"summer": "夏", "spring": "春", "autumn": "秋", "winter": "冬"}
const PROFILE = preload("res://observation/expansion/season_profile.gd")
const STACK = preload("res://observation/expansion/overlay_stack.gd")
const TINT = preload("res://observation/expansion/vegetation_overlay.gdshader")
const SNOW = preload("res://observation/expansion/snow_overlay.gdshader")
var preset := "summer"
var profiles: Dictionary = {}
var _host: Node3D
var _targets: Array[Dictionary] = []
var _leaf_materials: Array[Dictionary] = []
var _sun: DirectionalLight3D
var _sun_color := Color.WHITE
var _sun_energy := 1.0
var _flowers: Node3D
var _flowers_visible_before := true
func configure(host: Node3D) -> bool:
	if is_instance_valid(_host) or not is_instance_valid(host): return false
	_host = host
	for id in PRESETS:
		profiles[id] = load("res://observation/expansion/profiles/" + id + ".tres")
		if profiles[id] == null: return false
	_sun = host.get_node_or_null("Sun")
	if is_instance_valid(_sun):
		_sun_color = _sun.light_color
		_sun_energy = _sun.light_energy
	_flowers = host.get("_flowers")
	_scan(host)
	return true
func _scan(node: Node) -> void:
	var path := str(node.get_path()).to_lower()
	if node is MeshInstance3D or node is MultiMeshInstance3D:
		# 蝉・UI・水は季節の色と積雪から除外。
		if "cicada" not in path and "water" not in path:
			var green := "leav" in path or "grass" in path or "flower" in path or "crown" in path
			_targets.append({"node": node, "vegetation": green})
			var m: Material = node.material_override
			if "leav" in path and m is ShaderMaterial and m.shader != null and "void fragment()" in m.shader.code:
				var known := false
				for item in _leaf_materials:
					if item["material"] == m: known = true
				if not known:
					var code: String = m.shader.code
					var extra := "\nuniform float seasonal_leaf_fraction = 1.0;\nvarying vec3 seasonal_position;\n"
					code = code.replace("void vertex() {", extra + "\nvoid vertex() { seasonal_position = VERTEX; ")
					code = code.replace("void fragment() {", "void fragment() { if (fract(sin(dot(floor(seasonal_position * 4.0), vec3(12.9898,78.233,37.719))) * 43758.5453) > seasonal_leaf_fraction) { discard; } ")
					var shader := Shader.new()
					shader.code = code
					_leaf_materials.append({"material": m, "original": m.shader, "season": shader})
	for child in node.get_children(): _scan(child)
func set_preset(id: String) -> bool:
	if not PRESETS.has(id) or not profiles.has(id): return false
	var previous := preset
	# 入る直前の昼／夕方を基準とする。季節間の切替で基準を重ね掛けしない。
	if preset == "summer" and id != "summer" and is_instance_valid(_sun):
		_sun_color = _sun.light_color
		_sun_energy = _sun.light_energy
	if is_instance_valid(_flowers):
		if id == "winter" and preset != "winter":
			_flowers_visible_before = _flowers.visible
			_flowers.visible = false
		elif id != "winter" and preset == "winter":
			_flowers.visible = _flowers_visible_before
	preset = id
	var profile: Resource = profiles[id]
	for item in _targets:
		var node: GeometryInstance3D = item["node"]
		if not is_instance_valid(node): continue
		var tint: ShaderMaterial
		var snow: ShaderMaterial
		if id != "summer" and item["vegetation"]:
			tint = ShaderMaterial.new()
			tint.shader = TINT
			tint.set_shader_parameter("multiplier", profile.vegetation_multiplier)
		if profile.snow_cover > 0.0:
			snow = ShaderMaterial.new()
			snow.shader = SNOW
			snow.set_shader_parameter("cover", profile.snow_cover)
		STACK.put(node, "season", tint)
		STACK.put(node, "snow", snow)
	for item in _leaf_materials:
		var material: ShaderMaterial = item["material"]
		material.shader = item["original"] if id == "summer" else item["season"]
		if id != "summer": material.set_shader_parameter("seasonal_leaf_fraction", profile.leaf_fraction)
	if is_instance_valid(_sun) and (id != "summer" or previous != "summer"):
		_sun.light_color = _sun_color * profile.light_multiplier
		_sun.light_energy = _sun_energy * profile.energy_multiplier
	return true
func get_stats() -> Dictionary:
	var profile: Resource = profiles.get(preset)
	return {"preset": preset, "targets": _targets.size(), "leaf_materials": _leaf_materials.size(), "leaf_fraction": profile.leaf_fraction if profile != null else 1.0, "snow_cover": profile.snow_cover if profile != null else 0.0, "source_meshes_modified": false, "snow_is_visual_only": true, "summer_flowers_hidden": preset == "winter", "leaf_amount_method": "stable spatial cell discard"}
