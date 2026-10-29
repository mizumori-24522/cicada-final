extends Node3D
## 1本分の見た目・衝突・LOD・風・落ち葉を所有する。定義とMesh資源は書き換えない。
const LEAF_DETAIL = preload("res://observation/leaf_detail.gd")
const WIND = preload("res://observation/gust_tree_wind.gd")
const CONTEXT = preload("res://observation/trees/tree_context.gd")
const BARK = preload("res://observation/trees/tree_bark_detail.gd")
const FALLING = preload("res://observation/trees/tree_falling_leaves.gd")
const COLLIDER_NAME := "ObservationPerchCollider"
const COLLISION_LAYER := 2

var visual: Node3D
var wood: MeshInstance3D
var branches: MeshInstance3D
var leaves: MeshInstance3D
var leaf_detail: RefCounted
var wind: Node
var bark: Node
var falling: Node3D
var errors: Array[String] = []
var instance_id := ""
var definition: Resource
var _world: Node3D
var _camera: Camera3D
var _context: Node3D
var _collider: StaticBody3D
var _configured := false
var _active := true
var _parts := {"trunk": true, "branches": true, "leaves": true, "flakes": true}
var _flakes: MeshInstance3D
var _last_perch: Variant = null

func configure(world: Node3D, camera: Camera3D, tree_definition: Resource, id: String, existing_root: Node3D = null) -> bool:
	if _configured or is_instance_valid(visual):
		errors.append("TreeInstance.configure は1本につき一度だけ呼び出してください")
		return false
	errors.clear()
	if not is_inside_tree() or not is_instance_valid(world) or not is_instance_valid(camera):
		errors.append("世界とカメラ、およびツリーへ追加済みの部品が必要です")
		return false
	if tree_definition == null or not tree_definition.has_method("validate"):
		errors.append("TreeDefinition がありません")
		return false
	errors.assign(tree_definition.validate())
	if id.strip_edges().is_empty(): errors.append("instance_id が空です")
	if not _valid_scale(global_transform): errors.append("配置には正の均等縮尺と回転を使ってください")
	if not errors.is_empty(): return false
	definition = tree_definition
	instance_id = id
	_world = world
	_camera = camera
	var adopting := is_instance_valid(existing_root)
	var model: Node3D = existing_root if adopting else definition.visual_scene.instantiate() as Node3D
	var wind_asset: Node3D = definition.wind_scene.instantiate() as Node3D
	var bark_asset: Node3D = definition.bark_scene.instantiate() as Node3D
	wood = _require_mesh(model, definition.wood_path, "幹")
	branches = _require_mesh(model, definition.branches_path, "細枝")
	leaves = _require_mesh(model, definition.leaves_path, "葉")
	var source_branches := _require_mesh(wind_asset, definition.wind_branches_path, "風用細枝")
	var source_near := _require_mesh(wind_asset, definition.wind_near_path, "近景の風用葉")
	var source_simple := _require_mesh(wind_asset, definition.wind_simple_path, "簡略の風用葉")
	var source_flakes := _require_mesh(bark_asset, definition.flakes_path, "接写樹皮片")
	if errors.is_empty():
		for pair in [[branches, source_branches], [leaves, source_near], [leaves, source_simple]]:
			if not _relative_transform(pair[0], model).is_equal_approx(_relative_transform(pair[1], wind_asset)):
				errors.append("風用の部位と元の部位の配置が一致しません: " + str(pair[0].name))
		for source in [source_branches, source_near, source_simple]:
			if source.mesh.get_surface_count() != 1 or not source.mesh.surface_get_material(0) is BaseMaterial3D:
				errors.append("風用部位は単一surfaceとBaseMaterial3Dが必要です: " + str(source.name))
		if source_simple.mesh.surface_get_array_index_len(0) % 6 != 0:
			errors.append("簡略葉は1枚あたり2三角形の索引付きメッシュが必要です")
	if not errors.is_empty():
		if not adopting and is_instance_valid(model): model.free()
		if is_instance_valid(wind_asset): wind_asset.free()
		if is_instance_valid(bark_asset): bark_asset.free()
		return false
	visual = model
	if adopting:
		# 旧観察の世界位置は保ち、部品の原点だけを幹の基部へ移す。
		global_transform = visual.global_transform * Transform3D(Basis.IDENTITY, definition.asset_origin)
		visual.reparent(self, true)
	else:
		add_child(visual)
		visual.transform = Transform3D(Basis.IDENTITY, -definition.asset_origin) * visual.transform
	branches.mesh = source_branches.mesh
	leaves.mesh = source_near.mesh
	leaf_detail = LEAF_DETAIL.new()
	if not leaf_detail.configure(leaves, source_simple.mesh): errors.append("葉のLODを構成できません")
	_flakes = visual.get_node_or_null(definition.flakes_path) as MeshInstance3D
	if _flakes == null:
		var flakes_transform := _relative_transform(source_flakes, bark_asset)
		source_flakes.owner = null
		source_flakes.get_parent().remove_child(source_flakes)
		visual.add_child(source_flakes)
		source_flakes.transform = flakes_transform
		_flakes = source_flakes
	wind_asset.free()
	bark_asset.free()
	_context = CONTEXT.new()
	_context.name = "TreeContext"
	add_child(_context)
	tick_shared_world()
	wind = WIND.new()
	_context.add_child(wind)
	_context._tree_wind = wind
	if not wind.configure(_context, branches, leaves): errors.append("木の風を構成できません")
	bark = BARK.new()
	add_child(bark)
	bark.configure_tree(self, definition, wood, _flakes, camera)
	falling = FALLING.new()
	falling.name = "FallingLeaves"
	add_child(falling)
	falling.top_level = true
	falling.global_transform = Transform3D.IDENTITY
	falling.tree_owner = self
	falling.preview_local = definition.leaf_preview_local
	# String.hash は同じIDで再起動しても同じ値。配列順によらない乱数種にする。
	var id_hash: int = id.hash()
	falling.seed_value = int(definition.leaf_seed) + id_hash
	falling.first_delay = 2.5 + float(id_hash % 41) * 0.1
	falling.leaf_size_factor = global_basis.get_scale().x
	if not falling.configure(_context, leaves, leaf_detail._simple): errors.append("落ち葉の発生点を構成できません")
	_create_collider()
	process_priority = 7 # 共通風(5)の後、木の風(10)・落ち葉(20)より先に参照を更新。
	_configured = errors.is_empty()
	tick_shared_world()
	return _configured

func _valid_scale(value: Transform3D) -> bool:
	if not value.is_finite() or value.basis.determinant() <= 0: return false
	var size := value.basis.get_scale()
	if size.x <= 0.001 or not is_equal_approx(size.x, size.y) or not is_equal_approx(size.x, size.z): return false
	var axes := value.basis.orthonormalized().scaled(size)
	return axes.is_equal_approx(value.basis)

func _require_mesh(root: Node3D, path: NodePath, label: String) -> MeshInstance3D:
	var result := root.get_node_or_null(path) as MeshInstance3D if is_instance_valid(root) else null
	if result == null or result.mesh == null or result.mesh.get_surface_count() < 1:
		errors.append(label + "のMeshInstance3Dがありません: " + str(path))
		return null
	return result

func _relative_transform(node: Node3D, root: Node3D) -> Transform3D:
	var result := node.transform
	var parent := node.get_parent()
	while parent != root and parent is Node3D:
		result = parent.transform * result
		parent = parent.get_parent()
	return result

func _create_collider() -> void:
	_collider = wood.get_node_or_null(COLLIDER_NAME) as StaticBody3D
	if _collider != null: return
	var shape := wood.mesh.create_trimesh_shape()
	if shape == null:
		errors.append("幹の衝突形状を作れません")
		return
	_collider = StaticBody3D.new()
	_collider.name = COLLIDER_NAME
	_collider.collision_layer = COLLISION_LAYER
	_collider.collision_mask = 0
	wood.add_child(_collider)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	_collider.add_child(collision)

func _process(_delta: float) -> void:
	tick_shared_world()

func tick_shared_world() -> void:
	if not is_instance_valid(_world): return
	if is_instance_valid(_context):
		_context._grass = _world.get("_grass")
		_context._gust = _world.get("_gust")
		_context._paused = bool(_world.get("_paused")) or not _active
	if is_instance_valid(leaf_detail) and is_instance_valid(_camera):
		leaf_detail.update_distance(_camera.global_position.distance_to(global_position))
	if is_instance_valid(wind): wind.apply_clock()
	if is_instance_valid(bark):
		bark.update_distance()
		if not _parts["flakes"]: _flakes.hide()

func set_active(value: bool) -> void:
	if not is_instance_valid(visual): return
	var changed := _active != value
	_active = value
	visual.visible = value
	if is_instance_valid(_collider): _collider.collision_layer = COLLISION_LAYER if value else 0
	if is_instance_valid(falling):
		if changed: falling.reset_effect()
		falling.visible = value and bool(falling.get_stats()["enabled"])
	tick_shared_world()

func set_part_enabled(key: String, value: bool) -> bool:
	if not _parts.has(key): return false
	_parts[key] = value
	if key == "trunk": wood.visible = value
	elif key == "branches": branches.visible = value
	elif key == "leaves": leaves.visible = value
	elif key == "flakes" and is_instance_valid(bark): bark.flakes_enabled = value
	tick_shared_world()
	return true

func set_wind_enabled(value: bool) -> void:
	if is_instance_valid(wind): wind.set_enabled(value)

func set_falling_enabled(value: bool) -> void:
	if is_instance_valid(falling): falling.set_enabled(value)

func set_leaf_mode(mode: String) -> bool:
	if not is_instance_valid(leaf_detail): return false
	return leaf_detail.set_mode(mode)

func set_bark_mode(mode: String) -> bool:
	if not is_instance_valid(bark): return false
	return bark.set_mode(mode)

func set_bark_relief(value: bool) -> void:
	if is_instance_valid(bark): bark.set_relief(value)

func reset_effects() -> void:
	for key in _parts: set_part_enabled(key, true)
	set_leaf_mode("auto")
	set_wind_enabled(true)
	set_bark_mode("new")
	set_bark_relief(true)
	set_falling_enabled(true)
	if is_instance_valid(falling): falling.reset_effect()
	tick_shared_world()

func get_perch(foot_distance: float) -> Variant:
	if not _configured or not _active or not is_finite(foot_distance) or foot_distance < 0: return null
	for offset in definition.perch_retry_heights:
		var start := to_global(definition.perch_ray_from + Vector3.UP * float(offset))
		var finish := to_global(definition.perch_ray_to + Vector3.UP * float(offset))
		var query := PhysicsRayQueryParameters3D.create(start, finish, COLLISION_LAYER)
		query.hit_back_faces = true
		var hit := get_world_3d().direct_space_state.intersect_ray(query)
		# 別の木や地面への命中を、この木の足場と取り違えない。
		if hit.is_empty() or hit.get("collider") != _collider: continue
		var normal: Vector3 = hit["normal"]
		normal = normal.normalized()
		if absf(normal.y) > 0.65: continue
		var head := global_basis.orthonormalized() * Vector3.UP
		var tangent := head - normal * head.dot(normal)
		if tangent.length_squared() < 0.001: continue
		_last_perch = Transform3D(Basis.looking_at(tangent.normalized(), normal), hit["position"] + normal * (foot_distance + 0.001))
		return _last_perch
	return null

func get_stats() -> Dictionary:
	var size := global_basis.get_scale() if is_inside_tree() else scale
	var point := global_position if is_inside_tree() else position
	return {"instance_id": instance_id, "definition_id": definition.definition_id if definition else "", "configured": _configured,
		"errors": errors.duplicate(), "active": _active, "position": [point.x, point.y, point.z], "scale": [size.x, size.y, size.z],
		"parts": _parts.duplicate(), "collider_enabled": is_instance_valid(_collider) and _collider.collision_layer == COLLISION_LAYER,
		"leaf_detail": leaf_detail.get_stats() if is_instance_valid(leaf_detail) else {},
		"wind": wind.get_stats() if is_instance_valid(wind) else {}, "bark": bark.get_stats() if is_instance_valid(bark) else {},
		"falling": falling.get_stats() if is_instance_valid(falling) else {}, "perch_available": _last_perch is Transform3D}
