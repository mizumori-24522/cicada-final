extends SceneTree
var checks := {}
var summary := {}
var settings_path := "/tmp/semifinal-tree-wind-%d.cfg" % OS.get_process_id()
func _initialize() -> void:
	create_timer(20).timeout.connect(func() -> void: push_error("wind test timeout");quit(1))
	run.call_deferred()
func run() -> void:
	var scene:=load("res://observation/wind_observation.tscn").instantiate() as Node3D
	scene._automated=true;scene._preferences_path=settings_path;root.add_child(scene)
	while not is_instance_valid(scene._tree_wind):
		if not scene._errors.is_empty():check("scene_ready",false);finish();return
		await physics_frame
	check("scene_no_errors",scene._errors.is_empty())
	var wind:Node=scene._tree_wind
	check("two_targets",wind.get_stats()["targets"]==2)
	var wood:=scene._tree_game.get_node("TreeWoodGame") as MeshInstance3D
	var wood_mesh:=wood.mesh;var wood_transform:=wood.global_transform
	var perches:Dictionary=scene._perches.duplicate(true)
	check("wood_not_a_wind_target",wind._items.all(func(item:Dictionary)->bool:return item["node"]!=wood))
	scene._set_paused(true)
	scene._set_capture_time(1.25,0.7)
	check("shared_clock_strength",is_equal_approx(float(wind.get_stats()["wind_time"]),1.25) and is_equal_approx(float(wind.get_stats()["wind_strength"]),0.7))
	for item in wind._items:
		var material:ShaderMaterial=item["wind"]
		check(str(item["node"].name)+"_clock",is_equal_approx(float(material.get_shader_parameter("wind_time")),1.25))
		check(str(item["node"].name)+"_strength",is_equal_approx(float(material.get_shader_parameter("wind_strength")),0.7))
		check(str(item["node"].name)+"_cull_margin",item["node"].extra_cull_margin>=0.08-0.000001)
		var source:Mesh=item["node"].mesh
		var uv:PackedVector2Array=source.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV]
		check(str(item["node"].name)+"_uv_present",uv.size()>0)
		check(str(item["node"].name)+"_uv_finite",Array(uv).all(func(v:Vector2)->bool:return v.is_finite() and v.x>=-.001 and v.x<=1.001 and v.y>=-.001 and v.y<=1.001))
	var body:Transform3D=scene._cicada.global_transform
	var camera:Transform3D=scene._camera.global_transform
	await create_timer(0.1).timeout
	check("pause_freezes_shared_clock",is_equal_approx(float(wind.get_stats()["wind_time"]),1.25))
	for mode in ["near","simple"]:
		scene._set_leaf_mode(mode);wind.apply_clock()
		check(mode+"_wind_uniform_unchanged",is_equal_approx(float(wind.get_stats()["wind_time"]),1.25))
		check(mode+"_same_shader",scene._leaf_node.material_override is ShaderMaterial)
		check(mode+"_world_unchanged",scene._cicada.global_transform.is_equal_approx(body) and scene._camera.global_transform.is_equal_approx(camera) and scene._perches==perches)
		var uv:PackedVector2Array=scene._leaf_node.mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV]
		var minimum:=1.0;var maximum:=0.0
		for v in uv:minimum=minf(minimum,v.y);maximum=maxf(maximum,v.y)
		check(mode+"_root_tip_weights",minimum<.001 and maximum>.999)
		check(mode+"_gltf_root_y_flipped",uv[0].y>.999)
	scene._set_tree_wind(false)
	check("disable_restores_materials",wind._items.all(func(item:Dictionary)->bool:return item["node"].material_override==item["original_override"]))
	scene._set_tree_wind(true)
	scene._grass.set_wind_strength(0);wind.apply_clock()
	check("zero_wind_uniform",wind._items.all(func(item:Dictionary)->bool:return is_zero_approx(float(item["wind"].get_shader_parameter("wind_strength")))))
	scene._apply_grass_mode("legacy");scene._grass.set_wind_strength(0.3);wind.apply_clock()
	check("legacy_grass_is_wind_source",is_equal_approx(float(wind.get_stats()["wind_strength"]),0.3))
	scene._apply_grass_mode("mixed");scene._set_paused(false)
	await create_timer(.1).timeout
	check("clock_advances",float(wind.get_stats()["wind_time"])>1.25)
	check("wood_geometry_transform_unchanged",wood.mesh==wood_mesh and wood.global_transform.is_equal_approx(wood_transform))
	check("colliders_unchanged",scene.find_children("ObservationPerchCollider","StaticBody3D",true,false).size()==3 and scene._perches==perches)
	scene._set_tree_wind(false);scene._set_paused(true);scene._reset_observation()
	check("reset_wind_enabled",wind.get_stats()["enabled"] and scene._tree_wind_toggle.button_pressed)
	check("reset_noon_ground_mixed_auto",scene._lighting=="noon" and scene._ground_mode=="new" and scene._grass_mode=="mixed" and scene._leaf_detail.get_stats()["mode"]=="auto")
	check("settings_schema_unchanged",not scene._settings_snapshot().has("tree_wind"))
	summary=wind.get_stats();scene._save_preferences();scene.free();DirAccess.remove_absolute(settings_path);finish()
func check(key:String,passed:bool)->void:checks[key]=passed
func finish()->void:
	var failed:Array=checks.keys().filter(func(key:String)->bool:return not checks[key])
	print("TREE_WIND_CHECKS "+JSON.stringify({"count":checks.size(),"failed":failed,"checks":checks,"summary":summary}))
	quit(0 if failed.is_empty() else 1)
