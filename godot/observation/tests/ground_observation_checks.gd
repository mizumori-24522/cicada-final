extends SceneTree
## 材質の比較が元資源・足場・観察状態を変えないことを実シーンで確認する。
var checks: Dictionary = {}
var summary: Dictionary = {}
var test_path := "/tmp/semifinal-ground-check-%d.cfg" % OS.get_process_id()

func _initialize() -> void:
	create_timer(15.0).timeout.connect(func() -> void: push_error("Ground test timeout"); quit(1))
	run.call_deferred()

func run() -> void:
	var prior := load("res://observation/wood_observation.tscn").instantiate() as Node3D
	prior._automated = true
	prior._preferences_path = test_path
	root.add_child(prior)
	if not await wait_ready(prior, "_wood_parts"):
		check("v008_ready", false); finish(); return
	var perches: Dictionary = prior._perches.duplicate(true)
	var grass: Dictionary = prior._grass.get_stats()
	var previous_source := source_materials(prior)
	prior.free()
	await physics_frame
	await physics_frame
	var scene := load("res://observation/ground_observation.tscn").instantiate() as Node3D
	scene._automated = true
	scene._preferences_path = test_path
	root.add_child(scene)
	if not await wait_ready(scene, "_ground_material"):
		check("v009_ready", false); finish(); return
	check("no_load_errors", scene._errors.is_empty())
	check("two_ground_targets", scene._ground_entries.size() == 2)
	check("private_material", scene._ground_material != scene.GROUND_MATERIAL)
	check("texture_2048", scene._ground_material.albedo_texture.get_width() == 2048 and scene._ground_material.albedo_texture.get_height() == 2048)
	check("three_colliders", scene.find_children("ObservationPerchCollider", "StaticBody3D", true, false).size() == 3)
	for key in perches: check(key + "_perch_unchanged", scene._perches[key].is_equal_approx(perches[key]))
	var current_grass: Dictionary = scene._grass.get_stats()
	for key in ["instances", "triangles", "type_counts", "position_checksum"]:
		check("grass_" + key + "_unchanged", current_grass.get(key) == grass.get(key))
	check("raw_materials_match_v008", source_materials(scene) == previous_source)
	var max_uv_error := 0.0
	for entry in scene._ground_entries:
		var mesh: MeshInstance3D = entry["mesh"]
		var arrays: Array = mesh.mesh.surface_get_arrays(0)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
		var normal_error := 0.0
		var flipped_error := 0.0
		for i in vertices.size():
			var expected := Vector2((vertices[i].x + 18.0) / 36.0, (-vertices[i].z + 16.0) / 36.0)
			# glTF/GodotのUV原点反転を含む2方式のうち、実際のインポートUVへ照合。
			normal_error = maxf(normal_error, uv[i].distance_to(expected))
			flipped_error = maxf(flipped_error, uv[i].distance_to(Vector2(expected.x, 1.0 - expected.y)))
		max_uv_error = maxf(max_uv_error, minf(normal_error, flipped_error))
	check("ground_uv_matches_world", max_uv_error < 0.0002)
	scene._place("ground")
	scene._set_view("grass")
	scene._apply_lighting("evening")
	scene._set_paused(true)
	var body: Transform3D = scene._cicada.global_transform
	var camera: Transform3D = scene._camera.global_transform
	var wind: float = scene._grass.get_stats()["wind_time"]
	var settings: Dictionary = scene._settings_snapshot().duplicate(true)
	var original_sources := source_materials(scene)
	for mode in ["previous", "new", "previous", "new"]:
		check(mode + "_accepted_" + str(checks.size()), scene._set_ground_mode(mode))
		await physics_frame
		check(mode + "_keeps_pose_camera_clock_" + str(checks.size()), scene._cicada.global_transform.is_equal_approx(body) and scene._camera.global_transform.is_equal_approx(camera) and is_equal_approx(float(scene._grass.get_stats()["wind_time"]), wind))
		check(mode + "_keeps_light_pause_settings_" + str(checks.size()), scene._paused and scene._lighting == "evening" and scene._settings_snapshot() == settings)
		check(mode + "_keeps_source_materials_" + str(checks.size()), source_materials(scene) == original_sources)
		for index in scene._ground_entries.size():
			var entry: Dictionary = scene._ground_entries[index]
			check(mode + "_override_" + str(index) + "_" + str(checks.size()), entry["mesh"].material_override == (scene._ground_material if mode == "new" else entry["previous_override"]))
	check("unknown_mode_rejected", not scene._set_ground_mode("bad"))
	check("unknown_mode_keeps_selection", scene._ground_mode == "new" and scene._ground_choice.selected == 0)
	scene._ground_choice.item_selected.emit(1)
	check("selector_changes_ground", scene._ground_mode == "previous")
	scene._ground_choice.item_selected.emit(0)
	for variant in ["new", "legacy"]:
		scene._apply_environment_variant(variant)
		check(variant + "_wood_variant_keeps_new_ground", scene._ground_entries.all(func(entry: Dictionary) -> bool: return entry["mesh"].material_override == scene._ground_material))
	check("switch_keeps_perches", scene._perches == perches)
	scene._set_paused(false)
	scene._save_bookmark(0)
	var bookmarks: Array = scene._bookmarks.duplicate(true)
	scene._set_ground_mode("previous")
	scene._apply_grass_mode("tall")
	scene._set_paused(true)
	scene._reset_observation()
	check("reset_new_ground_and_selector", scene._ground_mode == "new" and scene._ground_choice.selected == 0)
	check("reset_noon_mixed_new_wood", scene._lighting == "noon" and scene._grass_mode == "mixed" and scene._environment_variant == "new")
	check("reset_keeps_bookmark", scene._bookmarks == bookmarks)
	check("reset_resumes_idle", not scene._paused and scene._motion.get_status()["action"] == "Idle")
	check("settings_have_no_ground_choice", not scene._settings_snapshot().has("ground_mode"))
	check("audio_not_added", scene.find_children("*", "AudioStreamPlayer3D", true, false).is_empty())
	summary = {"max_uv_error": max_uv_error, "ground_triangles": 20000, "grass_instances": current_grass["instances"], "perches_match_v008": scene._perches == perches}
	scene._save_preferences()
	scene.free()
	DirAccess.remove_absolute(test_path)
	finish()

func source_materials(scene: Node3D) -> Dictionary:
	var result := {}
	for base in [scene._environment, scene._legacy_base]:
		for node in base.find_children("MeadowGround", "MeshInstance3D", true, false):
			for surface in node.mesh.get_surface_count():
				var material: Material = node.mesh.surface_get_material(surface)
				# シーンを解放して再読込するとinstance_idは変わるため、元資源の内容を照合。
				result[str(base.name) + "/" + str(node.name) + "/" + str(surface)] = {
					"material_path": material.resource_path, "texture_path": material.albedo_texture.resource_path,
					"color": material.albedo_color, "roughness": material.roughness, "normal": material.normal_enabled}
	return result

func wait_ready(scene: Node3D, field: String) -> bool:
	var start := Time.get_ticks_msec()
	while not is_instance_valid(scene.get(field)):
		if not scene._errors.is_empty() or Time.get_ticks_msec() - start > 10000: return false
		await physics_frame
	return true

func check(name: String, passed: bool) -> void:
	checks[name] = passed

func finish() -> void:
	var failed: Array = checks.keys().filter(func(key: String) -> bool: return not checks[key])
	print("GROUND_SCENE_CHECKS " + JSON.stringify({"count": checks.size(), "failed": failed, "checks": checks, "summary": summary}))
	quit(0 if failed.is_empty() else 1)
