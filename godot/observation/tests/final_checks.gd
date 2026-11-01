extends SceneTree
## 第40段階：疲れ → 仰向け → セミファイナル → 最後の力で飛ぶ（cicada_pilot_v040・riverside_v040）の点検（headless）。
## 実行: Godot --headless --path godot --script res://observation/tests/final_checks.gd
const PILOT = preload("res://observation/cicada_pilot_v040.gd")
var checks: Dictionary = {}
var notes: Dictionary = {}

func _initialize() -> void:
	create_timer(120).timeout.connect(func() -> void: push_error("final checks timeout"); quit(1))
	run.call_deferred()

func check(key: String, passed: bool) -> void:
	checks[key] = passed

func steps(pilot: Node, seconds: float, input := Vector2.ZERO) -> void:
	var t := 0.0
	while t < seconds - 0.0001:
		pilot.step(0.05, input)
		t += 0.05

func until_mode(pilot: Node, mode: String, max_s: float, input := Vector2.ZERO) -> bool:
	var t := 0.0
	while t < max_s:
		pilot.step(0.05, input if pilot.get_stats()["mode"] == "flying" else Vector2.ZERO)
		t += 0.05
		if pilot.get_stats()["mode"] == mode: return true
	return false

func run() -> void:
	var scene := load("res://observation/presentation_observation.tscn").instantiate() as Node3D
	scene._automated = true
	scene._preferences_path = "/tmp/semifinal-final-checks.cfg"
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
	check("final_profile_loaded", pilot.profiles.has("abura_final"))
	check("final_profile_not_in_select", pilot.profile_names().all(func(x: Array) -> bool: return x[0] != "abura_final"))
	check("enable", pilot.set_enabled(true))
	scene._camera.global_transform = Transform3D(Basis.IDENTITY, scene._cicada.global_position + Vector3(0, 0.3, 0.6))
	var fwd := Vector2(0, -1)
	# ふつうに降りたときは仰向けにならない
	pilot.takeoff_or_land()
	steps(pilot, 0.6)
	pilot.takeoff_or_land()
	check("normal_landing_stands", until_mode(pilot, "ground", 20.0) and player.current_animation in ["Land", "Idle"])
	# 疲れて力尽きると仰向けになる
	pilot.takeoff_or_land()
	steps(pilot, 0.6)
	pilot.set_profile("abura_tired")
	check("exhausted_lands_on_back", until_mode(pilot, "onback", 40.0, fwd))
	check("on_back_plays_onback", player.current_animation == "OnBack")
	var p0: Vector3 = scene._cicada.global_position
	steps(pilot, 1.0, fwd)
	check("cannot_walk_on_back", scene._cicada.global_position.is_equal_approx(p0) and pilot.get_stats()["mode"] == "onback")
	# J でセミファイナル → 最後の力で飛ぶ
	check("j_starts_final", pilot.takeoff_or_land() and pilot.get_stats()["mode"] == "final" and player.current_animation == "Final")
	check("j_ignored_during_final", not pilot.takeoff_or_land())
	steps(pilot, 0.6)
	check("still_final_mid", pilot.get_stats()["mode"] == "final")
	steps(pilot, 0.8)
	check("burst_takes_off", pilot.get_stats()["mode"] in ["takeoff", "flying"] and player.current_animation == "FlyFast")
	check("burst_uses_final_profile", pilot.get_stats()["profile"] == "abura_final")
	check("finals_counted", pilot.get_stats()["finals"] == 1)
	steps(pilot, 0.6)
	check("burst_flying", pilot.get_stats()["mode"] == "flying" and scene._cicada.global_position.y > p0.y + 0.05)
	# 最後の力は短く、尽きるとまた疲れて仰向けへ
	steps(pilot, 1.0, fwd)
	var v: float = pilot.get_stats()["speed_now_mps"]
	notes["burst_speed_mps"] = v
	check("burst_is_fast", v > 0.45)
	var back_again := until_mode(pilot, "onback", 60.0, fwd)
	check("final_runs_out_back_on_back", back_again)
	notes["profile_before_back"] = pilot.get_stats()["profile"]
	notes["after_wait"] = [pilot.get_stats()["mode"], pilot.get_stats()["message"], str(scene._cicada.global_position)]
	# 仰向けのまま長く放っておくと動かなくなる（秒数は変えられる）
	pilot.dead_after = 1.0
	steps(pilot, 1.2)
	check("long_on_back_dies", pilot.get_stats()["mode"] == "dead" and player.current_animation == "Dead")
	check("dead_ignores_j", not pilot.takeoff_or_land())
	check("dead_ignores_walk", (func() -> bool: var a: Vector3 = scene._cicada.global_position; pilot.step(0.5, fwd); return scene._cicada.global_position == a).call())
	check("reset_revives", pilot.reset_trial() and pilot.get_stats()["mode"] == "ground")
	# 0 にすると動かなくならない
	pilot.dead_after = 0.0
	pilot.takeoff_or_land()
	steps(pilot, 0.6)
	pilot.set_profile("abura_tired")
	until_mode(pilot, "onback", 40.0, fwd)
	steps(pilot, 3.0)
	check("dead_after_zero_keeps_alive", pilot.get_stats()["mode"] == "onback")
	check("disable", pilot.set_enabled(false) and not pilot.enabled)
	scene.free()

	# v040 の場面
	var v040 := load("res://observation/riverside_v040.tscn").instantiate() as Node3D
	v040._automated = true
	v040._preferences_path = "/tmp/semifinal-final-v040.cfg"
	root.add_child(v040)
	while not v040._combined_ready and v040._errors.is_empty(): await physics_frame
	for _i in 6: await physics_frame
	await process_frame
	check("v040_ready", v040._errors.is_empty())
	if v040._errors.is_empty():
		check("v040_pilot", v040._pilot.get("dead_after") != null)
		check("v040_dead_toggle", is_instance_valid(v040._dead_check))
		v040._dead_check.toggled.emit(false)
		check("v040_toggle_off", is_equal_approx(v040._pilot.dead_after, 0.0))
		check("v040_keeps_follow_and_flowers", is_instance_valid(v040._follow_check) and is_instance_valid(v040._flowers))
	v040.queue_free()
	await process_frame
	finish()

func finish() -> void:
	var failed: Array = checks.keys().filter(func(key: String) -> bool: return not checks[key])
	print("FINAL_CHECKS " + JSON.stringify({"count": checks.size(), "failed": failed, "notes": notes}))
	quit(0 if failed.is_empty() else 1)
