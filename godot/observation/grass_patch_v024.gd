extends "res://observation/grass_patch_v007.gd"
const LOD_SHADER = preload("res://observation/grass_wind_v024.gdshader")
const NEAR := 10.0
const FAR := 28.0
const FAR_FRACTION := 0.35
var lod_enabled := true
var _submitted := 0
var _submitted_triangles := 0
var _lod_eye := Vector3.ZERO
var _lod_configured := false

func _add_species_chunk(kind:String, transforms:Array, customs:Array, center:Vector3) -> void:
	super._add_species_chunk(kind,transforms,customs,center)
	var chunk: MultiMeshInstance3D = _chunks.back()
	for i in customs.size():
		var custom: Color = customs[i]
		custom.a = (float(i)+0.5)/customs.size()
		chunk.multimesh.set_instance_custom_data(i,custom)

func build() -> void:
	super.build()
	if not _lod_configured:
		_submitted=_instances; _submitted_triangles=_triangle_count
		return
	_install_lod_shader()

func configure_distance_lod() -> void:
	_lod_configured=true
	_install_lod_shader()

func _install_lod_shader() -> void:
	if _material.shader != LOD_SHADER:
		_material.shader = LOD_SHADER
		set_wind_strength(wind_strength); _apply_clock()
	update_lod(_lod_eye)

func _process(delta:float) -> void:
	super._process(delta)
	if not _lod_configured: return
	var camera := get_viewport().get_camera_3d()
	if is_instance_valid(camera): update_lod(camera.global_position)

func update_lod(eye:Vector3) -> void:
	if not _lod_configured or not eye.is_finite() or not is_instance_valid(_material): return
	_lod_eye = eye
	_material.set_shader_parameter("lod_enabled",lod_enabled)
	_material.set_shader_parameter("lod_eye",eye)
	_submitted=0; _submitted_triangles=0
	for chunk in _chunks:
		var box: AABB = chunk.global_transform * chunk.multimesh.custom_aabb
		var closest := Vector3(clampf(eye.x,box.position.x,box.end.x),clampf(eye.y,box.position.y,box.end.y),clampf(eye.z,box.position.z,box.end.z))
		var fraction := lerpf(1.0,FAR_FRACTION,smoothstep(NEAR,FAR,eye.distance_to(closest)))
		var count := chunk.multimesh.instance_count
		var visible_count := mini(count,ceili(count*minf(1.0,fraction+0.06))) if lod_enabled else count
		chunk.multimesh.visible_instance_count=visible_count
		_submitted+=visible_count
		_submitted_triangles+=visible_count*TYPE_TRIANGLES[chunk.get_meta("species")]

func get_stats() -> Dictionary:
	var result := super.get_stats()
	result["distance_lod"]={"enabled":lod_enabled,"near_m":NEAR,"far_m":FAR,"far_fraction":FAR_FRACTION,"submitted_instances":_submitted,"submitted_triangles":_submitted_triangles,"camera":_lod_eye}
	return result
