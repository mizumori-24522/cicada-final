extends "res://observation/riverside_follow_observation.gd"
## 川辺の観察 v040：疲れて力尽きる → 仰向け → J でセミファイナル → 最後の力で飛ぶ（案124）。
const PILOT_V040 = preload("res://observation/cicada_pilot_v040.gd")
var _dead_check: CheckButton

func _new_pilot() -> Node:
	return PILOT_V040.new()

func _ready() -> void:
	await super._ready()
	if not _errors.is_empty() or not is_instance_valid(_pilot) or _pilot.get("dead_after") == null: return
	_dead_check = CheckButton.new()
	_dead_check.text = "仰向けのまま25秒で動かなくなる（仮）"
	_dead_check.set_pressed_no_signal(_pilot.dead_after > 0.0)
	_dead_check.toggled.connect(func(on: bool) -> void: _pilot.dead_after = 25.0 if on else 0.0)
	_observe_box.add_child(_dead_check)
	_observe_box.move_child(_dead_check, _follow_check.get_index() + 1)
