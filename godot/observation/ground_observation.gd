extends "res://observation/wood_observation.gd"
## 地面の色を旧版と比較するv009。地形・配置・接触判定を共有する。

const GROUND_MATERIAL = preload("res://observation/ground_v009.tres")
var _ground_entries: Array[Dictionary] = []
var _ground_material: StandardMaterial3D
var _ground_mode := "new"
var _ground_choice: OptionButton
var _ground_capture_dir := ""
var _ground_checks: Dictionary = {}
var _ground_comparisons: Array[Dictionary] = []


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--ground-captures="):
			_automated = true
			_ground_capture_dir = arg.trim_prefix("--ground-captures=")
		elif arg == "--ground-validate": _automated = true
	await super._ready()
	if not _errors.is_empty(): return
	_ground_material = GROUND_MATERIAL.duplicate(true) as StandardMaterial3D
	for base in [_environment, _legacy_base]:
		var matches: Array[Node] = base.find_children("MeadowGround", "MeshInstance3D", true, false)
		if matches.size() != 1:
			_errors.append("比較用の地面が1つではありません: " + base.name)
			continue
		var mesh := matches[0] as MeshInstance3D
		_ground_entries.append({"mesh": mesh, "previous_override": mesh.material_override})
	_set_ground_mode("new")
	if not _ground_capture_dir.is_empty():
		_ground_capture.call_deferred(_ground_capture_dir)
	else:
		for arg in OS.get_cmdline_user_args():
			if arg == "--ground-validate": _validate.call_deferred()


func _build_ui() -> void:
	super._build_ui()
	_variant_choice.set_item_text(0, "木と切り株：新版")
	_variant_choice.set_item_text(1, "木と切り株：前の版")
	var section := VBoxContainer.new()
	var label := Label.new()
	label.text = "地面と小道の比較"
	section.add_child(label)
	_ground_choice = OptionButton.new()
	_ground_choice.add_item("地面：小道の端をなじませる")
	_ground_choice.add_item("地面：以前の模様")
	_ground_choice.item_selected.connect(func(index: int) -> void: _set_ground_mode("new" if index == 0 else "previous"))
	section.add_child(_ground_choice)
	var hint := Label.new()
	hint.text = "Gで足元へ。Spaceで止めて比べます。\n草と木の形・配置は同じです。"
	hint.add_theme_font_size_override("font_size", 12)
	section.add_child(hint)
	_ui_box.add_child(section)
	_ui_box.move_child(section, 3)


func _set_ground_mode(mode: String) -> bool:
	if mode not in ["new", "previous"] or not is_instance_valid(_ground_material) or _ground_entries.size() != 2:
		return false
	for entry in _ground_entries:
		var mesh := entry["mesh"] as MeshInstance3D
		mesh.material_override = _ground_material if mode == "new" else entry["previous_override"]
	_ground_mode = mode
	_ground_choice.select(0 if mode == "new" else 1)
	return true


func _reset_observation() -> void:
	super._reset_observation()
	if is_instance_valid(_ground_material): _set_ground_mode("new")


func _ground_stats() -> Dictionary:
	return {"mode": _ground_mode, "targets": _ground_entries.size(), "persisted": false,
		"texture_path": "res://models/environment/meadow_ground_color_v004.png", "texture_pixels": [2048, 2048],
		"path_transition_m": [0.42, 1.02], "grass_root_clearance_m": 0.70,
		"geometry_changed": false, "private_material": _ground_material != GROUND_MATERIAL}


func _report() -> Dictionary:
	var result := super._report()
	result["stage"] = "ground_observation_v009"
	result["ground"] = _ground_stats()
	result["ground_checks"] = _ground_checks
	result["ground_comparisons"] = _ground_comparisons
	result["comparison_note"] = "同じ形・蝉の姿勢・カメラ・草の時計で地面の色だけを切替。3視点×昼夕×旧新の12条件、各1秒準備後2秒採取。VSync無効を要求するが実際の周期は環境に依存する。一度の短時間計測で性能を保証しない。"
	return result


func _check_ground(key: String, passed: bool) -> void:
	_ground_checks[key] = passed
	if not passed: _errors.append("地面の確認に失敗: " + key)


func _validate() -> void:
	_check_ground("two_ground_targets", _ground_entries.size() == 2)
	_check_ground("ground_material_private", _ground_material != GROUND_MATERIAL)
	_check_ground("new_ground_texture_present", _ground_material.albedo_texture != null)
	await super._validate()


func _ground_capture(directory: String) -> void:
	if DisplayServer.get_name() == "headless" or not directory.is_absolute_path():
		_errors.append("地面の比較には描画可能な起動と絶対パスが必要です")
		get_tree().quit(1)
		return
	if DirAccess.make_dir_recursive_absolute(directory) != OK:
		get_tree().quit(1)
		return
	await get_tree().create_timer(1.5).timeout
	await _input_smoke()
	_reset_observation()
	_prepare_light_still()
	_panel.hide()
	_restore_button.hide()
	var previous_vsync := DisplayServer.window_get_vsync_mode()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	for view in ["overview", "grass", "closeup"]:
		_motion.place("ground" if view == "closeup" else "stump")
		_set_view(view)
		_prepare_light_still()
		var camera := _camera.global_transform
		var body := _cicada.global_transform
		var clock: float = _grass.get_stats()["wind_time"]
		for light in ["noon", "evening"]:
			_apply_lighting(light)
			for mode in ["previous", "new"]:
				_set_ground_mode(mode)
				await get_tree().create_timer(1.0).timeout
				_frame_ms.clear()
				_measure = true
				await get_tree().create_timer(2.0).timeout
				_measure = false
				var key: String = view + "_" + mode + "_" + light
				var stats := super._report()
				_ground_comparisons.append({"case": key, "view": view, "mode": mode, "lighting": light,
					"frame_ms_mean": stats["frame_ms_mean"], "frame_ms_p95": stats["frame_ms_p95"], "sample_count": stats["sample_count"],
					"draw_calls": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
					"rendered_primitives": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)})
				await _save_frame(directory.path_join(key + ".png"))
				_check_ground(key + "_fixed_camera_pose_clock", _camera.global_transform.is_equal_approx(camera) and _cicada.global_transform.is_equal_approx(body) and is_equal_approx(float(_grass.get_stats()["wind_time"]), clock))
	DisplayServer.window_set_vsync_mode(previous_vsync)
	_reset_observation()
	_set_view("grass")
	_panel.show()
	_details.show()
	_details_button.text = "詳細を閉じる"
	_sync_wood_ui()
	_fit_panel()
	await get_tree().process_frame
	_check_ground("reset_selects_new_ground", _ground_mode == "new" and _ground_choice.selected == 0)
	_check_ground("panel_fits_window", _panel.get_global_rect().end.y <= get_viewport().get_visible_rect().size.y + 1.0)
	await _save_frame(directory.path_join("ui.png"))
	_write_report(directory)
	print("GROUND_STAGE9_DONE " + JSON.stringify({"errors": _errors, "window_screen": get_window().current_screen}))
	if not _stay_open or not _errors.is_empty():
		get_tree().quit(0 if _errors.is_empty() else 1)
	else:
		if is_instance_valid(_save_timer): _save_timer.stop()
		_preferences_path = "user://observation_session.cfg"
		_restore_preferences()
		_automated = false
