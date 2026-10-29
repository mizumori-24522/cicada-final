extends SceneTree
const DETAIL = preload("res://observation/shadow_detail.gd")
var checks := {}
var summary := {}
var settings_path := "/tmp/semifinal-shadow-detail-%d.cfg" % OS.get_process_id()
func _initialize() -> void:
	create_timer(40).timeout.connect(func() -> void: push_error("shadow test timeout"); quit(1))
	run.call_deferred()
func run() -> void:
	var sun := DirectionalLight3D.new()
	sun.directional_shadow_max_distance = 65.0
	sun.shadow_bias = 0.05; sun.shadow_normal_bias = 1.0
	var original := light_values(sun)
	var detail := DETAIL.new()
	check("null_light_rejected", not detail.configure(null))
	check("configured", detail.configure(sun))
	check("unknown_mode_rejected", not detail.set_mode("unknown"))
	check("nonfinite_rejected", not detail.apply_distance(NAN) and not detail.apply_distance(INF) and not detail.apply_distance(-0.01))
	var last_split := 0.0
	for distance in [0.08, 0.75, 0.76, 1.0, 2.0, 4.0, 7.99, 8.0, 38.0, 80.0]:
		detail.apply_distance(distance)
		var stats: Dictionary = detail.get_stats()
		check("distance_%s_ordered" % distance, sun.directional_shadow_split_1 > 0 and sun.directional_shadow_split_1 < sun.directional_shadow_split_2 and sun.directional_shadow_split_2 < sun.directional_shadow_split_3 and sun.directional_shadow_split_3 < 1)
		check("distance_%s_retains_scene" % distance, is_equal_approx(sun.directional_shadow_max_distance, 65.0) and sun.directional_shadow_split_1 >= last_split - 0.000001)
		last_split = sun.directional_shadow_split_1
	check("wide_matches_previous", light_values(sun) == original)
	detail.apply_distance(0.4)
	check("closeup_one_metre_split", is_equal_approx(float(detail.get_stats()["first_split_m"]), 1.0))
	detail.apply_distance(0.75); var boundary_a := sun.directional_shadow_split_1
	detail.apply_distance(0.751); var boundary_b := sun.directional_shadow_split_1
	check("no_near_threshold_jump", absf(boundary_a - boundary_b) < 0.00001)
	detail.apply_distance(7.999); boundary_a = sun.directional_shadow_split_1
	detail.apply_distance(8.0); boundary_b = sun.directional_shadow_split_1
	check("no_wide_threshold_jump", absf(boundary_a - boundary_b) < 0.00001)
	detail.set_mode("previous"); detail.apply_distance(0.4)
	check("previous_exactly_restored", light_values(sun) == original)
	detail.set_mode("tuned")
	check("mode_reuses_distance", is_equal_approx(float(detail.get_stats()["first_split_m"]), 1.0))
	sun.free()
	var scene := load("res://observation/shadow_observation.tscn").instantiate() as Node3D
	scene._automated = true; scene._preferences_path = settings_path; root.add_child(scene)
	while not is_instance_valid(scene._shadow_detail):
		if not scene._errors.is_empty(): check("scene_ready", false); finish(); return
		await physics_frame
	check("scene_no_errors", scene._errors.is_empty())
	scene._set_paused(true); scene._set_capture_time(1.25, 0.7)
	var body: Transform3D = scene._cicada.global_transform
	var perches: Dictionary = scene._perches.duplicate(true)
	var wood := scene._tree_game.get_node("TreeWoodGame") as MeshInstance3D
	var wood_mesh := wood.mesh
	for light in ["evening", "noon"]:
		for mode in ["previous", "tuned"]:
			scene._set_shadow_mode(mode); scene._apply_lighting(light)
			check(light + "_" + mode + "_ui_sync", scene._shadow_toggle.button_pressed == (mode == "tuned"))
			check(light + "_" + mode + "_persists_light", scene._shadow_detail.get_stats()["mode"] == mode)
			check(light + "_" + mode + "_clock_frozen", is_equal_approx(float(scene._tree_wind.get_stats()["wind_time"]), 1.25))
			check(light + "_" + mode + "_world_unchanged", scene._cicada.global_transform.is_equal_approx(body) and scene._perches == perches and wood.mesh == wood_mesh)
	scene._motion.place("stump"); scene._set_view("closeup"); await process_frame; await process_frame
	check("actual_closeup_split", float(scene._shadow_detail.get_stats()["first_split_m"]) < 1.01)
	# 衝突回避でカメラが手前へ寄った場合も、設定距離より実距離を優先する。
	scene._distance=6.0
	scene._shadow_detail.apply_distance(scene._shadow_distance())
	check("constrained_camera_uses_actual_distance",float(scene._shadow_detail.get_stats()["first_split_m"])<1.01)
	scene._set_view("overview"); await process_frame; await process_frame
	check("actual_overview_split", is_equal_approx(float(scene._shadow_detail.get_stats()["first_split_m"]), 6.5))
	check("three_colliders", scene._perch_setup.get_info()["collision_count"] == 3)
	scene._set_shadow_mode("previous"); scene._reset_observation()
	check("reset_tuned_noon", scene._shadow_detail.get_stats()["mode"] == "tuned" and scene._lighting == "noon")
	check("settings_schema_unchanged", not scene._settings_snapshot().has("shadow_detail"))
	check("scene_errors_still_empty", scene._errors.is_empty())
	summary = scene._shadow_detail.get_stats()
	scene._save_preferences(); scene.free(); DirAccess.remove_absolute(settings_path); finish()
func light_values(light: DirectionalLight3D) -> Dictionary:
	return {"range": light.directional_shadow_max_distance, "split1": light.directional_shadow_split_1, "split2": light.directional_shadow_split_2, "split3": light.directional_shadow_split_3, "bias": light.shadow_bias, "normal_bias": light.shadow_normal_bias}
func check(key: String, passed: bool) -> void: checks[key] = passed
func finish() -> void:
	var failed: Array = checks.keys().filter(func(key: String) -> bool: return not checks[key])
	print("SHADOW_DETAIL_CHECKS " + JSON.stringify({"count": checks.size(), "failed": failed, "checks": checks, "summary": summary}))
	quit(0 if failed.is_empty() else 1)
