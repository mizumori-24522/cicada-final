extends SceneTree
## 自動試験のドラッグへOS側の移動が混ざる場合を、実Viewportで再現する。

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var scene := load("res://observation/light_compare.tscn").instantiate() as Node3D
	scene._automated = true
	scene._preferences_path = OS.get_cache_dir().path_join("semifinal_probe_%d.cfg" % OS.get_process_id())
	root.add_child(scene)
	await create_timer(2.0).timeout
	var previous_accumulation := Input.use_accumulated_input
	scene._begin_input_smoke()
	var errors: Array = []
	for i in 30:
		var press := InputEventMouseButton.new()
		press.button_index = MOUSE_BUTTON_RIGHT
		press.button_mask = MOUSE_BUTTON_MASK_RIGHT
		press.pressed = true
		press.position = scene.get_viewport().get_visible_rect().end - Vector2(48, 48)
		scene._parse_test_input(press)
		await process_frame
		var before: float = scene._yaw_goal
		var motion := InputEventMouseMotion.new()
		motion.button_mask = MOUSE_BUTTON_MASK_RIGHT
		motion.position = Vector2(40, 60)
		motion.relative = Vector2(-20, 0)
		motion.screen_relative = motion.relative * scene._ui_scale
		scene._parse_test_input(motion)
		# 同じフレームへ届く、試験が送っていないマウス移動を再現。
		var noise := motion.duplicate() as InputEventMouseMotion
		noise.remove_meta("semifinal_test_input")
		noise.screen_relative = Vector2(-6, 0)
		Input.parse_input_event(noise)
		await process_frame
		var actual := rad_to_deg(float(scene._yaw_goal) - before)
		if absf(actual - 20.0 * scene._orbit_speed) > 0.001: errors.append({"iteration": i, "actual": actual})
		var release := press.duplicate() as InputEventMouseButton
		release.button_mask = 0
		release.pressed = false
		release.position = Vector2(40, 60)
		scene._parse_test_input(release)
		await process_frame
	scene._end_input_smoke()
	var accumulation_restored: bool = Input.use_accumulated_input == previous_accumulation
	# 判定区間の外では、タグなしの通常入力もその場で処理される。
	var normal_press := InputEventMouseButton.new()
	normal_press.position = scene.get_viewport().get_visible_rect().end - Vector2(48, 48)
	normal_press.button_index = MOUSE_BUTTON_RIGHT
	normal_press.pressed = true
	Input.parse_input_event(normal_press)
	Input.flush_buffered_events()
	var before_normal: float = scene._yaw_goal
	var normal_motion := InputEventMouseMotion.new()
	normal_motion.position = normal_press.position
	normal_motion.screen_relative = Vector2(-6, 0)
	Input.parse_input_event(normal_motion)
	Input.flush_buffered_events()
	var normal_delta := rad_to_deg(float(scene._yaw_goal) - before_normal)
	if absf(normal_delta - 3.0 * scene._orbit_speed) > 0.001:
		errors.append({"normal_input_delta": normal_delta})
	var normal_release := normal_press.duplicate() as InputEventMouseButton
	normal_release.pressed = false
	Input.parse_input_event(normal_release)
	Input.flush_buffered_events()
	if not accumulation_restored: errors.append("accumulation_not_restored")
	print("INPUT_ISOLATION_CHECKS " + JSON.stringify({"drags": 30, "normal_input_allowed": absf(normal_delta - 3.0 * scene._orbit_speed) < 0.001, "accumulation_restored": accumulation_restored, "window_screen": root.current_screen, "window_position": [root.position.x, root.position.y], "errors": errors}))
	quit(0 if errors.is_empty() else 1)
