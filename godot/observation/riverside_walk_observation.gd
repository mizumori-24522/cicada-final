extends "res://observation/riverside_observation.gd"
## 川辺の観察 v036：v035 の操作試作を、歩く・登る・向きを変える動きつきの部品（cicada_pilot_v036.gd）に差し替える。
const PILOT_V036 = preload("res://observation/cicada_pilot_v036.gd")
const PILOT_HELP_V036 := "WASD／矢印：歩く（幹では W 上・S 下・A/D 回り込む）\nJ：離陸・着地　飛行中 E：上昇／Q：下降\n幹に向かって歩くと登る　Space：停止"

func _ready() -> void:
	await super._ready()
	if not _errors.is_empty(): return
	var previous := _pilot
	_pilot = _new_pilot()
	add_child(_pilot)
	if not _pilot.configure(self):
		_errors.append("蝉の操作試作（v036）を構成できません")
		return
	if is_instance_valid(previous): previous.queue_free()
	if is_instance_valid(_pilot_info): _pilot_info.text = PILOT_HELP_V036

func _new_pilot() -> Node:
	return PILOT_V036.new()

func _set_pilot_enabled(value: bool) -> void:
	super._set_pilot_enabled(value)
	if is_instance_valid(_pilot) and not _pilot.enabled and is_instance_valid(_pilot_info): _pilot_info.text = PILOT_HELP_V036

func _process(delta: float) -> void:
	super._process(delta)
	if not is_instance_valid(_pilot) or not _pilot.enabled: return
	# 親は毎フレーム再生速度を1に戻すので、歩く速さに合わせた値をかけ直す
	_player.speed_scale = float(_pilot.get("anim_speed_scale"))
	var stats: Dictionary = _pilot.get_stats()
	var gait: String = str(stats.get("gait", ""))
	var mode_name: String = {"ground": "地上", "flying": "飛行", "landing": "着地中", "perched": "幹", "takeoff": "飛び立ち", "hop": "幹へ羽ばたき", "onback": "仰向け", "final": "セミファイナル", "dead": "動かない"}.get(stats.get("mode", ""), "")
	var gait_name: String = {"walk": "・歩く", "climb": "・登る", "turn": "・向きを変える"}.get(gait, "")
	_pilot_info.text = "操作中：%s%s\n%s\n%s" % [mode_name, gait_name, PILOT_HELP_V036, stats.get("message", "")]
