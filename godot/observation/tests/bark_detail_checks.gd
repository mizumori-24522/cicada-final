extends SceneTree
var checks:Dictionary={}
var config:="/tmp/semifinal-bark-%d.cfg" % OS.get_process_id()
func _initialize()->void:
	create_timer(30).timeout.connect(func()->void:push_error("bark timeout");quit(1))
	run.call_deferred()
func check(key:String,passed:bool)->void:checks[key]=passed
func run()->void:
	var scene:=load("res://observation/bark_observation.tscn").instantiate() as Node3D
	scene._automated=true;scene._preferences_path=config;root.add_child(scene)
	while not is_instance_valid(scene._bark):
		if not scene._errors.is_empty():check("scene_ready",false);finish();return
		await physics_frame
	var wood:=scene._tree_game.get_node("TreeWoodGame") as MeshInstance3D
	var bark:Node=scene._bark
	var original_mesh:Mesh=wood.mesh
	var transform:Transform3D=wood.global_transform
	var perches:Dictionary=scene._perches.duplicate(true)
	check("scene_no_errors",scene._errors.is_empty())
	scene._place("trunk");scene._set_paused(true);bark.update_distance()
	check("closeup_flakes_visible",bark.get_stats()["flakes_visible"])
	check("shader_assigned",wood.material_override is ShaderMaterial)
	check("new_is_default",bark.get_stats()["mode"]=="new")
	var body:Transform3D=scene._cicada.global_transform
	var camera:Transform3D=scene._camera.global_transform
	var clock:float=scene._grass.get_stats()["wind_time"]
	for mode in ["previous","new"]:
		check(mode+"_accepted",scene._set_bark_mode(mode))
		check(mode+"_ui",scene._bark_choice.selected==(0 if mode=="new" else 1))
		check(mode+"_material",(wood.material_override is ShaderMaterial)==(mode=="new"))
		check(mode+"_flakes",bark.get_stats()["flakes_visible"]==(mode=="new"))
		check(mode+"_no_movement",scene._cicada.global_transform.is_equal_approx(body) and scene._camera.global_transform.is_equal_approx(camera) and is_equal_approx(scene._grass.get_stats()["wind_time"],clock))
	check("unknown_rejected",not scene._set_bark_mode("invalid") and bark.get_stats()["mode"]=="new")
	scene._set_bark_relief(false)
	check("relief_toggle_shader",not bool(bark._material.get_shader_parameter("relief_enabled")))
	check("relief_off_keeps_flakes",bark.get_stats()["flakes_visible"])
	scene._set_bark_relief(true)
	scene._set_wood_part(false,"trunk");check("hidden_trunk_hides_flakes",not bark.get_stats()["flakes_visible"])
	scene._set_wood_part(true,"trunk");check("trunk_restore_flakes",bark.get_stats()["flakes_visible"])
	scene._apply_environment_variant("legacy");check("legacy_hides_flakes",not bark.get_stats()["flakes_visible"] and scene._bark_choice.disabled)
	scene._apply_environment_variant("new");check("new_restores_flakes",bark.get_stats()["flakes_visible"] and not scene._bark_choice.disabled)
	for entry in [[3.4,true],[4.0,true],[4.6,false],[4.0,false],[3.4,true]]:
		scene._camera.global_position=bark.PATCH_CENTER+Vector3(0,0,entry[0]);bark.update_distance()
		check("hysteresis_"+str(checks.size()),bark.get_stats()["flakes_visible"]==entry[1])
	scene._set_view("overview");bark.update_distance()
	check("overview_no_flakes",not bark.get_stats()["flakes_visible"])
	var stats:Dictionary=scene._report()["wood_parts"]["new"]
	check("report_includes_flakes",int(stats["groups"]["flakes"]["triangles"])==11262 and stats["triangles"]==179217 and stats["enabled_triangles"]==167955)
	check("wood_mesh_transform_unchanged",wood.mesh==original_mesh and wood.global_transform.is_equal_approx(transform))
	check("three_colliders_and_same_perches",scene.find_children("ObservationPerchCollider","StaticBody3D",true,false).size()==3 and scene._perches==perches)
	check("wind_targets_preserved",scene._tree_wind.get_stats()["targets"]==2)
	scene._set_bark_mode("previous");scene._reset_observation()
	check("reset_new_relief",bark.get_stats()["mode"]=="new" and bark.get_stats()["relief"])
	check("old_scene_unchanged",load("res://observation/wind_observation.tscn")!=null)
	scene.free();DirAccess.remove_absolute(config);finish()
func finish()->void:
	var failed:=checks.keys().filter(func(key:String)->bool:return not checks[key])
	print("BARK_DETAIL_CHECKS "+JSON.stringify({"count":checks.size(),"failed":failed,"checks":checks}))
	quit(0 if failed.is_empty() else 1)
