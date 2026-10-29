extends SceneTree
var checks:Dictionary={}
var config:="/tmp/semifinal-falling-%d.cfg" % OS.get_process_id()
func _initialize()->void:
	create_timer(60).timeout.connect(func()->void:push_error("falling test timeout");quit(1))
	run.call_deferred()
func check(key:String,passed:bool)->void:checks[key]=passed
func tick(effect:Node,seconds:float,strength:float=.5,direction:Vector2=Vector2(.92,.39))->void:
	for i in roundi(seconds*10):effect.advance(.1,strength,direction)
func run()->void:
	var scene:=load("res://observation/falling_leaf_observation.tscn").instantiate() as Node3D
	scene._automated=true;scene._preferences_path=config;root.add_child(scene)
	while not is_instance_valid(scene._falling):
		if not scene._errors.is_empty():check("scene_ready",false);finish();return
		await physics_frame
	var effect:Node=scene._falling
	scene._set_paused(true);effect.set_process(false)
	check("no_scene_errors",scene._errors.is_empty())
	check("source_points_from_crown",effect._sources.size()>100 and effect._sources.all(func(s:Dictionary)->bool:return scene._leaf_node.to_global(s["position"]).y>7))
	check("pool_is_bounded",effect._pool.size()==8 and effect._pool.all(func(n:MeshInstance3D)->bool:return n.mesh.get_faces().size()==12))
	check("invalid_delta_rejected",not effect.advance(-1,.5,Vector2.ONE) and not effect.advance(INF,.5,Vector2.ONE) and not effect.advance(.1,NAN,Vector2.ONE))
	var tree_mesh:Mesh=scene._leaf_node.mesh;var perches:Dictionary=scene._perches.duplicate(true);var body:Transform3D=scene._cicada.global_transform
	var id:int=effect.drop_one(true)
	var start:Vector3=effect.focus_position(id)
	tick(effect,1.0,0.0)
	var still:Vector3=effect.focus_position(id)
	check("gravity_works_without_wind",still.y<start.y-.3)
	check("no_horizontal_drift_without_wind",absf(still.x-start.x)<.0001 and absf(still.z-start.z)<.0001)
	var calm:Array=effect.snapshot()
	effect.reset_effect();id=effect.drop_one(true);tick(effect,1.0,1.0,Vector2.RIGHT)
	var right:Vector3=effect.focus_position(id)
	check("wind_right",right.x>start.x+.1 and absf(right.z-start.z)<.3)
	check("tumbling_changes_orientation",not effect.snapshot()[0]["transform"].basis.is_equal_approx(calm[0]["transform"].basis))
	effect.reset_effect();id=effect.drop_one(true);tick(effect,1.0,1.0,Vector2.LEFT)
	check("wind_left",effect.focus_position(id).x<start.x-.1)
	# 固定刻みはフレーム時間を変えても同じ結果。
	effect.reset_effect();effect.drop_one(true);tick(effect,2.0)
	var fine:Array=effect.snapshot()
	effect.reset_effect();effect.drop_one(true)
	for i in 4:effect.advance(.5,.5,Vector2(.92,.39))
	var coarse:Array=effect.snapshot()
	check("frame_step_independent",fine.size()==coarse.size() and fine[0]["transform"].is_equal_approx(coarse[0]["transform"]))
	effect.reset_effect();tick(effect,2.6)
	check("occasional_auto_drop",effect.get_stats()["spawned"]==1)
	tick(effect,5.0)
	check("not_a_leaf_shower",effect.get_stats()["spawned"]<=2)
	# 時間を進めても8枚まで。既存コライダーへ着地し、使い終わった枠を返す。
	effect.reset_effect();id=effect.drop_one(true)
	var landed_height:Variant=null;var first_contact:="";var bounded:=true
	for i in 500:
		effect.advance(.1,.5,Vector2(.92,.39))
		for item in effect.snapshot():
			if item["id"]==id and item["landed"]:
				landed_height=item["transform"].origin.y;first_contact=effect.get_stats()["last_contact"]
		bounded=bounded and effect.get_stats()["active"]<=8
	check("bounded_over_50_seconds",bounded)
	check("landed_on_existing_surface",effect.get_stats()["landed"]>0 and first_contact!="")
	check("landing_above_ground",landed_height is float and landed_height>-.5)
	check("released_after_rest",effect.focus_position(id)==null and effect.get_stats()["removed"]>0)
	check("no_new_colliders",scene._perch_setup.get_info()["collision_count"]==3 and scene.find_children("ObservationPerchCollider","StaticBody3D",true,false).size()==3)
	check("source_and_body_unchanged",scene._leaf_node.mesh==tree_mesh and scene._perches==perches and scene._cicada.global_transform.is_equal_approx(body))
	effect.reset_effect()
	for i in 8:check("pool_slot_"+str(i),effect.drop_one()>=0)
	check("pool_overflow_rejected",effect.drop_one()==-1)
	scene._set_falling_enabled(false)
	check("off_clears_leaves",effect.get_stats()["active"]==0 and not effect.get_stats()["enabled"])
	check("off_rejects_drop",effect.drop_one()==-1)
	scene._set_falling_enabled(true)
	scene._apply_environment_variant("legacy")
	check("legacy_rejects_drop",effect.drop_one()==-1)
	scene._apply_environment_variant("new")
	scene._set_wood_part(false,"leaves")
	check("hidden_canopy_rejects_drop",effect.drop_one()==-1)
	scene._set_wood_part(true,"leaves")
	scene._set_leaf_mode("simple");check("simple_lod_still_emits",effect.drop_one()>=0)
	scene._set_leaf_mode("near");check("near_lod_still_emits",effect.drop_one()>=0)
	scene._preview_leaf();check("preview_focus",scene._view_name=="falling_leaf" and effect.focus_position(scene._fall_focus) is Vector3)
	# 実際の共通時計で進行・停止・再開を検証する。
	effect.set_process(true);effect._last_grass_clock=float(scene._grass.get_stats()["wind_time"])
	scene._set_paused(false);await create_timer(.15).timeout
	var advanced:float=effect.get_stats()["clock"]
	check("shared_clock_advances",advanced>0)
	scene._set_paused(true);var frozen:Array=effect.snapshot()
	await create_timer(.15).timeout
	check("pause_freezes_pose_age",effect.snapshot()==frozen)
	scene._set_paused(false);await create_timer(.15).timeout
	check("resume_advances",effect.get_stats()["clock"]>advanced)
	scene._set_falling_enabled(false);scene._reset_observation()
	check("reset_defaults",effect.get_stats()["active"]==0 and effect.get_stats()["clock"]==0 and effect.get_stats()["enabled"] and scene._view_name=="overview")
	check("settings_schema_unchanged",not scene._settings_snapshot().has("falling_leaves"))
	check("errors_empty_at_end",scene._errors.is_empty())
	print("FALLING_SUMMARY "+JSON.stringify({"stats":effect.get_stats(),"first_contact":first_contact,"landing_height":landed_height}))
	scene.free();DirAccess.remove_absolute(config);finish()
func finish()->void:
	var failed:=checks.keys().filter(func(key:String)->bool:return not checks[key])
	print("FALLING_LEAVES_CHECKS "+JSON.stringify({"count":checks.size(),"failed":failed,"checks":checks}))
	quit(0 if failed.is_empty() else 1)
