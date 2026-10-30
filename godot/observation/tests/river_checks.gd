extends SceneTree
var checks: Dictionary={}
func _initialize() -> void:
	create_timer(40).timeout.connect(func()->void:push_error("river check timeout");quit(1))
	run.call_deferred()
func check(key:String,passed:bool) -> void:checks[key]=passed
func run() -> void:
	var scene:=load("res://observation/river_observation.tscn").instantiate() as Node3D
	scene._automated=true;root.add_child(scene)
	while not is_instance_valid(scene._water_material):
		if not scene._errors.is_empty():check("ready",false);scene.free();finish();return
		await physics_frame
	await physics_frame;await physics_frame
	check("ready_without_errors",scene._errors.is_empty())
	check("five_tabs",scene._sections.get_child_count()==5)
	check("river_four_parts",scene._river.find_children("*","MeshInstance3D",true,false).size()==4)
	check("old_ground_retained_hidden",is_instance_valid(scene._old_ground) and not scene._old_ground.visible)
	check("old_collision_disabled",scene._old_ground_collision.disabled)
	check("river_collision_active",not scene._river_collision.disabled)
	var data:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://models/environment/river/river_manifest_v001.json"))
	check("asset_preserves_outside",data["ground_outside_unchanged"])
	check("channel_localized",data["ground_vertices_changed"]>0 and data["ground_vertices_changed"]<2000)
	check("water_width_small",data["water_width_m"][0]>1 and data["water_width_m"][1]<2.5)
	for i in data["samples"].size():
		var p:Dictionary=data["samples"][i]
		var from:=Vector3(p["center_x"],5,p["z"])
		var hit:Dictionary=scene._perch_setup._ray(from,from+Vector3.DOWN*10)
		check("river_bed_hit_%d"%i,not hit.is_empty() and absf(hit["position"].y-p["bed_y"])<.04)
	var original_hit:Dictionary=scene._perch_setup._ray(Vector3(0,5,.8),Vector3(0,-5,.8))
	check("original_ground_perch_retained",not original_hit.is_empty() and absf(original_hit["position"].y+.0082821846)<.0001)
	check("cicada_33_bones",scene._skeleton.get_bone_count()==33)
	check("seven_actions",scene.STATES.all(func(state:Array)->bool:return scene._player.has_animation(state[0])))
	scene._set_paused(true);var clock:float=scene._flow_time;await create_timer(.1).timeout
	check("global_pause_freezes_flow",is_equal_approx(clock,scene._flow_time))
	scene._set_paused(false);await create_timer(.1).timeout
	check("resume_moves_flow",scene._flow_time>clock)
	scene._flow_enabled=false;clock=scene._flow_time;await create_timer(.1).timeout
	check("local_flow_stop",is_equal_approx(clock,scene._flow_time))
	scene._flow_enabled=true;scene._set_river_enabled(false)
	await physics_frame;await physics_frame
	check("off_restores_ground",scene._old_ground.visible and not scene._river.visible)
	check("off_restores_collisions",not scene._old_ground_collision.disabled and scene._river_collision.disabled)
	var p:Dictionary=data["samples"][2]
	var uncarved:Dictionary=scene._perch_setup._ray(Vector3(p["center_x"],5,0),Vector3(p["center_x"],-5,0))
	check("off_restores_original_height",not uncarved.is_empty() and uncarved["position"].y>-.16)
	clock=scene._flow_time;await create_timer(.1).timeout;check("hidden_river_clock_stays",is_equal_approx(clock,scene._flow_time))
	scene._set_river_enabled(true);await physics_frame;await physics_frame
	check("on_reactivates_carved_ground",scene._old_ground_collision.disabled and not scene._river_collision.disabled)
	scene._set_flow_speed(99);check("speed_clamped",scene._flow_speed==.6)
	scene._set_flow_speed(NAN);check("nonfinite_speed_rejected",scene._flow_speed==.6)
	scene._set_flow_speed(.22)
	scene._reset_observation();check("reset_flow_and_view",scene._flow_time==0 and scene._river_enabled and scene._view_name=="river_overview")
	scene._set_river_enabled(false);scene._apply_environment_variant("legacy");scene._set_river_enabled(true)
	check("river_forces_matching_environment",scene._environment_variant=="new")
	check("no_audio_added",scene.find_children("*","AudioStreamPlayer3D",true,false).is_empty())
	check("no_errors_end",scene._errors.is_empty())
	scene.free();finish()
func finish() -> void:
	var failed:=checks.keys().filter(func(key:String)->bool:return not checks[key])
	print("RIVER_CHECKS "+JSON.stringify({"count":checks.size(),"checks":checks,"failed":failed}))
	quit(0 if failed.is_empty() else 1)
