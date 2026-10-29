extends SceneTree
const GUST=preload("res://observation/wind_gust.gd")
var checks:Dictionary={}
var config:="/tmp/semifinal-gust-%d.cfg" % OS.get_process_id()
func _initialize()->void:
	create_timer(60).timeout.connect(func()->void:push_error("gust test timeout");quit(1))
	run.call_deferred()
func check(key:String,passed:bool)->void:checks[key]=passed
func near(a:float,b:float)->bool:return absf(a-b)<.00001
func run()->void:
	var curve:=GUST.new()
	check("invalid_sample_rejected",curve.sample(NAN,.5).is_empty() and curve.sample(-1,.5).is_empty() and curve.sample(1,INF).is_empty())
	check("calm_at_start",near(curve.sample(0,.5)["effective"],.5))
	check("natural_peak",near(curve.sample(7.5,.5)["effective"],.95))
	check("returns_to_calm",near(curve.sample(11,.5)["effective"],.5))
	check("period_repeats",near(curve.sample(7.5,.5)["effective"],curve.sample(31.5,.5)["effective"]))
	var smooth:=true;var bounded:=true;var zero:=true
	var previous:float=curve.sample(0,1)["effective"]
	for i in 1201:
		var time:=i*.05
		var value:float=curve.sample(time,1)["effective"]
		smooth=smooth and absf(value-previous)<.03;previous=value
		bounded=bounded and value>=1 and value<=1.9 and curve.sample(time,2)["effective"]<=2
		zero=zero and is_zero_approx(float(curve.sample(time,0)["effective"]))
	check("smooth_over_60_seconds",smooth);check("wind_bounds",bounded);check("zero_stays_zero",zero)
	curve.free()
	var scene:=load("res://observation/gust_observation.tscn").instantiate() as Node3D
	scene._automated=true;scene._preferences_path=config;root.add_child(scene)
	while not is_instance_valid(scene._gust):
		if not scene._errors.is_empty():check("scene_ready",false);finish();return
		await physics_frame
	var gust:Node=scene._gust;scene._set_paused(true);scene._falling.set_process(false)
	check("scene_no_errors",scene._errors.is_empty())
	scene._reset_observation();scene._set_paused(true)
	var perches:Dictionary=scene._perches.duplicate(true);var body:Transform3D=scene._cicada.global_transform
	var leaf_mesh:Mesh=scene._leaf_node.mesh
	scene._set_capture_time(7.5,.5)
	check("base_is_saved_not_peak",near(scene._settings_snapshot()["wind_strength"],.5) and near(gust.get_stats()["effective_strength"],.95))
	scene._save_preferences()
	var saved:=ConfigFile.new();saved.load(config)
	check("saved_wind_is_base",near(float(saved.get_value("state","settings",{}).get("wind_strength",-1)),.5))
	for mode in ["mixed","legacy","short","tall","clump"]:
		scene._apply_grass_mode(mode);gust.apply_clock();scene._tree_wind.apply_clock()
		var strength:float=gust.get_stats()["effective_strength"]
		check(mode+"_base_unchanged",near(scene._grass.wind_strength,.5))
		check(mode+"_all_share_effective",near(scene._grass._material.get_shader_parameter("wind_strength"),strength) and near(scene._tree_wind.get_stats()["wind_strength"],strength) and scene._tree_wind._items.all(func(item:Dictionary)->bool:return near(item["wind"].get_shader_parameter("wind_strength"),strength)))
	scene._apply_grass_mode("mixed");scene._set_capture_time(7.5,.5)
	var peak:float=gust.get_stats()["effective_strength"]
	scene._set_gust_enabled(false)
	check("disable_no_jump",near(gust.get_stats()["effective_strength"],peak))
	scene._set_capture_time(9.0,.5)
	check("disable_returns_to_constant",near(gust.get_stats()["effective_strength"],.5))
	scene._set_gust_enabled(true)
	check("enable_no_jump",near(gust.get_stats()["effective_strength"],.5))
	scene._set_capture_time(11,.5);scene._try_gust();scene._set_capture_time(14.5,.5)
	check("manual_peak",near(gust.get_stats()["effective_strength"],.95))
	var before_retry:float=gust.get_stats()["effective_strength"];scene._try_gust()
	check("repeat_button_no_jump",near(gust.get_stats()["effective_strength"],before_retry))
	scene._set_capture_time(21.5,.5)
	check("manual_finishes_calm",near(gust.get_stats()["effective_strength"],.5))
	scene._set_capture_time(15,0)
	check("zero_reaches_grass_and_tree",near(scene._grass._material.get_shader_parameter("wind_strength"),0) and near(scene._tree_wind.get_stats()["wind_strength"],0))
	scene._set_capture_time(15,2)
	check("max_supported_wind",gust.get_stats()["effective_strength"]<=2)
	# 実際の落ち葉はアダプタの実効風量を読み、同じ基準でも波のある方が横へ流れる。
	var paths:Dictionary={}
	for enabled in [false,true]:
		scene._reset_observation();scene._set_paused(true);scene._set_capture_time(0,.5)
		if enabled:scene._try_gust()
		else:scene._set_gust_enabled(false)
		scene._falling.reset_effect();var id:int=scene._falling.drop_one(true)
		for i in 240:
			scene._set_capture_time((i+1)/60.0,.5)
			scene._falling._last_grass_clock=i/60.0
			scene._paused=false;scene._falling._process(1.0/60.0);scene._paused=true
		paths[enabled]=scene._falling.focus_position(id)
	check("falling_uses_effective_wind",paths[true].x>paths[false].x+.1)
	scene._set_capture_time(4,.5);scene._falling._last_grass_clock=4.0;scene._falling.set_process(true)
	scene._set_paused(false);await create_timer(.15).timeout
	var time:float=gust.get_stats()["wind_time"]
	check("clock_advances",time>4)
	scene._set_paused(true);var frozen:Dictionary=gust.get_stats();var frozen_leaves:Array=scene._falling.snapshot()
	await create_timer(.15).timeout
	check("pause_preserves_phase_leaves",gust.get_stats()==frozen and scene._falling.snapshot()==frozen_leaves)
	scene._set_paused(false);await create_timer(.15).timeout
	check("resume_advances",gust.get_stats()["wind_time"]>time)
	check("body_perches_unchanged",scene._perches==perches and scene._cicada.global_transform.is_equal_approx(body))
	check("three_colliders",scene._perch_setup.get_info()["collision_count"]==3)
	scene._set_leaf_mode("simple");scene._set_leaf_mode("near");scene._tree_wind.apply_clock()
	check("lod_preserves_gust",near(scene._tree_wind.get_stats()["wind_strength"],gust.get_stats()["effective_strength"]))
	scene._set_tree_wind(false)
	check("tree_toggle_disables_tree_only",scene._tree_wind._items.all(func(item:Dictionary)->bool:return item["node"].material_override==item["original_override"]) and near(scene._grass._material.get_shader_parameter("wind_strength"),gust.get_stats()["effective_strength"]))
	scene._set_gust_enabled(false);scene._reset_observation()
	check("reset_defaults",gust.get_stats()["enabled"] and near(gust.get_stats()["wind_time"],0) and near(gust.get_stats()["effective_strength"],.5) and scene._falling.get_stats()["active"]==0)
	check("no_gust_settings_keys",not scene._settings_snapshot().has("gust"))
	check("no_errors_at_end",scene._errors.is_empty())
	print("GUST_SUMMARY "+JSON.stringify({"stats":gust.get_stats(),"paths":{"constant":str(paths[false]),"gust":str(paths[true])}}))
	scene.free();DirAccess.remove_absolute(config);finish()
func finish()->void:
	var failed:=checks.keys().filter(func(key:String)->bool:return not checks[key])
	print("WIND_GUST_CHECKS "+JSON.stringify({"count":checks.size(),"failed":failed,"checks":checks}))
	quit(0 if failed.is_empty() else 1)
