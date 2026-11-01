extends "res://observation/cicada_pilot_v037.gd"
## v040：驚きのきっかけ（案124）。疲れて力尽きた蝉の流れ。
##   疲れて飛ぶ → 地面近くで力尽きる → 仰向け（OnBack） → J で暴れる（Final＝セミファイナル） → 最後の力で驚いて飛ぶ
##   仰向けのまま長く J を押さないと、動かなくなる（Dead）。秒数は dead_after（0 なら動かなくならない）
## 「最後の力」の型は flight_profiles/abura_final.tres（体力8秒。尽きるとまた疲れて、仰向けに戻る）

const FINAL_PROFILE := "res://observation/flight_profiles/abura_final.tres"
const FINAL_TIME := 1.3            # 仰向けで暴れる時間（秒）
var dead_after := 25.0             # 仰向けのまま、この秒数で動かなくなる（仮）
var finals := 0                    # セミファイナルを起こした回数
var _exhausted := false
var _onback_t := 0.0


func configure(world: Node3D) -> bool:
	if not super.configure(world): return false
	var p := load(FINAL_PROFILE)
	if p != null: profiles[str(p.get("id"))] = p
	return profiles.has("abura_final")


func step(delta: float, input_dir: Vector2, vertical: float = 0.0) -> void:
	if not enabled or not _usable(): return
	_motion.set_process(false)
	if _paused() or not is_finite(delta) or delta <= 0.0 or delta > 1.0: return
	match _mode:
		"onback":
			_onback_t += delta
			if dead_after > 0.0 and _onback_t >= dead_after: _die()
			elif input_dir.length() > 0.01: _message = "仰向けで起き上がれません。J で最後の力をふりしぼる。"
			return
		"final":
			_phase_t += delta
			if _phase_t >= FINAL_TIME: _burst()
			return
		"dead":
			return
	super.step(delta, input_dir, vertical)


func _fly(delta: float, direction: Vector3, vertical: float) -> void:
	super._fly(delta, direction, vertical)
	# 疲れた型で地面近くまで沈んで降り始めたら、それは力尽きた着地
	if _mode == "landing" and str(profile.get("state")) == "tired": _exhausted = true


func _exhausted_touchdown(target: Vector3, normal: Vector3) -> void:
	_exhausted = true
	super._exhausted_touchdown(target, normal)


func _begin_settle() -> void:
	if not _exhausted:
		super._begin_settle()
		return
	_exhausted = false
	_mode = "onback"
	_onback_t = 0.0
	_settle_t = 0.0
	_bank = 0.0
	_vel_h = 0.0
	_vel_v = 0.0
	_gait = ""
	_orient(_heading, _surface_normal)
	_play("OnBack")
	anim_speed_scale = 1.0
	_player.speed_scale = 1.0
	_message = "力尽きて仰向けになりました。J で最後の力をふりしぼる。"


func takeoff_or_land() -> bool:
	if not enabled or not _usable() or _paused(): return false
	if _mode == "onback":
		_mode = "final"
		_phase_t = 0.0
		finals += 1
		_play("Final")
		anim_speed_scale = 1.0
		_player.speed_scale = 1.0
		_message = "セミファイナル！ 仰向けのまま暴れています。"
		return true
	if _mode in ["final", "dead"]: return false
	return super.takeoff_or_land()


func _burst() -> void:
	"""暴れたあと、最後の力で驚いて飛び立つ（脚で踏ん張る TakeOff ではなく、いきなり速い羽ばたき）"""
	var start := _body.global_position
	var lift := Vector3.UP * 0.10
	var next := _sweep(start, lift)
	_takeoff_from = start
	_takeoff_to = next
	_phase_t = 0.0
	_mode = "takeoff"
	profile = profiles["abura_final"]
	_stamina_used = 0.0
	_vel_h = 0.0
	_vel_v = 0.0
	_play("FlyFast")
	anim_speed_scale = float(profile.get("wingbeat_scale"))
	_player.speed_scale = anim_speed_scale
	_message = "最後の力で飛び立ちます（%s）。" % str(profile.get("display_name"))


func _die() -> void:
	_mode = "dead"
	_play("Dead")
	anim_speed_scale = 1.0
	_player.speed_scale = 1.0
	_message = "動かなくなりました。「操作の出発点へ戻る」でやり直せます。"


func get_stats() -> Dictionary:
	var stats := super.get_stats()
	stats["finals"] = finals
	stats["onback_s"] = _onback_t if _mode == "onback" else 0.0
	stats["dead_after_s"] = dead_after
	return stats


func _apply_spawn(spawn: Dictionary) -> void:
	super._apply_spawn(spawn)
	_exhausted = false
	_onback_t = 0.0
