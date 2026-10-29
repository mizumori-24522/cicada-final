extends "res://observation/bark_detail.gd"
const INSTANCE_SHADER = preload("res://observation/trees/tree_bark.gdshader")
var tree_owner: Node3D
var patch_local := Vector3.ZERO
var flakes_enabled := true

func configure_tree(owner_node: Node3D, definition: Resource, wood: MeshInstance3D, flakes: MeshInstance3D, camera: Camera3D) -> void:
	tree_owner = owner_node
	patch_local = definition.bark_patch_local
	process_priority = 11
	super.configure(wood, flakes, camera)
	_material.shader = INSTANCE_SHADER
	_material.set_shader_parameter("bark_color", definition.bark_color)
	_material.set_shader_parameter("bark_normal", definition.bark_normal)
	_material.set_shader_parameter("bark_origin", tree_owner.global_position)

func update_distance() -> void:
	if not is_instance_valid(_flakes) or not is_instance_valid(tree_owner): return
	_material.set_shader_parameter("bark_origin", tree_owner.global_position)
	var distance := _camera.global_position.distance_to(tree_owner.to_global(patch_local))
	if distance < 3.5: _near = true
	elif distance > 4.5: _near = false
	_flakes.visible = flakes_enabled and _near and _mode == "new" and _wood.is_visible_in_tree()

func get_stats() -> Dictionary:
	var result := super.get_stats()
	result["patch_world"] = tree_owner.to_global(patch_local) if is_instance_valid(tree_owner) else Vector3.ZERO
	return result
