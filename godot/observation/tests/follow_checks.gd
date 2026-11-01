extends SceneTree
## 第39段階：飛行中に後ろから追うカメラ（riverside_v039）の点検（headless）。
## 実行: Godot --headless --path godot --script res://observation/tests/follow_checks.gd
var checks: Dictionary = {}
var notes: Dictionary = {}

func _initialize() -> void:
	create_timer(90).timeout.connect(func() -> void: push_error("follow checks timeout"); quit(1))
	run.call_deferred()

func check(key: String, passed: bool) -> void:
	checks[key] = passed

func fly_frames(scene: Node3D, n: int, input: Vector2, vertical := 0.0) -> void:
	for _i in n:
		scene._pilot.step(1.0 / 60.0, input, vertical)
		await process_frame

func behind_error_deg(scene: Node3D) -> float:
	var fwd: Vector3 = -scene._camera.global_basis.z
	fwd.y = 0
	var h: Vector3 = scene._pilot._heading
	h.y = 0
	return rad_to_deg(fwd.normalized().angle_to(h.normalized()))

func run() -> void:
	var scene := load("res://observation/riverside_v039.tscn").instantiate() as Node3D
	scene._automated = true
	scene._preferences_path = "/tmp/semifinal-follow-checks.cfg"
	root.add_child(scene)
	while not scene._combined_ready and scene._errors.is_empty(): await physics_frame
	for _i in 6: await physics_frame
	await process_frame
	check("ready_without_errors", scene._errors.is_empty())
	if not scene._errors.is_empty(): notes["errors"] = scene._errors; finish(); return
	scene._capture_driving = true
	check("title_v039", str(scene.title_text).ends_with("v039"))
	check("follow_toggle_exists", is_instance_valid(scene._follow_check) and scene._follow_check.button_pressed)
	scene._start_observing()
	scene._set_pilot_enabled(true)
	await process_frame
	check("not_following_on_ground", not scene.following)
	scene._pilot.takeoff_or_land()
	await fly_frames(scene, 40, Vector2.ZERO)
	check("follows_after_takeoff", scene.following and scene._pilot.get_stats()["mode"] == "flying")
	await fly_frames(scene, 90, Vector2(0, -1), 0.3)
	var err_straight := behind_error_deg(scene)
	await fly_frames(scene, 90, Vector2(-1, 0))
	var err_turn := behind_error_deg(scene)
	await fly_frames(scene, 60, Vector2(0, -1))
	var err_after := behind_error_deg(scene)
	notes["behind_error_deg_straight_turn_after"] = [err_straight, err_turn, err_after]
	check("camera_behind_when_straight", err_straight < 20.0)
	check("camera_catches_up_after_turn", err_after < 25.0)
	var dist: float = scene._camera.global_position.distance_to(scene._cicada.global_position)
	notes["camera_distance_m"] = dist
	check("camera_close_to_cicada", dist > 0.15 and dist < 0.6)
	check("w_flies_where_camera_looks", (-scene._camera.global_basis.z * Vector3(1, 0, 1)).normalized().dot((scene._pilot._heading * Vector3(1, 0, 1)).normalized()) > 0.85)
	# 視点を自分で動かすと、しばらく追わない
	var drag := InputEventMouseMotion.new()
	drag.button_mask = MOUSE_BUTTON_MASK_RIGHT
	drag.relative = Vector2(40, 0)
	drag.screen_relative = Vector2(40, 0)
	scene._input(drag)
	await fly_frames(scene, 10, Vector2(0, -1))
	check("user_orbit_pauses_follow", not scene.following)
	await create_timer(1.8).timeout
	await fly_frames(scene, 10, Vector2(0, -1))
	check("follow_resumes", scene.following)
	# OFF にすると追わない
	scene._follow_check.toggled.emit(false)
	await fly_frames(scene, 10, Vector2(0, -1))
	check("toggle_off_stops", not scene.following)
	scene._follow_check.toggled.emit(true)
	# 着地すると追うのをやめる
	scene._pilot.takeoff_or_land()
	for _i in 600:
		scene._pilot.step(1.0 / 60.0, Vector2.ZERO)
		await process_frame
		if scene._pilot.get_stats()["mode"] == "ground": break
	await fly_frames(scene, 5, Vector2.ZERO)
	check("landed_stops_follow", scene._pilot.get_stats()["mode"] == "ground" and not scene.following)
	# 花（v038）と飛び方（v037）はそのまま
	check("flowers_still_there", is_instance_valid(scene._flowers) and scene._flowers.get_stats()["counts"]["sunflower"] > 0)
	scene._set_pilot_enabled(false)
	scene.queue_free()
	await process_frame
	finish()

func finish() -> void:
	var failed: Array = checks.keys().filter(func(key: String) -> bool: return not checks[key])
	print("FOLLOW_CHECKS " + JSON.stringify({"count": checks.size(), "failed": failed, "notes": notes}))
	quit(0 if failed.is_empty() else 1)
