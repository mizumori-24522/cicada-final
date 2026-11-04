extends SceneTree
var out := ""
func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0] if args.size() else "/tmp/cicada-expansion"
	DirAccess.make_dir_recursive_absolute(out)
	create_timer(150).timeout.connect(func() -> void: push_error("capture timeout"); quit(1))
	run.call_deferred()
func save_frame(label: String) -> void:
	for i in 15: await process_frame
	await RenderingServer.frame_post_draw
	var result := root.get_texture().get_image().save_png(out.path_join(label + ".png"))
	print("CAPTURE " + label + " " + str(result))
func run() -> void:
	var scene: Node3D = load("res://observation/riverside_v051.tscn").instantiate()
	scene._automated = true
	scene._preferences_path = "/tmp/cicada-expansion-capture.cfg"
	scene.landmark_path = "/tmp/cicada-expansion-capture-landmarks.json"
	root.add_child(scene)
	while not scene.expansion_ready and scene._errors.is_empty(): await process_frame
	if not scene._errors.is_empty(): print(scene._errors); quit(1); return
	scene._capture_driving = true
	scene._start_observing()
	scene._set_paused(true)
	scene._toggle_details()
	scene._sections.current_tab = 0
	await save_frame("01_ui")
	scene._toggle_ui()
	for id in ["moss", "rain", "residential", "park"]:
		if id != "moss": scene._place("stump")
		scene.set_landscape(id)
		scene._view_landscape()
		await save_frame("02_" + id)
	scene.set_landscape("natural")
	scene._set_view("river_overview")
	for id in ["open", "hills", "grove"]:
		scene.set_vista(id)
		await save_frame("03_vista_" + id)
	scene.set_vista("open")
	scene._set_view("overview")
	for id in ["summer", "spring", "autumn", "winter"]:
		scene.set_season(id)
		await save_frame("04_season_" + id)
	scene.set_season("summer")
	scene._set_view("closeup")
	for id in ["original", "faceted"]:
		scene.set_style(id)
		await save_frame("05_style_" + id)
	scene.reset_expansion()
	scene._toggle_ui()
	scene._sections.current_tab = 1
	scene.visit_landmark("川辺")
	await save_frame("06_landmarks")
	print("CAPTURE_COMPLETE")
	quit(0)
