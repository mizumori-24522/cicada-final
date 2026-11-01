extends "res://observation/cicada_pilot.gd"
## v036：歩く・登る・その場で向きを変える動きを付けた操作試作。v035 の部品（cicada_pilot.gd）は変えずに上書きする。
## - 地上：入力の方向へ体を回してから歩く。向きの差が大きいときは、その場で足踏みして向きを変える
## - 幹：とまった幹の上を歩く（W＝上へ、S＝下へ、A/D＝幹を回り込む）。下まで降りると地面へ移る
## - 地上で幹に歩いて当たると、そのまま幹に取り付いて登り始める
## 動き（Walk・Climb・TurnL・TurnR）は v8 のモデル（aburazemi_v8.glb）から借りて、今の蝉に足す。

const EXTRA_MODEL := "res://models/aburazemi_v8.glb"
const EXTRA_ACTIONS := ["Walk", "Climb", "TurnL", "TurnR"]
# Blender で測った「動き1周で進む距離（m）」と1周の秒数（blender/scripts/rig_and_animate.py の STRIDE）。
const STRIDE_WALK := 0.00579
const STRIDE_CLIMB := 0.00904
const CYCLE_WALK := 0.8
const CYCLE_CLIMB := 1.4
# 速さは暫定。持ち主が触って決める（実物の蝉は 1〜3 cm/秒ほどで、ゆっくり歩く）。
const WALK_SPEED_V036 := 0.025
const CLIMB_SPEED := 0.018
const TURN_RATE := 2.2            # 向きを変える速さ（ラジアン/秒）
const TURN_IN_PLACE := 0.6        # これより向きの差が大きいと、その場で向きを変える（ラジアン）
const TRUNK_NAME := "TreeWoodGame"
const HOP_MAX_HEIGHT := 0.60       # 根元で羽ばたいて取り付ける高さ（m）
const HOP_REACH := 0.60
const HOP_SPEED := 0.30
const FLUTTER_MAX_DROP := 0.8      # 根元から羽ばたいて降りられる高さ（m）
const TRUNK_MAX_SLOPE_Y := 0.86
const TRUNK_MIN_SLOPE_Y := -0.30     # 下向きの面（張り出しの裏）には取り付かない      # 面の上向き成分がこれ以下なら幹として歩ける

var anim_speed_scale := 1.0
var _actions_added := 0
var _gait := ""                   # "walk" / "climb" / "turn" / ""
var _hop_points: Array[Vector3] = []
var _hop_normal := Vector3.UP


func configure(world: Node3D) -> bool:
	if not super.configure(world): return false
	_actions_added = _add_actions(EXTRA_MODEL, EXTRA_ACTIONS)
	return true


func _add_actions(model_path: String, names: Array, one_shot: Array = []) -> int:
	"""別の版の .glb から動きを借りて、今の蝉の AnimationPlayer に足す（骨の名前が同じなのでそのまま使える）"""
	var packed := load(model_path) as PackedScene
	if packed == null: return 0
	var source := packed.instantiate()
	var source_player := source.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var added := 0
	if source_player != null:
		var library := _player.get_animation_library("")
		for action_name in names:
			if not source_player.has_animation(action_name): continue
			var animation: Animation = source_player.get_animation(action_name).duplicate(true)
			animation.loop_mode = Animation.LOOP_NONE if action_name in one_shot else Animation.LOOP_LINEAR
			if library.has_animation(action_name): library.remove_animation(action_name)
			library.add_animation(action_name, animation)
			added += 1
	source.free()
	# 動きを足すと Godot が一覧を作り直し、再生中の動きへの参照が古くなることがある（そのまま seek すると落ちる）。
	# 今の動きを再生し直して、参照を新しくしておく。
	if added > 0 and _player.current_animation != "":
		var current := _player.current_animation
		var position := _player.current_animation_position
		_player.stop(true)
		_player.play(current)
		_player.advance(position)
	return added


func step(delta: float, input_dir: Vector2, vertical: float = 0.0) -> void:
	if not enabled or not _usable(): return
	_motion.set_process(false)
	if _paused() or not is_finite(delta) or delta <= 0.0 or delta > 1.0: return
	if not input_dir.is_finite() or not is_finite(vertical): return
	var raw := input_dir.limit_length(1.0)
	var direction := _camera_direction(raw)
	var up := clampf(vertical, -1.0, 1.0)
	var count := maxi(1, int(ceil(delta / 0.025)))
	var dt := delta / float(count)
	for _i in count:
		if _mode == "ground": _walk(dt, direction)
		elif _mode == "perched": _climb(dt, raw)
		elif _mode == "flying": _fly(dt, direction, up)
		elif _mode == "landing": _descend(dt)
		elif _mode == "hop": _hop(dt)
	if _mode in ["flying", "landing", "hop"]:
		_gait = ""
		anim_speed_scale = 1.0


func get_stats() -> Dictionary:
	var stats := super.get_stats()
	stats["walking_approximation"] = false
	stats["walk_speed_mps"] = WALK_SPEED_V036
	stats["climb_speed_mps"] = CLIMB_SPEED
	stats["gait"] = _gait
	stats["anim_speed_scale"] = anim_speed_scale
	stats["actions_added"] = _actions_added
	stats["collision_note"] = "体の中心を球で近似。翅と脚の個別衝突、流体は未対応。幹は表面に沿って歩く（v036）。"
	return stats


# ---------------------------------------------------------------- 地上
func _walk(delta: float, direction: Vector3) -> void:
	var amount := direction.length()
	if amount < 0.001:
		_stand()
		return
	var target := _tangent(direction, _surface_normal)
	var forward := _tangent(_heading, _surface_normal)
	if forward == Vector3.ZERO: forward = target
	if target.length_squared() < 0.000001: return
	var angle := forward.signed_angle_to(target, _surface_normal)
	_heading = forward.rotated(_surface_normal, clampf(angle, -TURN_RATE * delta, TURN_RATE * delta)).normalized()
	_orient(_heading, _surface_normal)
	if absf(angle) > TURN_IN_PLACE:
		_turn_in_place(angle)
		return
	var speed := WALK_SPEED_V036 * amount
	var start := _body.global_position
	var foot_point := start - _surface_normal * _foot_offset
	var candidate := _clamp_arena(foot_point + _heading * speed * delta)
	var floor_hit: Dictionary = _floor_below(candidate, 0.15)
	if floor_hit.is_empty():
		if _start_climb_if_trunk(): return
		_message = "この先は段差か試作区画の外です。"
		_stand()
		return
	var normal: Vector3 = floor_hit["normal"]
	candidate = floor_hit["position"] + normal * _foot_offset
	if absf(candidate.y - start.y) > 0.030:
		if _start_climb_if_trunk(): return
		_message = "この段差は歩いて越えられません。Jで離陸できます。"
		_stand()
		return
	var next := _sweep(start, candidate - start)
	if next.distance_to(candidate) > 0.001:
		if _start_climb_if_trunk(): return
		_message = "物に当たっています。向きを変えるか、Jで離陸できます。"
		_stand()
		return
	_body.global_position = next
	_surface_normal = normal
	_orient(_heading, normal)
	_set_gait("walk", "Walk", speed / (STRIDE_WALK / CYCLE_WALK))
	_message = "地面を歩いています。幹に向かって歩くと登り始めます。"


func _start_climb_if_trunk() -> bool:
	var hit: Dictionary = _trunk_ahead(_heading)
	if hit.is_empty(): return _start_hop_to_trunk()
	var normal: Vector3 = hit["normal"]
	var origin: Vector3 = hit["position"] + normal * _foot_offset
	if not _clear_pose(origin): return _start_hop_to_trunk()
	_body.global_position = origin
	_surface_normal = normal
	_heading = _tangent(Vector3.UP, normal)
	_mode = "perched"
	_orient(_heading, normal)
	_set_gait("climb", "Climb", 1.0)
	_message = "幹に取り付きました。Wで登る、Sで降りる、A/Dで回り込みます。"
	return true


func _start_hop_to_trunk() -> bool:
	"""根元の張り出しの下などで登れないとき、少し上に幹の登れる面を探し、短く羽ばたいて取り付く"""
	var p := _body.global_position
	var forward := _tangent(_heading, Vector3.UP)
	if forward == Vector3.ZERO: return false
	# 張り出しの真下にいるときは、少し下がってから上がる
	for back: float in [0.0, 0.05, 0.10, 0.16]:
		var base := p - forward * back
		# 今は張り出しに触れているので sweep は使えない。下がる途中の数点が空いていればよい
		if back > 0.0 and not (_clear_pose(base) and _clear_pose(p.lerp(base, 0.5))): continue
		var h := 0.04
		while h <= HOP_MAX_HEIGHT + 0.0001:
			var from := base + Vector3.UP * h
			h += 0.04
			var hit: Dictionary = _perch_setup._ray(from, from + forward * HOP_REACH)
			if hit.is_empty() or _perch_setup._hit_mesh_name(hit) != TRUNK_NAME: continue
			var normal: Vector3 = hit["normal"]
			if absf(normal.y) > TRUNK_MAX_SLOPE_Y or normal.y < TRUNK_MIN_SLOPE_Y or not _surface_allowed(hit["position"]): continue
			var origin: Vector3 = hit["position"] + normal * _foot_offset
			if not _clear_pose(origin): continue
			if _sweep(base, from - base).distance_to(from) > 0.002: continue
			if _sweep(from, origin - from).distance_to(origin) > 0.002: continue
			_hop_points.assign([base, from, origin] if back > 0.0 else [from, origin])
			_hop_normal = normal
			_mode = "hop"
			_gait = ""
			anim_speed_scale = 1.0
			_player.speed_scale = 1.0
			_play("Fly")
			_message = "根元の張り出しの上へ、羽ばたいて幹に取り付きます。"
			return true
	return false


func _hop(delta: float) -> void:
	if _hop_points.is_empty():
		_mode = "flying"
		return
	var target: Vector3 = _hop_points[0]
	var start := _body.global_position
	var next := start.move_toward(target, HOP_SPEED * delta)
	_body.global_position = next
	var travel := target - start
	if Vector3(travel.x, 0, travel.z).length_squared() > 0.000001: _orient(Vector3(travel.x, 0, travel.z), Vector3.UP)
	if next.distance_to(target) > 0.0005: return
	_hop_points.remove_at(0)
	if not _hop_points.is_empty(): return
	_mode = "perched"
	_surface_normal = _hop_normal
	_heading = _tangent(Vector3.UP, _hop_normal)
	_orient(_heading, _hop_normal)
	_stand()
	_message = "幹に取り付きました。Wで登る、Sで降りる、A/Dで回り込みます。"


func _trunk_ahead(direction: Vector3) -> Dictionary:
	var p := _body.global_position
	# 体の中心と、少し下（脚の高さ）から前へ探す。根元の張り出しも幹として登れる
	for drop: float in [0.0, _foot_offset * 0.6]:
		var from := p - _surface_normal * drop
		var hit: Dictionary = _perch_setup._ray(from, from + direction.normalized() * 0.08)
		if hit.is_empty() or _perch_setup._hit_mesh_name(hit) != TRUNK_NAME: continue
		var normal: Vector3 = hit["normal"]
		if absf(normal.y) > TRUNK_MAX_SLOPE_Y or normal.y < TRUNK_MIN_SLOPE_Y or not _surface_allowed(hit["position"]): continue
		return hit
	return {}


# ---------------------------------------------------------------- 幹
func _climb(delta: float, raw: Vector2) -> void:
	var amount := raw.length()
	if amount < 0.001:
		_stand()
		return
	var n := _surface_normal
	var up_t := _tangent(Vector3.UP, n)
	if up_t.length_squared() < 0.000001: up_t = _tangent(Vector3.FORWARD, n)
	var right_t := up_t.cross(n).normalized()
	var target := (up_t * -raw.y + right_t * raw.x).normalized()
	var forward := _tangent(_heading, n)
	if forward == Vector3.ZERO: forward = up_t       # 幹に着地した直後は、向きが幹へ刺さっていることがある
	var angle := forward.signed_angle_to(target, n)
	_heading = forward.rotated(n, clampf(angle, -TURN_RATE * delta, TURN_RATE * delta)).normalized()
	_orient(_heading, n)
	if absf(angle) > TURN_IN_PLACE:
		_turn_in_place(angle)
		return
	var speed := CLIMB_SPEED * amount
	var start := _body.global_position
	var foot_point := start - n * _foot_offset
	var moved := foot_point + _heading * speed * delta
	# 下へ降りて地面に着いたら、地上の歩きへ移る
	if _heading.dot(Vector3.UP) < -0.3 and _try_step_to_floor(moved, n, 0.03): return
	# 幹の表面に貼り付け直す（幹は丸いので、進むたびに面の向きが変わる）
	var hit: Dictionary = _perch_setup._ray(moved + n * 0.04, moved - n * 0.05)
	if hit.is_empty() or _perch_setup._hit_mesh_name(hit) != TRUNK_NAME:
		if _heading.dot(Vector3.UP) < -0.3 and _try_step_to_floor(foot_point + n * 0.05, n, 0.25): return
		_message = "ここから先は幹がありません。Jで飛び立てます。"
		_stand()
		return
	var normal: Vector3 = hit["normal"]
	# 幹のふくらみ（根元のこぶ等）の斜面までは歩ける。ほぼ水平な面（枝の上など）は対象外
	if absf(normal.y) > TRUNK_MAX_SLOPE_Y or not _surface_allowed(hit["position"]):
		if _heading.dot(Vector3.UP) < -0.3 and _try_step_to_floor(foot_point + n * 0.05, n, 0.25): return
		_message = "ここから先は歩けません（枝の付け根や区画の外）。Jで飛び立てます。"
		_stand()
		return
	var origin: Vector3 = hit["position"] + normal * _foot_offset
	if origin.y > MAX_HEIGHT:
		_message = "試作ではここより上へは登れません。"
		_stand()
		return
	if not _clear_pose(origin):
		_blocked += 1
		if _heading.dot(Vector3.UP) < -0.3 and _try_step_to_floor(foot_point + n * 0.05, n, 0.25): return
		_message = "物に当たっています。向きを変えてください。"
		_stand()
		return
	_body.global_position = origin
	_surface_normal = normal
	_orient(_heading, normal)
	_set_gait("climb", "Climb", speed / (STRIDE_CLIMB / CYCLE_CLIMB))
	_message = "幹を歩いています。W：上へ　S：下へ　A/D：回り込む　J：飛び立つ"


func _try_step_to_floor(point: Vector3, trunk_normal: Vector3, depth: float) -> bool:
	"""幹を下りてきて、すぐ下（depth 以内）に地面があれば地上へ移る。
	根元のこぶで先へ進めず、地面が少し離れているときは、幹から離れて羽ばたいて降りる"""
	var floor_hit: Dictionary = _floor_below(point, depth)
	if not floor_hit.is_empty():
		var floor_normal: Vector3 = floor_hit["normal"]
		var on_floor: Vector3 = floor_hit["position"] + floor_normal * _foot_offset
		if _clear_pose(on_floor):
			_body.global_position = on_floor
			_surface_normal = floor_normal
			_heading = _tangent(trunk_normal, floor_normal)
			if _heading.length_squared() < 0.000001: _heading = _tangent(Vector3.FORWARD, floor_normal)
			_mode = "ground"
			_orient(_heading, floor_normal)
			_set_gait("walk", "Walk", 1.0)
			_message = "幹から地面へ降りました。"
			return true
	return _flutter_down(trunk_normal)


func _flutter_down(trunk_normal: Vector3) -> bool:
	var out := Vector3(trunk_normal.x, 0.0, trunk_normal.z)
	if out.length_squared() < 0.0001: return false
	out = out.normalized()
	var start := _body.global_position
	for r: float in [0.15, 0.25, 0.35, 0.5]:
		var above := start + out * r
		var hit: Dictionary = _floor_below(above, FLUTTER_MAX_DROP)
		if hit.is_empty(): continue
		var away := _sweep(start, out * r + Vector3.UP * 0.01)
		if away.distance_to(start + out * r + Vector3.UP * 0.01) > 0.002: continue
		var floor_normal: Vector3 = hit["normal"]
		var target: Vector3 = hit["position"] + floor_normal * _foot_offset
		if _sweep(away, target - away).distance_to(target) > 0.002: continue   # 降りる途中に根などがある
		_body.global_position = away
		_heading = out
		_mode = "landing"
		_orient(_heading, Vector3.UP)
		_gait = ""
		anim_speed_scale = 1.0
		_player.speed_scale = 1.0
		_play("Fly")
		_message = "根元のこぶは歩いて降りられないので、羽ばたいて地面へ降ります。"
		return true
	return false


# ---------------------------------------------------------------- 共通
func _turn_in_place(angle: float) -> void:
	_set_gait("turn", "TurnL" if angle > 0.0 else "TurnR", 1.3)
	_message = "その場で向きを変えています。"


func _stand() -> void:
	_set_gait("", "Idle", 1.0)


func _set_gait(gait: String, action: String, scale: float) -> void:
	_gait = gait
	anim_speed_scale = clampf(scale, 0.25, 4.0)
	if _player.has_animation(action): _play(action)
	else: _play("Idle")
	_player.speed_scale = anim_speed_scale


func _tangent(v: Vector3, n: Vector3) -> Vector3:
	var t := v - n * v.dot(n)
	return t.normalized() if t.length_squared() > 0.000001 else Vector3.ZERO


func takeoff_or_land() -> bool:
	var result := super.takeoff_or_land()
	if result and _mode in ["flying", "landing"]:
		_gait = ""
		anim_speed_scale = 1.0
		_player.speed_scale = 1.0
	return result


func _apply_spawn(spawn: Dictionary) -> void:
	super._apply_spawn(spawn)
	_gait = ""
	anim_speed_scale = 1.0
	_message = "WASD／矢印で歩く、Jで離陸・着地。幹に向かって歩くと登ります。"
