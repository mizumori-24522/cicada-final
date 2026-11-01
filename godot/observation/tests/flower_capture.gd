extends SceneTree
## 第38段階：夏の花を実描画で撮り、花あり・なしの速さを測る（MacBook 側の画面に短時間表示）。
## 実行: Godot --path godot --screen N --script res://observation/tests/flower_capture.gd -- <保存先フォルダ>
var out := ""

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0] if args.size() > 0 else "/tmp"
	create_timer(120).timeout.connect(func() -> void: quit(1))
	run.call_deferred()

func frames(n: int) -> void:
	for _i in n: await process_frame

func view(scene: Node3D, key: String) -> void:
	var cam: Dictionary = scene._manifest["cameras"][key]
	var p := Vector3(cam["position"][0], cam["position"][1], cam["position"][2])
	var t := Vector3(cam["target"][0], cam["target"][1], cam["target"][2])
	scene.set_process(false)
	scene._camera.global_transform = Transform3D(Basis.looking_at(t - p, Vector3.UP), p)
	scene._camera.fov = float(cam.get("fov_deg", 40))
	scene.set_process(true)
	scene._camera.set_meta("hold", true)

func shot(scene: Node3D, key: String, name: String) -> void:
	scene._set_view(key)
	await frames(2)
	scene.set_process(false)          # 撮る直前はカメラを固定
	await view(scene, key)
	scene.set_process(false)
	scene._grass.set_process(true)
	await frames(4)
	root.get_viewport().get_texture().get_image().save_png(out.path_join(name))
	scene.set_process(true)

func fps(scene: Node3D, n: int) -> float:
	await frames(20)
	var t0 := Time.get_ticks_usec()
	await frames(n)
	return n / ((Time.get_ticks_usec() - t0) / 1000000.0)

func run() -> void:
	var scene := load("res://observation/riverside_v038.tscn").instantiate() as Node3D
	scene._automated = true
	scene._preferences_path = "/tmp/semifinal-flower-capture.cfg"
	root.add_child(scene)
	while not scene._combined_ready and scene._errors.is_empty(): await physics_frame
	await frames(10)
	scene._capture_driving = true
	scene._start_observing()
	if is_instance_valid(scene._cover): scene._cover.visible = false
	scene._toggle_ui()
	Engine.max_fps = 0
	await shot(scene, "flowers_sunflower", "1_sunflowers.png")
	await shot(scene, "flowers_meadow", "2_meadow_himejoon.png")
	await shot(scene, "flowers_bank", "3_bank_tsuyukusa.png")
	for s in ["bud", "wilt"]:
		scene._flowers.set_state(s)
		await shot(scene, "flowers_sunflower", "4_sunflowers_%s.png" % s)
	scene._flowers.set_state("bloom")
	# 速さ：全景で花あり・なし（同じ視点、各240コマ）
	await view(scene, "river_overview")
	scene.set_process(false)
	var with_flowers := await fps(scene, 240)
	scene._flowers.set_enabled(false)
	var without := await fps(scene, 240)
	scene._flowers.set_enabled(true)
	await view(scene, "flowers_sunflower")
	scene.set_process(false)
	var near_with := await fps(scene, 240)
	scene._flowers.set_enabled(false)
	var near_without := await fps(scene, 240)
	var f := FileAccess.open(out.path_join("fps.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify({"overview_with_flowers": with_flowers, "overview_without": without, "sunflower_view_with": near_with, "sunflower_view_without": near_without, "window": str(root.get_viewport().get_visible_rect().size), "note": "MacBook 本体の画面・上限なし・各240コマの平均"}))
	f.close()
	quit(0)
