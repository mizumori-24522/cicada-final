extends SceneTree
## v036 の歩く・登るを実描画で撮る（MacBook 側の画面に短時間表示して保存）。
## 実行: Godot --path godot --screen N --script res://observation/tests/walk_capture.gd -- <保存先フォルダ>
var out := ""

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0] if args.size() > 0 else "/tmp"
	create_timer(60).timeout.connect(func() -> void: quit(1))
	run.call_deferred()

func frames(n: int) -> void:
	for _i in n: await process_frame

func shot(scene: Node3D, name: String, cam_pos: Vector3, target: Vector3) -> void:
	scene.set_process(false)          # 場面のカメラ更新を止めて、撮影用の位置に固定する
	scene._camera.global_transform = Transform3D(Basis.looking_at(target - cam_pos, Vector3.UP), cam_pos)
	scene._camera.fov = 30
	await frames(3)
	root.get_viewport().get_texture().get_image().save_png(out.path_join(name))

func run() -> void:
	var scene := load("res://observation/riverside_v036.tscn").instantiate() as Node3D
	scene._automated = true
	scene._preferences_path = "/tmp/semifinal-walk-capture.cfg"
	root.add_child(scene)
	while not scene._combined_ready and scene._errors.is_empty(): await physics_frame
	await frames(10)
	scene._capture_driving = true
	scene._start_observing()
	if is_instance_valid(scene._cover): scene._cover.visible = false
	scene._set_pilot_enabled(true)
	var pilot: Node = scene._pilot
	scene._view_name = "custom"
	scene._toggle_ui()
	# 地上を歩く（3枚：脚の組が入れ替わるところ）
	var fwd: Vector3 = pilot._heading
	for _i in 8: pilot._walk(0.05, fwd)
	var c: Vector3 = scene._cicada.global_position
	var side := fwd.cross(Vector3.UP).normalized()
	for k in 3:
		pilot._walk(0.06, fwd)
		scene._process(0.0)
		scene._player.advance(0.0)
		await shot(scene, "walk_ground_%d.png" % k, scene._cicada.global_position + side * 0.16 + Vector3.UP * 0.05, scene._cicada.global_position)
	# 幹を登る
	var perch: Transform3D = scene._tree_perches["main"]
	var normal: Vector3 = perch.basis.y.normalized()
	pilot.takeoff_or_land()
	scene._cicada.global_position = perch.origin + normal * 0.04
	pilot._heading = -normal
	pilot.takeoff_or_land()
	for _i in 20: pilot.step(0.05, Vector2(0, -1))
	var n: Vector3 = pilot._surface_normal
	var right: Vector3 = Vector3.UP.cross(n).normalized()
	for k in 2:
		pilot.step(0.1, Vector2(0, -1))
		scene._process(0.0)
		await shot(scene, "climb_trunk_side_%d.png" % k, scene._cicada.global_position + n * 0.10 + right * 0.12, scene._cicada.global_position)
	await shot(scene, "climb_trunk_front.png", scene._cicada.global_position + n * 0.17 + Vector3.UP * 0.02, scene._cicada.global_position)
	scene._set_pilot_enabled(false)
	quit(0)
