extends Node
## 地面・切り株・幹の形状にだけ接触判定を付け、蝉の足場を求める。
## 見た目のメッシュや原本は変更しない。葉・小物は衝突対象にしない。

const COLLISION_LAYER := 2
const COLLIDER_NAME := "ObservationPerchCollider"
var _root: Node3D
var _foot_distance := 0.0163
var _perches: Dictionary = {}
var _info: Dictionary = {}
var _camera_shape := SphereShape3D.new()
const CAMERA_RADIUS := 0.02


func configure(root: Node3D, stump_transform: Transform3D, foot_distance: float = 0.0163) -> bool:
	_root = root
	_camera_shape.radius = CAMERA_RADIUS
	_foot_distance = maxf(foot_distance, 0.0)
	_perches = {"stump": stump_transform}
	_info = {"errors": [], "collision_meshes": [], "hits": {}, "foot_distance_m": _foot_distance,
		"camera_constraint": "地面関数の高さ制限と、直前の視点から半径2cm球をsweep。注視点からは射線を出さない。初期の表面重なりを検出した場合は脱出を妨げないためsweepを省く",
		"camera_radius_m": CAMERA_RADIUS, "camera_initial_overlap_skips": 0}
	var base := root.get_node_or_null("EnvironmentInstance") as Node3D
	var tree := root.get_node_or_null("TreeGame") as Node3D
	if base == null or tree == null:
		_info["errors"].append("EnvironmentInstance または TreeGame がありません")
		return false
	var ground_count := 0
	var stump_count := 0
	var trunk_count := 0
	for child in base.find_children("*", "MeshInstance3D", true, false):
		var mesh := child as MeshInstance3D
		var lower := mesh.name.to_lower()
		if lower.contains("meadowground"):
			ground_count += int(_add_collider(mesh))
		elif lower.contains("stump") and not lower.contains("growth"):
			stump_count += int(_add_collider(mesh))
	for child in tree.find_children("*", "MeshInstance3D", true, false):
		var mesh := child as MeshInstance3D
		if mesh.name == "TreeWoodGame":
			trunk_count += int(_add_collider(mesh))
	if ground_count != 1 or stump_count != 1 or trunk_count != 1:
		_info["errors"].append("地面・切り株・幹の衝突形状を各1つ期待: %d/%d/%d" % [ground_count, stump_count, trunk_count])
	# 物理サーバーへ追加した形状が反映されてから問い合わせる。
	await get_tree().physics_frame
	await get_tree().physics_frame
	var ground_hit := _ray(Vector3(0, 5, 0.8), Vector3(0, -5, 0.8))
	if ground_hit.is_empty() or not _hit_mesh_name(ground_hit).to_lower().contains("meadowground"):
		_info["errors"].append("地面の足場を取得できません")
	else:
		_perches["ground"] = _make_transform(ground_hit, Vector3.FORWARD)
		_info["hits"]["ground"] = _hit_info(ground_hit)
	var found_trunk := false
	for height in [1.3, 1.8, 2.2]:
		var hit := _ray(Vector3(-3, height, 1), Vector3(-3, height, -6))
		if hit.is_empty() or _hit_mesh_name(hit) != "TreeWoodGame":
			continue
		var normal: Vector3 = hit["normal"]
		if absf(normal.y) > 0.65:
			continue
		_perches["trunk"] = _make_transform(hit, Vector3.UP)
		_info["hits"]["trunk"] = _hit_info(hit)
		found_trunk = true
		break
	if not found_trunk:
		_info["errors"].append("幹の前面に適切な足場が見つかりません（3つの高さで試行）")
	_info["collision_count"] = _info["collision_meshes"].size()
	_info["perch_names"] = _perches.keys()
	return _info["errors"].is_empty()


func _add_collider(mesh: MeshInstance3D) -> bool:
	if mesh.mesh == null:
		_info["errors"].append("メッシュがありません: " + mesh.name)
		return false
	var existing := mesh.get_node_or_null(COLLIDER_NAME) as StaticBody3D
	if existing == null:
		var shape := mesh.mesh.create_trimesh_shape()
		if shape == null:
			_info["errors"].append("衝突形状を作れません: " + mesh.name)
			return false
		existing = StaticBody3D.new()
		existing.name = COLLIDER_NAME
		existing.collision_layer = COLLISION_LAYER
		existing.collision_mask = 0
		mesh.add_child(existing)
		var collision := CollisionShape3D.new()
		collision.shape = shape
		existing.add_child(collision)
	_info["collision_meshes"].append(str(mesh.get_path()))
	return true


func _ray(from: Vector3, to: Vector3) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(from, to, COLLISION_LAYER)
	query.hit_back_faces = true
	return _root.get_world_3d().direct_space_state.intersect_ray(query)


func _hit_mesh_name(hit: Dictionary) -> String:
	var body := hit.get("collider") as Node
	return str(body.get_parent().name) if body and body.get_parent() else ""


func _make_transform(hit: Dictionary, head: Vector3) -> Transform3D:
	var normal: Vector3 = hit["normal"]
	normal = normal.normalized()
	var tangent := head - normal * head.dot(normal)
	if tangent.length_squared() < 0.001:
		tangent = Vector3.RIGHT - normal * Vector3.RIGHT.dot(normal)
	var basis := Basis.looking_at(tangent.normalized(), normal)
	var point: Vector3 = hit["position"]
	return Transform3D(basis, point + normal * (_foot_distance + 0.001))


func _hit_info(hit: Dictionary) -> Dictionary:
	var point: Vector3 = hit["position"]
	var normal: Vector3 = hit["normal"]
	return {"mesh": _hit_mesh_name(hit), "point": [point.x, point.y, point.z],
		"normal": [normal.x, normal.y, normal.z]}


func get_perches() -> Dictionary:
	return _perches.duplicate()


func get_ground_transform() -> Transform3D:
	return _perches.get("ground", Transform3D.IDENTITY)


func get_info() -> Dictionary:
	return _info.duplicate(true)


func constrain_camera(eye: Vector3, _target: Vector3, previous_eye: Variant = null) -> Vector3:
	# 注視点が幹内にあっても影響しないよう、前の視点からの移動だけを検査する。
	if eye.x >= -18.0 and eye.x <= 18.0 and eye.z >= -20.0 and eye.z <= 16.0:
		var source_y := -eye.z
		var height := 0.10 * sin(0.52 * eye.x + 0.3) * cos(0.44 * source_y) + 0.055 * sin(0.9 * source_y + 0.3 * eye.x)
		eye.y = maxf(eye.y, height + 0.05)
	else:
		eye.y = maxf(eye.y, 0.03)
	if not previous_eye is Vector3 or not is_instance_valid(_root):
		return eye
	var start: Vector3 = previous_eye
	var motion := eye - start
	if not start.is_finite() or motion.length_squared() < 0.000001:
		return eye
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = _camera_shape
	query.transform = Transform3D(Basis.IDENTITY, start)
	query.motion = Vector3.ZERO
	query.collision_mask = COLLISION_LAYER
	query.margin = 0.002
	var space := _root.get_world_3d().direct_space_state
	# cast_motionは初めから重なる形状を扱えない。脱出を邪魔しないよう高さ制限のみとする。
	if not space.intersect_shape(query, 1).is_empty():
		_info["camera_initial_overlap_skips"] = int(_info.get("camera_initial_overlap_skips", 0)) + 1
		return eye
	query.motion = motion
	var fractions := space.cast_motion(query)
	if fractions.size() >= 1 and fractions[0] < 1.0:
		var fraction := maxf(0.0, fractions[0] - 0.001 / motion.length())
		return start + motion * fraction
	return eye
