extends "res://observation/cicada_pilot_v040.gd"
## v041：最期の見せ方（第41段階）のために、蝉の一生の記録を取る。
## 飛んだ時間・歩いた距離・登った高さ・セミファイナルの回数・生きていた時間。出発点へ戻ると数え直す。

var life := {}


func _init() -> void:
	_reset_life()


func _reset_life() -> void:
	life = {"alive_s": 0.0, "flight_s": 0.0, "walk_m": 0.0, "climb_m": 0.0, "finals": 0}


func step(delta: float, input_dir: Vector2, vertical: float = 0.0) -> void:
	if not enabled or not _usable() or _paused() or not is_finite(delta) or delta <= 0.0 or delta > 1.0:
		super.step(delta, input_dir, vertical)
		return
	var before := _body.global_position
	var mode_before := _mode
	super.step(delta, input_dir, vertical)
	if mode_before == "dead": return
	life["alive_s"] += delta
	if mode_before in ["flying", "takeoff", "landing", "hop"]: life["flight_s"] += delta
	var moved := _body.global_position - before
	if mode_before == "ground" and _mode == "ground": life["walk_m"] += moved.length()
	if mode_before == "perched" and _mode == "perched":
		life["walk_m"] += moved.length()
		if moved.y > 0.0: life["climb_m"] += moved.y
	life["finals"] = finals


func get_stats() -> Dictionary:
	var stats := super.get_stats()
	stats["life"] = life.duplicate()
	return stats


func _apply_spawn(spawn: Dictionary) -> void:
	super._apply_spawn(spawn)
	finals = 0
	_reset_life()
