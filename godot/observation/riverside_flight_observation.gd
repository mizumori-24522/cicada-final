extends "res://observation/riverside_walk_observation.gd"
## 川辺の観察 v037：v036（歩く・登る）に、飛び方の型（FlightProfile）で飛ぶ操作部品を使う。
## 詳細→観察 の「飛び方の型」で、ふつう／驚いて／疲れて／仮の小型 を選べる。
const PILOT_V037 = preload("res://observation/cicada_pilot_v037.gd")
var _profile_select: OptionButton

func _new_pilot() -> Node:
	return PILOT_V037.new()

func _ready() -> void:
	await super._ready()
	if not _errors.is_empty() or not is_instance_valid(_pilot) or not _pilot.has_method("profile_names"): return
	var label := Label.new()
	label.text = "飛び方の型（飛び立つときに使う）"
	label.add_theme_font_size_override("font_size", 12)
	_profile_select = OptionButton.new()
	_profile_select.name = "FlightProfileSelect"
	for item in _pilot.profile_names():
		_profile_select.add_item(item[1])
		_profile_select.set_item_metadata(_profile_select.item_count - 1, item[0])
	_profile_select.item_selected.connect(_on_profile_selected)
	var at := _pilot_info.get_index() + 1
	_observe_box.add_child(label)
	_observe_box.move_child(label, at)
	_observe_box.add_child(_profile_select)
	_observe_box.move_child(_profile_select, at + 1)

func _on_profile_selected(index: int) -> void:
	_pilot.set_profile(str(_profile_select.get_item_metadata(index)))

func _process(delta: float) -> void:
	super._process(delta)
	if not is_instance_valid(_pilot) or not _pilot.enabled: return
	var stats: Dictionary = _pilot.get_stats()
	if stats.get("mode", "") in ["flying", "landing", "takeoff"]:
		var stamina: float = float(stats.get("stamina_left_s", -1.0))
		var line := "型：%s　速さ %.0f cm/秒" % [stats.get("profile_name", ""), float(stats.get("speed_now_mps", 0.0)) * 100.0]
		if stamina >= 0.0: line += "　体力 あと%.0f秒" % stamina
		_pilot_info.text += "\n" + line
