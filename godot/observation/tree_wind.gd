extends Node
const SHADER = preload("res://observation/tree_wind.gdshader")
var _world: Node
var _items: Array[Dictionary] = []
var _enabled := true
var _time := 0.0
var _strength := 0.0
var _direction := Vector2(0.92,0.39)

func configure(world: Node, branches: MeshInstance3D, leaves: MeshInstance3D) -> bool:
	_world = world
	process_priority = 10 # 草の時計を更新してから同じ値を読む。
	for node in [branches,leaves]:
		if node.mesh.get_surface_count()!=1: return false
		var original := node.mesh.surface_get_material(0) as BaseMaterial3D
		if original==null:return false
		var material:=ShaderMaterial.new();material.shader=SHADER
		material.set_shader_parameter("base_color",original.albedo_color)
		material.set_shader_parameter("roughness_value",original.roughness)
		material.set_shader_parameter("specular_value",original.metallic_specular)
		material.set_shader_parameter("leaf_flutter",node==leaves)
		_items.append({"node":node,"original_override":node.material_override,"wind":material})
		node.extra_cull_margin=maxf(node.extra_cull_margin,0.08)
	set_enabled(true)
	return true

func _process(_delta: float) -> void: apply_clock()

func set_enabled(value: bool) -> void:
	_enabled=value
	for item in _items:item["node"].material_override=item["wind"] if value else item["original_override"]
	apply_clock()

func apply_clock() -> void:
	if not is_instance_valid(_world):return
	var grass: Node = _world.get("_grass")
	if not is_instance_valid(grass):return
	_time=float(grass.get_stats()["wind_time"])
	_strength=float(grass.wind_strength)
	var direction: Variant=grass.get("_material").get_shader_parameter("wind_direction")
	if direction is Vector2 and direction.length_squared()>0.0001:_direction=direction
	for item in _items:
		var material: ShaderMaterial=item["wind"]
		material.set_shader_parameter("wind_time",_time)
		material.set_shader_parameter("wind_strength",_strength if _enabled else 0.0)
		material.set_shader_parameter("wind_direction",_direction)

func get_stats() -> Dictionary:
	return {"enabled":_enabled,"wind_time":_time,"wind_strength":_strength,"wind_direction":[_direction.x,_direction.y],
		"targets":_items.size(),"max_displacement_m":0.029*_strength if _enabled else 0.0,"clock_source":"active_grass"}
