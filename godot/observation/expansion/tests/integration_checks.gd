extends SceneTree
var checks := {}
var notes := {}
func _initialize() -> void:
	create_timer(120).timeout.connect(func() -> void: push_error("integration timeout"); quit(1))
	run.call_deferred()
func run() -> void:
	var scene: Node3D = load("res://observation/riverside_v051.tscn").instantiate()
	scene._automated = true
	scene._preferences_path = "/tmp/cicada-expansion-integration.cfg"
	scene.landmark_path = "/tmp/cicada-expansion-landmarks.json"
	root.add_child(scene)
	while not scene.expansion_ready and scene._errors.is_empty(): await process_frame
	checks.ready = scene._errors.is_empty()
	notes.errors = scene._errors
	if not checks.ready: finish(); return
	scene._capture_driving = true
	scene._start_observing()
	scene._set_paused(true)
	for id in ["natural", "moss", "rain", "residential", "park"]:
		checks["landscape_" + id] = scene.set_landscape(id)
		notes[id] = scene.additions.get_stats()
		scene._view_landscape()
		checks["camera_" + id] = scene._camera.global_position.is_finite()
	for id in ["open", "hills", "grove"]: checks["vista_" + id] = scene.set_vista(id)
	for id in ["spring", "autumn", "winter", "summer"]: checks["season_" + id] = scene.set_season(id)
	checks.winter_then_faceted = scene.set_season("winter") and scene.set_style("faceted")
	checks.return_original = scene.set_style("original") and scene.set_season("summer")
	checks.invalid_presets_rejected = not scene.set_season("invalid") and not scene.set_vista("invalid") and not scene.set_landscape("invalid") and not scene.set_style("invalid")
	var body: Transform3D = scene._cicada.global_transform
	checks.landmark_visit = scene.visit_landmark("ひまわり")
	checks.named_view_camera_only = scene._cicada.global_transform.is_equal_approx(body)
	scene._set_paused(false)
	scene._set_pilot_enabled(true)
	checks.pilot_enabled = scene._pilot.enabled
	checks.landmark_blocked_during_pilot = not scene.visit_landmark("川辺")
	scene._set_pilot_enabled(false)
	scene.reset_expansion()
	checks.reset_choices = scene.additions.get_stats().get("variant") == "natural" and scene.seasons.preset == "summer" and scene.style.preset == "original" and scene.vista.preset == "open"
	checks.original_model_actions = scene._player.has_animation("Dead") and scene._player.has_animation("Fly")
	scene._set_paused(false)
	scene._set_pilot_enabled(true)
	scene._pilot._die()
	scene._ending_start()
	scene._ending_step(9.0)
	checks.ending_still_shown = scene.ending_card_shown and scene._ending_card.visible
	scene._ending_again()
	checks.ending_restart_works = not scene.ending_active and scene._pilot.enabled and scene._pilot.get_stats()["mode"] != "dead"
	scene._set_pilot_enabled(false)
	checks.no_scene_errors = scene._errors.is_empty()
	scene.queue_free()
	await process_frame
	finish()
func finish() -> void:
	var failed: Array = checks.keys().filter(func(key): return not checks[key])
	print("EXPANSION_INTEGRATION " + JSON.stringify({"count": checks.size(), "failed": failed, "notes": notes}))
	quit(0 if failed.is_empty() else 1)
