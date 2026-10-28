extends "res://observation/light_compare.gd"
## 3種類の草と足元の配置を比較するv007。旧版の草は比較用に残す。

const LEGACY_GRASS = preload("res://observation/grass_patch.gd")
const GRASS_MODES := ["mixed", "short", "tall", "clump", "legacy"]
@onready var _new_grass: Node3D = $Grass
var _legacy_grass: Node3D
var _grass_mode := "mixed"
var _grass_choice: OptionButton
var _grass_comparisons: Array[Dictionary] = []
var _grass_checks: Dictionary = {}
var _grass_capture_dir := ""
var _stay_open := false


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--grass-captures="):
			_automated = true
			_grass_capture_dir = arg.trim_prefix("--grass-captures=")
		elif arg == "--stay-open":
			_stay_open = true
	await super._ready()
	if not _errors.is_empty(): return
	_manifest["cameras"]["grass"] = {"position": [1.6, 0.85, 2.6], "target": [-0.1, 0.12, 0.3], "fov_deg": 52.0}
	_legacy_grass = LEGACY_GRASS.new()
	_legacy_grass.name = "LegacyGrass"
	_legacy_grass.seed_value = _new_grass.seed_value
	_legacy_grass.density = 22.0
	_legacy_grass.set_grass_enabled(false)
	add_child(_legacy_grass)
	# 同一時計で比較。非表示側も小さな時計だけ進める。
	_legacy_grass._wind_time = _new_grass.get_stats()["wind_time"]
	_legacy_grass._apply_clock()
	_apply_grass_mode("mixed")
	if not _grass_capture_dir.is_empty():
		_grass_capture.call_deferred(_grass_capture_dir)


func _build_ui() -> void:
	super._build_ui()
	var views := _header.get_child(1) as HBoxContainer
	views.add_child(_button("足元 G", _set_view.bind("grass")))
	var section := VBoxContainer.new()
	var label := Label.new()
	label.text = "草の種類"
	section.add_child(label)
	_grass_choice = OptionButton.new()
	for caption in ["3種類を混ぜる", "短い草", "細長い草", "小さな茂み", "従来の草（比較）"]:
		_grass_choice.add_item(caption)
	_grass_choice.item_selected.connect(func(index: int) -> void: _apply_grass_mode(GRASS_MODES[index]))
	section.add_child(_grass_choice)
	_ui_box.add_child(section)
	_ui_box.move_child(section, 3)


func _apply_grass_mode(mode: String) -> bool:
	if not mode in GRASS_MODES or not is_instance_valid(_legacy_grass): return false
	var wind: float = _grass.wind_strength
	_new_grass.set_grass_enabled(false)
	_legacy_grass.set_grass_enabled(false)
	if mode == "legacy":
		_grass = _legacy_grass
	else:
		if not _new_grass.set_species_mode(mode): return false
		_grass = _new_grass
	_grass_mode = mode
	_grass.set_wind_strength(wind)
	_new_grass.set_paused(_paused)
	_legacy_grass.set_paused(_paused)
	_grass_choice.select(GRASS_MODES.find(mode))
	_update_environment_visibility()
	return true


func _set_paused(value: bool) -> void:
	super._set_paused(value)
	if is_instance_valid(_new_grass): _new_grass.set_paused(value)
	if is_instance_valid(_legacy_grass): _legacy_grass.set_paused(value)


func _reset_observation() -> void:
	super._reset_observation()
	if is_instance_valid(_legacy_grass):
		_new_grass.reset_clock()
		_legacy_grass.reset_clock()
		_apply_grass_mode("mixed")
		_new_grass.set_wind_strength(0.5)
		_legacy_grass.set_wind_strength(0.5)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_G:
		_set_view("grass")
		get_viewport().set_input_as_handled()
		return
	super._unhandled_input(event)


func _report() -> Dictionary:
	var result := super._report()
	result["stage"] = "grass_observation_v007"
	result["grass_mode"] = _grass_mode
	result["grass_v007"] = _new_grass.get_stats() if is_instance_valid(_new_grass) else {}
	result["grass_v006"] = _legacy_grass.get_stats() if is_instance_valid(_legacy_grass) else {}
	result["grass_comparisons"] = _grass_comparisons
	result["grass_checks"] = _grass_checks
	result["comparison_note"] = "蝉と草の時計を停止した同じ静止条件での描画比較。同一の木・地面・光・1440×900論理画面で、旧草の密度22、新草の密度22と標準32を比較。種類と配置を合わせた設定全体の比較。各ケース1.5秒準備後3秒採取。VSync無効を要求するが実際の描画周期は環境に依存する。動作中全体の負荷や性能を保証する測定ではない。"
	return result


func _check_grass(key: String, passed: bool) -> void:
	_grass_checks[key] = passed
	if not passed: _errors.append("草原の確認に失敗: " + key)


func _check_gpu_transforms(label: String) -> void:
	var matches := true
	var count := 0
	for child in _new_grass.get_children():
		if not child is MultiMeshInstance3D: continue
		var chunk := child as MultiMeshInstance3D
		var source: Array = chunk.get_meta("source_transforms", [])
		var mm := chunk.multimesh
		if source.size() != mm.instance_count:
			matches = false
			continue
		for index in mm.instance_count:
			var expected: Transform3D = source[index]
			matches = matches and mm.get_instance_transform(index).is_equal_approx(expected)
			count += 1
	_check_grass(label + "_gpu_transforms_match_cpu", matches)
	_check_grass(label + "_gpu_instance_count", count == int(_new_grass.get_stats()["instances"]))


func _validate() -> void:
	for key in ["short", "tall", "clump"]:
		_check_grass("mixed_contains_" + key, int(_new_grass.get_stats().get("type_counts", {}).get(key, 0)) > 0)
	await super._validate()


func _grass_capture(directory: String) -> void:
	if DisplayServer.get_name() == "headless" or not directory.is_absolute_path():
		_errors.append("比較には描画可能な起動と絶対パスが必要です")
		get_tree().quit(1)
		return
	DirAccess.make_dir_recursive_absolute(directory)
	await get_tree().create_timer(2.0).timeout
	await _input_smoke()
	await _inject_key(KEY_G)
	_check_grass("grass_view_key", _view_name == "grass")
	# 左クリックは操作欄用。回転は右ドラッグだけに割り当てる。
	var left := InputEventMouseButton.new()
	left.button_index = MOUSE_BUTTON_LEFT
	left.position = get_viewport().get_visible_rect().end - Vector2(40, 40)
	left.pressed = true
	_begin_input_smoke()
	_parse_test_input(left)
	await get_tree().process_frame
	_check_grass("left_click_does_not_orbit", not _dragging)
	var release := left.duplicate() as InputEventMouseButton
	release.pressed = false
	_parse_test_input(release)
	await get_tree().process_frame
	_end_input_smoke()
	_reset_observation()
	_set_paused(true)
	var clock: float = _new_grass.get_stats()["wind_time"]
	_apply_grass_mode("legacy")
	_apply_grass_mode("mixed")
	_check_grass("switch_preserves_pause", _new_grass.get_stats()["paused"] and _legacy_grass.get_stats()["paused"])
	_check_grass("switch_preserves_clock", is_equal_approx(float(_new_grass.get_stats()["wind_time"]), clock))
	var original_vsync := DisplayServer.window_get_vsync_mode()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var panel_visible := _panel.visible
	var restore_visible := _restore_button.visible
	_panel.hide()
	_restore_button.hide()
	var cases := [
		["01_legacy_foot", "legacy", "grass", 22.0], ["02_mixed_sparse_foot", "mixed", "grass", 22.0],
		["03_mixed_foot", "mixed", "grass", 32.0], ["04_short_foot", "short", "grass", 32.0],
		["05_tall_foot", "tall", "grass", 32.0], ["06_clump_foot", "clump", "grass", 32.0],
		["07_legacy_overview", "legacy", "overview", 22.0], ["08_mixed_overview", "mixed", "overview", 32.0],
	]
	for entry in cases:
		if entry[1] != "legacy":
			_new_grass.density = entry[3]
			_new_grass.build()
		_apply_grass_mode(entry[1])
		_set_view(entry[2])
		await get_tree().create_timer(1.5).timeout
		if entry[1] != "legacy": _check_gpu_transforms(entry[0])
		_frame_ms.clear()
		_measure = true
		await get_tree().create_timer(3.0).timeout
		_measure = false
		var report := super._report()
		_grass_comparisons.append({"case": entry[0], "mode": entry[1], "view": entry[2],
			"frame_ms_mean": report["frame_ms_mean"], "frame_ms_p95": report["frame_ms_p95"],
			"sample_count": report["sample_count"], "grass": _grass.get_stats(),
			"draw_calls": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			"rendered_primitives": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)})
		await _save_frame(directory.path_join(entry[0] + ".png"))
	_apply_grass_mode("mixed")
	_set_view("grass")
	_apply_lighting("evening")
	await get_tree().create_timer(0.2).timeout
	await _save_frame(directory.path_join("09_mixed_evening.png"))
	_panel.visible = panel_visible
	_restore_button.visible = restore_visible
	DisplayServer.window_set_vsync_mode(original_vsync)
	_reset_observation()
	_set_view("grass")
	_check_grass("resets_to_mixed", _grass_mode == "mixed" and not _paused)
	await _save_frame(directory.path_join("10_ui.png"))
	_write_report(directory)
	print("GRASS_STAGE7_DONE " + JSON.stringify({"errors": _errors, "window_screen": get_window().current_screen}))
	if not _stay_open or not _errors.is_empty():
		get_tree().quit(0 if _errors.is_empty() else 1)
	else:
		# 自動確認用の設定と、利用者が普段保存している設定を混ぜない。
		if is_instance_valid(_save_timer): _save_timer.stop()
		_preferences_path = "user://observation_session.cfg"
		_restore_preferences()
		_automated = false
