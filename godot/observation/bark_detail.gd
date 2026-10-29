extends Node
## 材質と接写領域の細片だけを切替。元の幹・コライダー資源を変更しない。
const SHADER = preload("res://observation/bark_triplanar.gdshader")
const COLOR = preload("res://models/environment/bark_closeup_color_v003.png")
const NORMAL_MAP = preload("res://models/environment/bark_closeup_normal_v003.png")
var _wood: MeshInstance3D
var _flakes: MeshInstance3D
var _camera: Camera3D
var _original: Material
var _material: ShaderMaterial
var _mode := "new"
var _triangles := 0
var _near := false
var _relief := true
const PATCH_CENTER := Vector3(-3.0,1.3,-2.896063)
func configure(wood: MeshInstance3D, flakes: MeshInstance3D, camera: Camera3D) -> void:
	_wood=wood;_flakes=flakes;_camera=camera;_original=wood.material_override
	_material=ShaderMaterial.new();_material.shader=SHADER
	_material.set_shader_parameter("bark_color",COLOR);_material.set_shader_parameter("bark_normal",NORMAL_MAP)
	for surface in _flakes.mesh.get_surface_count():
		_triangles+=_flakes.mesh.surface_get_array_index_len(surface)/3
	_flakes.material_override=_material
	set_mode("new")
func _process(_delta: float) -> void: update_distance()
func set_mode(value: String) -> bool:
	if value not in ["new","previous"] or not is_instance_valid(_wood):return false
	_mode=value;_wood.material_override=_material if value=="new" else _original
	update_distance();return true
func set_relief(value: bool) -> void:
	_relief=value
	if is_instance_valid(_material):_material.set_shader_parameter("relief_enabled",value)
func update_distance() -> void:
	if not is_instance_valid(_flakes):return
	var distance:=_camera.global_position.distance_to(PATCH_CENTER)
	if distance<3.5:_near=true
	elif distance>4.5:_near=false
	_flakes.visible=_near and _mode=="new" and _wood.is_visible_in_tree()
func get_stats() -> Dictionary:
	return {"flakes_triangles":_triangles,"mode":_mode,"relief":_relief,"near_patch":_near,"flakes_visible":_flakes.visible if is_instance_valid(_flakes) else false,
		"distance_threshold_m":[3.5,4.5],"persisted":false,"collision_changed":false,"projection":"world_triplanar_0.4x0.8m"}
