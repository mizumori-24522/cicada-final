extends "res://observation/ground_observation.gd"
## 葉の距離表示を比較するv010。木の足場と葉の表示は別に扱う。
const LEAF_DETAIL = preload("res://observation/leaf_detail.gd")
const SIMPLE_LEAVES = preload("res://models/environment/tree_leaves_simple_v001.glb")
var _leaf_detail: RefCounted
var _leaf_node: MeshInstance3D
var _tree_origin: Node3D
var _leaf_choice: OptionButton
var _leaf_label: Label
var _leaf_capture_dir := ""
var _leaf_checks: Dictionary = {}
var _leaf_comparisons: Array[Dictionary] = []

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--leaf-captures="):
			_automated = true
			_leaf_capture_dir = arg.trim_prefix("--leaf-captures=")
		elif arg == "--leaf-validate": _automated = true
	await super._ready()
	if not _errors.is_empty(): return
	_leaf_node = _tree_game.get_node("TreeLeavesGame") as MeshInstance3D
	_tree_origin = _tree_game.get_node("TreeWoodGame") as Node3D
	var asset := SIMPLE_LEAVES.instantiate() as Node3D
	var simplified := asset.find_child("TreeLeavesSimple", true, false) as MeshInstance3D
	_check_leaf("leaf_transform_matches", simplified != null and simplified.transform.is_equal_approx(_leaf_node.transform))
	if simplified == null: asset.free(); get_tree().quit(1); return
	_leaf_detail = LEAF_DETAIL.new()
	_check_leaf("leaf_detail_configured", _leaf_detail.configure(_leaf_node, simplified.mesh))
	asset.free()
	_leaf_detail.level_changed.connect(func(_level: String) -> void: _sync_leaf_ui())
	# 同じ構図を距離だけ変えた点検視点。
	for entry in [["detail_near", 20.0, 60.0], ["detail_far", 60.0, 40.0]]:
		var eye: Vector3 = _tree_origin.global_position + Vector3(20, 16, 28).normalized() * float(entry[1])
		_manifest["cameras"][entry[0]] = {"position": [eye.x, eye.y, eye.z], "target": [-2, 7.5, -3], "fov_deg": entry[2]}
	_update_leaf_detail()
	_sync_leaf_ui()
	if not _leaf_capture_dir.is_empty(): _leaf_capture.call_deferred(_leaf_capture_dir)
	else:
		for arg in OS.get_cmdline_user_args():
			if arg == "--leaf-validate": _validate.call_deferred()

func _build_ui() -> void:
	super._build_ui()
	var section := VBoxContainer.new()
	var title := Label.new()
	title.text = "木の距離表示"
	section.add_child(title)
	_leaf_choice = OptionButton.new()
	for caption in ["葉：距離に合わせる", "葉：近くの形を固定", "葉：簡略形を固定"]: _leaf_choice.add_item(caption)
	_leaf_choice.item_selected.connect(func(index: int) -> void: _set_leaf_mode(["auto", "near", "simple"][index]))
	section.add_child(_leaf_choice)
	_leaf_label = Label.new()
	_leaf_label.add_theme_font_size_override("font_size", 12)
	_leaf_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_leaf_label.custom_minimum_size.x = 290
	section.add_child(_leaf_label)
	_ui_box.add_child(section)
	_ui_box.move_child(section, 3)

func _process(delta: float) -> void:
	super._process(delta)
	_update_leaf_detail()

func _update_leaf_detail() -> void:
	if is_instance_valid(_leaf_detail): _leaf_detail.update_distance(_camera.global_position.distance_to(_tree_origin.global_position))

func _set_leaf_mode(mode: String) -> bool:
	if not is_instance_valid(_leaf_detail) or not _leaf_detail.set_mode(mode): return false
	_update_leaf_detail()
	_sync_leaf_ui()
	return true

func _sync_leaf_ui() -> void:
	if not is_instance_valid(_leaf_detail): return
	var stats: Dictionary = _leaf_detail.get_stats()
	_leaf_choice.select(["auto", "near", "simple"].find(stats["mode"]))
	_leaf_choice.disabled = _tree_mode != "game" or _environment_variant != "new"
	_leaf_label.text = "現在：%s\n新版の木だけに適用。35mで簡略形、\n30mまで近づくと元の形へ戻ります。" % ("近くの形" if stats["level"] == "near" else "簡略形")

func _update_environment_visibility() -> void:
	super._update_environment_visibility()
	_sync_leaf_ui()

func _reset_observation() -> void:
	super._reset_observation()
	if is_instance_valid(_leaf_detail): _set_leaf_mode("auto")

func _report() -> Dictionary:
	var result := super._report()
	result["stage"] = "leaf_observation_v010"
	result["leaf_detail"] = _leaf_detail.get_stats() if is_instance_valid(_leaf_detail) else {}
	result["leaf_checks"] = _leaf_checks
	result["leaf_comparisons"] = _leaf_comparisons
	# 継承元は近表示を基準に集計している。現在のメッシュ数値へ置き換える。
	if is_instance_valid(_leaf_detail):
		var wood: Dictionary = result["wood_parts"]["new"]
		var current: int = result["leaf_detail"]["leaf_triangles"]
		var group: Dictionary = wood["groups"]["leaves"]
		var difference: int = current - int(group["triangles"])
		group["triangles"] = current
		wood["triangles"] += difference
		if group["enabled"]: wood["enabled_triangles"] += difference
	result["comparison_note"] = "葉の枚数・色・面積を保ち輪郭を4triから2triへ簡略化。近・全景・遠・下から同構図で比較。各1秒準備後2秒採取。時間差は短い試行の記録で性能保証ではない。"
	return result

func _check_leaf(key: String, passed: bool) -> void:
	_leaf_checks[key] = passed
	if not passed: _errors.append("葉の表示の確認に失敗: " + key)

func _validate() -> void:
	_check_leaf("half_leaf_triangles", int(_leaf_detail.get_stats()["simple_triangles"]) * 2 == int(_leaf_detail.get_stats()["near_triangles"]))
	await super._validate()

func _leaf_capture(directory: String) -> void:
	if DisplayServer.get_name() == "headless" or not directory.is_absolute_path(): get_tree().quit(1); return
	DirAccess.make_dir_recursive_absolute(directory)
	await get_tree().create_timer(1.5).timeout
	await _input_smoke()
	_reset_observation()
	_prepare_light_still()
	_panel.hide(); _restore_button.hide()
	var previous_vsync := DisplayServer.window_get_vsync_mode()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	for view in ["detail_near", "overview", "detail_far", "upward"]:
		_set_view(view)
		var camera := _camera.global_transform
		for mode in ["near", "simple"]:
			_set_leaf_mode(mode)
			await get_tree().create_timer(1.0).timeout
			_frame_ms.clear(); _measure = true
			await get_tree().create_timer(2.0).timeout
			_measure = false
			var stats := super._report()
			var key: String = view + "_" + mode
			_leaf_comparisons.append({"case": key, "view": view, "mode": mode, "detail": _leaf_detail.get_stats(),
				"frame_ms_mean": stats["frame_ms_mean"], "frame_ms_p95": stats["frame_ms_p95"], "sample_count": stats["sample_count"],
				"draw_calls": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
				"rendered_primitives": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)})
			await _save_frame(directory.path_join(key + ".png"))
			_check_leaf(key + "_camera_fixed", _camera.global_transform.is_equal_approx(camera))
	await _capture_leaf_masks(directory)
	DisplayServer.window_set_vsync_mode(previous_vsync)
	_reset_observation()
	_check_leaf("reset_auto", _leaf_detail.get_stats()["mode"] == "auto")
	_panel.show(); _details.show(); _details_button.text = "詳細を閉じる"
	_fit_panel()
	await _save_frame(directory.path_join("ui.png"))
	_write_report(directory)
	print("LEAF_STAGE10_DONE " + JSON.stringify({"errors": _errors}))
	if not _stay_open or not _errors.is_empty(): get_tree().quit(0 if _errors.is_empty() else 1)
	else:
		if is_instance_valid(_save_timer): _save_timer.stop()
		_preferences_path = "user://observation_session.cfg"
		_restore_preferences(); _automated = false

func _capture_leaf_masks(directory: String) -> void:
	var visibility := {}
	for item in [_environment, _legacy_base, _tree_reference, _legacy_tree, _grass, _cicada]:
		visibility[item] = item.visible
		item.hide()
	for item in _tree_game.get_children():
		if item is Node3D and item != _leaf_node:
			visibility[item] = item.visible
			item.hide()
	var old_material := _leaf_node.material_override
	var white := StandardMaterial3D.new()
	white.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	white.cull_mode = BaseMaterial3D.CULL_DISABLED
	white.albedo_color = Color.WHITE
	_leaf_node.material_override = white
	var old_background := _lighting_environment.background_color
	_lighting_environment.background_color = Color.BLACK
	for view in ["overview", "detail_far"]:
		_set_view(view)
		for mode in ["near", "simple"]:
			_set_leaf_mode(mode)
			await _save_frame(directory.path_join("mask_" + view + "_" + mode + ".png"))
	_leaf_node.material_override = old_material
	_lighting_environment.background_color = old_background
	for item in visibility: item.visible = visibility[item]
