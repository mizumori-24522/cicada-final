extends SceneTree
const DETAIL = preload("res://observation/leaf_detail.gd")
var checks := {}
var summary := {}
var settings_path := "/tmp/semifinal-leaf-check-%d.cfg" % OS.get_process_id()

func _initialize() -> void:
	create_timer(20.0).timeout.connect(func() -> void: push_error("leaf test timeout"); quit(1))
	run.call_deferred()

func run() -> void:
	var scene := load("res://observation/leaf_observation.tscn").instantiate() as Node3D
	scene._automated = true; scene._preferences_path = settings_path
	root.add_child(scene)
	while not is_instance_valid(scene._leaf_detail):
		if not scene._errors.is_empty(): check("scene_ready", false); finish(); return
		await physics_frame
	check("scene_no_errors", scene._errors.is_empty())
	var near_mesh: Mesh = scene._leaf_detail._near
	var simple_mesh: Mesh = scene._leaf_detail._simple
	var legacy_mesh_before: Mesh = scene._legacy_tree.get_node("TreeLeavesGame").mesh
	var target := MeshInstance3D.new(); target.mesh = near_mesh
	var detail := DETAIL.new()
	check("configure", detail.configure(target, simple_mesh))
	check("counts", detail.get_stats()["near_triangles"] == 165888 and detail.get_stats()["simple_triangles"] == 82944)
	for entry in [[34.9,"near"],[35.0,"simple"],[34.9,"simple"],[31.0,"simple"],[30.0,"near"]]:
		detail.update_distance(entry[0]);check("distance_"+str(entry[0])+"_"+str(checks.size()), detail.get_stats()["level"] == entry[1])
	detail.update_distance(35)
	var switches: int = detail.get_stats()["switches"]
	for i in 200: detail.update_distance(34.99 if i%2==0 else 35.01)
	check("no_boundary_flicker", detail.get_stats()["switches"] == switches)
	detail.set_mode("near");detail.update_distance(100)
	check("force_near", target.mesh == near_mesh)
	detail.set_mode("simple");detail.update_distance(1)
	check("force_simple", target.mesh == simple_mesh)
	detail.set_mode("auto")
	check("return_to_auto_near", target.mesh == near_mesh)
	detail.update_distance(100)
	check("auto_far", target.mesh == simple_mesh)
	var state: Dictionary = detail.get_stats()
	for value in [NAN,INF,-1.0]: detail.update_distance(value)
	check("bad_distances_ignored", detail.get_stats() == state)
	check("unknown_mode_rejected", not detail.set_mode("bad") and detail.get_stats() == state)
	check("invalid_config_rejected", not detail.configure(null,simple_mesh))
	target.hide();detail.update_distance(10)
	check("visibility_preserved", not target.visible and target.mesh == near_mesh)
	target.free()
	check("same_used_color_palette", palette(near_mesh) == palette(simple_mesh) and not palette(near_mesh).is_empty())
	check("both_sides_opaque", valid_materials(near_mesh) and valid_materials(simple_mesh))
	var a := near_mesh.get_aabb();var b := simple_mesh.get_aabb()
	check("canopy_bounds_within_centimetre", a.position.distance_to(b.position)<.01 and a.end.distance_to(b.end)<.01)
	scene._set_paused(true)
	var body: Transform3D = scene._cicada.global_transform
	var camera: Transform3D = scene._camera.global_transform
	var wind: float = scene._grass.get_stats()["wind_time"]
	var perches: Dictionary = scene._perches.duplicate(true)
	for mode in ["near","simple","auto"]:
		check(mode+"_mode", scene._set_leaf_mode(mode))
		await physics_frame
		check(mode+"_keeps_world", scene._cicada.global_transform.is_equal_approx(body) and scene._camera.global_transform.is_equal_approx(camera) and is_equal_approx(float(scene._grass.get_stats()["wind_time"]),wind) and scene._perches==perches)
	scene._wood_parts.set_part_enabled("leaves",false)
	scene._set_leaf_mode("simple")
	check("hidden_leaf_stays_hidden", not scene._leaf_node.visible)
	scene._wood_parts.set_part_enabled("leaves",true)
	scene._apply_environment_variant("legacy")
	check("legacy_choice_disabled", scene._leaf_choice.disabled)
	check("legacy_mesh_unchanged", (scene._legacy_tree.get_node("TreeLeavesGame") as MeshInstance3D).mesh == legacy_mesh_before)
	scene._apply_environment_variant("new")
	check("new_choice_enabled", not scene._leaf_choice.disabled)
	scene._set_leaf_mode("near")
	check("near_report", scene._report()["wood_parts"]["new"]["triangles"]==250899)
	scene._set_leaf_mode("simple")
	check("simple_report", scene._report()["wood_parts"]["new"]["triangles"]==167955)
	check("three_colliders", scene.find_children("ObservationPerchCollider","StaticBody3D",true,false).size()==3)
	check("settings_schema_unchanged", not scene._settings_snapshot().has("leaf_mode"))
	scene._set_paused(false);scene._save_bookmark(0)
	var bookmarks: Array = scene._bookmarks.duplicate(true)
	scene._set_leaf_mode("near");scene._set_paused(true);scene._reset_observation()
	check("reset_auto", scene._leaf_detail.get_stats()["mode"]=="auto")
	check("reset_new_ground_noon_mixed", scene._ground_mode=="new" and scene._lighting=="noon" and scene._grass_mode=="mixed")
	check("reset_keeps_bookmarks", scene._bookmarks==bookmarks)
	summary=scene._leaf_detail.get_stats()
	scene._save_preferences();scene.free();DirAccess.remove_absolute(settings_path)
	finish()

func palette(mesh: Mesh) -> Array:
	var colors := []
	for i in mesh.get_surface_count(): colors.append((mesh.surface_get_material(i) as BaseMaterial3D).albedo_color.to_html())
	colors.sort();return colors

func valid_materials(mesh: Mesh) -> bool:
	for i in mesh.get_surface_count():
		var mat := mesh.surface_get_material(i) as BaseMaterial3D
		if mat.cull_mode!=BaseMaterial3D.CULL_DISABLED or mat.transparency!=BaseMaterial3D.TRANSPARENCY_DISABLED: return false
	return true

func check(key: String, passed: bool) -> void: checks[key]=passed
func finish() -> void:
	var failed: Array=checks.keys().filter(func(key: String)->bool:return not checks[key])
	print("LEAF_DETAIL_CHECKS "+JSON.stringify({"count":checks.size(),"failed":failed,"checks":checks,"summary":summary}))
	quit(0 if failed.is_empty() else 1)
