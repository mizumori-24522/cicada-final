extends SceneTree
const PREF = preload("res://observation/experience_preferences.gd")
const KEEP = preload("res://observation/keepsake_store.gd")
var checks: Dictionary={}
var folder:="/tmp/semifinal-journey-%d" % OS.get_process_id()

func _initialize() -> void:
	create_timer(55).timeout.connect(func()->void: push_error("journey check timeout"); quit(1))
	run.call_deferred()

func check(key:String, passed:bool) -> void: checks[key]=passed

func run() -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	var pref:=PREF.new()
	check("absent_extra_defaults",pref.load_extra(folder.path_join("absent.cfg"))==pref.EXTRA_DEFAULTS)
	check("bad_extra_defaults",pref.sanitize_extra({"quality":"bad","tree_count":2,"grass_lod":"yes"})==pref.EXTRA_DEFAULTS)
	var path:=folder.path_join("settings.cfg")
	var extra:={"quality":"low","tree_count":1,"species":"short","wing_pattern":false,"grass_lod":false}
	check("extended_save",pref.save_extended(path,pref.DEFAULTS,[{},{},{}],extra)==OK)
	check("extended_roundtrip",pref.load_extra(path)==extra)
	check("legacy_state_readable",pref.load_state(path)["settings"]==pref.DEFAULTS)
	var scene:=load("res://observation/prototype_observation.tscn").instantiate() as Node3D
	scene._automated=true; scene._preferences_path=path
	# CLI指定を使わない単体テストでも専用設定先を使う。
	root.add_child(scene)
	while not is_instance_valid(scene._keepsake):
		if not scene._errors.is_empty():check("scene_ready",false);scene.free();finish();return
		await physics_frame
	scene._preferences_path=path; scene._extra_settings=pref.load_extra(path)
	scene._set_quality("low"); scene._set_tree_count(1); scene._apply_grass_mode("short");scene._set_wing_pattern(false);scene._set_grass_lod(false)
	scene._journal.path=folder.path_join("journal.json");scene._journal.load_entries();scene._refresh_history()
	scene._keepsake.path=folder.path_join("keepsake.json");scene._keepsake.load_selection()
	scene._photos_dir=folder.path_join("photos");DirAccess.make_dir_recursive_absolute(scene._photos_dir)
	check("no_scene_errors",scene._errors.is_empty())
	check("extra_snapshot_matches",scene._extra_snapshot()==extra)
	check("scene_saves_extra",scene._save_preferences() and pref.load_extra(path)==extra)
	var reopened:=load("res://observation/prototype_observation.tscn").instantiate() as Node3D
	var separate_world:=SubViewport.new(); separate_world.own_world_3d=true; root.add_child(separate_world)
	reopened._automated=true; reopened._preferences_path=path; separate_world.add_child(reopened)
	while not is_instance_valid(reopened._keepsake): await physics_frame
	check("reopened_quality",reopened._quality=="low")
	check("reopened_tree_and_grass",reopened._tree_count==1 and reopened._grass_mode=="short")
	check("reopened_pattern_and_lod",not reopened._wing_pattern and not reopened._new_grass.lod_enabled)
	separate_world.free()
	check("scroll_includes_header",scene._outer_scroll.is_ancestor_of(scene._header))
	check("scroll_vertical_enabled",scene._outer_scroll.vertical_scroll_mode!=ScrollContainer.SCROLL_MODE_DISABLED)
	check("six_wing_surfaces",scene._wing_materials.size()==6)
	check("33_bones_retained",scene._skeleton.get_bone_count()==33)
	var veins:=0
	for node in scene._model.find_children("Wing_*","MeshInstance3D",true,false):
		for surface in node.mesh.get_surface_count():
			var material:Material=node.get_active_material(surface)
			if material is StandardMaterial3D and "veins" in material.resource_name.to_lower():veins+=1
	check("four_vein_surfaces_unchanged",veins==4)
	scene._set_wing_pattern(true)
	check("wing_toggle_updates_all",scene._wing_materials.all(func(m:ShaderMaterial)->bool:return m.get_shader_parameter("pattern_strength")==1.0))
	var grass:Node3D=scene._new_grass
	var checksum:float=grass.get_stats()["position_checksum"]
	grass.lod_enabled=true;grass.update_lod(Vector3(0,0,0))
	var near:int=grass.get_stats()["distance_lod"]["submitted_instances"]
	check("near_preserves_all_grass",near==grass.get_stats()["instances"])
	grass.update_lod(Vector3(60,20,60))
	var far:int=grass.get_stats()["distance_lod"]["submitted_instances"]
	check("far_reduces_grass",far<near*.5 and far>near*.35)
	check("grass_roots_stable",is_equal_approx(grass.get_stats()["position_checksum"],checksum))
	grass.lod_enabled=false;grass.update_lod(Vector3(60,20,60))
	check("lod_off_full_geometry",grass.get_stats()["distance_lod"]["submitted_instances"]==near)
	grass.density=44;grass.build();grass.lod_enabled=true;grass.update_lod(Vector3(60,20,60))
	check("lod_survives_density_rebuild",grass.get_stats()["distance_lod"]["submitted_instances"]<grass.get_stats()["instances"]*.5)
	grass.set_paused(true);var clock:float=grass.get_stats()["wind_time"];grass._process(.5)
	check("lod_keeps_pause_clock",grass.get_stats()["wind_time"]==clock)
	check("no_photo_disables_choice",scene._keep_button.disabled and not scene._choose_keepsake())
	var photo: String=scene._photos_dir.path_join("test.png")
	var image:=Image.create(8,8,false,Image.FORMAT_RGB8);image.fill(Color(0.2,0.3,0.1));image.save_png(photo)
	check("record_photo",scene._journal.add("木陰の蝉",photo,{"light":"noon"}))
	scene._refresh_history();check("photo_enables_choice",not scene._keep_button.disabled)
	check("choose_photo_saved",scene._choose_keepsake())
	var store:=KEEP.new();store.path=scene._keepsake.path;store.load_selection()
	check("chosen_photo_reopens",store.selected.get("photo")==photo and store.selected.get("note")=="木陰の蝉")
	check("outside_photo_rejected",not store.choose({"photo":folder.path_join("outside.png")},scene._photos_dir))
	DirAccess.remove_absolute(photo);store.load_selection()
	check("missing_photo_preserves_selection",store.selected.get("photo")==photo)
	scene._refresh_keepsake();check("missing_photo_explained",scene._keepsake_info.text.contains("見つかりません"))
	var bad:=FileAccess.open(folder.path_join("broken.json"),FileAccess.WRITE);bad.store_string("bad");bad.close()
	store.path=folder.path_join("broken.json");store.load_selection()
	check("corrupt_selection_not_overwritten",not store.choose({"photo":photo},scene._photos_dir) and FileAccess.get_file_as_string(store.path)=="bad")
	scene._toggle_watch();scene._advance_watch(180)
	check("completion_prompts_photo",scene._finished_prompted and scene._sections.current_tab==2 and scene._details.visible)
	check("completion_paused",scene._paused and not scene._watch_running)
	check("no_score_in_choice",not scene._keepsake.selected.has("score"))
	scene._reset_observation();check("reset_keeps_selection",not scene._keepsake.selected.is_empty())
	scene._reset_preferences();check("all_display_defaults",scene._extra_snapshot()==pref.EXTRA_DEFAULTS)
	check("no_audio_added",scene.find_children("*","AudioStreamPlayer3D",true,false).is_empty())
	check("scene_error_free_end",scene._errors.is_empty())
	scene.free();finish()

func finish() -> void:
	var failed:=checks.keys().filter(func(key:String)->bool:return not checks[key])
	print("JOURNEY_CHECKS "+JSON.stringify({"count":checks.size(),"checks":checks,"failed":failed}))
	quit(0 if failed.is_empty() else 1)
