extends SceneTree
## v036 の歩く・登る・向きを変える操作の点検（headless）。
## 実行: Godot --headless --path godot --script res://observation/tests/walk_checks.gd
const PILOT = preload("res://observation/cicada_pilot_v036.gd")
var checks: Dictionary = {}
var notes: Dictionary = {}

func _initialize() -> void:
	create_timer(60).timeout.connect(func() -> void: push_error("walk checks timeout"); quit(1))
	run.call_deferred()

func check(key: String, result: bool) -> void:
	checks[key] = result

func run() -> void:
	var scene := load("res://observation/presentation_observation.tscn").instantiate() as Node3D
	scene._automated = true
	scene._preferences_path = "/tmp/semifinal-walk-checks.cfg"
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
	check("four_actions_added", pilot.get_stats()["actions_added"] == 4)
	var all_present := true
	for n in ["Idle", "Sing", "Fly", "Fall", "OnBack", "Final", "Dead", "Walk", "Climb", "TurnL", "TurnR"]:
		all_present = all_present and player.has_animation(n)
	check("old_and_new_actions_present", all_present)
	check("new_actions_loop", player.get_animation("Walk").loop_mode == Animation.LOOP_LINEAR and player.get_animation("Climb").loop_mode == Animation.LOOP_LINEAR)
	check("new_actions_have_bone_tracks", player.get_animation("Walk").get_track_count() >= 30)
	check("enable", pilot.set_enabled(true))
	check("starts_on_ground", pilot.get_stats()["mode"] == "ground")

	# 進みたい方向へ向いてから歩く
	var target: Vector3 = pilot._tangent(pilot._heading.rotated(Vector3.UP, 0.2), pilot._surface_normal)
	var start: Vector3 = scene._cicada.global_position
	for _i in 10: pilot._walk(0.05, target)
	check("walks_forward", pilot.get_stats()["gait"] == "walk" and player.current_animation == "Walk")
	start = scene._cicada.global_position
	pilot._walk(0.1, target)
	var walked: float = scene._cicada.global_position.distance_to(start)
	notes["walked_in_0.1s_m"] = walked
	check("walk_speed_matches", absf(walked - pilot.WALK_SPEED_V036 * 0.1) < 0.0006)
	var expected_scale: float = pilot.WALK_SPEED_V036 / (pilot.STRIDE_WALK / pilot.CYCLE_WALK)
	notes["walk_anim_speed_scale"] = pilot.anim_speed_scale
	check("walk_anim_speed_matches_stride", absf(pilot.anim_speed_scale - expected_scale) < 0.01 and absf(player.speed_scale - expected_scale) < 0.01)
	check("body_faces_heading", (-scene._cicada.global_basis.z).dot(pilot._heading) > 0.98)

	# 逆向きを押すと、その場で向きを変える（進まない）
	start = scene._cicada.global_position
	pilot._walk(0.05, -target)
	check("reverse_turns_in_place", pilot.get_stats()["gait"] == "turn" and player.current_animation in ["TurnL", "TurnR"])
	check("turn_does_not_move", scene._cicada.global_position.distance_to(start) < 0.00001)
	for _i in 40: pilot._walk(0.05, -target)
	check("turn_finishes_then_walks", pilot.get_stats()["gait"] == "walk" and pilot._heading.dot(-target) > 0.95)
	# 左へ曲がるときは TurnL
	var left: Vector3 = pilot._heading.rotated(Vector3.UP, 1.4)
	pilot._walk(0.02, left)
	check("left_turn_uses_turnl", player.current_animation == "TurnL")
	pilot._walk(0.02, pilot._heading.rotated(Vector3.UP, -1.4))
	check("right_turn_uses_turnr", player.current_animation == "TurnR")
	pilot._walk(0.05, Vector3.ZERO)
	check("no_input_stands", player.current_animation == "Idle" and is_equal_approx(pilot.anim_speed_scale, 1.0))

	# 停止中は動かない
	scene._set_paused(true)
	start = scene._cicada.global_position
	pilot.step(0.1, Vector2.RIGHT)
	check("pause_freezes", scene._cicada.global_position == start)
	scene._set_paused(false)

	# 幹にとまって、登る・回り込む・降りる
	var perch: Transform3D = scene._tree_perches["main"]
	var normal: Vector3 = perch.basis.y.normalized()
	pilot.takeoff_or_land()
	scene._cicada.global_position = perch.origin + normal * 0.04
	pilot._heading = -normal
	check("lands_on_trunk", pilot.takeoff_or_land() and pilot.get_stats()["mode"] == "perched")
	start = scene._cicada.global_position
	for _i in 30: pilot.step(0.05, Vector2(0, -1))
	var climbed: float = scene._cicada.global_position.y - start.y
	notes["climbed_in_1.5s_m"] = climbed
	check("w_climbs_up", climbed > pilot.CLIMB_SPEED * 0.8 and pilot.get_stats()["gait"] == "climb" and player.current_animation == "Climb")
	var n: Vector3 = pilot._surface_normal
	var p: Vector3 = scene._cicada.global_position
	var surface: Dictionary = scene._perch_setup._ray(p, p - n * 0.1)
	var gap: float = p.distance_to(surface.get("position", p + n)) if not surface.is_empty() else -1.0
	notes["trunk_gap_m"] = gap
	check("stays_on_trunk_surface", absf(gap - pilot._foot_offset) < 0.002)
	check("head_points_up_while_climbing", (-scene._cicada.global_basis.z).dot(Vector3.UP) > 0.7)
	check("belly_faces_trunk", scene._cicada.global_basis.y.dot(n) > 0.98)
	var before_side: Vector3 = scene._cicada.global_position
	for _i in 150: pilot.step(0.05, Vector2(1, 0))
	var side_move: Vector3 = scene._cicada.global_position - before_side
	check("d_goes_around_trunk", Vector2(side_move.x, side_move.z).length() > 0.05 and absf(side_move.y) < 0.03)
	notes["around_move_m"] = [Vector2(side_move.x, side_move.z).length(), side_move.y]
	notes["around_message"] = pilot.get_stats()["message"]
	notes["normal_dot_after_side"] = pilot._surface_normal.dot(n)
	check("surface_normal_follows_round_trunk", pilot._surface_normal.dot(n) < 0.9999)
	var descended := false
	var fluttered := false
	for _i in 3000:
		pilot.step(0.05, Vector2(0, 1))
		if pilot.get_stats()["mode"] == "landing": fluttered = true
		if pilot.get_stats()["mode"] == "ground": descended = true; break
	notes["fluttered_down_at_base"] = fluttered
	check("s_descends_to_ground", descended)
	notes["descend_y"] = scene._cicada.global_position.y
	notes["descend_message"] = pilot.get_stats()["message"]
	notes["perch_y"] = perch.origin.y
	notes["perch_xz"] = [perch.origin.x, perch.origin.z]
	notes["pos_at_stop"] = [scene._cicada.global_position.x, scene._cicada.global_position.y, scene._cicada.global_position.z]
	notes["after_descend_mode"] = pilot.get_stats()["mode"]

	# 地上から幹へ歩いていくと登り始める
	var toward: Vector3 = pilot._tangent(perch.origin - scene._cicada.global_position, pilot._surface_normal)
	var started_climb := false
	var hopped := false
	for _i in 400:
		if pilot.get_stats()["mode"] == "hop":
			hopped = true
			pilot.step(0.05, Vector2.ZERO)
		else:
			pilot._walk(0.05, toward)
		if pilot.get_stats()["mode"] == "perched": started_climb = true; break
		toward = pilot._tangent(perch.origin - scene._cicada.global_position, pilot._surface_normal)
	check("walk_into_trunk_starts_climb", started_climb)
	notes["hopped_onto_trunk"] = hopped
	notes["walk_into_trunk_message"] = pilot.get_stats()["message"]
	notes["walk_into_trunk_pos"] = [scene._cicada.global_position.x, scene._cicada.global_position.y, scene._cicada.global_position.z]
	check("trunk_takeoff", pilot.takeoff_or_land() and pilot.get_stats()["mode"] == "flying")
	check("flight_resets_speed", is_equal_approx(pilot.anim_speed_scale, 1.0) or pilot.get_stats()["gait"] == "")

	# 終了すると元に戻る
	check("disable", pilot.set_enabled(false) and not pilot.enabled)
	notes["speed_after_disable"] = player.speed_scale
	notes["saved_speed"] = pilot._saved_speed
	check("speed_restored", is_equal_approx(player.speed_scale, pilot._saved_speed))
	scene.free()

	# v036 の場面が v035 を土台に、新しい部品へ差し替わる
	var v036 := load("res://observation/riverside_v036.tscn") as PackedScene
	check("v036_scene_loads", v036 != null)
	finish()

func finish() -> void:
	var failed: Array = checks.keys().filter(func(key: String) -> bool: return not checks[key])
	print("WALK_CHECKS " + JSON.stringify({"count": checks.size(), "failed": failed, "notes": notes}))
	quit(0 if failed.is_empty() else 1)
