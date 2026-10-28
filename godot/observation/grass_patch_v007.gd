extends "res://observation/grass_patch.gd"
## 3種類の低面数草。根の配置と種類を決める乱数を分け、種類切替で足元を動かさない。

@export_enum("mixed", "short", "tall", "clump") var species_mode := "mixed"

const VARIETY_SHADER = preload("res://observation/grass_wind_v007.gdshader")
const SPECIES := ["short", "tall", "clump"]
const MODES := ["mixed", "short", "tall", "clump"]
const TYPE_TRIANGLES := {"short": 9, "tall": 15, "clump": 15}
const TYPE_HEIGHTS := {"short": [0.07, 0.13], "tall": [0.22, 0.32], "clump": [0.12, 0.20]}
const TYPE_WIND := {"short": 0.30, "tall": 0.80, "clump": 0.50}
const PATH_ROOT_CLEARANCE := 0.70
const STUMP_CENTER := Vector2(-0.85, -0.2)
const STUMP_EXCLUSION := Vector2(0.63, 0.60)
const TREE_CENTER := Vector2(-3.0, 4.0)
const TREE_ROOT_CLEARANCE := 1.70

var _species_meshes: Dictionary = {}
var _type_counts := {"short": 0, "tall": 0, "clump": 0}
var _triangle_count := 0
var _layout_chunks := 0
var _boundary_instances := 0
var _boundary_short_instances := 0


func set_species_mode(mode: String) -> bool:
	if not mode in MODES:
		return false
	if species_mode != mode or _built_key.is_empty():
		species_mode = mode
		build()
	return true


func build() -> void:
	if not species_mode in MODES:
		species_mode = "mixed"
	if not is_finite(density):
		density = 22.0
	density = clampf(density, 0.0, 60.0)
	var key := "%d/%.4f/%s" % [seed_value, density, species_mode]
	if key == _built_key:
		set_wind_strength(wind_strength)
		_apply_clock()
		return
	for chunk in _chunks:
		remove_child(chunk)
		chunk.free()
	_chunks.clear()
	_instances = 0
	_position_checksum = 0.0
	_triangle_count = 0
	_layout_chunks = 0
	_boundary_instances = 0
	_boundary_short_instances = 0
	_type_counts = {"short": 0, "tall": 0, "clump": 0}
	_built_key = key
	_material = ShaderMaterial.new()
	_material.shader = VARIETY_SHADER
	set_wind_strength(wind_strength)
	_apply_clock()
	if _species_meshes.is_empty():
		for kind in SPECIES:
			_species_meshes[kind] = _make_species_mesh(kind)
	var layout_rng := RandomNumberGenerator.new()
	layout_rng.seed = seed_value
	var species_rng := RandomNumberGenerator.new()
	species_rng.seed = seed_value ^ 0x7F4A7C15
	var x0 := SOURCE_X.x
	while x0 < SOURCE_X.y:
		var x1 := minf(x0 + CHUNK_SIZE, SOURCE_X.y)
		var y0 := SOURCE_Y.x
		while y0 < SOURCE_Y.y:
			var y1 := minf(y0 + CHUNK_SIZE, SOURCE_Y.y)
			var attempts := roundi(density * (x1 - x0) * (y1 - y0))
			var center := Vector3((x0 + x1) * 0.5, 0.0, -(y0 + y1) * 0.5)
			var by_type := {"short": [], "tall": [], "clump": []}
			var customs := {"short": [], "tall": [], "clump": []}
			var chunk_has_instances := false
			for index in attempts:
				var x := layout_rng.randf_range(x0, x1)
				var y := layout_rng.randf_range(y0, y1)
				var accept := layout_rng.randf()
				if accept >= _placement_probability(x, y):
					continue
				var yaw := layout_rng.randf_range(0.0, TAU)
				var height_unit := layout_rng.randf()
				var phase := layout_rng.randf()
				var brightness := layout_rng.randf_range(0.90, 1.12)
				var choice := species_rng.randf()
				var kind := _choose_species(x, y, choice)
				var mesh: ArrayMesh = _species_meshes[kind]
				var heights: Array = TYPE_HEIGHTS[kind]
				var height := lerpf(float(heights[0]), float(heights[1]), height_unit)
				var scale_value := height / mesh.get_aabb().size.y
				var basis := Basis(Vector3.UP, yaw).scaled(Vector3.ONE * scale_value)
				var pos := Vector3(x, _ground_height(x, y), -y) - center
				by_type[kind].append(Transform3D(basis, pos))
				# 道や切株のすぐ外では振れ幅も控え、風で葉先が土へ伸びすぎないようにする。
				var edge_response := lerpf(0.35, 1.0, smoothstep(0.0, 0.5, _boundary_clearance(x, y)))
				customs[kind].append(Color(phase, brightness, TYPE_WIND[kind] * edge_response, 1.0))
				_type_counts[kind] += 1
				_triangle_count += TYPE_TRIANGLES[kind]
				_position_checksum += x * 0.137 + y * 0.293 + pos.y * 0.071
				chunk_has_instances = true
				if _boundary_clearance(x, y) < 0.4:
					_boundary_instances += 1
					if kind == "short": _boundary_short_instances += 1
			for kind in SPECIES:
				if not by_type[kind].is_empty():
					_add_species_chunk(kind, by_type[kind], customs[kind], center)
			if chunk_has_instances: _layout_chunks += 1
			y0 = y1
		x0 = x1
	set_grass_enabled(_enabled)


func _add_species_chunk(kind: String, transforms: Array, customs: Array, center: Vector3) -> void:
	var mesh: ArrayMesh = _species_meshes[kind]
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = transforms.size()
	var bounds := AABB()
	for i in transforms.size():
		var transform: Transform3D = transforms[i]
		mm.set_instance_transform(i, transform)
		mm.set_instance_custom_data(i, customs[i])
		var box: AABB = transform * mesh.get_aabb()
		bounds = box if i == 0 else bounds.merge(box)
	# 最大風2×最大変位.12×最大係数.8=.192m。旧版と同じ.30m余白を確保。
	mm.custom_aabb = bounds.grow(0.30)
	var chunk := MultiMeshInstance3D.new()
	chunk.name = "GrassV007_%s_%02d" % [kind, _chunks.size()]
	chunk.set_meta("species", kind)
	# headlessのdummy描画はMultiMesh getterがidentityを返すため、生成値を点検用に保持する。
	chunk.set_meta("source_transforms", transforms.duplicate())
	chunk.multimesh = mm
	chunk.material_override = _material
	chunk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	chunk.position = center
	chunk.extra_cull_margin = 0.05
	add_child(chunk)
	_chunks.append(chunk)
	_instances += transforms.size()


func _allowed(x: float, y: float) -> bool:
	return _placement_probability(x, y) > 0.0


func _path_distance(x: float, y: float) -> float:
	# 元Blender地面はこの中心線から左右.47mを土にしている。
	return absf(x - (0.55 * sin(y * 0.4) + 0.13 * y))


func _stump_metric(x: float, y: float) -> float:
	return Vector2((x - STUMP_CENTER.x) / STUMP_EXCLUSION.x, (y - STUMP_CENTER.y) / STUMP_EXCLUSION.y).length()


func _edge_distance(x: float, y: float) -> float:
	return minf(minf(x - SOURCE_X.x, SOURCE_X.y - x), minf(y - SOURCE_Y.x, SOURCE_Y.y - y))


func _boundary_clearance(x: float, y: float) -> float:
	return minf(minf(_path_distance(x, y) - PATH_ROOT_CLEARANCE, (_stump_metric(x, y) - 1.0) * 0.60),
		minf(Vector2(x, y).distance_to(TREE_CENTER) - TREE_ROOT_CLEARANCE, _edge_distance(x, y)))


func _placement_probability(x: float, y: float) -> float:
	var path_distance := _path_distance(x, y)
	var stump := _stump_metric(x, y)
	var tree := Vector2(x, y).distance_to(TREE_CENTER)
	var edge := _edge_distance(x, y)
	if path_distance <= PATH_ROOT_CLEARANCE or stump <= 1.0 or tree <= TREE_ROOT_CLEARANCE or edge <= 0.0:
		return 0.0
	var boundary := minf(smoothstep(PATH_ROOT_CLEARANCE, 1.15, path_distance),
		minf(smoothstep(1.0, 1.55, stump), smoothstep(TREE_ROOT_CLEARANCE, 2.4, tree)))
	# 四角い区画端と、道・木の周囲の直線的な草壁を薄い密度へつなぐ。
	var edge_fade := smoothstep(0.0, 0.8, edge)
	var patch := 0.80 + 0.20 * sin(x * 0.9 + y * 1.2) * sin(y * 0.6 - x * 0.7)
	return clampf(boundary * edge_fade * patch, 0.0, 1.0)


func _choose_species(x: float, y: float, choice: float) -> String:
	if species_mode != "mixed":
		return species_mode
	var clearance := _boundary_clearance(x, y)
	var short_ratio := 0.48 + 0.40 * (1.0 - smoothstep(0.0, 0.65, clearance))
	var clump_ratio := 0.13 * smoothstep(0.2, 0.7, clearance) * (0.5 + 0.5 * sin(x * 0.8 + y * 0.7))
	if choice < short_ratio: return "short"
	if choice > 1.0 - clump_ratio: return "clump"
	return "tall"


func _make_species_mesh(kind: String) -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var heights: Array
	var widths: Array
	var bends: Array
	var middle := 0.55
	var levels := [0.0, middle]
	var root_color: Color
	var tip_color: Color
	if kind == "short":
		heights = [0.082, 0.105, 0.120]
		widths = [0.025, 0.029, 0.022]
		bends = [0.020, 0.026, 0.019]
		root_color = Color(0.085, 0.185, 0.020)
		tip_color = Color(0.30, 0.41, 0.070)
	elif kind == "tall":
		heights = [0.240, 0.280, 0.310]
		widths = [0.016, 0.020, 0.017]
		bends = [0.063, 0.084, 0.075]
		levels = [0.0, 0.40, 0.76]
		root_color = Color(0.070, 0.155, 0.015)
		tip_color = Color(0.21, 0.34, 0.040)
	else:
		heights = [0.135, 0.170, 0.155, 0.185, 0.145]
		widths = [0.060, 0.070, 0.065, 0.055, 0.068]
		bends = [0.074, 0.090, 0.080, 0.085, 0.078]
		root_color = Color(0.050, 0.135, 0.025)
		tip_color = Color(0.16, 0.29, 0.070)
	for blade in heights.size():
		var angle := float(blade) * TAU / float(heights.size()) + 0.23
		var right := Vector3(cos(angle), 0.0, sin(angle))
		var forward := Vector3(-sin(angle), 0.0, cos(angle))
		var vertices: Array[Vector3] = []
		var weights: Array[float] = []
		for value in levels:
			var t := float(value)
			var point: Vector3 = forward * (float(bends[blade]) * t * t) + Vector3.UP * float(heights[blade]) * t
			# 茂みは中央が幅広い葉。短草・長草は根元から先へ細くなる。
			var width: float = float(widths[blade]) * (0.16 if is_zero_approx(t) else 1.0) if kind == "clump" else float(widths[blade]) * (1.0 - t)
			for side in [-1.0, 1.0]:
				vertices.append(point + right * width * side * 0.5)
				weights.append(t)
		vertices.append(forward * float(bends[blade]) + Vector3.UP * float(heights[blade]))
		weights.append(1.0)
		var indices := [0, 1, 3, 0, 3, 2, 2, 3, 4] if levels.size() == 2 else [0, 1, 3, 0, 3, 2, 2, 3, 5, 2, 5, 4, 4, 5, 6]
		for index in indices:
			var weight := weights[index]
			surface.set_uv(Vector2(float(index % 2), weight))
			surface.set_color(root_color.lerp(tip_color, weight) * (0.94 + 0.04 * float(blade % 3)))
			surface.add_vertex(vertices[index])
	surface.generate_normals()
	return surface.commit()


func get_stats() -> Dictionary:
	var result := super.get_stats()
	result["version"] = "v007"
	result["species_mode"] = species_mode
	result["layout_chunks"] = _layout_chunks
	result["triangles"] = _triangle_count
	result["type_counts"] = _type_counts.duplicate()
	result["type_triangles"] = TYPE_TRIANGLES.duplicate()
	result["type_heights"] = TYPE_HEIGHTS.duplicate(true)
	var totals := {}
	for kind in SPECIES: totals[kind] = int(_type_counts[kind]) * int(TYPE_TRIANGLES[kind])
	result["type_triangle_totals"] = totals
	result["boundary_instances"] = _boundary_instances
	result["boundary_short_instances"] = _boundary_short_instances
	result["placement_notes"] = "道の土幅.47mに根の余裕.70m、切株ellipse(.63,.60)、幹radius1.70mを除外。境界と区画端の密度を滑らかに下げ、境界は短草を優先。"
	return result
