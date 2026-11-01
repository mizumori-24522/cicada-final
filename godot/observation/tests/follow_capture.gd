extends SceneTree
## 第39段階：後ろから追うカメラを実描画で撮る（MacBook 側の画面に短時間表示）。
var out := ""

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0] if args.size() > 0 else "/tmp"
	create_timer(90).timeout.connect(func() -> void: quit(1))
	run.call_deferred()

func fly_frames(scene: Node3D, n: int, input: Vector2, vertical := 0.0) -> void:
	for _i in n:
		scene._pilot.step(1.0 / 60.0, input, vertical)
		await process_frame

func save(name: String) -> void:
	await process_frame
	root.get_viewport().get_texture().get_image().save_png(out.path_join(name))

func run() -> void:
	var scene := load("res://observation/riverside_v039.tscn").instantiate() as Node3D
	scene._automated = true
	scene._preferences_path = "/tmp/semifinal-follow-capture.cfg"
	root.add_child(scene)
	while not scene._combined_ready and scene._errors.is_empty(): await physics_frame
	for _i in 10: await process_frame
	scene._capture_driving = true
	scene._start_observing()
	if is_instance_valid(scene._cover): scene._cover.visible = false
	scene._set_pilot_enabled(true)
	scene._toggle_ui()
	scene._pilot.takeoff_or_land()
	await fly_frames(scene, 40, Vector2.ZERO)
	await fly_frames(scene, 120, Vector2(0, -1), 0.5)
	await save("1_follow_straight.png")
	await fly_frames(scene, 25, Vector2(-1, -0.4))
	await save("2_follow_turning.png")
	scene._on_profile_selected(1)
	await fly_frames(scene, 70, Vector2(0, -1))
	await save("3_follow_startled.png")
	scene._set_pilot_enabled(false)
	quit(0)
