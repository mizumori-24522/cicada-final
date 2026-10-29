extends "res://observation/gust_observation.gd"
## v016の接続層。旧観察シーンは保ち、木の定義と配置を独立した部品へ渡す。
const TREE_INSTANCE = preload("res://observation/trees/tree_instance.gd")
const LAYOUT_PATH := "res://observation/tree_layout_v016.json"
var _trees: Array[Node3D] = []
var _tree_labels: Array[String] = []
var _tree_perches: Dictionary = {}
var _trees_ready := false
var _selected_tree_index := 0
var _tree_count := 3
var _tree_selector: OptionButton
var _count_choice: OptionButton
var _selected_wind: CheckButton
var _selected_falling: CheckButton
var _selected_lod: OptionButton
var _selected_status: Label
var _selected_place: Button
var _selected_fly: Button
var _selected_preview: Button
var _trees_checks: Dictionary = {}
var _trees_capture_dir := ""
var _tree_focus_index := -1
var _tree_focus_leaf := -1

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--trees-captures="):
			_automated = true
			_trees_capture_dir = arg.trim_prefix("--trees-captures=")
		elif arg == "--trees-validate":
			_automated = true
	await super._ready()
	if not _errors.is_empty(): return
	# 初期化済みの主木を同じ部品へ引き渡す。比較版や元メッシュを変更しない。
	_tree_wind.set_enabled(false)
	_tree_wind.free()
	_bark.set_mode("previous")
	_bark.free()
	_falling.free()
	_leaf_detail.set_mode("near")
	var previous_flakes := _tree_game.get_node_or_null("BarkFlakesCloseup")
	if previous_flakes: previous_flakes.free()
	var layout: Variant = JSON.parse_string(FileAccess.get_file_as_string(LAYOUT_PATH))
	if not layout is Dictionary or layout.get("version") != 1 or not layout.get("trees") is Array:
		_fail_trees("木の配置定義を読み込めません")
		return
	var ids: Dictionary = {}
	for entry in layout["trees"]:
		if not entry is Dictionary or not entry.get("id") is String or ids.has(entry["id"]):
			_fail_trees("木の配置IDが不正または重複しています")
			return
		var id: String = entry["id"]
		ids[id] = true
		var definition := load(str(entry.get("definition", ""))) as Resource
		var tree := TREE_INSTANCE.new()
		tree.name = "Tree_" + id
		add_child(tree)
		var adopt := bool(entry.get("adopt_existing", false))
		if adopt != _trees.is_empty():
			tree.free()
			_fail_trees("先頭の主木だけを既存の大木から引き継いでください")
			return
		if not adopt:
			var point: Array = entry.get("position", [])
			var uniform_scale := float(entry.get("scale", 1.0))
			if point.size() != 3 or not is_finite(uniform_scale) or uniform_scale <= 0:
				tree.free()
				_fail_trees("木の配置または縮尺が不正です: " + id)
				return
			tree.position = Vector3(float(point[0]), float(point[1]), float(point[2]))
			tree.rotation.y = deg_to_rad(float(entry.get("yaw_degrees", 0)))
			tree.scale = Vector3.ONE * uniform_scale
			var hit: Dictionary = _perch_setup._ray(tree.position + Vector3.UP * 5, tree.position + Vector3.DOWN * 5)
			if hit.is_empty() or not _perch_setup._hit_mesh_name(hit).to_lower().contains("meadowground"):
				tree.free()
				_fail_trees("木の下の地面を確認できません: " + id)
				return
			tree.position.y = hit["position"].y
		if not tree.configure(self, _camera, definition, id, _tree_game if adopt else null):
			_fail_trees("木の構築に失敗: %s %s" % [id, tree.errors])
			return
		_trees.append(tree)
		_tree_labels.append(str(entry.get("label", id)))
		_tree_selector.add_item(_tree_labels.back())
	if _trees.is_empty():
		_fail_trees("木の配置が空です")
		return
	# v015までの主木UI・報告を、その部品のヘルパーへ接続する。
	var main_tree: Node3D = _trees[0]
	_tree_wind = main_tree.wind
	_bark = main_tree.bark
	_falling = main_tree.falling
	_leaf_detail = main_tree.leaf_detail
	_leaf_node = main_tree.leaves
	_tree_origin = main_tree.wood
	await get_tree().physics_frame
	await get_tree().physics_frame
	var foot_distance := -_skeleton.get_bone_global_rest(_skeleton.find_bone("Root")).origin.y
	for i in _trees.size():
		var perch: Variant = _trees[i].get_perch(foot_distance)
		if not perch is Transform3D:
			_fail_trees("幹の足場が取得できません: " + _tree_labels[i])
			return
		var key := "trunk" if i == 0 else "tree:" + str(_trees[i].instance_id) + ":trunk"
		_tree_perches[str(_trees[i].instance_id)] = perch
		if i > 0: _motion._perches[key] = perch
	_trees_ready = true
	_tree_count = _trees.size()
	_count_choice.set_item_text(1, "%d本の配置を試す" % _trees.size())
	_manifest["cameras"]["overview"] = {"position": [29, 22, 33], "target": [-2, 6, -6], "fov_deg": 52.0}
	_tree_toggle.text = "木々を表示"
	_tree_wind_toggle.text = "主木の風揺れ"
	_fall_toggle.text = "主木から時折、葉が落ちる"
	_fall_preview.text = "主木の一枚を追う"
	_tree_wind_toggle.tooltip_text = "主木の比較設定。ほかの木は上の木の選択欄から調整できます。"
	_sync_tree_visibility()
	_select_tree(0)
	_set_view("overview")
	_check_trees("configured", true)
	if not _trees_capture_dir.is_empty():
		_trees_capture.call_deferred(_trees_capture_dir)
	else:
		for arg in OS.get_cmdline_user_args():
			if arg == "--trees-validate": _validate.call_deferred()

func _fail_trees(message: String) -> void:
	_errors.append(message)
	_status.text = message
	push_error(message)
	if _automated: get_tree().quit(1)

func _build_ui() -> void:
	super._build_ui()
	_tree_selector = OptionButton.new()
	_tree_selector.item_selected.connect(_select_tree)
	_header.add_child(_tree_selector)
	var row := HBoxContainer.new()
	_selected_place = _button("この幹へ", _place_selected_tree)
	_selected_fly = _button("ここへ飛ぶ", _fly_selected_tree)
	row.add_child(_selected_place)
	row.add_child(_selected_fly)
	row.add_child(_button("枝葉を見る", _view_selected_tree))
	_header.add_child(row)
	var section := VBoxContainer.new()
	var title := Label.new()
	title.text = "選んだ木の設定"
	section.add_child(title)
	_count_choice = OptionButton.new()
	_count_choice.add_item("主木1本だけ")
	_count_choice.add_item("3本の配置を試す")
	_count_choice.select(1)
	_count_choice.item_selected.connect(func(index: int) -> void: _set_tree_count(1 if index == 0 else _trees.size()))
	section.add_child(_count_choice)
	_selected_wind = CheckButton.new()
	_selected_wind.text = "この木を風で揺らす"
	_selected_wind.toggled.connect(_set_selected_wind)
	section.add_child(_selected_wind)
	_selected_falling = CheckButton.new()
	_selected_falling.text = "この木から葉が落ちる"
	_selected_falling.toggled.connect(_set_selected_falling)
	section.add_child(_selected_falling)
	_selected_preview = _button("この木の一枚を追う", _preview_selected_leaf)
	section.add_child(_selected_preview)
	_selected_lod = OptionButton.new()
	for label in ["葉：距離に合わせる", "葉：近くの形を固定", "葉：簡略形を固定"]: _selected_lod.add_item(label)
	_selected_lod.item_selected.connect(func(index: int) -> void: _set_selected_leaf_mode(["auto", "near", "simple"][index]))
	section.add_child(_selected_lod)
	_selected_status = Label.new()
	_selected_status.add_theme_font_size_override("font_size", 12)
	_selected_status.custom_minimum_size.x = 290
	_selected_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	section.add_child(_selected_status)
	var hint := Label.new()
	hint.text = "既存のクスノキを大きさと向きを変えて配置。\n下の樹皮・部位の比較は主木へ適用します。"
	hint.add_theme_font_size_override("font_size", 12)
	section.add_child(hint)
	_ui_box.add_child(section)
	_ui_box.move_child(section, 3)

func _select_tree(index: int) -> void:
	if not _trees_ready or index < 0 or index >= _tree_count: return
	_selected_tree_index = index
	_tree_selector.select(index)
	_sync_selected_ui()

func _selected_tree() -> Node3D:
	return _trees[_selected_tree_index] if _trees_ready else null

func _set_selected_wind(value: bool) -> void:
	if not _trees_ready: return
	_selected_tree().set_wind_enabled(value)
	if _selected_tree_index == 0: _tree_wind_toggle.set_pressed_no_signal(value)
	_sync_selected_ui()

func _set_selected_falling(value: bool) -> void:
	if not _trees_ready: return
	_selected_tree().set_falling_enabled(value)
	_sync_selected_ui()

func _set_selected_leaf_mode(mode: String) -> void:
	if not _trees_ready: return
	_selected_tree().set_leaf_mode(mode)
	_sync_selected_ui()

func _sync_selected_ui() -> void:
	if not _trees_ready: return
	var tree := _selected_tree()
	var available: bool = tree.visual.is_visible_in_tree()
	_selected_place.disabled = _paused or not available
	_selected_fly.disabled = _paused or not available
	_selected_preview.disabled = not available
	_selected_wind.disabled = not available
	_selected_falling.disabled = not available
	_selected_lod.disabled = not available
	_selected_wind.set_pressed_no_signal(tree.wind.get_stats()["enabled"])
	_selected_falling.set_pressed_no_signal(tree.falling.get_stats()["enabled"])
	var detail: Dictionary = tree.leaf_detail.get_stats()
	_selected_lod.select(["auto", "near", "simple"].find(detail["mode"]))
	_selected_status.text = "%s\n葉：%s ／ 距離 %.1fm\n落ち葉 %d / 8枚" % [_tree_labels[_selected_tree_index], "近くの形" if detail["level"] == "near" else "簡略形", detail["distance_m"], tree.falling.get_stats()["active"]]

func _set_tree_count(count: int) -> void:
	if not _trees_ready or count not in [1, _trees.size()]: return
	_tree_count = count
	if _selected_tree_index >= count: _select_tree(0)
	_count_choice.select(0 if count == 1 else 1)
	_sync_tree_visibility()

func _sync_tree_visibility() -> void:
	if not _trees_ready: return
	var additions_visible := _show_tree and _tree_mode == "game" and _environment_variant == "new"
	for i in range(1, _trees.size()):
		var active := i < _tree_count and additions_visible
		var key := "tree:" + str(_trees[i].instance_id) + ":trunk"
		if not active and (_motion.get_status()["perch"] == key or (_motion.is_active() and _motion._destination_perch == key)):
			_motion.place("stump")
		_trees[i].set_active(active)
		_tree_selector.set_item_disabled(i, not active)
	if _selected_tree_index > 0 and not _trees[_selected_tree_index].visual.is_visible_in_tree(): _select_tree(0)
	_sync_selected_ui()

func _update_environment_visibility() -> void:
	super._update_environment_visibility()
	_sync_tree_visibility()

func _place_selected_tree() -> void:
	if not _trees_ready or _paused or not _selected_tree().visual.is_visible_in_tree(): return
	var key := "trunk" if _selected_tree_index == 0 else "tree:" + str(_selected_tree().instance_id) + ":trunk"
	if _motion.place(key): _set_view("closeup")

func _fly_selected_tree() -> void:
	if not _trees_ready or _paused or not _selected_tree().visual.is_visible_in_tree(): return
	var key := "trunk" if _selected_tree_index == 0 else "tree:" + str(_selected_tree().instance_id) + ":trunk"
	if _motion.fly_to(key, 2.4): _set_view("closeup")

func _view_selected_tree() -> void:
	if not _trees_ready: return
	var tree := _selected_tree()
	var eye: Vector3 = tree.to_global(Vector3(-3, 9.16, 2.5))
	var target: Vector3 = tree.to_global(Vector3(-2.4, 9.36, -1.5))
	_manifest["cameras"]["selected_leaves"] = {"position": [eye.x, eye.y, eye.z], "target": [target.x, target.y, target.z], "fov_deg": 45.0}
	_set_view("selected_leaves")

func _preview_selected_leaf() -> void:
	if not _trees_ready or not _selected_tree().visual.is_visible_in_tree(): return
	_selected_tree().set_falling_enabled(true)
	var id: int = _selected_tree().falling.drop_one(true)
	if id < 0: return
	_tree_focus_index = _selected_tree_index
	_tree_focus_leaf = id
	var point: Vector3 = _selected_tree().falling.focus_position(id)
	var eye := point + Vector3(.7, .45, 1.2)
	_manifest["cameras"]["tree_falling_leaf"] = {"position": [eye.x, eye.y, eye.z], "target": [point.x, point.y, point.z], "fov_deg": 45.0}
	_set_view("tree_falling_leaf")

func _process(delta: float) -> void:
	super._process(delta)
	if not _trees_ready: return
	if _view_name == "tree_falling_leaf" and _tree_focus_index >= 0:
		var point: Variant = _trees[_tree_focus_index].falling.focus_position(_tree_focus_leaf)
		if point is Vector3:
			_target = point
			_update_camera()
	_sync_selected_ui()

func _tick_trees() -> void:
	if _trees_ready:
		for tree in _trees: tree.tick_shared_world()

func _set_paused(value: bool) -> void:
	super._set_paused(value)
	_tick_trees()
	_sync_selected_ui()

func _set_capture_time(time: float, strength: float) -> void:
	super._set_capture_time(time, strength)
	_tick_trees()

func _apply_grass_mode(mode: String) -> bool:
	var accepted := super._apply_grass_mode(mode)
	_tick_trees()
	return accepted

func _try_gust() -> void:
	super._try_gust()
	_tick_trees()

func _set_gust_enabled(value: bool) -> void:
	super._set_gust_enabled(value)
	_tick_trees()

func _reset_observation() -> void:
	super._reset_observation()
	if not _trees_ready: return
	_tree_focus_index = -1
	_tree_focus_leaf = -1
	for tree in _trees: tree.reset_effects()
	_set_tree_count(_trees.size())
	_select_tree(0)
	_tick_trees()

func _report() -> Dictionary:
	var result := super._report()
	result["stage"] = "trees_observation_v016"
	result["trees"] = []
	for tree in _trees: result["trees"].append(tree.get_stats())
	result["tree_count"] = _tree_count
	result["trees_checks"] = _trees_checks
	result["comparison_note"] = "既存クスノキ1種類を3本配置。木別に材質・葉の距離表示・落ち葉・幹足場を所有し、風と時計は共通。新樹種の造形・障害物回避飛行・音は含まない。"
	return result

func _check_trees(key: String, passed: bool) -> void:
	_trees_checks[key] = passed
	if not passed: _errors.append("木の配置の確認に失敗: " + key)

func _validate() -> void:
	_check_trees("three_tree_parts", _trees.size() == 3 and _trees.all(func(tree: Node3D) -> bool: return tree.errors.is_empty()))
	_check_trees("three_tree_perches", _tree_perches.size() == 3)
	await super._validate()

func _trees_capture(directory: String) -> void:
	if DisplayServer.get_name() == "headless" or not directory.is_absolute_path():
		get_tree().quit(1)
		return
	DirAccess.make_dir_recursive_absolute(directory)
	await get_tree().create_timer(1.5).timeout
	await _input_smoke()
	_begin_input_smoke()
	_reset_observation()
	_prepare_light_still()
	_set_capture_time(7.5, .5)
	_panel.hide()
	_restore_button.hide()
	await _save_frame(directory.path_join("three_noon.png"))
	_set_tree_count(1)
	await _save_frame(directory.path_join("one_noon.png"))
	_check_trees("one_hides_extra_trees", not _trees[1].visual.is_visible_in_tree() and not _trees[2].visual.is_visible_in_tree())
	_set_tree_count(3)
	_apply_lighting("evening")
	await _save_frame(directory.path_join("three_evening.png"))
	_apply_lighting("noon")
	for i in _trees.size():
		_select_tree(i)
		_set_paused(false)
		_place_selected_tree()
		_set_paused(true)
		await _save_frame(directory.path_join("trunk_%d.png" % i))
		_check_trees("unit_cicada_at_tree_%d" % i, _cicada.global_basis.get_scale().is_equal_approx(Vector3.ONE))
		_view_selected_tree()
		await _save_frame(directory.path_join("leaves_%d.png" % i))
	_select_tree(2)
	_preview_selected_leaf()
	_set_capture_time(7.5, .5)
	for i in 60: _selected_tree().falling.advance(1.0 / 60.0, .95, Vector2(.92, .39))
	_target = _selected_tree().falling.focus_position(_tree_focus_leaf)
	_update_camera()
	await _save_frame(directory.path_join("east_falling_leaf.png"))
	_check_trees("extra_leaf_preview", _tree_focus_index == 2 and _tree_focus_leaf > 0)
	_set_paused(false)
	await get_tree().create_timer(.2).timeout
	_set_paused(true)
	var snapshots: Array = []
	for tree in _trees: snapshots.append(tree.falling.snapshot())
	await get_tree().create_timer(.2).timeout
	_check_trees("pause_all_trees", range(_trees.size()).all(func(i: int) -> bool: return snapshots[i] == _trees[i].falling.snapshot()))
	_reset_observation()
	_panel.show()
	_details.show()
	_details_button.text = "詳細を閉じる"
	_fit_panel()
	await _save_frame(directory.path_join("ui.png"))
	_check_trees("reset_three_main", _tree_count == 3 and _selected_tree_index == 0)
	_end_input_smoke()
	_write_report(directory)
	print("TREES_STAGE16_DONE " + JSON.stringify({"errors": _errors, "window_screen": get_window().current_screen}))
	if not _stay_open or not _errors.is_empty(): get_tree().quit(0 if _errors.is_empty() else 1)
