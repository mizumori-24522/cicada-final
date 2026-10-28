extends Node3D
## 小区画ごとの草。原本の草を置き換える試験用で、配置を乱数の種から再現する。
## すべての座標・高さは元の草原の数式と同じm単位。

@export_range(0.0, 60.0, 1.0) var density := 22.0
@export var seed_value := 28
@export_range(0.0, 2.0, 0.05) var wind_strength := 0.5

const CHUNK_SIZE := 2.0
const SOURCE_X := Vector2(-6.0, 5.0)
const SOURCE_Y := Vector2(-5.0, 7.0)
const TRIANGLES_PER_TUFT := 15
const WIND_SHADER = preload("res://observation/grass_wind.gdshader")
const GREENS := [Color(0.075, 0.17, 0.019), Color(0.16, 0.29, 0.035), Color(0.28, 0.39, 0.065), Color(0.105, 0.25, 0.032), Color(0.39, 0.40, 0.105), Color(0.20, 0.32, 0.035)]

var _chunks: Array[MultiMeshInstance3D] = []
var _material: ShaderMaterial
var _mesh: ArrayMesh
var _built_key := ""
var _instances := 0
var _position_checksum := 0.0
var _enabled := true
var _wind_time := 0.0
var _paused := false


func _ready() -> void:
	build()


func _process(delta: float) -> void:
	if _paused or not is_finite(delta) or delta < 0.0:
		return
	_wind_time += delta
	_apply_clock()


func build() -> void:
	var key := "%d/%.4f" % [seed_value, density]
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
	_built_key = key
	_material = ShaderMaterial.new()
	_material.shader = WIND_SHADER
	set_wind_strength(wind_strength)
	_apply_clock()
	_mesh = _make_tuft()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var x0 := SOURCE_X.x
	while x0 < SOURCE_X.y:
		var x1 := minf(x0 + CHUNK_SIZE, SOURCE_X.y)
		var y0 := SOURCE_Y.x
		while y0 < SOURCE_Y.y:
			var y1 := minf(y0 + CHUNK_SIZE, SOURCE_Y.y)
			var attempts := roundi(maxf(density, 0.0) * (x1 - x0) * (y1 - y0))
			var transforms: Array[Transform3D] = []
			var customs: Array[Color] = []
			var center := Vector3((x0 + x1) * 0.5, 0, -(y0 + y1) * 0.5)
			var bounds := AABB()
			for index in attempts:
				var x := rng.randf_range(x0, x1)
				var y := rng.randf_range(y0, y1)
				if not _allowed(x, y):
					continue
				var pos := Vector3(x, _ground_height(x, y), -y) - center
				var size := rng.randf_range(0.80, 1.12)
				var basis := Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3.ONE * size)
				var transform := Transform3D(basis, pos)
				transforms.append(transform)
				customs.append(Color(rng.randf(), rng.randf_range(0.85, 1.15), 0, 1))
				var box: AABB = transform * _mesh.get_aabb()
				bounds = box if transforms.size() == 1 else bounds.merge(box)
				_position_checksum += x * 0.137 + y * 0.293 + pos.y * 0.071
			if not transforms.is_empty():
				_add_chunk(transforms, customs, center, bounds)
			y0 = y1
		x0 = x1
	set_grass_enabled(_enabled)


func _add_chunk(transforms: Array[Transform3D], customs: Array[Color], center: Vector3, bounds: AABB) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = _mesh
	mm.instance_count = transforms.size()
	for i in transforms.size():
		mm.set_instance_transform(i, transforms[i])
		mm.set_instance_custom_data(i, customs[i])
	# 最大風量2.0でも最大変位.24m。形状境界に余裕を加え、揺れが画面端で消えないようにする。
	mm.custom_aabb = bounds.grow(0.30)
	var chunk := MultiMeshInstance3D.new()
	chunk.name = "GrassChunk_%02d" % _chunks.size()
	chunk.multimesh = mm
	chunk.material_override = _material
	chunk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	chunk.position = center
	chunk.extra_cull_margin = 0.05
	add_child(chunk)
	_chunks.append(chunk)
	_instances += transforms.size()


func _make_tuft() -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	# 1枚を2つの台形と先端の三角形で表現。3枚×5三角形。
	for blade in 3:
		var angle := float(blade) * TAU / 3.0 + 0.2
		var right := Vector3(cos(angle), 0, sin(angle))
		var forward := Vector3(-sin(angle), 0, cos(angle))
		var height := [0.27, 0.34, 0.40][blade] as float
		var width := [0.018, 0.026, 0.022][blade] as float
		var verts: Array[Vector3] = []
		var weights: Array[float] = []
		for t in [0.0, 0.40, 0.76]:
			var middle: Vector3 = forward * (0.06 * t * t) + Vector3.UP * height * t
			for side in [-1, 1]:
				verts.append(middle + right * width * (1.0 - t) * 0.5 * side)
				weights.append(t)
		verts.append(forward * 0.06 + Vector3.UP * height)
		weights.append(1.0)
		for i in [0, 1, 3, 0, 3, 2, 2, 3, 5, 2, 5, 4, 4, 5, 6]:
			surface.set_uv(Vector2(float(i % 2), weights[i]))
			surface.set_color(GREENS[(blade * 2) % GREENS.size()].lerp(GREENS[(blade * 2 + 1) % GREENS.size()], weights[i]))
			surface.add_vertex(verts[i])
	surface.generate_normals()
	return surface.commit()


func _allowed(x: float, y: float) -> bool:
	if absf(x - (0.55 * sin(y * 0.4) + 0.13 * y)) < 0.55:
		return false
	if pow((x + 0.85) / 0.63, 2) + pow((y + 0.2) / 0.60, 2) < 1.0:
		return false
	if Vector2(x + 3.0, y - 4.0).length() < 1.7:
		return false
	return true


func _ground_height(x: float, y: float) -> float:
	return 0.10 * sin(0.52 * x + 0.3) * cos(0.44 * y) + 0.055 * sin(0.9 * y + 0.3 * x)


func set_wind_strength(value: float) -> void:
	wind_strength = clampf(value, 0.0, 2.0)
	if _material:
		_material.set_shader_parameter("wind_strength", wind_strength)


func set_grass_enabled(enabled: bool) -> void:
	_enabled = enabled
	for chunk in _chunks:
		chunk.visible = enabled


func set_paused(paused: bool) -> void:
	# 時計を止めるだけにし、再開時に停止中の時間を加えない。
	_paused = paused


func reset_clock() -> void:
	_wind_time = 0.0
	_apply_clock()


func _apply_clock() -> void:
	if _material:
		_material.set_shader_parameter("wind_time", _wind_time)


func get_stats() -> Dictionary:
	return {"chunks": _chunks.size(), "instances": _instances, "triangles": _instances * TRIANGLES_PER_TUFT,
		"seed": seed_value, "density": density, "wind_strength": wind_strength, "enabled": _enabled,
		"wind_time": _wind_time, "paused": _paused,
		"position_checksum": _position_checksum, "chunk_size_m": CHUNK_SIZE,
		"source_range_x": [SOURCE_X.x, SOURCE_X.y], "source_range_y": [SOURCE_Y.x, SOURCE_Y.y]}
