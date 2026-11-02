extends SceneTree
## 第41段階：最期の見せ方を実描画で撮る（実際の秒数で。MacBook 側の画面に短時間表示）。
var out := ""

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0] if args.size() > 0 else "/tmp"
	create_timer(120).timeout.connect(func() -> void: quit(1))
	run.call_deferred()

func save(name: String) -> void:
	await process_frame
	root.get_viewport().get_texture().get_image().save_png(out.path_join(name))

func run() -> void:
	var scene := load("res://observation/riverside_v041.tscn").instantiate() as Node3D
	scene._automated = true
	scene._preferences_path = "/tmp/semifinal-ending-capture.cfg"
	root.add_child(scene)
	while not scene._combined_ready and scene._errors.is_empty(): await physics_frame
	for _i in 10: await process_frame
	scene._capture_driving = true
	scene._start_observing()
	if is_instance_valid(scene._cover): scene._cover.visible = false
	scene._set_pilot_enabled(true)
	scene._toggle_ui()
	var pilot: Node = scene._pilot
	# 少し生きてから：飛んで、疲れて仰向け、セミファイナル1回、また仰向けで動かなくなる
	pilot.takeoff_or_land()
	for _i in 30: pilot.step(0.05, Vector2(0, -1))
	pilot.set_profile("abura_tired")
	for _i in 2000:
		pilot.step(0.05, Vector2(0, -1) if pilot.get_stats()["mode"] == "flying" else Vector2.ZERO)
		if pilot.get_stats()["mode"] == "onback": break
	pilot.takeoff_or_land()
	for _i in 30: pilot.step(0.05, Vector2.ZERO)
	for _i in 4000:
		pilot.step(0.05, Vector2(0, -1) if pilot.get_stats()["mode"] == "flying" else Vector2.ZERO)
		if pilot.get_stats()["mode"] == "onback": break
	pilot._die()
	await create_timer(1.0).timeout
	await save("1_dead.png")
	await create_timer(4.0).timeout
	await save("2_pulling_up.png")
	await create_timer(4.5).timeout
	await save("3_ending_card.png")
	quit(0)
