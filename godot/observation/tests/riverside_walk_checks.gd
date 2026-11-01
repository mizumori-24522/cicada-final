extends SceneTree
## 川辺の観察 v036 の場面で、操作試作が v036 の部品へ差し替わり、歩く・登るが動くことを確かめる（headless）。
## 実行: Godot --headless --path godot --script res://observation/tests/riverside_walk_checks.gd
var checks: Dictionary = {}
var notes: Dictionary = {}
var base := "/tmp/semifinal-riverside-walk-%d" % OS.get_process_id()

func _initialize() -> void:
	create_timer(90).timeout.connect(func() -> void: push_error("riverside walk checks timeout"); quit(1))
	run.call_deferred()

func check(key: String, passed: bool) -> void:
	checks[key] = passed

func run() -> void:
	var scene := load("res://observation/riverside_v036.tscn").instantiate() as Node3D
	scene._automated = true
	scene._preferences_path = base.path_join("settings.cfg")
	root.add_child(scene)
	while not scene._combined_ready and scene._errors.is_empty(): await physics_frame
	for _i in 4: await physics_frame
	await process_frame
	check("ready_without_errors", scene._errors.is_empty())
	notes["errors"] = scene._errors
	if not scene._errors.is_empty(): finish(); return
	scene._capture_driving = true
	scene._photos_dir = base.path_join("photos")
	check("title_is_v036", str(scene.title_text).ends_with("v036"))
	check("pilot_is_v036", scene._pilot.get("anim_speed_scale") != null and scene._pilot.get_stats()["actions_added"] == 4)
	check("only_one_pilot", scene.get_children().filter(func(n: Node) -> bool: return n.get_script() != null and str(n.get_script().resource_path).contains("cicada_pilot")).size() == 1)
	check("help_text_mentions_trunk", str(scene._pilot_info.text).contains("幹"))
	scene._start_observing()
	scene._set_pilot_enabled(true)
	check("pilot_enabled", scene._pilot.enabled and scene._pilot.get_stats()["mode"] == "ground")
	var pilot: Node = scene._pilot
	var start: Vector3 = scene._cicada.global_position
	var forward: Vector3 = pilot._heading
	for _i in 20: pilot._walk(0.05, forward)
	scene._process(0.016)
	check("walks_on_riverside_ground", scene._cicada.global_position.distance_to(start) > 0.01 and scene._player.current_animation == "Walk")
	check("scene_keeps_walk_speed_scale", absf(scene._player.speed_scale - float(pilot.anim_speed_scale)) < 0.001 and scene._player.speed_scale > 1.5)
	check("info_shows_walking", str(scene._pilot_info.text).contains("歩く"))
	# 幹に着地して登る
	var perch: Transform3D = scene._tree_perches["main"]
	var normal: Vector3 = perch.basis.y.normalized()
	pilot.takeoff_or_land()
	scene._cicada.global_position = perch.origin + normal * 0.04
	pilot._heading = -normal
	check("lands_on_trunk", pilot.takeoff_or_land() and pilot.get_stats()["mode"] == "perched")
	start = scene._cicada.global_position
	for _i in 30: pilot.step(0.05, Vector2(0, -1))
	scene._process(0.016)
	check("climbs_riverside_trunk", scene._cicada.global_position.y - start.y > 0.015 and scene._player.current_animation == "Climb")
	check("info_shows_climbing", str(scene._pilot_info.text).contains("登る"))
	scene._set_pilot_enabled(false)
	check("pilot_disabled", not scene._pilot.enabled)
	check("help_restored", str(scene._pilot_info.text).contains("幹に向かって歩く"))
	scene.queue_free()
	await process_frame
	finish()

func finish() -> void:
	var failed: Array = checks.keys().filter(func(key: String) -> bool: return not checks[key])
	print("RIVERSIDE_WALK_CHECKS " + JSON.stringify({"count": checks.size(), "failed": failed, "notes": notes}))
	quit(0 if failed.is_empty() else 1)
