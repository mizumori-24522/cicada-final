extends SceneTree
const PREFLIGHT = preload("res://observation/expansion/asset_preflight.gd")
const LOADER = preload("res://observation/expansion/loading_observation.gd")
const STRESS = preload("res://observation/expansion/stress_observation.gd")
var checks: Dictionary = {}

func _initialize() -> void:
	create_timer(90).timeout.connect(func() -> void: quit(2))
	run.call_deferred()

func check(key: String, passed: bool) -> void:
	checks[key] = passed

func run() -> void:
	check("missing_path_named", PREFLIGHT.missing_files(["res://models/no-such-insect.glb"])[0].contains("no-such-insect.glb"))
	check("real_files_present", PREFLIGHT.missing_files(PREFLIGHT.REQUIRED_FILES).is_empty())
	var empty := Node3D.new()
	var empty_errors: Array[String] = PREFLIGHT.model_errors(empty)
	check("missing_skeleton_named", str(empty_errors).contains("Skeleton3D"))
	check("missing_player_named", str(empty_errors).contains("AnimationPlayer"))
	empty.free()
	var synthetic := Node3D.new()
	var bones := Skeleton3D.new()
	synthetic.add_child(bones)
	var player := AnimationPlayer.new()
	synthetic.add_child(player)
	var missing_errors: Array[String] = PREFLIGHT.model_errors(synthetic)
	check("missing_root_named", str(missing_errors).contains("Root"))
	check("all_actions_named", missing_errors.size() == 8 and str(missing_errors).contains("Dead") and str(missing_errors).contains("Idle"))
	synthetic.free()
	var packed := load("res://models/aburazemi.glb") as PackedScene
	var model := packed.instantiate()
	check("real_model_passes", PREFLIGHT.model_errors(model).is_empty())
	model.free()
	var loader := LOADER.new()
	loader.auto_start = false
	loader.target_scene = "res://no-such-stage.tscn"
	root.add_child(loader)
	loader.begin()
	check("loader_shows_error", loader.state == "failed" and loader._label.text.contains("no-such-stage.tscn"))
	check("retry_and_fallback_visible", loader._retry.visible and loader._fallback.visible)
	loader.queue_free()
	await process_frame
	# _readyが複数フレーム待つ場面でも、入口は完了/失敗まで残る。
	var probe_script := load("res://observation/expansion/loading_probe.gd") as Script
	for fail in [false, true]:
		var probe := Node3D.new()
		probe.set_script(probe_script)
		probe.set("fail_after_ready", fail)
		var probe_scene := PackedScene.new()
		probe_scene.pack(probe)
		probe.free()
		var gate := LOADER.new()
		gate.auto_start = false
		root.add_child(gate)
		gate.state = "constructing"
		gate._enter_scene(probe_scene)
		await process_frame
		check("gate_kept_while_assembling_" + str(fail), is_instance_valid(gate))
		for _i in 9: await process_frame
		if fail:
			check("late_error_shown_by_name", is_instance_valid(gate) and gate.state == "failed" and gate._label.text.contains("花の配置"))
			gate.queue_free()
		else:
			check("gate_removed_when_ready", not is_instance_valid(gate) and current_scene != null and current_scene.get("expansion_ready") == true)
			current_scene.queue_free()
			current_scene = null
		await process_frame
	var stress := STRESS.new()
	root.add_child(stress)
	var baseline: Dictionary = stress.configuration()
	check("baseline_one_cicada", baseline.cicadas == 1)
	check("baseline_36m", baseline.terrain_area_m2 == 1296)
	var shared: Array = stress._cicadas[0].find_children("*", "MeshInstance3D", true, false)
	var mesh := (shared[0] as MeshInstance3D).mesh
	var camera_position: Vector3 = stress._camera.position
	stress.configure(true)
	var large: Dictionary = stress.configuration()
	check("large_20_cicadas", large.cicadas == 20)
	check("four_times_area", large.terrain_area_m2 == baseline.terrain_area_m2 * 4)
	check("fixed_camera", stress._camera.position == camera_position)
	var meshes := stress._cicadas[1].find_children("*", "MeshInstance3D", true, false)
	check("shares_mesh_resource", (meshes[0] as MeshInstance3D).mesh == mesh)
	stress.set_lod(true)
	check("lod_reduces_far_grass", stress._grass.multimesh.visible_instance_count < 8000 and stress._grass.multimesh.visible_instance_count > stress._grass_near_count)
	var near_kept := 0
	for i in stress._grass.multimesh.visible_instance_count:
		# headlessのdummy rendererはMultiMeshのget_instance_transformが恒等行列を返す。
		var p: Vector3 = stress._grass_ordered[i].origin
		if Vector2(p.x - camera_position.x, p.z - camera_position.z).length() <= 18.0: near_kept += 1
	check("lod_keeps_all_near_grass", near_kept == stress._grass_near_count)
	check("lod_geometry_range", (meshes[0] as GeometryInstance3D).visibility_range_end == 12.0)
	stress.set_lod(false)
	check("lod_restores_grass", stress._grass.multimesh.visible_instance_count == -1)
	stress.set_render_scale(0.5)
	check("viewport_scale_applied", is_equal_approx(stress.get_viewport().scaling_3d_scale, 0.5))
	stress.set_fog(true)
	check("fog_applied", stress._environment.fog_enabled)
	stress.set_fog(false)
	check("fog_reversible", not stress._environment.fog_enabled)
	var summary: Dictionary = STRESS.summarize([1.0, 2.0, 3.0, 4.0, 10.0])
	check("summary_math", is_equal_approx(summary.mean, 4.0) and summary.p95 == 10.0)
	stress.report_path = "/tmp/semifinal-stage51-checks.json"
	stress.start_measurement(0.1)
	check("measurement_locks_controls", stress._controls[0].disabled)
	stress._time = 0
	for _i in 8: stress._process(0.02)
	check("measurement_saved", FileAccess.file_exists(stress.report_path) and stress.samples.size() == 1)
	var report: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(stress.report_path))
	check("headless_label", report.samples[0].headless_not_gpu_benchmark)
	check("cpu_and_frame_separate", report.samples[0].has("cpu_process_ms") and report.samples[0].has("frame_ms"))
	check("measurement_unlocks_controls", not stress._controls[0].disabled)
	stress.set_render_scale(1.0)
	stress.queue_free()
	await process_frame
	var failed: Array = checks.keys().filter(func(key: String) -> bool: return not checks[key])
	print("LOADING_STRESS_CHECKS " + JSON.stringify({"count": checks.size(), "failed": failed}))
	quit(0 if failed.is_empty() else 1)
