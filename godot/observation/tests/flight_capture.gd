extends SceneTree
## v037 の飛び方を実描画で撮る（MacBook 側の画面に短時間表示して保存）。
## 実行: Godot --path godot --screen N --script res://observation/tests/flight_capture.gd -- <保存先フォルダ>
var out := ""

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0] if args.size() > 0 else "/tmp"
	create_timer(90).timeout.connect(func() -> void: quit(1))
	run.call_deferred()

func frames(n: int) -> void:
	for _i in n: await process_frame

func shot(scene: Node3D, name: String, offset: Vector3) -> void:
	var c: Vector3 = scene._cicada.global_position
	scene.set_process(false)
	scene._camera.global_transform = Transform3D(Basis.looking_at(-offset, Vector3.UP), c + offset)
	scene._camera.fov = 32
	await frames(3)
	root.get_viewport().get_texture().get_image().save_png(out.path_join(name))

func fly(pilot: Node, seconds: float, input: Vector2, vertical := 0.0) -> void:
	var t := 0.0
	while t < seconds - 0.0001:
		pilot.step(0.05, input, vertical)
		t += 0.05

func run() -> void:
	var scene := load("res://observation/riverside_v037.tscn").instantiate() as Node3D
	scene._automated = true
	scene._preferences_path = "/tmp/semifinal-flight-capture.cfg"
	root.add_child(scene)
	while not scene._combined_ready and scene._errors.is_empty(): await physics_frame
	await frames(10)
	scene._capture_driving = true
	scene._start_observing()
	if is_instance_valid(scene._cover): scene._cover.visible = false
	scene._set_pilot_enabled(true)
	scene._toggle_ui()
	var pilot: Node = scene._pilot
	scene._camera.global_transform = Transform3D(Basis.IDENTITY, scene._cicada.global_position + Vector3(0, 0.3, 0.6))
	# 飛び立つ途中
	pilot.takeoff_or_land()
	pilot.step(0.2, Vector2.ZERO)
	var side: Vector3 = pilot._heading.cross(Vector3.UP).normalized()
	await shot(scene, "1_takeoff.png", side * 0.17 + Vector3.UP * 0.03)
	fly(pilot, 0.4, Vector2.ZERO)
	scene._camera.global_transform = Transform3D(Basis.IDENTITY, scene._cicada.global_position + Vector3(0, 0.3, 0.6))
	fly(pilot, 1.2, Vector2(0, -1), 0.6)
	# 左へ曲がって傾く（後ろから）
	fly(pilot, 0.35, Vector2(-1, 0))
	await shot(scene, "2_bank_left.png", -pilot._heading * 0.2 + Vector3.UP * 0.04)
	scene._camera.global_transform = Transform3D(Basis.IDENTITY, scene._cicada.global_position + Vector3(0, 0.3, 0.6))
	# 驚いて飛ぶ
	scene._on_profile_selected(1)
	fly(pilot, 0.6, Vector2(0, -1))
	side = pilot._heading.cross(Vector3.UP).normalized()
	await shot(scene, "3_startled.png", side * 0.18 + Vector3.UP * 0.02)
	scene._camera.global_transform = Transform3D(Basis.IDENTITY, scene._cicada.global_position + Vector3(0, 0.3, 0.6))
	# 疲れて飛ぶ
	scene._on_profile_selected(2)
	fly(pilot, 0.6, Vector2(0, -1))
	side = pilot._heading.cross(Vector3.UP).normalized()
	await shot(scene, "4_tired.png", side * 0.18 + Vector3.UP * 0.02)
	# 着地の構え
	scene._on_profile_selected(0)
	pilot.takeoff_or_land()
	for _i in 200:
		pilot.step(0.05, Vector2.ZERO)
		if scene._player.current_animation == "Land": break
	pilot.step(0.15, Vector2.ZERO)
	side = pilot._heading.cross(Vector3.UP).normalized()
	await shot(scene, "5_landing.png", side * 0.17 + Vector3.UP * 0.03)
	scene._set_pilot_enabled(false)
	quit(0)
