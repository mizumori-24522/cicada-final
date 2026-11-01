extends SceneTree
## v037 の飛び方の型（FlightProfile）の点検（headless）。
## 実行: Godot --headless --path godot --script res://observation/tests/flight_checks.gd
const PILOT = preload("res://observation/cicada_pilot_v037.gd")
var checks: Dictionary = {}
var notes: Dictionary = {}

func _initialize() -> void:
	create_timer(90).timeout.connect(func() -> void: push_error("flight checks timeout"); quit(1))
	run.call_deferred()

func check(key: String, result: bool) -> void:
	checks[key] = result

func fly(pilot: Node, seconds: float, input: Vector2, vertical: float = 0.0) -> void:
	var t := 0.0
	while t < seconds - 0.0001:
		pilot.step(0.05, input, vertical)
		t += 0.05

func up_to_flying(pilot: Node) -> void:
	pilot.takeoff_or_land()
	fly(pilot, 0.6, Vector2.ZERO)

func run() -> void:
	var scene := load("res://observation/presentation_observation.tscn").instantiate() as Node3D
	scene._automated = true
	scene._preferences_path = "/tmp/semifinal-flight-checks.cfg"
	root.add_child(scene)
	while not is_instance_valid(scene._cover):
		if not scene._errors.is_empty(): check("ready", false); scene.free(); finish(); return
		await physics_frame
	await physics_frame
	scene._start_observing()
	scene._living_enabled = false
	scene._contact.active = false
	var player: AnimationPlayer = scene._player
	var pilot := PILOT.new()
	scene.add_child(pilot)
	check("configure", pilot.configure(scene))
	check("eight_actions_added", pilot.get_stats()["actions_added"] == 8)
	check("four_profiles", pilot.profiles.size() == 4)
	check("default_profile_normal", pilot.get_stats()["profile"] == "abura_normal")
	check("takeoff_land_play_once", player.get_animation("TakeOff").loop_mode == Animation.LOOP_NONE and player.get_animation("Land").loop_mode == Animation.LOOP_NONE)
	check("fast_tired_loop", player.get_animation("FlyFast").loop_mode == Animation.LOOP_LINEAR and player.get_animation("FlyTired").loop_mode == Animation.LOOP_LINEAR)
	check("unknown_profile_rejected", not pilot.set_profile("no_such"))
	check("enable", pilot.set_enabled(true))
	# カメラを固定（前＝-Z）して、入力の向きを決める
	scene._camera.global_transform = Transform3D(Basis.IDENTITY, scene._cicada.global_position + Vector3(0, 0.3, 0.6))
	var forward := Vector2(0, -1)
	var left := Vector2(-1, 0)

	# 飛び立つ
	var ground_y: float = scene._cicada.global_position.y
	check("j_starts_takeoff", pilot.takeoff_or_land() and pilot.get_stats()["mode"] == "takeoff" and player.current_animation == "TakeOff")
	pilot.step(0.2, Vector2.ZERO)
	var mid_y: float = scene._cicada.global_position.y
	check("takeoff_rises_gradually", mid_y > ground_y + 0.005 and mid_y < ground_y + 0.08)
	fly(pilot, 0.4, Vector2.ZERO)
	check("takeoff_ends_flying", pilot.get_stats()["mode"] == "flying" and player.current_animation == "Fly")
	check("takeoff_height", scene._cicada.global_position.y - ground_y > 0.07)

	# 加速（すぐには最高速にならない）
	pilot.step(0.1, forward)
	var v1: float = pilot.get_stats()["speed_now_mps"]
	fly(pilot, 1.5, forward)
	var v2: float = pilot.get_stats()["speed_now_mps"]
	notes["normal_speed_0.1s_1.6s"] = [v1, v2]
	check("accelerates_smoothly", v1 < 0.2 and v2 > 0.3)
	check("straight_flight_level", absf(pilot.get_stats()["bank_deg"]) < 5.0)

	# 曲がると体が傾く（左へ曲がると左へ）
	var h0: Vector3 = pilot._heading
	pilot.step(0.05, left)
	var turned: float = rad_to_deg(h0.angle_to(pilot._heading))
	check("turn_rate_limited", turned <= rad_to_deg(2.4 * 0.05) + 0.5)
	fly(pilot, 0.25, left)
	var b_left: float = pilot.get_stats()["bank_deg"]
	var body_up: Vector3 = scene._cicada.global_basis.y
	var left_dir: Vector3 = Vector3.UP.cross(pilot._heading).normalized()
	notes["bank_left_deg"] = b_left
	check("banks_into_left_turn", b_left > 5.0 and body_up.dot(left_dir) > 0.08)
	fly(pilot, 1.5, left)
	fly(pilot, 1.0, forward.rotated(-PI / 2))       # 進んでいる向きへまっすぐ
	check("bank_recovers_when_straight", absf(pilot.get_stats()["bank_deg"]) < 8.0)

	# 驚いて飛ぶ：速く、羽ばたきが変わり、ふらつく
	check("set_startled", pilot.set_profile("abura_startled") and player.current_animation == "FlyFast")
	scene._cicada.global_position = Vector3(-1.5, 1.2, 0.5)
	pilot._heading = Vector3.FORWARD
	pilot._vel_h = 0.0
	var start: Vector3 = scene._cicada.global_position
	var max_side := 0.0
	for _i in 30:
		pilot.step(0.05, forward)
		max_side = maxf(max_side, absf(scene._cicada.global_position.x - start.x))
	var vs: float = pilot.get_stats()["speed_now_mps"]
	notes["startled_speed_and_side"] = [vs, max_side]
	check("startled_faster", vs > 0.5)
	check("startled_wanders", max_side > 0.03)
	check("startled_wingbeat_faster", player.speed_scale > 1.1)

	# 小型の蝉（仮）は ふつう より速く向きを変える
	pilot.set_profile("abura_normal")
	h0 = pilot._heading
	fly(pilot, 0.2, left)
	var turn_normal: float = h0.angle_to(pilot._heading)
	pilot.set_profile("small_agile")
	h0 = pilot._heading
	fly(pilot, 0.2, -left)
	var turn_agile: float = h0.angle_to(pilot._heading)
	notes["turn_0.2s_normal_agile_deg"] = [rad_to_deg(turn_normal), rad_to_deg(turn_agile)]
	check("agile_turns_faster", turn_agile > turn_normal * 1.5)

	# 体力が尽きると疲れた型へ
	pilot.set_profile("abura_normal")
	pilot._stamina_used = 39.98
	pilot.step(0.05, forward)
	check("stamina_runs_out_to_tired", pilot.get_stats()["profile"] == "abura_tired" and player.current_animation == "FlyTired")
	check("chosen_profile_kept", pilot.get_stats()["chosen_profile"] == "abura_normal")
	# 疲れると沈んで、地面の近くで降り、翅をたたんで止まる
	scene._cicada.global_position = Vector3(-1.0, 0.5, 0.8)
	var y0: float = scene._cicada.global_position.y
	fly(pilot, 1.0, forward)
	check("tired_sinks", scene._cicada.global_position.y < y0 - 0.01)
	var landed := false
	var saw_land := false
	for _i in 400:
		pilot.step(0.05, forward if pilot.get_stats()["mode"] == "flying" else Vector2.ZERO)
		if player.current_animation == "Land": saw_land = true
		if pilot.get_stats()["mode"] == "ground": landed = true
		if landed and player.current_animation == "Idle": break
	check("tired_lands_by_itself", landed)
	check("landing_plays_land", saw_land)
	check("settles_to_idle", player.current_animation == "Idle")
	check("profile_back_to_chosen_after_landing", pilot.get_stats()["profile"] == "abura_normal")

	# J で着地（ふつう）
	up_to_flying(pilot)
	check("takeoff_again", pilot.get_stats()["mode"] == "flying")
	check("j_lands", pilot.takeoff_or_land() and pilot.get_stats()["mode"] == "landing")
	saw_land = false
	for _i in 200:
		pilot.step(0.05, Vector2.ZERO)
		if player.current_animation == "Land": saw_land = true
		if pilot.get_stats()["mode"] == "ground" and player.current_animation == "Idle": break
	check("j_landing_plays_land_then_idle", saw_land and player.current_animation == "Idle")

	# 高さの上限・停止・幹にとまる
	up_to_flying(pilot)
	scene._cicada.global_position = Vector3(0, 2.98, 0.8)
	fly(pilot, 0.5, Vector2.ZERO, 1.0)
	check("height_bounded", scene._cicada.global_position.y <= pilot.MAX_HEIGHT + 0.0001)
	scene._set_paused(true)
	start = scene._cicada.global_position
	pilot.step(0.1, forward)
	check("pause_freezes", scene._cicada.global_position == start)
	scene._set_paused(false)
	var perch: Transform3D = scene._tree_perches["main"]
	var normal: Vector3 = perch.basis.y.normalized()
	scene._cicada.global_position = perch.origin + normal * 0.04
	pilot._heading = -normal
	check("perches_on_trunk", pilot.takeoff_or_land() and pilot.get_stats()["mode"] == "perched" and player.current_animation == "Land")
	fly(pilot, 0.7, Vector2.ZERO)                    # Land（0.6秒）を最後まで
	check("trunk_settles_idle", player.current_animation == "Idle")
	for _i in 10: pilot.step(0.05, forward)
	check("can_climb_after_perching", player.current_animation in ["Climb", "TurnL", "TurnR"])
	check("trunk_takeoff_uses_takeoff", pilot.takeoff_or_land() and player.current_animation == "TakeOff")
	fly(pilot, 0.6, Vector2.ZERO)
	check("trunk_takeoff_flies", pilot.get_stats()["mode"] == "flying")

	check("disable", pilot.set_enabled(false) and not pilot.enabled)
	check("speed_restored", is_equal_approx(player.speed_scale, pilot._saved_speed))
	scene.free()

	# v037 の場面：型を選ぶ欄
	var v037 := load("res://observation/riverside_v037.tscn").instantiate() as Node3D
	v037._automated = true
	v037._preferences_path = "/tmp/semifinal-flight-v037.cfg"
	root.add_child(v037)
	while not v037._combined_ready and v037._errors.is_empty(): await physics_frame
	for _i in 4: await physics_frame
	await process_frame
	check("v037_ready", v037._errors.is_empty())
	if v037._errors.is_empty():
		check("v037_pilot", v037._pilot.has_method("set_profile"))
		var select: OptionButton = v037._profile_select
		check("v037_profile_select_4", is_instance_valid(select) and select.item_count == 4)
		select.select(1)
		select.item_selected.emit(1)
		check("v037_select_sets_profile", v037._pilot.chosen_profile_id == "abura_startled")
		check("v037_title", str(v037.title_text).ends_with("v037"))
	v037.queue_free()
	await process_frame
	finish()

func finish() -> void:
	var failed: Array = checks.keys().filter(func(key: String) -> bool: return not checks[key])
	print("FLIGHT_CHECKS " + JSON.stringify({"count": checks.size(), "failed": failed, "notes": notes}))
	quit(0 if failed.is_empty() else 1)
