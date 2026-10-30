extends SceneTree
var checks:Dictionary={}
var folder:="/tmp/semifinal-experience-%d" % OS.get_process_id()
func _initialize()->void:
	create_timer(60).timeout.connect(func()->void:push_error("experience timeout");quit(1))
	run.call_deferred()
func check(key:String,passed:bool)->void:checks[key]=passed
func run()->void:
	DirAccess.make_dir_recursive_absolute(folder)
	var scene:=load("res://observation/watch_observation.tscn").instantiate() as Node3D
	scene._automated=true;scene._preferences_path=folder.path_join("settings.cfg");root.add_child(scene)
	while not is_instance_valid(scene._journal):
		if not scene._errors.is_empty():check("ready",false);finish();return
		await physics_frame
	scene._journal.path=folder.path_join("journal.json");scene._journal.load_entries();scene._refresh_history()
	check("no_errors",scene._errors.is_empty())
	check("four_sections",scene._sections.get_child_count()==4)
	check("selected_settings_in_wood_section",scene._count_choice.get_parent().get_parent()==scene._wood_box)
	check("old_checks_in_debug",scene._tree_wind_toggle.is_ancestor_of(scene._debug_box)==false and scene._debug_box.is_ancestor_of(scene._tree_wind_toggle))
	check("wind_slider_in_wood",scene._wind_slider.get_parent()==scene._wood_box)
	for i in 3:
		scene._select_tree(i);scene._place_selected_tree();check("place_selected_"+str(i),scene._motion.get_status()["perch"]==("trunk" if i==0 else "tree:"+str(scene._trees[i].instance_id)+":trunk"))
	scene._set_view("overview")
	check("pick_cicada_to_closeup",scene._pick_cicada(scene._camera.unproject_position(scene._bounds(scene._cicada).get_center())) and scene._view_name=="closeup")
	check("empty_click_no_pick",not scene._pick_cicada(Vector2(-100,-100)))
	var perches:Dictionary=scene._perches.duplicate(true)
	var counts:Array=[]
	for mode in scene.QUALITY:
		check("quality_accepts_"+mode,scene._set_quality(mode))
		counts.append(scene._new_grass.get_stats()["instances"])
		check(mode+"_shadow_range",is_equal_approx(scene.get_node("Sun").directional_shadow_max_distance,scene.QUALITY[mode]["shadow"]))
	check("density_increases",counts[0]<counts[1] and counts[1]<counts[2])
	check("unknown_quality_rejected",not scene._set_quality("bad"))
	check("quality_preserves_perches",scene._perches==perches)
	scene._reset_observation();scene._set_paused(true)
	check("quality_reset",scene._quality=="standard")
	for perch in ["stump","trunk","ground"]:
		scene._motion.place(perch);scene._player.play("Idle",0);scene._player.seek(0,true);scene._player.advance(0)
		await process_frame;await process_frame
		scene._contact._process_modification()
		check(perch+"_feet_near_surface",scene._contact.corrected>0)
		check(perch+"_limited_correction",scene._contact.max_correction<=.00401)
		check(perch+"_gap_reduced",scene._contact.samples.all(func(sample:Dictionary)->bool:return absf(sample["after_m"]-.0007)<=absf(sample["before_m"]-.0007)+.00001))
		print("CONTACT "+perch+" "+JSON.stringify(scene._contact.samples))
	scene._motion.play_action("OnBack");scene._contact._process_modification();check("onback_not_corrected",scene._contact.corrected==0)
	scene._motion.play_action("Idle");scene._set_paused(false);await create_timer(.1).timeout
	check("idle_tempo_varies",scene._player.speed_scale<1 and scene._player.speed_scale>.65)
	scene._motion.play_action("Sing");await process_frame;await process_frame
	check("sing_tempo_normal",is_equal_approx(scene._player.speed_scale,1))
	scene._note.text="鳴いていた";check("memo_saved",scene._save_note())
	check("memo_context",scene._journal.entries[0]["context"]["action"]=="Sing")
	var store:RefCounted=load("res://observation/observation_journal.gd").new();store.path=scene._journal.path;store.load_entries()
	check("journal_reopens",store.entries.size()==1 and store.entries[0]["note"]=="鳴いていた")
	check("empty_note_rejected",not store.add("","",{}))
	check("photo_reference_saved",store.add("写真",folder.path_join("missing.png"),{}))
	scene._journal.load_entries();scene._refresh_history();check("history_two_entries",scene._history.item_count==2)
	scene._show_history(1);check("missing_photo_handled",scene._history_image.texture==null)
	var bad:=FileAccess.open(folder.path_join("bad.json"),FileAccess.WRITE);bad.store_string("bad");bad.close()
	store.path=folder.path_join("bad.json");store.load_entries();check("corrupt_not_overwritten",not store.add("test","",{}) and FileAccess.get_file_as_string(store.path)=="bad")
	scene._reset_observation();scene._toggle_watch()
	check("watch_started",scene._watch_running and scene._watch_cursor==1 and not scene._paused)
	scene._advance_watch(20);check("watch_sings",scene._motion.get_status()["action"]=="Sing")
	scene._advance_watch(30);check("watch_waits",scene._motion.get_status()["action"]=="Idle")
	scene._advance_watch(20);check("watch_flight",scene._motion.is_active())
	scene._motion.step(2.4);check("watch_arrives",scene._motion.get_status()["perch"]=="trunk")
	scene._set_paused(true);var elapsed:float=scene._watch_elapsed;await create_timer(.1).timeout
	check("watch_pause",is_equal_approx(scene._watch_elapsed,elapsed))
	scene._set_paused(false);scene._advance_watch(80);check("evening_transition",scene.get_node("Sun").light_color.r>scene.get_node("Sun").light_color.b)
	scene._advance_watch(30);check("watch_finishes",scene._watch_elapsed==180 and not scene._watch_running and scene._paused and scene._lighting=="evening")
	check("finish_memo",scene._journal.entries.back()["note"]=="3分の見守りを終えた")
	scene._toggle_watch();check("restart_watch",scene._watch_running and scene._watch_elapsed==0)
	scene._stop_watch();check("stop_watch",not scene._watch_running)
	scene._reset_observation();check("reset_clears_clock",scene._watch_elapsed==0 and scene._watch_cursor==0 and not scene._paused)
	check("history_survives_reset",scene._journal.entries.size()>=3)
	check("bones_actions_kept",scene._skeleton.get_bone_count()==33 and scene._player.has_animation("Dead"))
	check("errors_empty_end",scene._errors.is_empty())
	scene.free();finish()
func finish()->void:
	var failed:=checks.keys().filter(func(key:String)->bool:return not checks[key])
	print("EXPERIENCE_CHECKS "+JSON.stringify({"count":checks.size(),"failed":failed,"checks":checks}))
	quit(0 if failed.is_empty() else 1)
