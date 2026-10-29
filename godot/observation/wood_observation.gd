extends "res://observation/grass_observation.gd"
## 幹・切り株の接写と、木の部位ごとの描画比較をするv008。

const WOOD_PARTS = preload("res://observation/wood_parts.gd")
const PART_LABELS := {"trunk": "幹・太枝", "branches": "細枝・葉柄", "leaves": "葉", "flakes": "樹皮片（原型のみ）"}
var _wood_parts: RefCounted
var _environment_variant := "new"
var _legacy_tree: Node3D
var _legacy_base: Node3D
var _variant_choice: OptionButton
var _part_buttons: Dictionary = {}
var _relief_button: CheckButton
var _wood_status: Label
var _wood_capture_dir := ""
var _wood_checks: Dictionary = {}
var _wood_comparisons: Array[Dictionary] = []
var _wood_photos: Dictionary = {}


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--wood-captures="):
			_automated = true
			_wood_capture_dir = arg.trim_prefix("--wood-captures=")
		elif arg == "--wood-validate":
			_automated = true
	# 継承シーンの旧資産は比較用として残す。足場判定は新側だけへ作る。
	_legacy_tree = _tree_game
	_legacy_base = _environment
	_legacy_tree.name = "LegacyTree"
	_legacy_base.name = "LegacyBase"
	_tree_game = $NewTree
	_environment = $NewEnvironment
	_tree_game.name = "TreeGame"
	_environment.name = "EnvironmentInstance"
	_legacy_tree.hide()
	_legacy_base.hide()
	await super._ready()
	if not _errors.is_empty(): return
	_wood_parts = WOOD_PARTS.new()
	_wood_parts.configure({"new": _tree_game, "legacy": _legacy_tree, "reference": _tree_reference})
	_update_environment_visibility()
	_sync_wood_ui()
	if not _wood_capture_dir.is_empty():
		_wood_capture.call_deferred(_wood_capture_dir)
	else:
		for arg in OS.get_cmdline_user_args():
			if arg == "--wood-validate": _validate.call_deferred()


func _build_ui() -> void:
	super._build_ui()
	var row := HBoxContainer.new()
	for info in [["幹の接写 T", "trunk"], ["切り株 B", "stump"]]:
		var button := _button(info[0], _place.bind(info[1]))
		row.add_child(button)
		_perch_buttons.append(button)
	_header.add_child(row)
	_header.move_child(row, 3)
	var section := VBoxContainer.new()
	var label := Label.new()
	label.text = "木と切り株の比較"
	section.add_child(label)
	_variant_choice = OptionButton.new()
	_variant_choice.add_item("環境：新版の樹皮・年輪")
	_variant_choice.add_item("環境：前の版と比較")
	_variant_choice.item_selected.connect(func(index: int) -> void: _apply_environment_variant("new" if index == 0 else "legacy"))
	section.add_child(_variant_choice)
	for key in PART_LABELS:
		var button := CheckButton.new()
		button.text = PART_LABELS[key]
		button.set_pressed_no_signal(true)
		button.toggled.connect(_set_wood_part.bind(key))
		section.add_child(button)
		_part_buttons[key] = button
	_relief_button = CheckButton.new()
	_relief_button.text = "樹皮の凹凸（新版）"
	_relief_button.set_pressed_no_signal(true)
	_relief_button.toggled.connect(_set_bark_relief)
	section.add_child(_relief_button)
	_wood_status = Label.new()
	_wood_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_wood_status.custom_minimum_size.x = 290
	_wood_status.add_theme_font_size_override("font_size", 12)
	section.add_child(_wood_status)
	_ui_box.add_child(section)
	_ui_box.move_child(section, 3)


func _apply_environment_variant(value: String) -> bool:
	if value not in ["new", "legacy"]: return false
	_environment_variant = value
	_update_environment_visibility()
	_sync_wood_ui()
	return true


func _update_environment_visibility() -> void:
	super._update_environment_visibility()
	if not is_instance_valid(_legacy_tree): return
	_tree_game.visible = _show_tree and _tree_mode == "game" and _environment_variant == "new"
	_legacy_tree.visible = _show_tree and _tree_mode == "game" and _environment_variant == "legacy"
	_environment.visible = _environment_variant == "new"
	_legacy_base.visible = _environment_variant == "legacy"
	_sync_wood_ui()


func _set_wood_part(value: bool, key: String) -> void:
	if is_instance_valid(_wood_parts): _wood_parts.set_part_enabled(key, value)
	_sync_wood_ui()


func _set_bark_relief(value: bool) -> void:
	if is_instance_valid(_wood_parts): _wood_parts.set_bark_relief_enabled(value)
	_sync_wood_ui()


func _sync_wood_ui() -> void:
	if not is_instance_valid(_wood_parts) or not is_instance_valid(_wood_status): return
	_variant_choice.select(0 if _environment_variant == "new" else 1)
	var variant := "reference" if _tree_mode == "reference" else _environment_variant
	var stats: Dictionary = _wood_parts.get_stats(variant)
	for key in _part_buttons:
		var group: Dictionary = stats.get("groups", {}).get(key, {})
		var button := _part_buttons[key] as CheckButton
		button.set_pressed_no_signal(group.get("enabled", true))
		button.disabled = int(group.get("meshes", 0)) == 0
	_relief_button.disabled = variant != "new"
	_relief_button.set_pressed_no_signal(stats.get("bark_relief_enabled", true))
	_wood_status.text = "幹は太枝と一体のメッシュです。\n樹皮片は「木：元の形の比較版」で確認。\n新版の凹凸OFFでも樹皮の色模様は残ります。\n足場・接触判定は比較中も同じです。"


func _reset_observation() -> void:
	super._reset_observation()
	_environment_variant = "new"
	if is_instance_valid(_wood_parts):
		_wood_parts.reset_parts()
		_wood_parts.set_bark_relief_enabled(true)
	_update_environment_visibility()
	_sync_wood_ui()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_T, KEY_B]:
			_place("trunk" if event.keycode == KEY_T else "stump")
			get_viewport().set_input_as_handled()
			return
	super._unhandled_input(event)


func _report() -> Dictionary:
	var result := super._report()
	result["stage"] = "wood_observation_v008"
	result["environment_variant"] = _environment_variant
	result["wood_parts"] = {}
	if is_instance_valid(_wood_parts):
		for variant in ["new", "legacy", "reference"]:
			result["wood_parts"][variant] = _wood_parts.get_stats(variant)
	result["wood_checks"] = _wood_checks
	result["wood_comparisons"] = _wood_comparisons
	result["wood_photos"] = _wood_photos
	result["comparison_note"] = "同じ全景・昼・静止姿勢・草停止で木の部位を1つずつ除く比較。各ケース1秒準備後2.5秒採取、1回の短時間測定。VSync無効を要求するが描画周期は環境に依存。部位の差分は加算できず、速度向上を保証しない。樹皮の凹凸OFFは法線画像のみOFF、色と形は同じ。樹皮片は原型にのみ存在。12_legacy_allは切り株を含む旧環境全体で、樹皮材質だけの速度差ではない。全比較資産は同時にメモリへ読み込む。"
	return result


func _check_wood(key: String, passed: bool) -> void:
	_wood_checks[key] = passed
	if not passed: _errors.append("木の観察の確認に失敗: " + key)


func _validate() -> void:
	for variant in ["new", "legacy", "reference"]:
		var stats: Dictionary = _wood_parts.get_stats(variant)
		_check_wood(variant + "_has_three_parts", ["trunk", "branches", "leaves"].all(func(key: String) -> bool: return int(stats.get("groups", {}).get(key, {}).get("triangles", 0)) > 0))
	_check_wood("reference_has_bark_flakes", int(_wood_parts.get_stats("reference").get("groups", {}).get("flakes", {}).get("triangles", 0)) > 0)
	_check_wood("exactly_three_colliders", int(_perch_setup.get_info()["collision_count"]) == 3)
	await super._validate()


func _wood_capture(directory: String) -> void:
	if DisplayServer.get_name() == "headless" or not directory.is_absolute_path():
		_errors.append("木の比較には描画可能な起動と絶対パスが必要です")
		get_tree().quit(1)
		return
	if DirAccess.make_dir_recursive_absolute(directory) != OK:
		_errors.append("比較画像フォルダを作れません")
		get_tree().quit(1)
		return
	await get_tree().create_timer(1.5).timeout
	await _input_smoke()
	await _inject_key(KEY_T)
	_check_wood("trunk_key", _motion.get_status().get("perch") == "trunk" and _view_name == "closeup")
	await _inject_key(KEY_B)
	_check_wood("stump_key", _motion.get_status().get("perch") == "stump" and _view_name == "closeup")
	_reset_observation()
	_prepare_light_still()
	_panel.hide()
	_restore_button.hide()
	var original_vsync := DisplayServer.window_get_vsync_mode()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	# 1つだけ除いた結果を基準と比較。太枝は幹、葉柄は細枝に含む。
	var cases := [
		["01_no_tree", "new", "all", false], ["02_new_all", "new", "all", true],
		["03_new_without_trunk", "new", "trunk", true], ["04_new_without_branches", "new", "branches", true],
		["05_new_without_leaves", "new", "leaves", true], ["06_new_without_relief", "new", "relief", true],
		["07_reference_all", "reference", "all", true], ["08_reference_without_trunk", "reference", "trunk", true],
		["09_reference_without_branches", "reference", "branches", true], ["10_reference_without_leaves", "reference", "leaves", true],
		["11_reference_without_flakes", "reference", "flakes", true], ["12_legacy_all", "legacy", "all", true],
	]
	for entry in cases:
		_wood_parts.reset_parts()
		_wood_parts.set_bark_relief_enabled(entry[2] != "relief")
		_tree_mode = "reference" if entry[1] == "reference" else "game"
		_apply_environment_variant("legacy" if entry[1] == "legacy" else "new")
		_show_tree = entry[3]
		if entry[2] in PART_LABELS: _wood_parts.set_part_enabled(entry[2], false)
		_update_environment_visibility()
		_set_view("overview")
		await get_tree().create_timer(1.0).timeout
		_frame_ms.clear()
		_measure = true
		await get_tree().create_timer(2.5).timeout
		_measure = false
		var report := super._report()
		_wood_comparisons.append({"case": entry[0], "variant": entry[1], "excluded_part": entry[2], "tree_enabled": entry[3],
			"frame_ms_mean": report["frame_ms_mean"], "frame_ms_p95": report["frame_ms_p95"], "sample_count": report["sample_count"],
			"parts": _wood_parts.get_stats(entry[1]), "draw_calls": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			"rendered_primitives": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)})
		await _save_frame(directory.path_join(entry[0] + ".png"))
	_wood_parts.reset_parts()
	_wood_parts.set_bark_relief_enabled(true)
	_show_tree = true
	_tree_mode = "game"
	# 旧新ごとに足場を取り直さず、姿勢・カメラ・時刻を固定して撮る。
	for perch in ["trunk", "stump"]:
		_motion.place(perch)
		_set_view("closeup")
		_prepare_light_still()
		await _capture_wood_pairs(directory, perch)
	_apply_lighting("noon")
	_apply_environment_variant("new")
	_motion.place("trunk")
	_set_view("closeup")
	_prepare_light_still()
	_wood_parts.set_bark_relief_enabled(false)
	await _save_frame(directory.path_join("trunk_new_no_relief.png"))
	_wood_parts.set_bark_relief_enabled(true)
	DisplayServer.window_set_vsync_mode(original_vsync)
	_reset_observation()
	_check_wood("reset_new_all_parts", _environment_variant == "new" and PART_LABELS.keys().all(func(key: String) -> bool: return _wood_parts.get_stats("new")["groups"][key]["enabled"]))
	_panel.show()
	_restore_button.hide()
	_details.show()
	_details_button.text = "詳細を閉じる"
	_sync_wood_ui()
	_fit_panel()
	await get_tree().process_frame
	_check_wood("panel_fits_window", _panel.get_global_rect().end.y <= get_viewport().get_visible_rect().size.y + 1.0)
	await _save_frame(directory.path_join("ui.png"))
	_write_report(directory)
	print("WOOD_STAGE8_DONE " + JSON.stringify({"errors": _errors, "window_screen": get_window().current_screen}))
	if not _stay_open or not _errors.is_empty():
		get_tree().quit(0 if _errors.is_empty() else 1)
	else:
		if is_instance_valid(_save_timer): _save_timer.stop()
		_preferences_path = "user://observation_session.cfg"
		_restore_preferences()
		_automated = false


func _capture_wood_pairs(directory: String, perch: String) -> void:
	var eye := _camera.global_transform
	var body := _cicada.global_transform
	var wind: float = _grass.get_stats()["wind_time"]
	for light in ["noon", "evening"]:
		_apply_lighting(light)
		for variant in ["legacy", "new"]:
			_apply_environment_variant(variant)
			await get_tree().create_timer(0.2).timeout
			var key: String = perch + "_" + variant + "_" + light
			await _save_frame(directory.path_join(key + ".png"))
			_wood_photos[key] = {"path": directory.path_join(key + ".png"), "perch": perch, "variant": variant, "lighting": light}
			_check_wood(key + "_same_pose_camera_clock", _camera.global_transform.is_equal_approx(eye) and _cicada.global_transform.is_equal_approx(body) and is_equal_approx(float(_grass.get_stats()["wind_time"]), wind))
