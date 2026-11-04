extends SceneTree
const VISTA = preload("res://observation/expansion/vista_presets.gd")
const STYLE = preload("res://observation/expansion/style_presets.gd")
const SEASON = preload("res://observation/expansion/season_presets.gd")
var checks: Dictionary = {}
func _init() -> void: run.call_deferred()
func check(id: String, passed: bool) -> void:
	checks[id] = passed
	print(("PASS " if passed else "FAIL ") + id)
func run() -> void:
	var scene: Node3D = load("res://observation/riverside_v041.tscn").instantiate()
	root.add_child(scene)
	for i in 40: await process_frame
	check("existing_scene_ready", scene.get("_errors").is_empty())
	var foreground: Transform3D = scene.get("_cicada").global_transform
	var pilot_enabled: bool = scene.get("_pilot").enabled
	var trees: Array = scene.get("_trees")
	var modes: Array = []
	for tree in trees: modes.append(tree.leaf_detail.get_stats()["mode"])
	var flower_visible: bool = scene.get("_flowers").visible
	var flower_state: String = scene.get("_flowers").state
	var sun := scene.get_node("Sun") as DirectionalLight3D
	var original_color := sun.light_color
	var original_energy := sun.light_energy
	var vista := VISTA.new()
	scene.add_child(vista)
	check("vista_configure", vista.configure(scene))
	for id in VISTA.PRESETS: check("vista_" + id, vista.set_preset(id) and vista.preset == id)
	check("invalid_vista_rejected", not vista.set_preset("bad"))
	check("vista_no_collision", vista.find_children("*", "CollisionObject3D", true, false).is_empty())
	check("vista_no_foreground_move", scene.get("_cicada").global_transform.is_equal_approx(foreground))
	vista.set_preset("open")
	check("open_hides_geometry", not vista.get_node("hills").visible and not vista.get_node("grove").visible)
	var style := STYLE.new()
	scene.add_child(style)
	check("style_configure", style.configure(scene))
	var season := SEASON.new()
	scene.add_child(season)
	check("season_configure", season.configure(scene))
	check("four_profiles_loaded", season.profiles.size() == 4)
	check("vegetation_targets_found", season.get_stats()["targets"] > 30)
	check("wind_leaf_materials_found", season.get_stats()["leaf_materials"] >= 3)
	var leaf_item: Dictionary = season.get("_leaf_materials")[0]
	var original_shader: Shader = leaf_item["original"]
	check("style_faceted", style.set_preset("faceted") and style.get_stats()["targets"] > 50)
	check("style_real_leaf_reduction", style.get_stats()["leaf_triangles"] < style.get_stats()["near_leaf_triangles"])
	check("style_forces_simple", trees.all(func(t: Node) -> bool: return t.leaf_detail.get_stats()["mode"] == "simple"))
	for id in SEASON.PRESETS:
		check("season_" + id, season.set_preset(id) and season.preset == id)
		check("profile_safe_" + id, season.get_stats()["leaf_fraction"] >= 0.0 and season.get_stats()["leaf_fraction"] <= 1.0)
	season.set_preset("winter")
	check("winter_hides_summer_flowers", not scene.get("_flowers").visible)
	check("winter_snow_visible", season.get_stats()["snow_cover"] > 0.9)
	check("winter_fewer_leaves", season.get_stats()["leaf_fraction"] < 0.3)
	check("winter_private_wind_shader", leaf_item["material"].shader != original_shader)
	var style_target: GeometryInstance3D = style.get("_targets")[0]
	check("winter_and_style_layers", style_target.get_meta("expansion_overlays", {}).has("style"))
	style.set_preset("original")
	check("style_off_preserves_winter", season.preset == "winter")
	style.set_preset("faceted")
	season.set_preset("summer")
	check("summer_wind_shader_identity", leaf_item["material"].shader == original_shader)
	check("summer_restores_light", sun.light_color.is_equal_approx(original_color) and is_equal_approx(sun.light_energy, original_energy))
	style.set_preset("original")
	var restored := true
	for node in style.get("_targets"):
		if is_instance_valid(node) and node.has_meta("expansion_original_overlay"):
			restored = restored and node.material_overlay == node.get_meta("expansion_original_overlay")["value"]
	check("all_original_overlay_identities_restored", restored)
	check("original_restores_leaf_modes", range(trees.size()).all(func(i: int) -> bool: return trees[i].leaf_detail.get_stats()["mode"] == modes[i]))
	check("summer_restores_flowers", scene.get("_flowers").visible == flower_visible and scene.get("_flowers").state == flower_state)
	scene.call("_apply_lighting", "evening")
	var evening_color := sun.light_color
	var evening_energy := sun.light_energy
	season.set_preset("summer")
	check("summer_to_summer_preserves_evening", sun.light_color.is_equal_approx(evening_color) and is_equal_approx(sun.light_energy, evening_energy))
	season.set_preset("winter")
	season.set_preset("autumn")
	season.set_preset("summer")
	check("evening_before_winter_restored", sun.light_color.is_equal_approx(evening_color) and is_equal_approx(sun.light_energy, evening_energy))
	check("lighting_ui_still_evening", scene.get("_lighting") == "evening")
	check("invalid_season_rejected", not season.set_preset("bad") and season.preset == "summer")
	check("invalid_style_rejected", not style.set_preset("bad") and style.preset == "original")
	check("pilot_state_unchanged", scene.get("_pilot").enabled == pilot_enabled)
	check("cicada_transform_unchanged", scene.get("_cicada").global_transform.is_equal_approx(foreground))
	print(JSON.stringify({"checks": checks, "vista": vista.get_stats(), "style": style.get_stats(), "seasons": season.get_stats()}))
	var passed: bool = checks.values().all(func(v: bool) -> bool: return v)
	scene.queue_free()
	await process_frame
	quit(0 if passed else 1)
