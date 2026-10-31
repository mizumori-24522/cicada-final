extends SceneTree
const PILOT = preload("res://observation/cicada_pilot.gd")
var checks: Dictionary = {}

func _initialize() -> void:
	create_timer(45).timeout.connect(func() -> void: push_error("pilot checks timeout"); quit(1))
	run.call_deferred()

func check(key: String, result: bool) -> void:
	checks[key] = result

func run() -> void:
	var scene := load("res://observation/presentation_observation.tscn").instantiate() as Node3D
	scene._automated = true
	scene._preferences_path = "/tmp/semifinal-pilot-checks.cfg"
	root.add_child(scene)
	while not is_instance_valid(scene._cover):
		if not scene._errors.is_empty(): check("ready", false); scene.free(); finish(); return
		await physics_frame
	await physics_frame
	scene._start_observing()
	scene._living_enabled = false
	scene._contact.active = false
	var pilot := PILOT.new()
	scene.add_child(pilot)
	check("configure", pilot.configure(scene))
	check("configure_once", not pilot.configure(scene))
	check("starts_disabled", not pilot.enabled)
	var original: Transform3D = scene._cicada.global_transform
	pilot.step(0.1, Vector2.RIGHT)
	check("disabled_step_keeps_body", scene._cicada.global_transform == original)
	check("enable", pilot.set_enabled(true))
	check("starts_on_ground", pilot.get_stats()["mode"] == "ground")
	check("legacy_motion_suspended", not scene._motion.is_processing())
	check("real_scale_retained", scene._cicada.global_basis.get_scale().is_equal_approx(Vector3.ONE))
	var start: Vector3 = scene._cicada.global_position
	pilot.step(0.1, Vector2.ZERO)
	check("idle_stays", scene._cicada.global_position.is_equal_approx(start))
	pilot.step(0.1, Vector2.RIGHT)
	var walked: float = scene._cicada.global_position.distance_to(start)
	check("walk_moves_at_small_scale", absf(walked - pilot.WALK_SPEED * 0.1) < 0.001)
	check("walk_uses_idle_approximation", pilot.get_stats()["walking_approximation"] and pilot.get_stats()["action"] == "Idle")
	scene._set_paused(true)
	start = scene._cicada.global_position
	pilot.step(0.1, Vector2.RIGHT)
	check("pause_freezes_pilot", scene._cicada.global_position == start)
	check("pause_cannot_wake_legacy_motion", not scene._motion.is_processing())
	scene._set_paused(false)
	pilot.step(NAN, Vector2.RIGHT)
	pilot.step(INF, Vector2.RIGHT)
	pilot.step(-0.1, Vector2.RIGHT)
	pilot.step(0.1, Vector2(NAN, 0))
	pilot.step(0.1, Vector2.RIGHT, INF)
	check("invalid_input_keeps_body", scene._cicada.global_position == start)
	var event := InputEventKey.new()
	event.keycode = KEY_J
	event.pressed = true
	check("j_handled", pilot.handle_key(event))
	check("j_takes_off", pilot.get_stats()["mode"] == "flying")
	check("takeoff_clearance", scene._cicada.global_position.y - start.y > 0.07)
	check("flight_uses_wings", scene._player.current_animation == "Fly")
	start = scene._cicada.global_position
	pilot.step(0.1, Vector2.RIGHT)
	check("flight_moves_faster_than_walk", scene._cicada.global_position.distance_to(start) > walked * 3.5)
	start = scene._cicada.global_position
	pilot.step(0.1, Vector2.ZERO, 1)
	check("e_direction_ascends", scene._cicada.global_position.y > start.y + 0.02)
	scene._cicada.global_position = Vector3(0, 2.99, 0.8)
	pilot.step(0.2, Vector2.ZERO, 1)
	check("flight_height_bounded", scene._cicada.global_position.y <= pilot.MAX_HEIGHT + 0.00001)
	scene._camera.global_transform = Transform3D(Basis.IDENTITY, Vector3(0, 3, 3))
	scene._cicada.global_position = Vector3(1.99, 1, 2.99)
	pilot.step(0.5, Vector2(1, 1))
	var p: Vector3 = scene._cicada.global_position
	check("arena_bounded", p.x <= 2.00001 and p.z <= 3.00001)
	check("outside_surface_rejected", not pilot._surface_allowed(Vector3(12, 0, 0)))
	# 実際の幹colliderに向けて球をsweepし、表面を通り抜けないことを調べる。
	var perch: Transform3D = scene._tree_perches["main"]
	var normal: Vector3 = perch.basis.y.normalized()
	var from: Vector3 = perch.origin + normal * 0.18
	var swept: Vector3 = pilot._sweep(from, -normal * 0.3)
	check("trunk_collision_blocks", swept.distance_to(from) < 0.25 and pilot.get_stats()["collisions_blocked"] > 0)
	scene._cicada.global_position = perch.origin + normal * 0.04
	pilot._heading = -normal
	check("near_trunk_lands", pilot.takeoff_or_land() and pilot.get_stats()["mode"] == "perched")
	check("perch_normal_aligned", scene._cicada.global_basis.y.dot(normal) > 0.99)
	check("trunk_takeoff", pilot.takeoff_or_land() and pilot.get_stats()["mode"] == "flying")
	check("reset_trial", pilot.reset_trial())
	check("reset_returns_ground", pilot.get_stats()["mode"] == "ground")
	pilot.takeoff_or_land()
	check("landing_request", pilot.takeoff_or_land() and pilot.get_stats()["mode"] == "landing")
	pilot.step(1.0, Vector2.ZERO)
	check("controlled_descent_lands", pilot.get_stats()["mode"] == "ground" and scene._player.current_animation == "Idle")
	event.keycode = KEY_D
	check("d_consumed_in_pilot", pilot.handle_key(event) and pilot.get_stats()["mode"] == "ground")
	event.keycode = KEY_F
	check("legacy_key_left_to_parent", not pilot.handle_key(event))
	event.keycode = KEY_J
	event.echo = true
	pilot.handle_key(event)
	check("repeat_j_does_not_toggle", pilot.get_stats()["mode"] == "ground")
	scene._set_paused(true)
	check("disable", pilot.set_enabled(false))
	check("disable_restores_perch", scene._motion.get_status()["perch"] == "stump" and scene._cicada.global_transform.is_equal_approx(original))
	check("disable_preserves_pause", scene._paused and not scene._motion.is_processing() and not scene._player.active)
	check("enable_while_paused", pilot.set_enabled(true))
	scene._set_paused(false)
	pilot.step(0.01, Vector2.ZERO)
	pilot.set_enabled(false)
	check("resume_before_disable_restores_processing", scene._motion.is_processing() and scene._player.active)
	check("no_scene_errors", scene._errors.is_empty())
	pilot.free()
	scene.free()
	finish()

func finish() -> void:
	var failed: Array = checks.keys().filter(func(key: String) -> bool: return not checks[key])
	print("PILOT_CHECKS " + JSON.stringify({"count": checks.size(), "checks": checks, "failed": failed}))
	quit(0 if failed.is_empty() else 1)
