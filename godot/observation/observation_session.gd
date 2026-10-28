extends "res://observation/observer_tools.gd"
## 視点のしおりと表示設定。蝉の状態や停止状態は起動時に復元しない。

const PREFERENCES = preload("res://observation/observation_preferences.gd")
var _preferences := PREFERENCES.new()
var _preferences_path := "user://observation_session.cfg"
var _bookmarks: Array = [{}, {}, {}]
var _bookmark_buttons: Array[Button] = []
var _session_status: Label
var _save_timer: Timer
var _restoring_preferences := true
var _session_checks: Dictionary = {}
var _session_capture_dir := ""
var _session_read_check := false


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--session-settings="):
			_preferences_path = arg.trim_prefix("--session-settings=")
		elif arg.begins_with("--session-captures="):
			_automated = true
			_session_capture_dir = arg.trim_prefix("--session-captures=")
		elif arg == "--session-read-check":
			_automated = true
			_session_read_check = true
	await super._ready()
	if not _errors.is_empty(): return
	_save_timer = Timer.new()
	_save_timer.one_shot = true
	_save_timer.wait_time = 0.25
	_save_timer.timeout.connect(_save_preferences)
	add_child(_save_timer)
	_restore_preferences()
	_tree_toggle.toggled.connect(func(_value: bool) -> void: _queue_preferences())
	_grass_toggle.toggled.connect(func(_value: bool) -> void: _queue_preferences())
	_tree_choice.item_selected.connect(func(_index: int) -> void: _queue_preferences())
	_wind_slider.value_changed.connect(func(_value: float) -> void: _queue_preferences())
	get_tree().auto_accept_quit = false
	if not _session_capture_dir.is_empty():
		_session_capture.call_deferred(_session_capture_dir)
	elif _session_read_check:
		_verify_reopen.call_deferred()


func _build_ui() -> void:
	super._build_ui()
	var section := VBoxContainer.new()
	var label := Label.new()
	label.text = "視点のしおり"
	section.add_child(label)
	for index in 3:
		var row := HBoxContainer.new()
		var recall := _button("視点%dへ" % (index + 1), _recall_bookmark.bind(index))
		row.add_child(recall)
		_bookmark_buttons.append(recall)
		row.add_child(_button("ここを保存", _save_bookmark.bind(index)))
		section.add_child(row)
	_session_status = Label.new()
	_session_status.text = "構図を3つまで保存できます"
	_session_status.add_theme_font_size_override("font_size", 12)
	_session_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	section.add_child(_session_status)
	section.add_child(_button("表示設定を初期値へ", _reset_preferences))
	_ui_box.add_child(section)
	_ui_box.move_child(section, 3)
	_photo_status.text = "しおりは詳細欄へ／写真はUIなしで保存"


func _settings_snapshot() -> Dictionary:
	return {"tree_mode": _tree_mode, "tree_enabled": _show_tree, "grass_enabled": _show_grass,
		"wind_strength": _grass.wind_strength, "details_open": _details.visible}


func _apply_settings(settings: Dictionary) -> void:
	_tree_mode = settings["tree_mode"]
	_show_tree = settings["tree_enabled"]
	_show_grass = settings["grass_enabled"]
	_grass.set_wind_strength(settings["wind_strength"])
	_wind_slider.set_value_no_signal(settings["wind_strength"])
	_tree_toggle.set_pressed_no_signal(_show_tree)
	_grass_toggle.set_pressed_no_signal(_show_grass)
	_tree_choice.select(0 if _tree_mode == "game" else 1)
	_details.visible = settings["details_open"]
	_details_button.text = "詳細を閉じる" if _details.visible else "詳細を開く"
	_update_environment_visibility()
	_fit_panel.call_deferred()


func _restore_preferences() -> void:
	_restoring_preferences = true
	var loaded: Dictionary = _preferences.load_state(_preferences_path)
	_apply_settings(loaded["settings"])
	_bookmarks = loaded["bookmarks"]
	for issue in loaded["issues"]:
		_warnings.append(str(issue))
	_update_bookmark_buttons()
	_restoring_preferences = false


func _queue_preferences() -> void:
	if not _restoring_preferences and is_instance_valid(_save_timer):
		_save_timer.start()


func _save_preferences() -> bool:
	if _restoring_preferences: return false
	if is_instance_valid(_save_timer): _save_timer.stop()
	var error: Error = _preferences.save_state(_preferences_path, _settings_snapshot(), _bookmarks)
	if error != OK:
		_session_status.text = "設定を保存できませんでした"
		_photo_status.text = "設定を保存できませんでした。今回の変更は次回に残りません。"
	return error == OK


func _save_bookmark(index: int) -> void:
	var perch: String = _motion.get_status().get("perch", "")
	if perch.is_empty(): perch = _nearest_perch()
	_bookmarks[index] = {"target": _target, "yaw": _yaw, "pitch": _pitch, "distance": _distance,
		"fov": _camera.fov, "tracking": _view_name == "closeup", "perch": perch,
		"allow_below_horizon": _view_name == "upward"}
	_update_bookmark_buttons()
	if _save_preferences():
		_session_status.text = "視点%dを保存しました" % (index + 1)


func _recall_bookmark(index: int) -> void:
	var bookmark: Dictionary = _bookmarks[index]
	if bookmark.is_empty(): return
	# 蝉は移動させず、周回カメラの設定を復元する。接写は現在の蝉へ追従する。
	_target = bookmark["target"]
	_yaw = bookmark["yaw"]
	_pitch = bookmark["pitch"]
	_distance = bookmark["distance"]
	_yaw_goal = _yaw
	_pitch_goal = _pitch
	_distance_goal = _distance
	_camera.fov = bookmark["fov"]
	_view_name = "closeup" if bookmark["tracking"] else ("upward" if bookmark.get("allow_below_horizon", false) else "bookmark")
	_dragging = false
	_skip_camera_sweep = true
	_update_camera()
	_session_status.text = "視点%dへ戻りました" % (index + 1)


func _update_bookmark_buttons() -> void:
	for index in 3:
		_bookmark_buttons[index].disabled = _bookmarks[index].is_empty()


func _toggle_details() -> void:
	super._toggle_details()
	_queue_preferences()


func _reset_observation() -> void:
	super._reset_observation()
	_queue_preferences()


func _reset_preferences() -> void:
	_apply_settings(PREFERENCES.DEFAULTS.duplicate(true))
	if _save_preferences():
		_session_status.text = "表示設定を初期値へ戻しました（しおりは残ります）"


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		if is_instance_valid(_save_timer): _save_preferences()
		get_tree().quit()


func _report() -> Dictionary:
	var result := super._report()
	result["stage"] = "observation_session_v005"
	result["session_checks"] = _session_checks
	result["preferences_path"] = ProjectSettings.globalize_path(_preferences_path)
	result["settings"] = _settings_snapshot()
	result["bookmark_count"] = _bookmarks.filter(func(value: Dictionary) -> bool: return not value.is_empty()).size()
	return result


func _check_session(key: String, passed: bool) -> void:
	_session_checks[key] = passed
	if not passed: _errors.append("しおり・設定の確認に失敗: " + key)


func _session_capture(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	await get_tree().create_timer(1.5).timeout
	await _input_smoke()
	_reset_observation()
	_set_view("closeup")
	_set_paused(true)
	_save_bookmark(0)
	var saved_eye := _camera.global_position
	var saved_body := _cicada.global_transform
	_set_view("overview")
	_save_bookmark(1)
	_set_view("upward")
	_save_bookmark(2)
	_set_view("overview")
	_recall_bookmark(2)
	var upward_pitch := _pitch_goal
	_orbit(Vector2(1.0, 0.0))
	_check_session("upward_bookmark_orbit_keeps_pitch", is_equal_approx(_pitch_goal, upward_pitch) and _pitch_goal < 0.0)
	_recall_bookmark(0)
	_check_session("recall_camera", _camera.global_position.distance_to(saved_eye) < 0.0001)
	_check_session("recall_does_not_move_cicada", _cicada.global_transform.is_equal_approx(saved_body))
	_check_session("recall_closeup_tracking", _view_name == "closeup")
	_set_paused(false)
	_place("trunk")
	_recall_bookmark(0)
	_check_session("tracking_after_perch_change", _camera.global_position.distance_to(saved_eye + _cicada.position - _base_anchor) < 0.0001)
	_set_paused(true)
	if not _details.visible: _toggle_details()
	await get_tree().create_timer(0.2).timeout
	await _save_frame(dir.path_join("bookmarks_ui.png"))
	# 別のhelperで読み直す。保存値をメモリ上の辞書から返していないことを確認する。
	_grass.set_wind_strength(0.7)
	_wind_slider.set_value_no_signal(0.7)
	_show_grass = false
	_update_environment_visibility()
	_save_preferences()
	var reloaded: Dictionary = PREFERENCES.new().load_state(_preferences_path)
	_check_session("settings_roundtrip", is_equal_approx(float(reloaded["settings"]["wind_strength"]), 0.7) and not reloaded["settings"]["grass_enabled"])
	_check_session("three_bookmarks_saved", reloaded["bookmarks"].filter(func(value: Dictionary) -> bool: return not value.is_empty()).size() == 3)
	_reset_observation()
	_check_session("reset_keeps_bookmarks", _bookmarks.filter(func(value: Dictionary) -> bool: return not value.is_empty()).size() == 3)
	_reset_preferences()
	_check_session("defaults_keeps_bookmarks", _bookmarks.filter(func(value: Dictionary) -> bool: return not value.is_empty()).size() == 3)
	_check_session("defaults_restored", _settings_snapshot() == PREFERENCES.DEFAULTS)
	var normal_path := _preferences_path
	_preferences_path = dir.path_join("missing_parent").path_join("blocked.cfg")
	_check_session("save_failure_reported_in_header", not _save_preferences() and _photo_status.text.contains("設定を保存できません"))
	_preferences_path = normal_path
	# 次の別プロセスが確認する既知の表示設定を最後に残す。
	_grass.set_wind_strength(0.7)
	_wind_slider.set_value_no_signal(0.7)
	_show_grass = false
	_update_environment_visibility()
	_save_preferences()
	_write_report(dir)
	get_tree().quit(0 if _errors.is_empty() else 1)


func _verify_reopen() -> void:
	_check_session("reopen_settings", is_equal_approx(_grass.wind_strength, 0.7) and not _show_grass)
	_check_session("reopen_three_bookmarks", _bookmarks.filter(func(value: Dictionary) -> bool: return not value.is_empty()).size() == 3)
	_recall_bookmark(0)
	_check_session("reopen_bookmark_tracking", _view_name == "closeup")
	_check_session("reopen_starts_idle_unpaused", not _paused and _motion.get_status()["action"] == "Idle" and _motion.get_status()["perch"] == "stump")
	print("SESSION_REOPEN " + JSON.stringify(_session_checks))
	get_tree().quit(0 if _errors.is_empty() else 1)
