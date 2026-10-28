extends "res://observation/observation_session.gd"
## 同じ造形・構図で昼と夕方を比較する。光は設定へ保存せず、起動時は昼に戻す。

const LIGHT_PRESETS := {
	"noon": {
		"rotation": Vector3(-48.0, -30.0, 0.0), "color": Color(1.0, 0.91, 0.76), "energy": 1.7,
		"background": Color(0.69, 0.80, 0.88), "ambient_color": Color(0.85, 0.91, 1.0), "ambient_energy": 0.65,
	},
	"evening": {
		"rotation": Vector3(-18.0, -95.0, 0.0), "color": Color(1.0, 0.67, 0.44), "energy": 1.35,
		"background": Color(0.70, 0.61, 0.67), "ambient_color": Color(0.73, 0.80, 0.95), "ambient_energy": 0.70,
	},
}

var _lighting := "noon"
var _lighting_environment: Environment
var _light_buttons: Dictionary = {}
var _light_checks: Dictionary = {}
var _light_photos: Dictionary = {}
var _light_capture_dir := ""


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--light-captures="):
			_automated = true
			_light_capture_dir = arg.trim_prefix("--light-captures=")
	await super._ready()
	if not _errors.is_empty(): return
	# 継承元のEnvironmentを共有したまま書き換えない。
	var world := $WorldEnvironment as WorldEnvironment
	var original := world.environment
	_lighting_environment = original.duplicate(true) as Environment
	world.environment = _lighting_environment
	_check_light("environment_is_private", original != _lighting_environment)
	_apply_lighting("noon")
	_fit_panel.call_deferred()
	if not _light_capture_dir.is_empty():
		_light_capture.call_deferred(_light_capture_dir)


func _build_ui() -> void:
	super._build_ui()
	var row := HBoxContainer.new()
	for item in [["noon", "昼"], ["evening", "夕方"]]:
		var button := _button(item[1], _apply_lighting.bind(item[0]))
		button.toggle_mode = true
		button.set_pressed_no_signal(item[0] == _lighting)
		row.add_child(button)
		_light_buttons[item[0]] = button
	_header.add_child(row)
	_header.move_child(row, 2)


func _apply_lighting(name: String) -> bool:
	if not LIGHT_PRESETS.has(name) or not is_instance_valid(_lighting_environment):
		return false
	var preset: Dictionary = LIGHT_PRESETS[name]
	var sun := $Sun as DirectionalLight3D
	sun.rotation_degrees = preset["rotation"]
	sun.light_color = preset["color"]
	sun.light_energy = preset["energy"]
	# 低い光で面に縞が出る自己影を抑える。前のシーンのLightは変更しない。
	sun.shadow_bias = 0.05
	sun.shadow_normal_bias = 1.0
	_lighting_environment.background_color = preset["background"]
	_lighting_environment.ambient_light_color = preset["ambient_color"]
	_lighting_environment.ambient_light_energy = preset["ambient_energy"]
	_lighting = name
	for key in _light_buttons:
		(_light_buttons[key] as Button).set_pressed_no_signal(key == name)
	return true


func _reset_observation() -> void:
	super._reset_observation()
	_apply_lighting("noon")


func _lighting_snapshot() -> Dictionary:
	if not is_instance_valid(_lighting_environment): return {}
	var sun := $Sun as DirectionalLight3D
	return {
		"preset": _lighting, "persisted": false,
		"sun_rotation_degrees": [sun.rotation_degrees.x, sun.rotation_degrees.y, sun.rotation_degrees.z],
		"sun_color": _light_color_values(sun.light_color), "sun_energy": sun.light_energy,
		"shadow_bias": sun.shadow_bias, "shadow_normal_bias": sun.shadow_normal_bias,
		"background_color": _light_color_values(_lighting_environment.background_color),
		"ambient_color": _light_color_values(_lighting_environment.ambient_light_color),
		"ambient_energy": _lighting_environment.ambient_light_energy,
	}


func _light_color_values(value: Color) -> Array:
	return [value.r, value.g, value.b, value.a]


func _report() -> Dictionary:
	var result := super._report()
	result["stage"] = "light_compare_v006"
	result["lighting"] = _lighting_snapshot()
	result["lighting"]["photos"] = _light_photos
	result["light_checks"] = _light_checks
	return result


func _check_light(key: String, passed: bool) -> void:
	_light_checks[key] = passed
	if not passed: _errors.append("光の比較に失敗: " + key)


func _light_capture(directory: String) -> void:
	if not directory.is_absolute_path():
		_errors.append("光の比較画像には絶対パスの保存先が必要です")
		get_tree().quit(1)
		return
	if DirAccess.make_dir_recursive_absolute(directory) != OK:
		_errors.append("光の比較画像フォルダを作れません")
		get_tree().quit(1)
		return
	await get_tree().create_timer(1.5).timeout
	_check_light("starts_at_noon", _lighting == "noon")
	await _input_smoke()
	_reset_observation()
	var before_invalid := _lighting_snapshot()
	_check_light("unknown_preset_rejected", not _apply_lighting("unknown"))
	_check_light("unknown_preset_changes_nothing", _lighting_snapshot() == before_invalid)
	for perch in ["stump", "trunk", "ground"]:
		_set_paused(false)
		_place(perch)
		_set_view("closeup")
		_prepare_light_still()
		await get_tree().create_timer(0.2).timeout
		await _capture_light_pair(directory, perch)
	_set_paused(false)
	_place("stump")
	_set_view("overview")
	_prepare_light_still()
	await get_tree().create_timer(0.2).timeout
	await _capture_light_pair(directory, "overview")
	_reset_observation()
	_check_light("reset_returns_to_noon", _lighting == "noon")
	_check_light("reset_noon_button_synced", (_light_buttons["noon"] as Button).button_pressed and not (_light_buttons["evening"] as Button).button_pressed)
	_check_light("eight_comparison_photos", _light_photos.size() == 8)
	_write_report(directory)
	get_tree().quit(0 if _errors.is_empty() else 1)


func _prepare_light_still() -> void:
	# 同じIdleの同じ時刻を撮り、光の差だけを比較する。
	_player.play("Idle", 0.0)
	_player.seek(0.0, true)
	_player.advance(0.0)
	_set_paused(true)
	_dragging = false


func _capture_light_pair(directory: String, label: String) -> void:
	var eye := _camera.global_transform
	var body := _cicada.global_transform
	var wind_time: float = _grass.get_stats()["wind_time"]
	var settings := _settings_snapshot()
	for name in ["noon", "evening"]:
		_check_light(label + "_" + name + "_preset_applied", _apply_lighting(name))
		await get_tree().create_timer(0.2).timeout
		var ui_roots: Array[CanvasItem] = [_panel, _restore_button]
		var photo: Dictionary = await _photo.capture(get_viewport(), ui_roots, directory.path_join("photos"))
		var image_key: String = label + "_" + name
		var copied := false
		if photo.get("ok", false):
			var stable_path := directory.path_join(image_key + ".png")
			copied = DirAccess.copy_absolute(photo["path"], stable_path) == OK
			if copied:
				_light_photos[image_key] = {"path": stable_path, "source_path": photo["path"], "width": photo["width"], "height": photo["height"]}
		_check_light(image_key + "_photo_saved", copied)
		_check_light(image_key + "_camera_fixed", _camera.global_transform.is_equal_approx(eye))
		_check_light(image_key + "_body_fixed", _cicada.global_transform.is_equal_approx(body))
		_check_light(image_key + "_wind_clock_frozen", is_equal_approx(float(_grass.get_stats()["wind_time"]), wind_time))
		_check_light(image_key + "_settings_unchanged", _settings_snapshot() == settings)
		_check_light(image_key + "_buttons_synced", (_light_buttons[name] as Button).button_pressed and not (_light_buttons["evening" if name == "noon" else "noon"] as Button).button_pressed)
