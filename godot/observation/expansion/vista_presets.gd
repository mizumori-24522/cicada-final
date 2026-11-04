extends Node3D
## 前景に触れず、遠方の丘・木立・開けた空を比較。
const PRESETS := {"open": "開けた空", "hills": "遠くの丘", "grove": "遠くの木立"}
var preset := "open"
var _host: Node3D
var _variants: Dictionary = {}
func configure(host: Node3D) -> bool:
	if is_instance_valid(_host) or not is_instance_valid(host): return false
	_host = host
	for id in ["hills", "grove"]:
		var group := Node3D.new()
		group.name = id
		add_child(group)
		_variants[id] = group
	var hill_mat := _mat(Color("829477"))
	for i in 7:
		var hill := MeshInstance3D.new()
		var mesh := SphereMesh.new()
		mesh.radial_segments = 9
		mesh.rings = 4
		mesh.radius = 1.0
		mesh.height = 2.0
		hill.mesh = mesh
		hill.material_override = hill_mat
		hill.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		hill.position = Vector3(-48 + i * 16, -7, -62 - (i % 3) * 8)
		hill.scale = Vector3(19, 14 + (i % 3) * 3, 15)
		_variants["hills"].add_child(hill)
	var bark := _mat(Color("707469"))
	var canopy := _mat(Color("647c6c"))
	for i in 22:
		var x := -48.0 + i * 4.6
		var z := -44.0 - sin(i * 1.7) * 5.0
		var height := 6.0 + (i % 4) * 1.1
		var trunk := MeshInstance3D.new()
		var stem := CylinderMesh.new()
		stem.top_radius = 0.22
		stem.bottom_radius = 0.4
		stem.height = height
		stem.radial_segments = 5
		trunk.mesh = stem
		trunk.material_override = bark
		trunk.position = Vector3(x, height * 0.5 - 1.0, z)
		trunk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_variants["grove"].add_child(trunk)
		var crown := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radial_segments = 7
		sphere.rings = 3
		sphere.radius = 2.3
		sphere.height = 4.6
		crown.mesh = sphere
		crown.material_override = canopy
		crown.position = Vector3(x, height - 1.0, z)
		crown.scale = Vector3(1.1, 1.3, 0.9)
		crown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_variants["grove"].add_child(crown)
	return set_preset("open")
func set_preset(id: String) -> bool:
	if not PRESETS.has(id): return false
	preset = id
	for key in _variants: _variants[key].visible = key == id
	return true
func _mat(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 1.0
	return m
func get_stats() -> Dictionary:
	return {"preset": preset, "hill_meshes": 7, "grove_meshes": 44, "collision_bodies": 0, "nearest_distance_m": 39.0, "foreground_unchanged": true}
