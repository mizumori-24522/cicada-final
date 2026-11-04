extends "res://observation/riverside_ending_observation.gd"
## 第42〜51段階。v041を保ち、未導入案の比較部品を組み合わせる。
const LANDMARKS = preload("res://observation/expansion/landmark_store.gd")
@export_range(42, 51) var expansion_stage := 51
var additions: Node3D
var vista: Node3D
var style: Node
var seasons: Node
var landmarks := LANDMARKS.new()
var expansion_ready := false
var landmark_path := "user://landmarks_v049.json"
var _expansion_choices: Dictionary = {}
var _landmark_choice: OptionButton
var _landmark_name: LineEdit
var _expansion_status: Label

func _ready() -> void:
	await super._ready()
	if not _errors.is_empty(): return
	for entry in [["additions", "environment_additions.gd"], ["vista", "vista_presets.gd"], ["style", "style_presets.gd"], ["seasons", "season_presets.gd"]]:
		var script: Script = load("res://observation/expansion/" + entry[1])
		if script == null:
			_errors.append("比較部品を読めません: " + entry[1]); return
		var component: Node = script.new()
		component.name = entry[0].capitalize()
		add_child(component)
		set(entry[0], component)
		if not component.configure(self):
			_errors.append("比較部品の構成に失敗: " + entry[1]); return
	_manifest["cameras"].merge(additions.cameras(), true)
	landmarks.configure(_manifest["cameras"], landmark_path)
	_build_expansion_ui()
	var initial := {42: "moss", 43: "rain", 44: "residential", 45: "park"}
	set_landscape(initial.get(expansion_stage, "natural"))
	expansion_ready = true
	if expansion_stage == 46: set_vista("hills")
	if expansion_stage == 47: set_style("faceted")
	if expansion_stage == 48: set_season("autumn")

func _build_expansion_ui() -> void:
	var box := VBoxContainer.new()
	box.name = "風景比較"
	_sections.add_child(box)
	_sections.move_child(box, 0)
	var note := Label.new()
	note.text = "第42〜51段階：背景を選んで比較\n今の川辺へ戻すこともできます。"
	note.add_theme_font_size_override("font_size", 12)
	box.add_child(note)
	_add_choice(box, "風景", [["natural", "今の川辺"], ["moss", "幹の苔・接写"], ["rain", "雨上がり"], ["residential", "住宅地の縁"], ["park", "公園の小区画"]], set_landscape)
	if expansion_stage >= 46:
		_add_choice(box, "遠景", [["open", "開けた空"], ["hills", "丘"], ["grove", "遠くの木立"]], set_vista)
	if expansion_stage >= 47:
		_add_choice(box, "陰影", [["original", "元の葉と陰影"], ["faceted", "葉の簡略形＋面の陰影"]], set_style)
	if expansion_stage >= 48:
		_add_choice(box, "季節", [["summer", "夏（元の姿）"], ["spring", "春"], ["autumn", "秋"], ["winter", "冬"]], set_season)
	box.add_child(_button("選んだ風景を見る", _view_landscape))
	box.add_child(_button("比較設定を元へ戻す", reset_expansion))
	if expansion_stage >= 51:
		box.add_child(_button("広い場面の負荷試験へ", _open_stress))
	_expansion_status = Label.new()
	_expansion_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_expansion_status.custom_minimum_size.x = 280
	_expansion_status.add_theme_font_size_override("font_size", 12)
	box.add_child(_expansion_status)
	if expansion_stage >= 49: _build_landmark_ui()
	_sections.current_tab = 0

func _add_choice(box: VBoxContainer, label_text: String, values: Array, action: Callable) -> void:
	var label := Label.new(); label.text = label_text; box.add_child(label)
	var choice := OptionButton.new()
	for entry in values:
		choice.add_item(entry[1]); choice.set_item_metadata(choice.item_count - 1, entry[0])
	choice.item_selected.connect(func(index: int) -> void: action.call(choice.get_item_metadata(index)))
	box.add_child(choice)
	_expansion_choices[label_text] = choice

func _sync_choice(key: String, value: String) -> void:
	if not _expansion_choices.has(key): return
	var choice: OptionButton = _expansion_choices[key]
	for i in choice.item_count:
		if choice.get_item_metadata(i) == value: choice.select(i)

func set_landscape(id: String) -> bool:
	if not is_instance_valid(additions) or not additions.set_variant(id): return false
	_sync_choice("風景", id)
	return true

func set_vista(id: String) -> bool:
	if not is_instance_valid(vista) or not vista.set_preset(id): return false
	_sync_choice("遠景", id)
	return true

func set_style(id: String) -> bool:
	if not is_instance_valid(style) or not style.set_preset(id): return false
	_sync_choice("陰影", id)
	return true

func set_season(id: String) -> bool:
	if not is_instance_valid(seasons) or not seasons.set_preset(id): return false
	_sync_choice("季節", id)
	for key in _light_buttons:
		(_light_buttons[key] as Button).disabled = id != "summer"
	return true

func reset_expansion() -> void:
	set_season("summer")
	set_style("original")
	set_vista("open")
	set_landscape("natural")
	if is_instance_valid(_expansion_status): _expansion_status.text = "比較設定を元の川辺へ戻しました。"

func _view_landscape() -> void:
	if ending_active or _watch_running: return
	if is_instance_valid(_pilot) and _pilot.enabled:
		_expansion_status.text = "蝉の操作を終えてから比較視点へ移れます。"; return
	var key: String = "expansion_" + str(additions.get_stats().get("variant", "natural"))
	if key == "expansion_moss": _place("trunk")
	_set_view(key if _manifest["cameras"].has(key) else "river_overview")

func _build_landmark_ui() -> void:
	var box := VBoxContainer.new(); box.name = "目印"; _sections.add_child(box); _sections.move_child(box, 1)
	var label := Label.new(); label.text = "名前を選んで、観察位置へ戻る"; box.add_child(label)
	_landmark_choice = OptionButton.new(); box.add_child(_landmark_choice)
	box.add_child(_button("選んだ目印を見る", func() -> void:
		if _landmark_choice.selected >= 0: visit_landmark(_landmark_choice.get_item_text(_landmark_choice.selected))))
	_landmark_name = LineEdit.new(); _landmark_name.placeholder_text = "今の視点の名前（32文字まで）"; _landmark_name.max_length = 32; box.add_child(_landmark_name)
	box.add_child(_button("今の視点を目印に登録", _save_named_landmark))
	box.add_child(_button("選んだ自作目印を削除", func() -> void:
		if _landmark_choice.selected < 0: return
		var error: Error = landmarks.remove(_landmark_choice.get_item_text(_landmark_choice.selected))
		_expansion_status.text = "目印を削除しました。" if error == OK else "最初からある目印は削除できません。"
		_refresh_landmark_ui()))
	var note := Label.new(); note.text = "カメラだけ移動します。蝉の位置はそのまま。\n自作目印はこのMacに保存（最大16件）。"; note.add_theme_font_size_override("font_size", 12); box.add_child(note)
	_refresh_landmark_ui()

func _refresh_landmark_ui() -> void:
	_landmark_choice.clear()
	for key in landmarks.entries: _landmark_choice.add_item(key)

func _save_named_landmark() -> void:
	var center := _target
	if _view_name == "closeup": center += _cicada.position - _base_anchor
	var eye := _camera.global_position
	var camera := {"position": [eye.x, eye.y, eye.z], "target": [center.x, center.y, center.z], "fov_deg": _camera.fov}
	var error: Error = landmarks.add(_landmark_name.text, camera)
	_expansion_status.text = "目印を保存しました。" if error == OK else "保存できません。名前・件数・保存先を確認してください。"
	if error == OK: _landmark_name.clear(); _refresh_landmark_ui()

func visit_landmark(label: String) -> bool:
	if ending_active or _watch_running or (is_instance_valid(_pilot) and _pilot.enabled):
		_expansion_status.text = "操作や見守りを終えてから目印へ移動できます。"; return false
	var camera: Dictionary = landmarks.camera_for(label)
	if camera.is_empty(): return false
	_manifest["cameras"]["named_landmark"] = camera
	_set_view("named_landmark")
	_expansion_status.text = "目印：" + label
	return true

func _open_stress() -> void:
	if ending_active or _watch_running or (is_instance_valid(_pilot) and _pilot.enabled):
		_expansion_status.text = "操作や見守りを終えてから負荷試験へ移れます。"; return
	get_tree().change_scene_to_file("res://observation/expansion/stress_observation.tscn")
