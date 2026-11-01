extends "res://observation/riverside_flight_observation.gd"
## 川辺の観察 v038：v037（歩く・登る・飛び方の型）に夏の花（案126）を足す。
## 詳細→「花」で、表示・時期（つぼみ／満開／しおれ）・花を見る視点を選べる。
const FLOWERS = preload("res://observation/flower_field.gd")
var _flowers: Node3D
var _flower_check: CheckButton
var _flower_state: OptionButton

func _ready() -> void:
	await super._ready()
	if not _errors.is_empty(): return
	_flowers = FLOWERS.new()
	_flowers.name = "SummerFlowers"
	add_child(_flowers)
	if not _flowers.configure(self):
		_errors.append("夏の花を構成できません")
		return
	_manifest["cameras"].merge({
		"flowers_sunflower": {"position": [0.4, 1.05, 4.6], "target": [-1.3, 0.95, 2.1], "fov_deg": 40},
		"flowers_meadow": {"position": [1.5, 0.45, 1.9], "target": [-1.0, 0.15, -1.0], "fov_deg": 42},
		"flowers_bank": {"position": [8.6, 0.55, 4.2], "target": [10.6, 0.0, 1.4], "fov_deg": 38}}, true)
	_aim_bank_view()
	var box := VBoxContainer.new()
	box.name = "花"
	_sections.add_child(box)
	_sections.move_child(box, mini(4, _sections.get_child_count() - 1))
	_flower_check = CheckButton.new()
	_flower_check.text = "夏の花を表示"
	_flower_check.set_pressed_no_signal(true)
	_flower_check.toggled.connect(func(on: bool) -> void: _flowers.set_enabled(on))
	box.add_child(_flower_check)
	var label := Label.new()
	label.text = "花の時期（同じ道具の数値ちがい）"
	label.add_theme_font_size_override("font_size", 12)
	box.add_child(label)
	_flower_state = OptionButton.new()
	for s in _flowers.STATES: _flower_state.add_item(_flowers.STATE_NAMES[s])
	_flower_state.select(_flowers.STATES.find(_flowers.state))
	_flower_state.item_selected.connect(func(i: int) -> void: _flowers.set_state(_flowers.STATES[i]))
	box.add_child(_flower_state)
	for item in [["ひまわりを見る", "flowers_sunflower"], ["草原の花を見る", "flowers_meadow"], ["水辺の花を見る", "flowers_bank"]]:
		box.add_child(_button(item[0], _set_view.bind(item[1])))
	var note := Label.new()
	var c: Dictionary = _flowers.get_stats()["counts"]
	note.text = "ひまわり %d・ヒメジョオン %d・ツユクサ %d 本" % [c["sunflower"], c["himejoon"], c["tsuyukusa"]]
	note.add_theme_font_size_override("font_size", 12)
	box.add_child(note)

func _set_river_enabled(value: bool) -> void:
	super._set_river_enabled(value)
	if is_instance_valid(_flowers):
		await get_tree().physics_frame
		await get_tree().physics_frame
		_flowers.rebuild()

func _aim_bank_view() -> void:
	"""水辺の視点を、実際にツユクサが生えている所へ向ける（配置は数値で変わるので毎回探す）"""
	var best: Vector3 = Vector3.ZERO
	var best_d := INF
	for t in _flowers.positions("tsuyukusa"):
		var d: float = Vector2(t.origin.x - 10.4, t.origin.z - 2.0).length()
		if d < best_d: best_d = d; best = t.origin
	if best_d == INF: return
	var eye := best + Vector3(-0.55, 0.32, 0.45)
	_manifest["cameras"]["flowers_bank"] = {"position": [eye.x, eye.y, eye.z], "target": [best.x + 0.15, best.y + 0.04, best.z - 0.2], "fov_deg": 40}
