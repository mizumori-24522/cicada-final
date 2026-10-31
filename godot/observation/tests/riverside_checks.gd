extends SceneTree
## 川を最新の観察へ接続した時の、実地形・既存体験・操作試作の共存を確認する。
## 実画像・速度・実ウィンドウの最小化は別の描画確認で扱う。
const PROFILE = preload("res://observation/river_profile_v002.gd")
const BUDGET = preload("res://observation/idle_render_budget.gd")
var checks: Dictionary = {}
var base := "/tmp/semifinal-riverside-checks-%d" % OS.get_process_id()
var original_cap := 0

func _initialize() -> void:
	original_cap = Engine.max_fps
	create_timer(90).timeout.connect(func() -> void: push_error("riverside checks timeout"); quit(1))
	run.call_deferred()

func check(key: String, passed: bool) -> void:
	checks[key] = passed

func settle() -> void:
	await physics_frame
	await physics_frame

func ready_scene(stage: int) -> Node3D:
	var scene := load("res://observation/riverside_v%03d.tscn" % stage).instantiate() as Node3D
	scene._automated = true
	scene._preferences_path = base.path_join("settings-%d.cfg" % stage)
	root.add_child(scene)
	while not scene._combined_ready and scene._errors.is_empty(): await physics_frame
	await settle()
	# 初期化後の岸足場レイが完了するまで待ち、待機中の関数を解放しない。
	await settle()
	await process_frame
	# 読み込み後の保存先を試験専用に切り替え、利用者の記録は変更しない。
	if scene._errors.is_empty():
		scene._capture_driving = true
		scene._photos_dir = base.path_join("photos")
		scene._journal.path = base.path_join("journal-%d.json" % stage)
		scene._journal.entries.clear()
		scene._refresh_history()
		scene._keepsake.path = base.path_join("keepsake-%d.json" % stage)
		scene._keepsake.load_selection()
		scene._refresh_keepsake()
	return scene

func ground_ray(scene: Node3D, point: Vector3) -> Dictionary:
	return scene._perch_setup._ray(Vector3(point.x, 4, point.z), Vector3(point.x, -3, point.z))

func samples_match(scene: Node3D, version: int) -> bool:
	var manifest: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://models/environment/river/river_manifest_v%03d.json" % version))
	if not manifest is Dictionary or not manifest.get("samples") is Array: return false
	for sample in manifest["samples"]:
		var hit := ground_ray(scene, Vector3(float(sample["center_x"]), 0, float(sample["z"])))
		if hit.is_empty() or absf(float(hit["position"].y) - float(sample["bed_y"])) > 0.01: return false
	return not manifest["samples"].is_empty()

func key(code: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = true
	return event

func run() -> void:
	DirAccess.make_dir_recursive_absolute(base.path_join("photos"))
	var scene := await ready_scene(35)
	check("ready_without_errors", scene._errors.is_empty() and scene._combined_ready)
	if not scene._errors.is_empty(): scene.free(); finish(); return
	check("title_pauses_world", scene._cover.visible and scene._presentation_mode == "title" and scene._paused and not scene._player.active)
	scene._set_pilot_enabled(true)
	check("title_blocks_pilot", not scene._pilot.enabled and not scene._pilot_check.button_pressed)
	check("latest_environment_details_retained", is_instance_valid(scene._ground_details) and is_instance_valid(scene._exuvia) and scene._sun_path_ready)
	check("cicada_33_bones", scene._skeleton.get_bone_count() == 33)
	check("seven_actions_retained", scene.STATES.all(func(state: Array) -> bool: return scene._player.has_animation(state[0])))
	check("record_tab_stays_at_two", scene._sections.get_child(2) == scene._journal_box and scene._sections.get_child(3).name == "川")
	var river: Node3D = scene._river_world
	check("latest_river_visible", river.version == 1 and river.variants.size() == 2 and river.variants[1].visible and not river.variants[0].visible and not river._old_ground.visible)
	check("only_current_ground_collides", river._old_shapes.all(func(shape: Node) -> bool: return shape.disabled) and river.collisions[0].disabled and not river.collisions[1].disabled)
	check("v002_bed_matches_exported_samples", samples_match(scene, 2))
	var outside := ground_ray(scene, Vector3(0, 0, .8))
	check("original_cicada_ground_unchanged", not outside.is_empty() and absf(float(outside["position"].y) + .0082821846) < .0005)
	var middle := Vector3(PROFILE.center(0), 0, 0)
	check("water_sets_safe_camera_floor", absf(river.floor_height(middle) - PROFILE.water_height(0)) < .001)
	var eye: Vector3 = scene._perch_setup.constrain_camera(Vector3(middle.x, -1, middle.z), middle)
	check("carved_camera_floor_replaces_old_flat_floor", eye.y < 0 and absf(eye.y - (PROFILE.water_height(0) + .05)) < .001)
	scene._start_observing()
	scene._set_river_enabled(false)
	await settle()
	check("off_restores_original_visible_ground", river._old_ground.is_visible_in_tree() and river.variants.all(func(item: Node3D) -> bool: return not item.visible))
	check("off_restores_original_collision", river._old_shapes.all(func(shape: Node) -> bool: return not shape.disabled) and river.collisions.all(func(shape: CollisionShape3D) -> bool: return shape.disabled))
	var restored := ground_ray(scene, middle)
	check("off_restores_uncarved_surface", not restored.is_empty() and restored["position"].y > -.16)
	check("off_allows_original_material_comparison", not scene._variant_choice.disabled and not scene._ground_choice.disabled)
	scene._set_river_enabled(true)
	await settle()
	check("river_disables_incompatible_ground_comparison", scene._variant_choice.disabled and scene._ground_choice.disabled and scene._environment_variant == "new")
	scene._set_river_version(0)
	await settle()
	check("v001_selects_matching_collision", river.variants[0].visible and not river.collisions[0].disabled and river.collisions[1].disabled)
	check("v001_bed_matches_exported_samples", samples_match(scene, 1))
	check("invalid_version_keeps_current_surface", not river.set_version(-1) and not river.set_version(2) and river.version == 0)
	scene._set_river_version(1)
	await settle()
	scene._set_paused(true)
	var clock: float = river.flow_time
	await create_timer(.1).timeout
	check("pause_freezes_water_clock", is_equal_approx(clock, river.flow_time))
	scene._set_paused(false)
	await create_timer(.1).timeout
	check("resume_advances_water_clock", river.flow_time > clock)
	river.flow_enabled = false
	clock = river.flow_time
	await create_timer(.1).timeout
	check("water_toggle_freezes_only_water", is_equal_approx(clock, river.flow_time) and not scene._paused)
	river.flow_enabled = true
	scene._set_river_enabled(false)
	clock = river.flow_time
	await create_timer(.1).timeout
	check("hidden_water_clock_stays", is_equal_approx(clock, river.flow_time))
	scene._set_river_enabled(true)
	scene._set_paused(true)
	scene._set_capture_time(7.5, .5)
	scene._gust.apply_clock()
	river._process(0)
	var wind: ShaderMaterial = river.bank_material
	check("bank_grass_shares_wind_clock", is_equal_approx(float(wind.get_shader_parameter("wind_time")), float(scene._grass.get_stats()["wind_time"])))
	check("bank_grass_receives_gust_not_saved_baseline", float(wind.get_shader_parameter("wind_strength")) > .5 and is_equal_approx(float(wind.get_shader_parameter("wind_strength")), float(scene._gust.get_stats()["effective_strength"])))
	var phase: float = float(wind.get_shader_parameter("wind_time"))
	await create_timer(.1).timeout
	check("pause_keeps_water_and_bank_grass_phase", is_equal_approx(clock, river.flow_time) and is_equal_approx(phase, float(wind.get_shader_parameter("wind_time"))))
	await scene._view_river_cicada()
	var bank: Transform3D = scene._motion._perches.get("river_bank", Transform3D.IDENTITY)
	var hit := ground_ray(scene, bank.origin)
	check("river_cicada_uses_physical_bank", scene._view_name == "river_cicada" and scene._motion.get_status()["perch"] == "river_bank" and not hit.is_empty() and bank.origin.distance_to(hit["position"]) < .020 and not river.contains_water(bank.origin))
	scene._set_river_enabled(false)
	check("hiding_occupied_bank_returns_to_stump", scene._motion.get_status()["perch"] == "stump")
	scene._set_river_enabled(true)
	await scene._view_river_cicada()
	scene._set_river_version(0)
	check("changing_occupied_bank_returns_to_stump", scene._motion.get_status()["perch"] == "stump")
	scene._set_river_version(1)
	await settle()
	scene._motion.place("stump")
	var original: Transform3D = scene._cicada.global_transform
	scene._living_enabled = true
	scene._contact.active = true
	scene._set_pilot_enabled(true)
	check("pilot_owns_body_and_existing_animation", scene._pilot.enabled and not scene._motion.is_processing() and not scene._contact.active and not scene._living_enabled and scene._player.current_animation == "Idle")
	scene._unhandled_input(key(KEY_D))
	check("pilot_d_does_not_drop_or_exit", scene._pilot.enabled and scene._pilot.get_stats()["mode"] == "ground" and not scene._motion.is_active())
	scene._set_paused(true)
	var pilot_position: Vector3 = scene._cicada.global_position
	scene._pilot.step(.1, Vector2.RIGHT)
	await settle()
	check("pause_freezes_both_controllers", scene._cicada.global_position.is_equal_approx(pilot_position) and not scene._motion.is_processing() and not scene._player.active)
	scene._set_paused(false)
	check("resume_does_not_wake_legacy_controller", scene._pilot.enabled and not scene._motion.is_processing() and scene._player.active)
	scene._set_paused(true)
	scene._set_pilot_enabled(false)
	check("pilot_exit_restores_pose_contact_and_pause", scene._cicada.global_transform.is_equal_approx(original) and scene._contact.active and scene._living_enabled and scene._paused and not scene._motion.is_processing())
	scene._set_paused(false)
	scene._set_pilot_enabled(true)
	scene._unhandled_input(key(KEY_F))
	check("legacy_f_route_releases_pilot_before_flying", not scene._pilot.enabled and scene._motion.is_active())
	scene._motion.place("stump")
	scene._set_pilot_enabled(true)
	scene._view_shell_pair()
	check("shell_pair_route_releases_pilot", not scene._pilot.enabled and scene._motion.get_status()["perch"] == "trunk" and scene._view_name == "shell_and_cicada")
	scene._set_pilot_enabled(true)
	scene._toggle_watch()
	scene._set_pilot_enabled(true)
	check("watch_and_pilot_do_not_run_together", scene._watch_running and not scene._pilot.enabled)
	scene._advance_watch(180)
	check("watch_keeps_latest_ending_flow", scene._presentation_mode == "ending" and scene._cover.visible and scene._paused and not scene._watch_running)
	scene._start_observing()
	scene._set_tree_count(3)
	scene._select_tree(1)
	scene._place_selected_tree()
	scene._set_pilot_enabled(true)
	scene._pilot.takeoff_or_land()
	# 回帰：以前は旧controllerの足場名が残り、操作中に切り株へ瞬間移動した。
	scene._set_tree_count(1)
	check("hiding_saved_extra_tree_releases_pilot", not scene._pilot.enabled and scene._motion.get_status()["perch"] == "stump" and not scene._motion.is_active())
	scene._set_pilot_enabled(false)
	scene._set_tree_count(3)
	scene._motion.place("stump")
	scene._set_pilot_enabled(true)
	scene._pilot.takeoff_or_land()
	var context: Dictionary = scene._journal_context()
	check("pilot_journal_records_actual_mode", context.get("perch") == "player_trial" and context.get("action") == "Fly" and context.get("river") == "v002")
	scene._set_pilot_enabled(false)
	var photo := base.path_join("photos/river-test.png")
	var image := Image.create(32, 24, false, Image.FORMAT_RGBA8)
	image.fill(Color(.1, .3, .2))
	image.save_png(photo)
	scene._journal.add("川辺の一枚", photo, scene._journal_context())
	scene._refresh_history()
	check("river_photo_can_be_chosen_as_keepsake", scene._choose_keepsake() and scene._keepsake_image.texture != null)
	scene._finish_visit()
	check("ending_shows_chosen_photo_and_pauses", scene._presentation_mode == "ending" and scene._cover_image.texture != null and scene._cover_image.visible and scene._paused)
	check("render_budget_states_reduce_background_work", BUDGET.target_cap(true, false) == 60 and BUDGET.target_cap(false, false) == 12 and BUDGET.target_cap(false, true) == 12 and BUDGET.target_cap(true, true) == 12)
	check("headless_does_not_install_frame_cap", not scene._render_budget.enabled and Engine.max_fps == original_cap)
	check("no_audio_connected", scene.find_children("*", "AudioStreamPlayer3D", true, false).is_empty() and scene.find_children("*", "AudioStreamPlayer", true, false).is_empty())
	check("no_scene_errors_at_end", scene._errors.is_empty())
	await settle()
	scene.queue_free()
	await process_frame
	# 各段階を単独で開けることと、形／水深／岸草の追加順を確認する。
	for stage in [31, 32, 33, 34]:
		var previous := await ready_scene(stage)
		check("v%03d_standalone_latest_presentation" % stage, previous._errors.is_empty() and is_instance_valid(previous._cover) and is_instance_valid(previous._ground_details) and is_instance_valid(previous._exuvia))
		if not previous._errors.is_empty(): previous.free(); continue
		var landscape: Node3D = previous._river_world
		check("v%03d_geometry_progression" % stage, landscape.variants.size() == (1 if stage == 31 else 2) and landscape.version == (0 if stage == 31 else 1))
		var water: ShaderMaterial = landscape.waters[landscape.version]
		var expected := "res://observation/river_water_v002.gdshader" if stage >= 33 else "res://observation/river_water.gdshader"
		check("v%03d_surface_progression" % stage, water.shader.resource_path == expected and is_instance_valid(landscape.bank_material) == (stage >= 34))
		previous.queue_free()
		await process_frame
	await settle()
	finish()

func finish() -> void:
	var failed: Array = checks.keys().filter(func(name: String) -> bool: return not checks[name])
	print("RIVERSIDE_CHECKS " + JSON.stringify({"count": checks.size(), "checks": checks, "failed": failed, "artifacts": base}))
	quit(0 if failed.is_empty() else 1)
