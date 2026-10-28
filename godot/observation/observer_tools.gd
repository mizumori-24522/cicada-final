extends "res://observation/motion_observation.gd"
## 観察の基本操作と点検用の詳細を分ける。停止中もカメラと撮影は使用できる。

const PHOTO_CAPTURE = preload("res://observation/photo_capture.gd")
var _photo: Node
var _paused := false
var _details: ScrollContainer
var _header: VBoxContainer
var _pause_button: Button
var _photo_button: Button
var _details_button: Button
var _restore_button: Button
var _photo_status: Label
var _photos_dir := "user://screenshots"
var _tool_checks: Dictionary = {}
var _tools_dir := ""


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--tools-captures="):
			_automated = true
			_tools_dir = arg.trim_prefix("--tools-captures=")
	await super._ready()
	if not _errors.is_empty(): return
	if DisplayServer.get_name() != "headless":
		get_window().min_size = Vector2i(Vector2(720, 540) * _ui_scale)
	_photo = PHOTO_CAPTURE.new()
	add_child(_photo)
	get_viewport().size_changed.connect(_fit_panel)
	_fit_panel.call_deferred()
	if not _tools_dir.is_empty():
		_tools_capture.call_deferred(_tools_dir)


func _button(text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.pressed.connect(action)
	return button


func _build_ui() -> void:
	super._build_ui()
	var margin := _ui_box.get_parent()
	margin.remove_child(_ui_box)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 8)
	margin.add_child(root)
	_header = VBoxContainer.new()
	root.add_child(_header)
	var title := Label.new()
	title.text = title_text
	title.add_theme_font_size_override("font_size", 20)
	_header.add_child(title)
	var views := HBoxContainer.new()
	_header.add_child(views)
	for item in [["全景 O", "overview"], ["蝉 C", "closeup"], ["見上げ U", "upward"]]:
		views.add_child(_button(item[0], _set_view.bind(item[1])))
	var actions := HBoxContainer.new()
	_header.add_child(actions)
	_pause_button = _button("一時停止 Space", _toggle_pause)
	actions.add_child(_pause_button)
	_photo_button = _button("撮影 P", _take_photo)
	actions.add_child(_photo_button)
	var tools := HBoxContainer.new()
	_header.add_child(tools)
	_details_button = _button("詳細を開く", _toggle_details)
	tools.add_child(_details_button)
	tools.add_child(_button("リセット R", _reset_observation))
	tools.add_child(_button("隠す H", _toggle_ui))
	_header.add_child(_button("写真のフォルダを開く", _open_photos))
	_photo_status = Label.new()
	_photo_status.text = "写真はUIなしで保存します"
	_photo_status.add_theme_font_size_override("font_size", 12)
	_photo_status.custom_minimum_size.x = 290
	_photo_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_header.add_child(_photo_status)
	_details = ScrollContainer.new()
	_details.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.add_child(_details)
	_details.add_child(_ui_box)
	_ui_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# 視点は基本操作へ移した。点検欄には足場・7動作・環境設定を残す。
	for i in 3:
		(_ui_box.get_child(i) as Control).hide()
	_details.hide()
	_restore_button = _button("操作を表示 H", _toggle_ui)
	_restore_button.position = Vector2(20, 20)
	_panel.get_parent().add_child(_restore_button)
	_restore_button.hide()


func _toggle_details() -> void:
	_details.visible = not _details.visible
	_details_button.text = "詳細を閉じる" if _details.visible else "詳細を開く"
	_fit_panel.call_deferred()


func _fit_panel() -> void:
	if not is_instance_valid(_header): return
	var height := get_viewport().get_visible_rect().size.y
	_details.custom_minimum_size.y = clampf(height - _header.get_combined_minimum_size().y - 70.0, 80.0, 560.0)
	_panel.size = Vector2.ZERO


func _toggle_ui() -> void:
	if is_instance_valid(_photo) and _photo.is_busy(): return
	_panel.visible = not _panel.visible
	_restore_button.visible = not _panel.visible
	_dragging = false
	_drag_button = MOUSE_BUTTON_NONE


func _toggle_pause() -> void:
	_set_paused(not _paused)


func _set_paused(value: bool) -> void:
	_paused = value
	if is_instance_valid(_motion): _motion.set_process(not value)
	if is_instance_valid(_player): _player.active = not value
	if is_instance_valid(_grass): _grass.set_paused(value)
	for button in _buttons + _perch_buttons:
		button.disabled = value
	_pause_button.text = "再開 Space" if value else "一時停止 Space"


func _set_state(index: int) -> void:
	if _paused and not _reference_validation: return
	super._set_state(index)


func _place(key: String) -> void:
	if _paused: return
	super._place(key)


func _reset_observation() -> void:
	if not is_instance_valid(_motion): return
	_set_paused(false)
	_motion.place("stump")
	_player.play("Idle", 0.0)
	_player.seek(0.0, true)
	_player.advance(0.0)
	_grass.reset_clock()
	_grass.set_wind_strength(0.5)
	_wind_slider.set_value_no_signal(0.5)
	_show_tree = true
	_show_grass = true
	_tree_mode = "game"
	_tree_toggle.set_pressed_no_signal(true)
	_grass_toggle.set_pressed_no_signal(true)
	_tree_choice.select(0)
	_update_environment_visibility()
	_dragging = false
	_drag_button = MOUSE_BUTTON_NONE
	_set_view("overview")


func _take_photo() -> Dictionary:
	if not is_instance_valid(_photo): return {}
	var ui_roots: Array[CanvasItem] = [_panel, _restore_button]
	var result: Dictionary = await _photo.capture(get_viewport(), ui_roots, _photos_dir)
	if result.get("ok", false):
		_photo_status.text = "保存しました（%d × %d）\n%s" % [result["width"], result["height"], result["path"]]
	elif not result.get("busy", false):
		_photo_status.text = "保存できませんでした\n" + str(result.get("error", ""))
	_fit_panel.call_deferred()
	return result


func _open_photos() -> void:
	var path := ProjectSettings.globalize_path(_photos_dir)
	var error := DirAccess.make_dir_recursive_absolute(path)
	if error != OK:
		_photo_status.text = "写真の保存先を作れません"
		return
	OS.shell_open(path)


func _input(event: InputEvent) -> void:
	if _consume_external_smoke_input(event): return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_H: _toggle_ui()
			KEY_SPACE: _toggle_pause()
			KEY_P: _take_photo()
			KEY_R: _reset_observation()
			_:
				super._input(event)
				return
		get_viewport().set_input_as_handled()
		return
	super._input(event)


func _report() -> Dictionary:
	var result := super._report()
	result["stage"] = "observer_tools_v004"
	result["tools_checks"] = _tool_checks
	result["paused"] = _paused
	result["photo_directory"] = ProjectSettings.globalize_path(_photos_dir)
	return result


func _check_tool(key: String, passed: bool) -> void:
	_tool_checks[key] = passed
	if not passed: _errors.append("観察ツールの確認に失敗: " + key)


func _tools_capture(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	_photos_dir = dir.path_join("photos")
	await get_tree().create_timer(2.0).timeout
	await _input_smoke()
	await _inject_key(KEY_U)
	_check_tool("upward_key", _view_name == "upward")
	_reset_observation()
	_set_view("closeup")
	await _inject_key(KEY_F)
	await get_tree().create_timer(0.35).timeout
	_photo_button.grab_focus()
	await _inject_key(KEY_SPACE)
	_check_tool("space_with_focused_button", _paused)
	_check_tool("paused_action_buttons_disabled", _buttons.all(func(button: Button) -> bool: return button.disabled) and _perch_buttons.all(func(button: Button) -> bool: return button.disabled))
	var body_before := _cicada.global_transform
	var elapsed_before: float = _motion.get_status()["elapsed"]
	var animation_before := _player.current_animation_position
	var wind_before: float = _grass.get_stats()["wind_time"]
	var yaw_before := _yaw_goal
	_orbit(Vector2(10, 0))
	await get_tree().create_timer(0.4).timeout
	_check_tool("paused_body", _cicada.global_transform.is_equal_approx(body_before))
	_check_tool("paused_motion_clock", is_equal_approx(elapsed_before, float(_motion.get_status()["elapsed"])))
	_check_tool("paused_animation_clock", is_equal_approx(animation_before, _player.current_animation_position))
	_check_tool("paused_wind_clock", is_equal_approx(wind_before, float(_grass.get_stats()["wind_time"])))
	_check_tool("paused_camera_works", not is_equal_approx(yaw_before, _yaw_goal))
	var action_before: String = _motion.get_status()["action"]
	await _inject_key(KEY_7)
	_check_tool("paused_action_ignored", _motion.get_status()["action"] == action_before)
	await _inject_key(KEY_SPACE)
	await get_tree().create_timer(2.5).timeout
	_check_tool("resumed_flight_lands", _motion.get_status()["perch"] == "trunk")
	_place("trunk")
	await get_tree().create_timer(0.3).timeout
	_set_paused(true)
	var first: Dictionary = await _take_photo()
	var second: Dictionary = await _take_photo()
	_check_tool("photo_files_unique", first.get("ok", false) and second.get("ok", false) and first.get("path") != second.get("path"))
	_check_tool("photo_ui_restored", _panel.visible and not _restore_button.visible)
	_check_tool("retina_photo_pixels", int(first.get("width", 0)) == get_window().size.x and int(first.get("height", 0)) == get_window().size.y)
	# 1枚目の非同期描画待ちの間に2枚目を要求しても、多重保存を開始しない。
	_take_photo()
	_toggle_ui()
	_check_tool("busy_ui_toggle_ignored", not _panel.visible and not _restore_button.visible)
	var duplicate: Dictionary = await _take_photo()
	_check_tool("photo_busy_rejected", duplicate.get("busy", false) and not duplicate.get("ok", false))
	while _photo.is_busy():
		await get_tree().process_frame
	_check_tool("photo_busy_ui_restored", _panel.visible and not _restore_button.visible)
	var regular_dir := _photos_dir
	_photos_dir = first.get("path", dir.path_join("missing")).path_join("blocked")
	var invalid: Dictionary = await _take_photo()
	_check_tool("photo_failed_directory", not invalid.get("ok", false) and not invalid.get("error", "").is_empty())
	_check_tool("photo_failure_ui_restored", _panel.visible and not _restore_button.visible and not _photo.is_busy())
	_photos_dir = regular_dir
	await _inject_key(KEY_H)
	var before_pan := _yaw_goal
	var pan := InputEventPanGesture.new()
	pan.position = get_viewport().get_final_transform() * _panel.get_global_rect().get_center()
	pan.delta = Vector2(0.3, 0)
	Input.parse_input_event(pan)
	await get_tree().process_frame
	_check_tool("hidden_panel_pan_allowed", absf(rad_to_deg(_yaw_goal - before_pan) - 10.0 * _orbit_speed) < 0.001)
	var hidden_photo: Dictionary = await _take_photo()
	_check_tool("hidden_ui_restored_hidden", hidden_photo.get("ok", false) and not _panel.visible and _restore_button.visible)
	await _inject_key(KEY_H)
	_check_tool("ui_toggle_restores", _panel.visible and not _restore_button.visible)
	await _save_frame(dir.path_join("compact_ui.png"))
	_toggle_details()
	get_window().size = Vector2i(1440, 1080)
	await get_tree().create_timer(0.3).timeout
	_fit_panel()
	await get_tree().process_frame
	_check_tool("small_window_panel_fits", _panel.get_global_rect().end.y <= get_viewport().get_visible_rect().size.y)
	await _save_frame(dir.path_join("small_window_details.png"))
	get_window().size = Vector2i(2880, 1800)
	await get_tree().create_timer(0.2).timeout
	_set_paused(false)
	_set_state(3)
	await get_tree().create_timer(0.15).timeout
	_dragging = true
	await _inject_key(KEY_R)
	await get_tree().create_timer(1.1).timeout
	_check_tool("reset_cancels_old_landing", _motion.get_status()["perch"] == "stump" and _motion.get_status()["action"] == "Idle" and not _motion.is_active())
	_check_tool("reset_releases_drag", not _dragging)
	_check_tool("reset_view_and_environment", _view_name == "overview" and _show_tree and _show_grass and _tree_mode == "game" and is_equal_approx(_grass.wind_strength, 0.5))
	await _save_frame(dir.path_join("reset_overview.png"))
	_write_report(dir)
	get_tree().quit(0 if _errors.is_empty() else 1)
