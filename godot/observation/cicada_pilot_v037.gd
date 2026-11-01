extends "res://observation/cicada_pilot_v036.gd"
## v037：飛び方の型（FlightProfile）で飛ぶ操作試作。v036（歩く・登る）を引き継いで、飛行だけを作り直す。
## - 型ごとに 速さ・加速・曲がる速さ・体の傾き・揺れ・ふらつき・沈み・体力 が変わる（flight_profiles/*.tres）
## - 飛び立つ（TakeOff）→ 飛ぶ（型の羽ばたき）→ 着地（Land）の動きをつなぐ
## - 体力が尽きると「疲れて飛ぶ」型へ移り、低く沈んで、地面近くで自然に降りる
## 計画：docs/development/FLIGHT_PATTERNS_PLAN.md

const FLIGHT_MODEL := "res://models/aburazemi_v9.glb"
const FLIGHT_ACTIONS := ["FlyFast", "FlyTired", "TakeOff", "Land"]
const ONE_SHOT_ACTIONS := ["TakeOff", "Land"]
const PROFILE_PATHS := [
	"res://observation/flight_profiles/abura_normal.tres",
	"res://observation/flight_profiles/abura_startled.tres",
	"res://observation/flight_profiles/abura_tired.tres",
	"res://observation/flight_profiles/small_agile.tres",
]
const DEFAULT_PROFILE := "abura_normal"
const TAKEOFF_TIME := 0.45
const LAND_START_DIST := 0.09      # 着地点までこの距離になったら Land を始める（脚が着くころに届く）
const LAND_LENGTH := 0.6
const TIRED_LAND_CLEARANCE := 0.05 # 疲れて沈み、地面からこの高さまで来たら降りる

var profiles: Dictionary = {}       # id -> FlightProfile
var profile: Resource                # 今の型
var chosen_profile_id := DEFAULT_PROFILE
var _vel_h := 0.0                    # 前へ進む速さ
var _vel_v := 0.0                    # 上下の速さ
var _bank := 0.0                     # 体の傾き（ラジアン、+ で左へ傾く）
var _flight_clock := 0.0
var _stamina_used := 0.0
var _takeoff_from := Vector3.ZERO
var _takeoff_to := Vector3.ZERO
var _phase_t := 0.0
var _settle_t := 0.0
var _land_started := false


func configure(world: Node3D) -> bool:
	if not super.configure(world): return false
	_actions_added += _add_actions(FLIGHT_MODEL, FLIGHT_ACTIONS, ONE_SHOT_ACTIONS)
	for path in PROFILE_PATHS:
		var p := load(path)
		if p != null and str(p.get("id")) != "": profiles[str(p.get("id"))] = p
	profile = profiles.get(DEFAULT_PROFILE)
	return profile != null


func set_profile(id: String) -> bool:
	"""持ち主が選ぶ飛び方の型。飛んでいる最中ならすぐに切り替わる"""
	if not profiles.has(id): return false
	chosen_profile_id = id
	profile = profiles[id]
	_stamina_used = 0.0
	if _mode == "flying": _play_flight()
	return true


func profile_names() -> Array:
	var out := []
	for path in PROFILE_PATHS:
		for id in profiles:
			if profiles[id].resource_path == path: out.append([id, str(profiles[id].get("display_name"))])
	return out


func step(delta: float, input_dir: Vector2, vertical: float = 0.0) -> void:
	if not enabled or not _usable(): return
	_motion.set_process(false)
	if _paused() or not is_finite(delta) or delta <= 0.0 or delta > 1.0: return
	if not input_dir.is_finite() or not is_finite(vertical): return
	if _mode == "takeoff":
		_takeoff_step(delta)
		return
	# 着いた直後は、入力が無ければ翅をたたみ終えるまで待つ
	if _settle_t > 0.0 and _mode in ["ground", "perched"]:
		_settle_t -= delta
		if input_dir.length() < 0.001:
			if _settle_t <= 0.0: _stand()
			return
		_settle_t = 0.0
	var was_landing := _mode == "landing"
	super.step(delta, input_dir, vertical)
	if _mode == "landing" and not _land_started and _body.global_position.distance_to(_landing_target) < LAND_START_DIST:
		_play("Land")
		_land_started = true
	if _mode == "flying": _land_started = false
	if _mode == "flying" or (_mode == "landing" and not _land_started):
		anim_speed_scale = float(profile.get("wingbeat_scale"))
	elif _mode == "landing":
		anim_speed_scale = 1.0
	if _mode in ["flying", "landing"]: _player.speed_scale = anim_speed_scale
	if was_landing and _mode == "ground": _begin_settle()


func get_stats() -> Dictionary:
	var stats := super.get_stats()
	stats["profile"] = str(profile.get("id")) if profile else ""
	stats["profile_name"] = str(profile.get("display_name")) if profile else ""
	stats["chosen_profile"] = chosen_profile_id
	stats["flight_speed_mps"] = float(profile.get("speed")) if profile else FLY_SPEED
	stats["speed_now_mps"] = sqrt(_vel_h * _vel_h + _vel_v * _vel_v)
	stats["bank_deg"] = rad_to_deg(_bank)
	var stamina := float(profile.get("stamina_seconds")) if profile else 0.0
	stats["stamina_left_s"] = maxf(0.0, stamina - _stamina_used) if stamina > 0.0 else -1.0
	return stats


# ---------------------------------------------------------------- 飛び立つ
func takeoff_or_land() -> bool:
	if not enabled or not _usable() or _paused(): return false
	if _mode == "takeoff": return false
	if _mode in ["ground", "perched"]:
		var lift := Vector3.UP * 0.085
		if _mode == "perched": lift = _surface_normal * 0.085 + Vector3.UP * 0.020
		var start := _body.global_position
		var next := _sweep(start, lift)
		if next.distance_to(start) < lift.length() * 0.85:
			_message = "すぐ近くに物があります。離陸位置を変えてください。"
			return false
		_takeoff_from = start
		_takeoff_to = next
		_phase_t = 0.0
		_settle_t = 0.0
		_mode = "takeoff"
		_gait = ""
		profile = profiles.get(chosen_profile_id, profile)
		_stamina_used = 0.0
		_vel_h = 0.0
		_vel_v = 0.0
		_bank = 0.0
		var flat := _tangent(_heading, Vector3.UP)
		if flat != Vector3.ZERO: _heading = flat
		_play("TakeOff")
		anim_speed_scale = 1.0
		_player.speed_scale = 1.0
		_message = "飛び立ちます（%s）。" % str(profile.get("display_name"))
		return true
	var was := _mode
	var result := super.takeoff_or_land()
	if result and was == "flying" and _mode == "perched": _begin_settle()    # 幹にとまった
	return result


func _takeoff_step(delta: float) -> void:
	_phase_t += delta
	var u := clampf(_phase_t / TAKEOFF_TIME, 0.0, 1.0)
	var target := _takeoff_from.lerp(_takeoff_to, smoothstep(0.0, 1.0, u))
	_body.global_position = _sweep(_body.global_position, target - _body.global_position)
	_orient(_heading, Vector3.UP.lerp(_surface_normal, 1.0 - u).normalized())
	if u >= 1.0:
		_mode = "flying"
		_surface_normal = Vector3.UP
		_play_flight()
		_message = "飛行中（%s）。Eで上昇、Qで下降、Jで着地します。" % str(profile.get("display_name"))


# ---------------------------------------------------------------- 飛ぶ
func _fly(delta: float, direction: Vector3, vertical: float) -> void:
	var p := profile
	_flight_clock += delta
	# 体力：尽きたら疲れた型へ
	var stamina := float(p.get("stamina_seconds"))
	if stamina > 0.0:
		_stamina_used += delta
		var tired_id := str(p.get("tired_profile_id"))
		if _stamina_used >= stamina and profiles.has(tired_id):
			profile = profiles[tired_id]
			p = profile
			_play_flight()
			_message = "疲れてきました（%s）。低く飛んで、地面の近くで降ります。" % str(p.get("display_name"))
	# ふらつき：進みたい向きを、ゆっくり揺らす（驚いたときはジグザグ）
	var wander := float(p.get("wander"))
	var wr := float(p.get("wander_rate"))
	var sway := wander * (0.9 * sin(TAU * wr * _flight_clock) + 0.5 * sin(TAU * wr * 1.7 * _flight_clock + 1.3))
	var wanted := _tangent(direction, Vector3.UP)
	var amount := direction.length()
	var target_dir := wanted.rotated(Vector3.UP, sway) if amount > 0.001 else _heading
	# 向き：決まった速さでしか回れない。回った量から体の傾きを決める
	var forward := _tangent(_heading, Vector3.UP)
	if forward == Vector3.ZERO: forward = Vector3.FORWARD
	var angle := forward.signed_angle_to(target_dir, Vector3.UP) if amount > 0.001 else 0.0
	if amount <= 0.001 and wander > 0.0: angle = sway * 0.15        # 入力が無くても少し漂う
	var turn := clampf(angle, -float(p.get("turn_rate")) * delta, float(p.get("turn_rate")) * delta)
	_heading = forward.rotated(Vector3.UP, turn).normalized()
	var yaw_rate := turn / delta
	var max_bank := deg_to_rad(float(p.get("max_bank_deg")))
	var bank_target := clampf(yaw_rate * float(p.get("bank_gain")), -max_bank, max_bank)
	_bank = lerpf(_bank, bank_target, clampf(delta * 6.0, 0.0, 1.0))
	# 速さ：急に曲がるときは遅くなる。加速・減速は型の強さで
	var align := maxf(0.0, _heading.dot(target_dir)) if amount > 0.001 else 0.0
	var accel := float(p.get("accel"))
	_vel_h = move_toward(_vel_h, float(p.get("speed")) * amount * align, accel * delta)
	var wanted_v := vertical * float(p.get("climb_speed")) - float(p.get("sink_rate"))
	_vel_v = move_toward(_vel_v, wanted_v, accel * delta)
	# 上下の揺れ
	var bob_h := float(p.get("bob_height"))
	var br := float(p.get("bob_rate"))
	var bob := bob_h * (sin(TAU * br * _flight_clock) - sin(TAU * br * (_flight_clock - delta)))
	var start := _body.global_position
	var candidate := _clamp_arena(start + _heading * _vel_h * delta + Vector3.UP * (_vel_v * delta + bob))
	# 下限は「地面からの高さ」で決める（v035 の固定の 0.045m だと、地面が低い所で浮いたまま止まる）
	candidate.y = minf(candidate.y, MAX_HEIGHT)
	var floor_hit: Dictionary = _floor_below(candidate, 4.0)
	var floor_y := -INF
	if not floor_hit.is_empty():
		floor_y = float(floor_hit["position"].y)
		candidate.y = maxf(candidate.y, floor_y + _foot_offset + 0.025)
	if not _surface_allowed(candidate):
		# 区画の端では横へは進まないが、上下（沈む・上昇）は続ける。疲れて端に止まったまま降りない、を防ぐ
		_message = "この先は今回の操作区画の外です。"
		_vel_h = 0.0
		candidate = Vector3(start.x, candidate.y, start.z)
		if not _surface_allowed(candidate): return
	var next := _sweep(start, candidate - start)
	if next.distance_to(candidate) > 0.001: _vel_h *= 0.3          # ぶつかったら勢いを落とす
	_body.global_position = next
	_orient_banked()
	_play_flight()
	# 疲れて沈み、地面の近くまで来たら降りる
	if str(p.get("state")) == "tired":
		if not floor_hit.is_empty() and next.y - floor_y < _foot_offset + TIRED_LAND_CLEARANCE:
			_landing_normal = floor_hit["normal"]
			_landing_target = floor_hit["position"] + _landing_normal * _foot_offset
			_mode = "landing"
			_message = "力尽きて、地面へ降ります。"
		elif floor_hit.is_empty() and next.y <= 0.046:
			# 真下が「地面」と認識されない所（区画の端など）で、これ以上沈めないとき：真下の平らな面へ直接降りる
			var any: Dictionary = _perch_setup._ray(next + Vector3.UP * 0.05, next + Vector3.DOWN * 0.3)
			if not any.is_empty() and Vector3(any["normal"]).y > 0.7:
				_exhausted_touchdown(any["position"] + Vector3(any["normal"]) * _foot_offset, any["normal"])


func _exhausted_touchdown(target: Vector3, normal: Vector3) -> void:
	_body.global_position = target
	_surface_normal = normal
	_mode = "ground"
	_orient(_heading, normal)
	_message = "力尽きて、降りました。"
	_begin_settle()


func _orient_banked() -> void:
	var b := Basis.looking_at(_heading, Vector3.UP)
	_body.global_basis = Basis(_heading.normalized(), -_bank) * b


func _play_flight() -> void:
	var action := str(profile.get("action"))
	_play(action if _player.has_animation(action) else "Fly")
	anim_speed_scale = float(profile.get("wingbeat_scale"))
	_player.speed_scale = anim_speed_scale


# ---------------------------------------------------------------- 着地
func _begin_settle() -> void:
	"""着いたあと、Land の残り（脚を戻して翅をたたむ）が終わるまで待ってから Idle へ"""
	_bank = 0.0
	_vel_h = 0.0
	_vel_v = 0.0
	if not _land_started or _player.current_animation != "Land":
		_play("Land")
	var played := _player.current_animation_position if _player.current_animation == "Land" else 0.0
	_settle_t = maxf(0.05, LAND_LENGTH - played)
	_land_started = false
	anim_speed_scale = 1.0
	_player.speed_scale = 1.0
	profile = profiles.get(chosen_profile_id, profile)
	_stamina_used = 0.0


func _apply_spawn(spawn: Dictionary) -> void:
	super._apply_spawn(spawn)
	profile = profiles.get(chosen_profile_id, profile)
	_stamina_used = 0.0
	_settle_t = 0.0
	_bank = 0.0
	_vel_h = 0.0
	_vel_v = 0.0
