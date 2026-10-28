extends "res://observation/meadow_observation.gd"
## 足場と経路を検討する動作試作。蝉の直接操作や本編ルールは追加しない。

const MOTION = preload("res://observation/cicada_motion.gd")
const PERCH_SETUP = preload("res://observation/perch_setup.gd")
var _motion: Node
var _perch_setup: Node
var _perches: Dictionary = {}
var _reference_validation := false
var _motion_checks: Dictionary = {}
var _skip_camera_sweep := true
var _perch_buttons: Array[Button] = []


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg == "--motion-validate" or arg.begins_with("--motion-captures="):
			_automated = true
	super._ready()
	if not _errors.is_empty():
		return
	if _height_tween:
		_height_tween.kill()
	_perch_setup = PERCH_SETUP.new()
	add_child(_perch_setup)
	var foot_distance := -_skeleton.get_bone_global_rest(_skeleton.find_bone("Root")).origin.y
	await _perch_setup.configure(self, _cicada.global_transform, foot_distance)
	_perches = _perch_setup.get_perches()
	for error in _perch_setup.get_info().get("errors", []):
		_errors.append(str(error))
	if _perches.size() != 3:
		_errors.append("切り株・幹・地面の足場が揃っていません")
	if not _errors.is_empty():
		_status.text = "足場の確認が必要です\n" + "\n".join(_errors)
		if _automated: get_tree().quit(1)
		return
	_motion = MOTION.new()
	add_child(_motion)
	_motion.configure(_cicada, _player, _perches)
	_motion.state_changed.connect(_on_motion_action)
	_motion.place("stump")
	for arg in OS.get_cmdline_user_args():
		if arg == "--motion-validate":
			_validate.call_deferred()
		elif arg.begins_with("--motion-captures="):
			_motion_capture.call_deferred(arg.trim_prefix("--motion-captures="))


func _build_ui() -> void:
	super._build_ui()
	var perches := HBoxContainer.new()
	for info in [["stump", "切り株"], ["trunk", "幹"], ["ground", "地面"]]:
		var button := Button.new()
		button.text = info[1]
		button.pressed.connect(_place.bind(info[0]))
		perches.add_child(button)
		_perch_buttons.append(button)
	_ui_box.add_child(perches)
	_ui_box.move_child(perches, 3)
	var caption := Label.new()
	caption.text = "3/F: 次の足場へ飛行　4/D: 落下\n腹側の動作は地面で確認"
	caption.add_theme_font_size_override("font_size", 12)
	_ui_box.add_child(caption)
	_ui_box.move_child(caption, 4)


func _place(key: String) -> void:
	if not is_instance_valid(_motion): return
	_motion.place(key)
	_set_view("closeup")


func _set_state(index: int) -> void:
	if not is_instance_valid(_motion) or _reference_validation:
		super._set_state(index)
		return
	if index == 2:
		var current: String = _motion.get_status().get("perch", "stump")
		var target: String = {"stump": "trunk", "trunk": "ground", "ground": "stump"}.get(current, "stump")
		_motion.fly_to(target, 2.4)
	elif index == 3:
		var landing: Transform3D = _perches["ground"]
		if _cicada.global_position.y < landing.origin.y + 0.35:
			_cicada.global_position += Vector3.UP * 0.9
		_motion.drop_to(landing, 1.0)
	else:
		if index >= 4:
			_motion.place("ground")
		elif _motion.is_active():
			_motion.place(_nearest_perch())
		_motion.play_action(STATES[index][0])


func _nearest_perch() -> String:
	var result := "stump"
	var best := INF
	for key in _perches:
		var transform: Transform3D = _perches[key]
		var distance := transform.origin.distance_squared_to(_cicada.global_position)
		if distance < best:
			best = distance
			result = key
	return result


func _on_motion_action(action: String) -> void:
	for i in STATES.size():
		_buttons[i].set_pressed_no_signal(STATES[i][0] == action)
		if STATES[i][0] == action: _state_index = i
	_status.text = "動作: " + action
	if is_instance_valid(_motion):
		_status.text += "\n足場: " + str(_motion.get_status().get("perch", ""))


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F:
			_set_state(2)
			get_viewport().set_input_as_handled()
			return
		if event.keycode == KEY_D:
			_set_state(3)
			get_viewport().set_input_as_handled()
			return
	super._unhandled_input(event)


func _set_view(key: String) -> void:
	# 登録視点への切替は瞬間移動。直線で幹を横切っても途中で止めない。
	_skip_camera_sweep = true
	super._set_view(key)


func _update_camera() -> void:
	var previous_eye := _camera.global_position
	super._update_camera()
	if is_instance_valid(_perch_setup):
		var previous: Variant = null if _skip_camera_sweep else previous_eye
		var eye: Vector3 = _perch_setup.constrain_camera(_camera.global_position, _target, previous)
		var target := _target
		if _view_name == "closeup": target += _cicada.position - _base_anchor
		_camera.look_at_from_position(eye, target)
	_skip_camera_sweep = false


func _report() -> Dictionary:
	var result := super._report()
	result["stage"] = "motion_v003"
	result["perch_setup"] = _perch_setup.get_info() if is_instance_valid(_perch_setup) else {}
	result["motion"] = _motion.get_status() if is_instance_valid(_motion) else {}
	result["motion_checks"] = _motion_checks
	return result


func _check_motion(name: String, passed: bool) -> void:
	_motion_checks[name] = passed
	if not passed: _errors.append("移動の検査に失敗: " + name)


func _validate() -> void:
	_motion.manual_step = true
	for key in _perches:
		_motion.place(key)
		_check_motion("perch_finite_" + key, _cicada.global_transform.is_finite())
		_check_motion("perch_position_" + key, _cicada.global_position.distance_to(_perches[key].origin) < 0.001)
	_motion.place("stump")
	_motion.fly_to("trunk", 2.0)
	for i in 120: _motion.step(1.0 / 60.0)
	_check_motion("fly_arrival_trunk", _cicada.global_position.distance_to(_perches["trunk"].origin) < 0.001)
	_check_motion("fly_returns_idle", _motion.get_status().get("action") == "Idle")
	_motion.drop_to(_perches["ground"], 1.0)
	for i in 61: _motion.step(1.0 / 60.0)
	_check_motion("drop_arrival_ground", _cicada.global_position.distance_to(_perches["ground"].origin) < 0.001)
	_check_motion("drop_returns_onback", _motion.get_status().get("action") == "OnBack")
	_motion.place("stump")
	_reference_validation = true
	await super._validate()


func _motion_capture(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	await get_tree().create_timer(2.0).timeout
	await _input_smoke()
	for key in ["stump", "trunk", "ground"]:
		_motion.place(key)
		_set_view("closeup")
		await get_tree().create_timer(0.35).timeout
		await _save_frame(dir.path_join("perch_" + key + ".png"))
	_motion.place("stump")
	_set_view("closeup")
	await _inject_key(KEY_F)
	_check_motion("flight_key_starts_motion", _motion.is_active())
	await get_tree().create_timer(1.1).timeout
	await _save_frame(dir.path_join("flight_midpoint.png"))
	await get_tree().create_timer(1.5).timeout
	_check_motion("flight_lands", _motion.get_status().get("perch") == "trunk" and not _motion.is_active())
	await _save_frame(dir.path_join("flight_landed.png"))
	await _inject_key(KEY_D)
	_check_motion("drop_key_starts_motion", _motion.is_active())
	await get_tree().create_timer(0.45).timeout
	await _save_frame(dir.path_join("fall_midpoint.png"))
	await get_tree().create_timer(0.65).timeout
	_check_motion("fall_lands_onback", _motion.get_status().get("action") == "OnBack" and not _motion.is_active())
	await _save_frame(dir.path_join("fall_onback.png"))
	_set_state(5)
	await get_tree().create_timer(0.65).timeout
	await _save_frame(dir.path_join("final.png"))
	_set_state(6)
	await get_tree().create_timer(0.4).timeout
	await _save_frame(dir.path_join("dead.png"))
	_motion.place("stump")
	_write_report(dir)
	get_tree().quit(0 if _errors.is_empty() else 1)
