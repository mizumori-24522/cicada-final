extends SceneTree
## 第40段階：仰向け → セミファイナル → 最後の力で飛ぶ、を実描画で撮る（MacBook 側の画面に短時間表示）。
var out := ""

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0] if args.size() > 0 else "/tmp"
	create_timer(120).timeout.connect(func() -> void: quit(1))
	run.call_deferred()

func frames(scene: Node3D, n: int, input := Vector2.ZERO) -> void:
	for _i in n:
		scene._pilot.step(1.0 / 60.0, input)
		await process_frame

func save(scene: Node3D, name: String, offset: Vector3) -> void:
	var c: Vector3 = scene._cicada.global_position
	scene.set_process(false)
	scene._camera.global_transform = Transform3D(Basis.looking_at(-offset, Vector3.UP), c + offset)
	scene._camera.fov = 34
	await process_frame
	await process_frame
	root.get_viewport().get_texture().get_image().save_png(out.path_join(name))
	scene.set_process(true)

func run() -> void:
	var scene := load("res://observation/riverside_v040.tscn").instantiate() as Node3D
	scene._automated = true
	scene._preferences_path = "/tmp/semifinal-final-capture.cfg"
	root.add_child(scene)
	while not scene._combined_ready and scene._errors.is_empty(): await physics_frame
	for _i in 10: await process_frame
	scene._capture_driving = true
	scene._start_observing()
	if is_instance_valid(scene._cover): scene._cover.visible = false
	scene._set_pilot_enabled(true)
	scene._toggle_ui()
	var pilot: Node = scene._pilot
	pilot.takeoff_or_land()
	await frames(scene, 40)
	pilot.set_profile("abura_tired")
	for _i in 2400:
		pilot.step(1.0 / 60.0, Vector2(0, -1) if pilot.get_stats()["mode"] == "flying" else Vector2.ZERO)
		if pilot.get_stats()["mode"] == "onback": break
		if _i % 4 == 0: await process_frame
	await frames(scene, 40)
	var side: Vector3 = pilot._heading.cross(Vector3.UP).normalized()
	await save(scene, "1_on_back.png", side * 0.13 + Vector3.UP * 0.07)
	pilot.takeoff_or_land()
	await frames(scene, 35)
	await save(scene, "2_semi_final.png", side * 0.13 + Vector3.UP * 0.07)
	await frames(scene, 70)
	await save(scene, "3_burst.png", side * 0.2 + Vector3.UP * 0.05)
	scene._set_pilot_enabled(false)
	quit(0)
