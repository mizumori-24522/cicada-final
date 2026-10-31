extends Node
## 実寸の蝉を少し動かして感触を確かめる部品。入力取得・カメラ・モーダルは親が持つ。
## 歩行専用のアニメはまだ無いため、地上移動中もIdleを使う。

const WALK_SPEED := 0.08
const FLY_SPEED := 0.40
const LAND_SPEED := 0.28
const BODY_RADIUS := 0.0145
const MAX_HEIGHT := 3.0
const ARENA_MIN := Vector2(-5.0, -5.0)
const ARENA_MAX := Vector2(2.0, 3.0)
const CONTROL_KEYS := [KEY_W, KEY_A, KEY_S, KEY_D, KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_E, KEY_Q, KEY_J]

var enabled := false
var _configured := false
var _world: Node3D
var _body: Node3D
var _player: AnimationPlayer
var _motion: Node
var _perch_setup: Node
var _camera: Camera3D
var _shape := SphereShape3D.new()
var _mode := "disabled"
var _action := ""
var _message := ""
var _foot_offset := 0.0173
var _heading := Vector3.FORWARD
var _surface_normal := Vector3.UP
var _landing_target := Vector3.ZERO
var _landing_normal := Vector3.UP
var _blocked := 0
var _saved_transform := Transform3D.IDENTITY
var _saved_perch := "ground"
var _saved_action := "Idle"
var _saved_time := 0.0
var _saved_speed := 1.0
var _saved_motion_processing := true
var _saved_player_active := true
var _saved_world_paused := false


func configure(world: Node3D) -> bool:
	if _configured or not is_instance_valid(world) or not world.is_inside_tree(): return false
	_world = world
	_body = world.get("_cicada") as Node3D
	_player = world.get("_player") as AnimationPlayer
	_motion = world.get("_motion") as Node
	_perch_setup = world.get("_perch_setup") as Node
	_camera = world.get("_camera") as Camera3D
	if not _usable() or not is_instance_valid(_perch_setup) or not is_instance_valid(_camera): return false
	if not _perch_setup.has_method("_ray") or not _motion.has_method("get_status"): return false
	var info: Dictionary = _perch_setup.get_info()
	_foot_offset = maxf(0.005, float(info.get("foot_distance_m", 0.0163))) + 0.001
	_shape.radius = BODY_RADIUS
	_configured = true
	return true


func set_enabled(value: bool) -> bool:
	if not _configured or not _usable(): return false
	if value == enabled: return true
	if value:
		var spawn: Dictionary = _spawn_transform()
		if spawn.is_empty():
			_message = "安全な地面が見つかりません。"
			return false
		_saved_transform = _body.global_transform
		var state: Dictionary = _motion.get_status()
		_saved_perch = str(state.get("perch", ""))
		_saved_action = str(state.get("action", "Idle"))
		if _saved_perch.is_empty():
			_saved_perch = str(_world._nearest_perch()) if _world.has_method("_nearest_perch") else "ground"
			_saved_action = "Idle"
		_saved_time = _player.current_animation_position
		_saved_speed = _player.speed_scale
		_saved_motion_processing = _motion.is_processing()
		_saved_player_active = _player.active
		_saved_world_paused = _paused()
		_motion.set_process(false)
		enabled = true
		_blocked = 0
		_apply_spawn(spawn)
		_player.active = not _paused()
		return true
	enabled = false
	_mode = "disabled"
	var restored: bool = _motion.place(_saved_perch)
	if not restored: restored = _motion.place("ground")
	if not restored and _saved_transform.is_finite(): _body.global_transform = _saved_transform
	if _player.has_animation(_saved_action):
		_motion.play_action(_saved_action)
		_player.seek(maxf(0.0, _saved_time), true)
	_player.speed_scale = _saved_speed
	_motion.set_process(not _paused() if _saved_world_paused else _saved_motion_processing and not _paused())
	_player.active = not _paused() if _saved_world_paused else _saved_player_active and not _paused()
	_action = _saved_action
	_message = "観察の足場へ戻りました。"
	return true


func reset_trial() -> bool:
	if not enabled or not _usable(): return false
	var spawn: Dictionary = _spawn_transform()
	if spawn.is_empty(): return false
	_apply_spawn(spawn)
	_blocked = 0
	return true


func handle_key(event: InputEventKey) -> bool:
	if not enabled: return false
	var key: Key = event.physical_keycode if event.physical_keycode != KEY_NONE else event.keycode
	if key not in CONTROL_KEYS: return false
	if key == KEY_J and event.pressed and not event.echo and not _paused(): takeoff_or_land()
	# キーを離したイベントも消費し、D等を以前の動作切替へ渡さない。
	return true


func takeoff_or_land() -> bool:
	if not enabled or not _usable() or _paused(): return false
	if _mode in ["ground", "perched"]:
		var lift := Vector3.UP * 0.085
		if _mode == "perched": lift = _body.global_basis.y.normalized() * 0.085 + Vector3.UP * 0.020
		var next := _sweep(_body.global_position, lift)
		if next.distance_to(_body.global_position) < lift.length() * 0.85:
			_message = "すぐ近くに物があります。離陸位置を変えてください。"
			return false
		_body.global_position = next
		_mode = "flying"
		_orient(_heading, Vector3.UP)
		_play("Fly")
		_message = "飛行中。Eで上昇、Qで下降、Jで着地します。"
		return true
	if _mode == "landing":
		_mode = "flying"
		_message = "着地を取りやめ、飛行へ戻りました。"
		return true
	if _mode != "flying": return false
	var tree_hit: Dictionary = _near_trunk()
	if not tree_hit.is_empty():
		var normal: Vector3 = tree_hit["normal"]
		var origin: Vector3 = tree_hit["position"] + normal * _foot_offset
		if _clear_pose(origin):
			_body.global_position = origin
			_mode = "perched"
			_surface_normal = normal
			_orient(Vector3.UP, normal)
			_play("Idle")
			_message = "幹にとまりました。Jで再び離陸します。"
			return true
	var hit: Dictionary = _floor_below(_body.global_position, 4.0)
	if hit.is_empty():
		_message = "安全な地面の上へ移動してからJを押してください。"
		return false
	_landing_normal = hit["normal"]
	_landing_target = hit["position"] + _landing_normal * _foot_offset
	_mode = "landing"
	_message = "地面へゆっくり降ります。Jでもう一度飛行へ戻れます。"
	return true


func step(delta: float, input_dir: Vector2, vertical: float = 0.0) -> void:
	if not enabled or not _usable(): return
	# 親の停止処理が旧controllerを有効にしていても、位置の所有権を保つ。
	_motion.set_process(false)
	if _paused() or not is_finite(delta) or delta <= 0.0 or delta > 1.0: return
	if not input_dir.is_finite() or not is_finite(vertical): return
	var direction := _camera_direction(input_dir.limit_length(1.0))
	var up := clampf(vertical, -1.0, 1.0)
	var count := maxi(1, int(ceil(delta / 0.025)))
	var dt := delta / float(count)
	for _i in count:
		if _mode == "ground": _walk(dt, direction)
		elif _mode == "flying": _fly(dt, direction, up)
		elif _mode == "landing": _descend(dt)


func get_stats() -> Dictionary:
	var p := _body.global_position if is_instance_valid(_body) else Vector3.ZERO
	return {"configured": _configured, "enabled": enabled, "mode": _mode, "action": _action,
		"position": [p.x, p.y, p.z], "message": _message, "collisions_blocked": _blocked,
		"walking_approximation": true, "walk_speed_mps": WALK_SPEED, "flight_speed_mps": FLY_SPEED,
		"max_height_m": MAX_HEIGHT, "arena_xz": [ARENA_MIN.x, ARENA_MAX.x, ARENA_MIN.y, ARENA_MAX.y],
		"collision_radius_m": BODY_RADIUS, "collision_note": "体の中心を球で近似。翅と脚の個別衝突、幹の歩行、流体は未対応。"}


func _walk(delta: float, direction: Vector3) -> void:
	if direction.length_squared() < 0.000001:
		_play("Idle")
		return
	var start := _body.global_position
	# 次のレイは足の接地点から出す。体中心から出すと、傾斜の法線に含まれる
	# 水平成分が毎サブステップで加算され、入力方向・速度からずれてしまう。
	var foot_point := start - _surface_normal * _foot_offset
	var candidate := _clamp_arena(foot_point + direction * WALK_SPEED * delta)
	var floor_hit: Dictionary = _floor_below(candidate, 0.15)
	if floor_hit.is_empty():
		_message = "この先は段差か試作区画の外です。"
		return
	var normal: Vector3 = floor_hit["normal"]
	candidate = floor_hit["position"] + normal * _foot_offset
	if absf(candidate.y - start.y) > 0.030:
		_message = "この段差は歩いて越えられません。Jで離陸できます。"
		return
	var next := _sweep(start, candidate - start)
	if next.distance_to(candidate) > 0.001:
		_message = "物に当たっています。向きを変えるか、Jで離陸できます。"
		return
	_body.global_position = next
	_surface_normal = normal
	_heading = direction
	_orient(direction, normal)
	_play("Idle")
	_message = "地面を移動中。歩行アニメーションは仮です。"


func _fly(delta: float, direction: Vector3, vertical: float) -> void:
	var start := _body.global_position
	var velocity := Vector3(direction.x, vertical * 0.65, direction.z).limit_length(1.0) * FLY_SPEED
	var candidate := _clamp_arena(start + velocity * delta)
	candidate.y = clampf(candidate.y, 0.045, MAX_HEIGHT)
	var floor_hit: Dictionary = _floor_below(candidate, 4.0)
	if not floor_hit.is_empty(): candidate.y = maxf(candidate.y, float(floor_hit["position"].y) + _foot_offset + 0.025)
	if not _surface_allowed(candidate):
		_message = "この先は今回の操作区画の外です。"
		return
	_body.global_position = _sweep(start, candidate - start)
	if direction.length_squared() > 0.000001: _heading = direction
	_orient(_heading, Vector3.UP)
	_play("Fly")


func _descend(delta: float) -> void:
	var hit: Dictionary = _floor_below(_body.global_position, 4.0)
	if hit.is_empty():
		_mode = "flying"
		_message = "着地点が変わったため飛行へ戻りました。"
		return
	_landing_normal = hit["normal"]
	_landing_target = hit["position"] + _landing_normal * _foot_offset
	var start := _body.global_position
	var displacement := _landing_target - start
	var next := _sweep(start, displacement.limit_length(LAND_SPEED * delta))
	_body.global_position = next
	if next.distance_to(_landing_target) < 0.0015:
		_body.global_position = _landing_target
		_mode = "ground"
		_surface_normal = _landing_normal
		_orient(_heading, _landing_normal)
		_play("Idle")
		_message = "着地しました。WASD／矢印で移動できます。"
	elif next.distance_to(start) < 0.00001:
		_mode = "flying"
		_message = "着地の途中に物があるため飛行へ戻りました。"


func _spawn_transform() -> Dictionary:
	for p in [Vector3(0, 0.6, 0.8), Vector3(0.15, 0.6, 0.8), Vector3(-0.15, 0.6, 1.0)]:
		var hit: Dictionary = _floor_below(p, 1.2)
		if hit.is_empty(): continue
		var normal: Vector3 = hit["normal"]
		var origin: Vector3 = hit["position"] + normal * _foot_offset
		if _clear_pose(origin): return {"origin": origin, "normal": normal}
	return {}


func _apply_spawn(spawn: Dictionary) -> void:
	_body.global_position = spawn["origin"]
	_surface_normal = spawn["normal"]
	_heading = _camera_direction(Vector2(0, -1))
	if _heading.length_squared() < 0.001: _heading = Vector3.FORWARD
	_mode = "ground"
	_orient(_heading, spawn["normal"])
	_play("Idle")
	_player.speed_scale = 1.0
	_message = "WASD／矢印で移動、Jで離陸・着地。Spaceで停止します。"


func _floor_below(point: Vector3, depth: float) -> Dictionary:
	var hit: Dictionary = _perch_setup._ray(point + Vector3.UP * 0.12, point + Vector3.DOWN * depth)
	if hit.is_empty(): return {}
	var normal: Vector3 = hit["normal"]
	if normal.dot(Vector3.UP) < 0.70: return {}
	var label: String = _perch_setup._hit_mesh_name(hit).to_lower()
	if not (label.contains("ground") or label.contains("stump")): return {}
	if not _surface_allowed(hit["position"]): return {}
	return hit


func _near_trunk() -> Dictionary:
	var p := _body.global_position
	var best: Dictionary = {}
	var distance := 0.13
	for direction in [_heading, Vector3.RIGHT, Vector3.LEFT, Vector3.FORWARD, Vector3.BACK]:
		var hit: Dictionary = _perch_setup._ray(p, p + direction * 0.12)
		if hit.is_empty() or _perch_setup._hit_mesh_name(hit) != "TreeWoodGame": continue
		var normal: Vector3 = hit["normal"]
		if absf(normal.y) > 0.65 or not _surface_allowed(hit["position"]): continue
		var d: float = p.distance_to(hit["position"])
		if d < distance: best = hit; distance = d
	return best


func _camera_direction(input_dir: Vector2) -> Vector3:
	var forward := -_camera.global_basis.z
	forward.y = 0
	if forward.length_squared() < 0.001: forward = Vector3.FORWARD
	forward = forward.normalized()
	var right := forward.cross(Vector3.UP).normalized()
	return (right * input_dir.x - forward * input_dir.y).limit_length(1.0)


func _orient(forward: Vector3, normal: Vector3) -> void:
	var tangent := forward - normal * forward.dot(normal)
	if tangent.length_squared() < 0.0001: tangent = Vector3.FORWARD - normal * normal.dot(Vector3.FORWARD)
	if tangent.length_squared() < 0.0001: tangent = Vector3.RIGHT - normal * normal.dot(Vector3.RIGHT)
	_body.global_basis = Basis.looking_at(tangent.normalized(), normal)


func _sweep(origin: Vector3, motion: Vector3) -> Vector3:
	if motion.length_squared() < 0.000000001: return origin
	var query := _shape_query(origin)
	var space := _world.get_world_3d().direct_space_state
	if not space.intersect_shape(query, 1).is_empty():
		_blocked += 1
		return origin
	query.motion = motion
	var fractions: PackedFloat32Array = space.cast_motion(query)
	if fractions.size() >= 1 and fractions[0] < 1.0:
		_blocked += 1
		return origin + motion * maxf(0.0, float(fractions[0]) - 0.0005 / motion.length())
	return origin + motion


func _clear_pose(point: Vector3) -> bool:
	return _world.get_world_3d().direct_space_state.intersect_shape(_shape_query(point), 1).is_empty()


func _shape_query(point: Vector3) -> PhysicsShapeQueryParameters3D:
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = _shape
	query.transform = Transform3D(Basis.IDENTITY, point)
	query.collision_mask = 2
	query.margin = 0.0005
	return query


func _clamp_arena(point: Vector3) -> Vector3:
	return Vector3(clampf(point.x, ARENA_MIN.x, ARENA_MAX.x), point.y, clampf(point.z, ARENA_MIN.y, ARENA_MAX.y))


func _surface_allowed(point: Vector3) -> bool:
	if not point.is_finite(): return false
	if point.x < ARENA_MIN.x or point.x > ARENA_MAX.x or point.z < ARENA_MIN.y or point.z > ARENA_MAX.y: return false
	return bool(_world.pilot_surface_allowed(point)) if _world.has_method("pilot_surface_allowed") else true


func _play(action: String) -> void:
	if _action == action and _player.current_animation == action: return
	_action = action
	_motion.play_action(action)


func _paused() -> bool:
	return bool(_world.get("_paused")) if is_instance_valid(_world) else true


func _usable() -> bool:
	return is_instance_valid(_world) and is_instance_valid(_body) and is_instance_valid(_player) and is_instance_valid(_motion)


func _exit_tree() -> void:
	if enabled and _usable(): set_enabled(false)
