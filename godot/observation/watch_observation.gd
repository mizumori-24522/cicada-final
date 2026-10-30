extends "res://observation/journal_observation.gd"
const WATCH_SECONDS:=180.0
const EVENTS=[0.0,20.0,50.0,70.0,100.0,125.0]
var _watch_running:=false
var _watch_elapsed:=0.0
var _watch_cursor:=0
var _watch_button:Button
var _watch_status:Label
var _experience_capture_dir:=""
var _experience_checks:Dictionary={}
func _ready()->void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--experience-captures="):_automated=true;_experience_capture_dir=arg.trim_prefix("--experience-captures=")
		elif arg=="--experience-validate":_automated=true
	await super._ready()
	if not _errors.is_empty():return
	if not _experience_capture_dir.is_empty():_experience_capture.call_deferred(_experience_capture_dir)
	else:
		for arg in OS.get_cmdline_user_args():
			if arg=="--experience-validate":_validate.call_deferred()
func _build_ui()->void:
	super._build_ui()
	_watch_button=_button("3分の見守りを始める",_toggle_watch);_observe_box.add_child(_watch_button)
	_watch_status=Label.new();_watch_status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;_watch_status.custom_minimum_size.x=290;_watch_status.add_theme_font_size_override("font_size",12);_observe_box.add_child(_watch_status)
	_watch_status.text="カメラと写真を使いながら、蝉の小さな変化を見守ります。"
func _toggle_watch()->void:
	if _watch_running:_stop_watch();return
	_reset_observation();_motion.place("stump");_set_view("closeup")
	_watch_elapsed=0;_watch_cursor=0;_watch_running=true
	_watch_button.text="見守りを途中で終える";_set_paused(false);_advance_watch(0)
func _stop_watch()->void:
	_watch_running=false;_watch_button.text="3分の見守りを始める";_set_paused(_paused)
	_apply_lighting("evening" if _watch_elapsed>=142.5 else "noon")
	_watch_status.text="見守りを終了しました。通常の観察を続けられます。"
func _process(delta:float)->void:
	super._process(delta)
	if _watch_running and not _paused:_advance_watch(delta)
func _advance_watch(delta:float)->void:
	if not _watch_running or not is_finite(delta) or delta<0:return
	_watch_elapsed=minf(WATCH_SECONDS,_watch_elapsed+delta)
	while _watch_cursor<EVENTS.size() and _watch_elapsed>=EVENTS[_watch_cursor]:
		match _watch_cursor:
			0:_motion.play_action("Idle")
			1:_motion.play_action("Sing")
			2:_motion.play_action("Idle")
			3:_motion.fly_to("trunk",2.4)
			4:_motion.play_action("Sing")
			5:_motion.play_action("Idle")
		_watch_cursor+=1
	var evening:=smoothstep(120,165,_watch_elapsed)
	var sun:DirectionalLight3D=$Sun
	sun.rotation_degrees=LIGHT_PRESETS["noon"]["rotation"].lerp(LIGHT_PRESETS["evening"]["rotation"],evening)
	sun.light_color=LIGHT_PRESETS["noon"]["color"].lerp(LIGHT_PRESETS["evening"]["color"],evening)
	sun.light_energy=lerpf(LIGHT_PRESETS["noon"]["energy"],LIGHT_PRESETS["evening"]["energy"],evening)
	for field in ["background_color","ambient_light_color","ambient_light_energy"]:
		var key:String={"background_color":"background","ambient_light_color":"ambient_color","ambient_light_energy":"ambient_energy"}[field]
		_lighting_environment.set(field,lerp(LIGHT_PRESETS["noon"][key],LIGHT_PRESETS["evening"][key],evening))
	_watch_status.text="見守り %d:%02d / 3:00\n%s" % [int(_watch_elapsed)/60,int(_watch_elapsed)%60,"夕方の光へ移っています" if evening>0 else "カメラや写真を自由に使えます"]
	if _watch_elapsed>=WATCH_SECONDS:
		_watch_running=false;_watch_button.text="もう一度、3分を見守る";_watch_status.text="ひと区切りです。写真やメモを振り返れます。"
		_apply_lighting("evening");_set_paused(true)
		if is_instance_valid(_journal):_journal.add("3分の見守りを終えた","",_journal_context());_refresh_history()
func _sync_selected_ui()->void:
	super._sync_selected_ui()
	if _watch_running and _trees_ready:_selected_place.disabled=true;_selected_fly.disabled=true
func _set_paused(value:bool)->void:
	super._set_paused(value)
	if _watch_running:
		for button in _buttons+_perch_buttons:button.disabled=true
	for button in _light_buttons.values():button.disabled=_watch_running
func _set_state(index:int)->void:
	if _watch_running:return
	super._set_state(index)
func _place(key:String)->void:
	if _watch_running:return
	super._place(key)
func _place_selected_tree()->void:
	if not _watch_running:super._place_selected_tree()
func _fly_selected_tree()->void:
	if not _watch_running:super._fly_selected_tree()
func _reset_observation()->void:
	_watch_running=false;_watch_elapsed=0;_watch_cursor=0
	super._reset_observation()
	if is_instance_valid(_watch_button):_watch_button.text="3分の見守りを始める";_watch_status.text="カメラと写真を使いながら見守ります。"
func _journal_context()->Dictionary:
	var result:=super._journal_context();result["watch_seconds"]=_watch_elapsed;return result
func _report()->Dictionary:
	var result:=super._report();result["stage"]="watch_observation_v021";result["watch"]={"running":_watch_running,"elapsed":_watch_elapsed,"events":_watch_cursor};result["experience_checks"]=_experience_checks
	result["comparison_note"]="操作整理・画質比較・限定した足先補正・写真メモを含む3分の見守り試作。音と本編の結末は未確定。"
	return result
func _check_experience(key:String,passed:bool)->void:
	_experience_checks[key]=passed
	if not passed:_errors.append("観察体験の確認に失敗: "+key)
func _experience_capture(directory:String)->void:
	if DisplayServer.get_name()=="headless" or not directory.is_absolute_path():get_tree().quit(1);return
	DirAccess.make_dir_recursive_absolute(directory)
	# 写真・記録のテストは通常の利用者フォルダと分ける。
	_photos_dir=directory.path_join("photos");_journal.path=directory.path_join("journal.json");_journal.load_entries();_refresh_history()
	await get_tree().create_timer(1.5).timeout
	await _input_smoke();_begin_input_smoke()
	_reset_observation();_prepare_light_still()
	_panel.show();_details.show();_sections.current_tab=0;_fit_panel()
	await _save_frame(directory.path_join("organized_ui.png"))
	# 1本/3本×画質3段階を同じ全景で計測。
	for count in [1,3]:
		_set_tree_count(count);_set_view("overview")
		for mode in QUALITY:
			_set_quality(mode);await get_tree().create_timer(.5).timeout
			_frame_ms.clear();_measure=true;await get_tree().create_timer(1.5).timeout;_measure=false
			var stats:=super._report()
			_benchmarks.append({"trees":count,"quality":mode,"mean_ms":stats["frame_ms_mean"],"p95_ms":stats["frame_ms_p95"],"samples":stats["sample_count"],"grass_instances":_new_grass.get_stats()["instances"],"draw_calls":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)})
			await _save_frame(directory.path_join("quality_%d_%s.png" % [count,mode]))
	_reset_observation();_prepare_light_still()
	for perch in ["stump","trunk","ground"]:
		_motion.place(perch);_set_view("closeup");_prepare_light_still()
		_contact.active=false;_skeleton.reset_bone_poses();_player.seek(0,true);_player.advance(0)
		await _save_frame(directory.path_join("contact_"+perch+"_before.png"))
		_contact.active=true;_skeleton.reset_bone_poses();_player.seek(0,true);_player.advance(0)
		await _save_frame(directory.path_join("contact_"+perch+".png"))
		_check_experience("contact_"+perch,_contact.corrected>0 and _contact.max_correction<=.00401)
	_note.text="幹で蝉を眺めた";var photo:Dictionary=await _take_photo()
	_check_experience("photo_and_journal",photo.get("ok",false) and _journal.entries.size()>0)
	_sections.current_tab=2;await _save_frame(directory.path_join("journal_ui.png"))
	_note.grab_focus();var count_before:int=_journal.entries.size();await _inject_key(KEY_P)
	_check_experience("typing_does_not_take_photo",_journal.entries.size()==count_before);_note.release_focus()
	# 最後に実時間の3分を一度だけ動かし、停止や増殖がないかも確かめる。
	_sections.current_tab=0;_toggle_watch();var started:=Time.get_ticks_msec();var last_mark:=-1
	while _watch_running and Time.get_ticks_msec()-started<195000:
		await get_tree().create_timer(1.0).timeout
		var mark:=int(_watch_elapsed)/30
		if mark!=last_mark:
			last_mark=mark
			print("WATCH_SOAK_PROGRESS "+str(int(_watch_elapsed)))
		if int(_watch_elapsed) in [30,75,150]:await _save_frame(directory.path_join("watch_%03d.png" % int(_watch_elapsed)))
	_check_experience("real_three_minutes_completed",_watch_elapsed>=180 and not _watch_running and _paused)
	_check_experience("bounded_leaves",_trees.all(func(tree:Node3D)->bool:return tree.falling.get_stats()["active"]<=8))
	_check_experience("watch_six_events",_watch_cursor==6)
	await _save_frame(directory.path_join("watch_end.png"))
	_end_input_smoke();_write_report(directory)
	print("EXPERIENCE_DONE "+JSON.stringify({"errors":_errors,"screen":get_window().current_screen}))
	get_tree().quit(0 if _errors.is_empty() else 1)
