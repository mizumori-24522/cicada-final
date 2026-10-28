extends Node
## 蝉の位置移動。足裏から体中心までの補正は、親が足場Transformへ含める。
## その場のアニメと移動を分け、取り消し後に古い到着処理が走らないようTweenを使わない。

signal state_changed(action: String)
signal settled(perch: String)

@export var manual_step := false

const LOOPING_ACTIONS := ["Idle", "Sing", "Fly", "OnBack", "Final"]
var _body: Node3D
var _player: AnimationPlayer
var _perches: Dictionary = {}
var _mode := "idle"
var _perch := ""
var _action := ""
var _elapsed := 0.0
var _duration := 0.0
var _start := Transform3D.IDENTITY
var _end := Transform3D.IDENTITY
var _destination_perch := ""
var _arc_height := 0.4
var _flight_rotation := Quaternion.IDENTITY


func configure(body: Node3D, player: AnimationPlayer, perches: Dictionary) -> void:
	_body = body
	_player = player
	_perches.clear()
	for key in perches:
		var value: Variant = perches[key]
		if value is Transform3D and value.is_finite():
			_perches[str(key)] = value
	# AnimationLibraryは同一GLBの別インスタンスと共有しない。
	if is_instance_valid(_player):
		_player.stop(true)
		for library_name in _player.get_animation_library_list():
			var library := _player.get_animation_library(library_name).duplicate(true) as AnimationLibrary
			_player.remove_animation_library(library_name)
			_player.add_animation_library(library_name, library)
		for animation_name in _player.get_animation_list():
			_player.get_animation(animation_name).loop_mode = Animation.LOOP_LINEAR if animation_name in LOOPING_ACTIONS else Animation.LOOP_NONE
	_cancel()
	_perch = ""
	_action = ""


func place(name: String) -> bool:
	if not _usable() or not _perches.has(name):
		return false
	_cancel()
	_body.global_transform = _perches[name]
	_perch = name
	_play("Idle")
	settled.emit(name)
	return true


func fly_to(name: String, duration: float = 1.8) -> bool:
	if not _usable() or not _perches.has(name) or not is_finite(duration) or duration <= 0.0:
		return false
	_start = _body.global_transform
	_end = _perches[name]
	if not _start.is_finite() or not _end.is_finite():
		return false
	_elapsed = 0.0
	_duration = maxf(duration, 0.05)
	_destination_perch = name
	_mode = "flight"
	_perch = ""
	var displacement := _end.origin - _start.origin
	_arc_height = clampf(displacement.length() * 0.15, 0.35, 0.65)
	var direction := displacement.normalized()
	if direction.length_squared() > 0.001 and absf(direction.dot(Vector3.UP)) < 0.995:
		_flight_rotation = Basis.looking_at(direction, Vector3.UP).get_rotation_quaternion()
	else:
		_flight_rotation = _start.basis.orthonormalized().get_rotation_quaternion()
	_play("Fly")
	return true


func drop_to(landing: Transform3D, duration: float = 0.9) -> bool:
	if not _usable() or not landing.is_finite() or not is_finite(duration) or duration <= 0.0:
		return false
	if not _body.global_transform.is_finite():
		return false
	if landing.origin.y > _body.global_position.y + 0.0001:
		return false
	_start = _body.global_transform
	_end = landing
	_elapsed = 0.0
	_duration = maxf(duration, 0.05)
	_destination_perch = "ground"
	_mode = "fall"
	_perch = ""
	_play("Fall")
	return true


func play_action(name: String) -> bool:
	if not _usable() or not _player.has_animation(name):
		return false
	_cancel()
	_play(name)
	return true


func is_active() -> bool:
	return _mode == "flight" or _mode == "fall"


func get_status() -> Dictionary:
	var position := _body.global_position if is_instance_valid(_body) else Vector3.ZERO
	return {
		"mode": _mode, "perch": _perch, "action": _action,
		"elapsed": _elapsed, "duration": _duration, "active": is_active(),
		"position": [position.x, position.y, position.z],
	}


func _process(delta: float) -> void:
	if not manual_step:
		step(delta)


func step(delta: float) -> void:
	if not is_active() or not _usable() or not is_finite(delta) or delta < 0.0:
		return
	_elapsed = minf(_elapsed + delta, _duration)
	# 1/60秒等の累積誤差で、到着が余分な1フレーム先へ延びないようにする。
	if _duration - _elapsed <= 0.000001:
		_elapsed = _duration
	var t := clampf(_elapsed / _duration, 0.0, 1.0)
	var smooth := smoothstep(0.0, 1.0, t)
	var position: Vector3
	var rotation: Quaternion
	var start_rotation := _start.basis.orthonormalized().get_rotation_quaternion()
	var end_rotation := _end.basis.orthonormalized().get_rotation_quaternion()
	if _mode == "flight":
		position = _start.origin.lerp(_end.origin, smooth) + Vector3.UP * sin(PI * smooth) * _arc_height
		if t < 0.25:
			rotation = start_rotation.slerp(_flight_rotation, smoothstep(0.0, 0.25, t))
		elif t > 0.75:
			rotation = _flight_rotation.slerp(end_rotation, smoothstep(0.75, 1.0, t))
		else:
			rotation = _flight_rotation
	else:
		position = _start.origin.lerp(_end.origin, smooth)
		# 高さは重力風の加速。開始と終わりが下向きなら途中で上がらない。
		position.y = lerpf(_start.origin.y, _end.origin.y, t * t)
		rotation = start_rotation.slerp(end_rotation, smooth)
	_body.global_transform = Transform3D(Basis(rotation), position)
	if t >= 1.0:
		var finished_mode := _mode
		var destination := _destination_perch
		_body.global_transform = _end
		_mode = "idle"
		_perch = destination
		_destination_perch = ""
		# OnBackの反転は既存Root骨アニメが行う。ここで180度回転を加えない。
		_play("OnBack" if finished_mode == "fall" else "Idle")
		settled.emit(destination)


func _cancel() -> void:
	_mode = "idle"
	_elapsed = 0.0
	_duration = 0.0
	_destination_perch = ""


func _play(name: String) -> void:
	_action = name
	if _player.has_animation(name):
		_player.play(name, 0.12)
	state_changed.emit(name)


func _usable() -> bool:
	return is_instance_valid(_body) and is_instance_valid(_player)
