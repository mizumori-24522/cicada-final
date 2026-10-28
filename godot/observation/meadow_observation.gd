extends "res://observation/observation.gd"
## 大木・草区画を加えた比較用の観察シーン。元のv001も起動できる。

@onready var _tree_game: Node3D = $TreeGame
@onready var _tree_reference: Node3D = $TreeReference
@onready var _grass: Node3D = $Grass
var _tree_mode := "game"
var _show_tree := true
var _show_grass := true
var _benchmark_results: Array[Dictionary] = []
var _tree_choice: OptionButton
var _grass_toggle: CheckButton
var _tree_toggle: CheckButton
var _wind_slider: HSlider


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--meadow-captures=") or arg == "--meadow-validate":
			_automated = true
	super._ready()
	_update_environment_visibility()
	if not _errors.is_empty():
		return
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--meadow-captures="):
			_benchmark.call_deferred(arg.trim_prefix("--meadow-captures="))
		elif arg == "--meadow-validate":
			_validate.call_deferred()


func _build_ui() -> void:
	super._build_ui()
	var view_button := Button.new()
	view_button.text = "木を見上げる（U）"
	view_button.pressed.connect(_set_view.bind("upward"))
	_ui_box.add_child(view_button)
	_ui_box.move_child(view_button, 2)
	_tree_toggle = CheckButton.new()
	_tree_toggle.text = "大木を表示"
	_tree_toggle.button_pressed = true
	_tree_toggle.toggled.connect(func(value: bool) -> void:
		_show_tree = value
		_update_environment_visibility())
	_ui_box.add_child(_tree_toggle)
	_tree_choice = OptionButton.new()
	_tree_choice.add_item("木：ゲーム用の軽量版")
	_tree_choice.add_item("木：元の形の比較版")
	_tree_choice.item_selected.connect(func(index: int) -> void:
		_tree_mode = "game" if index == 0 else "reference"
		_update_environment_visibility())
	_ui_box.add_child(_tree_choice)
	_grass_toggle = CheckButton.new()
	_grass_toggle.text = "草の試験区画を表示"
	_grass_toggle.button_pressed = true
	_grass_toggle.toggled.connect(func(value: bool) -> void:
		_show_grass = value
		_update_environment_visibility())
	_ui_box.add_child(_grass_toggle)
	var wind_label := Label.new()
	wind_label.text = "草の風の強さ"
	_ui_box.add_child(wind_label)
	var wind := HSlider.new()
	_wind_slider = wind
	wind.min_value = 0.0
	wind.max_value = 1.0
	wind.step = 0.05
	wind.value = 0.5
	wind.value_changed.connect(func(value: float) -> void: _grass.set_wind_strength(value))
	_ui_box.add_child(wind)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_U:
		_set_view("upward")
		get_viewport().set_input_as_handled()
		return
	super._unhandled_input(event)


func _update_environment_visibility() -> void:
	if not is_instance_valid(_tree_game):
		return
	_tree_game.visible = _show_tree and _tree_mode == "game"
	_tree_reference.visible = _show_tree and _tree_mode == "reference"
	_grass.set_grass_enabled(_show_grass)


func _report() -> Dictionary:
	var result := super._report()
	result["stage"] = "meadow_v002"
	result["tree_mode"] = _tree_mode
	result["tree_enabled"] = _show_tree
	result["grass_enabled"] = _show_grass
	result["grass_stats"] = _grass.get_stats() if is_instance_valid(_grass) else {}
	result["tree_game_bounds"] = _box_dict(_bounds(_tree_game))
	result["tree_reference_bounds"] = _box_dict(_bounds(_tree_reference))
	result["benchmark_cases"] = _benchmark_results
	result["vsync_mode"] = DisplayServer.window_get_vsync_mode()
	result["benchmark_note"] = "描画比較時だけVSyncを無効化。同じ1440×900論理画面、Retina実画像2880×1800。各ケース1.5秒待機後3秒採取。一度の短時間計測であり性能保証ではない。"
	return result


func _validate() -> void:
	var grass_stats: Dictionary = _grass.get_stats()
	if int(grass_stats.get("instances", 0)) == 0:
		_errors.append("草の配置が空です")
	for tree in [_tree_game, _tree_reference]:
		var size := _bounds(tree).size
		if size.y < 15.0 or size.y > 20.0 or size.x < 17.0 or size.x > 22.0:
			_errors.append("大木の寸法が元の目安から外れています: " + tree.name)
	if not _manifest.get("cameras", {}).has("upward"):
		_errors.append("見上げる視点がありません")
	await super._validate()


func _benchmark(dir: String) -> void:
	if DisplayServer.get_name() == "headless":
		push_error("比較画像には描画可能な起動が必要です")
		get_tree().quit(1)
		return
	DirAccess.make_dir_recursive_absolute(dir)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	await get_tree().create_timer(2.0).timeout
	await _input_smoke()
	await _inject_key(KEY_U)
	_record_input_check("upward_key", _view_name == "upward", _view_name, "upward")
	if not _errors.is_empty():
		_write_report(dir)
		get_tree().quit(1)
		return
	# 同じ全景・解像度で描画コストを比較し、その後に接写と見上げを確認する。
	var cases := [
		["01_base", false, false, "game", "overview"],
		["02_reference_tree", true, false, "reference", "overview"],
		["03_game_tree", true, false, "game", "overview"],
		["04_tree_and_grass", true, true, "game", "overview"],
		["05_closeup", true, true, "game", "closeup"],
		["06_upward", true, true, "game", "upward"],
	]
	for entry in cases:
		_show_tree = entry[1]
		_show_grass = entry[2]
		_tree_mode = entry[3]
		_update_environment_visibility()
		_tree_toggle.set_pressed_no_signal(_show_tree)
		_grass_toggle.set_pressed_no_signal(_show_grass)
		_tree_choice.select(0 if _tree_mode == "game" else 1)
		_set_state(0)
		_set_view(entry[4])
		await get_tree().create_timer(1.5).timeout
		_frame_ms.clear()
		_measure = true
		await get_tree().create_timer(3.0).timeout
		_measure = false
		var report := super._report()
		_benchmark_results.append({
			"case": entry[0], "camera": entry[4], "tree": _tree_mode if _show_tree else "off",
			"grass": _show_grass, "frame_ms_mean": report["frame_ms_mean"],
			"frame_ms_p95": report["frame_ms_p95"], "sample_count": report["sample_count"],
			"rendered_primitives": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
			"draw_calls": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		})
		await _save_frame(dir.path_join(entry[0] + ".png"))
	_write_report(dir)
	get_tree().quit(0 if _errors.is_empty() else 1)


func _write_report(dir: String) -> void:
	var file := FileAccess.open(dir.path_join("report.json"), FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(_report(), "\t"))
	print("MEADOW_REPORT " + JSON.stringify(_report()))
