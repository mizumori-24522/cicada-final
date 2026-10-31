extends "res://observation/presentation_observation.gd"
const LANDSCAPE=preload("res://observation/river_landscape.gd")
const PILOT=preload("res://observation/cicada_pilot.gd")
const RIVER_PERCH=preload("res://observation/river_perch_setup.gd")
const RENDER_BUDGET=preload("res://observation/idle_render_budget.gd")
@export var development_stage:=35
var _river_world:Node3D
var _pilot:Node
var _render_budget:Node
var _river_check:CheckButton
var _river_revision:OptionButton
var _river_flow_check:CheckButton
var _pilot_check:CheckButton
var _pilot_info:Label
var _combined_ready:=false
var _capture_directory:=""
var _combined_checks:Dictionary={}
var _river_benchmarks:Array[Dictionary]=[]
var _pilot_living_before:=true
var _pilot_contact_before:=true
var _capture_driving:=false
var _live_report_path:=""
var _live_report_time:=0.0
var _minimization_probe:Dictionary={}

func _ready()->void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--riverside-captures="):
			_automated=true;_capture_directory=arg.trim_prefix("--riverside-captures=");_photos_dir=_capture_directory.path_join("photos")
		elif arg=="--riverside-validate":_automated=true
		elif arg.begins_with("--riverside-live-report="):
			_automated=true;_live_report_path=arg.trim_prefix("--riverside-live-report=")
	await super._ready()
	if not _errors.is_empty():return
	_render_budget=RENDER_BUDGET.new();add_child(_render_budget);_render_budget.configure(get_window())
	_river_world=LANDSCAPE.new();_river_world.name="RiverLandscape";add_child(_river_world)
	if not _river_world.configure(self,development_stage):_errors.append("川の風景を構成できません");return
	var previous:=_perch_setup
	_perch_setup=RIVER_PERCH.new();add_child(_perch_setup);_perch_setup.adopt(previous);previous.free()
	_pilot=PILOT.new();add_child(_pilot)
	if not _pilot.configure(self):_errors.append("蝉の操作試作を構成できません");return
	_manifest["cameras"].merge({"river_overview":{"position":[3,8,13],"target":[5,2,-4],"fov_deg":43},"river_bank":{"position":[16.3,1.7,6],"target":[12.8,-.1,1],"fov_deg":35},"river_along":{"position":[13.7,1.6,13],"target":[12.5,-.1,-7],"fov_deg":38},"river_plan":{"position":[12.8,29,2],"target":[12.8,0,0],"fov_deg":58}},true)
	_river_revision.select(_river_world.version)
	if development_stage<32:_river_revision.disabled=true
	_combined_ready=true
	await get_tree().physics_frame;await get_tree().physics_frame
	_refresh_bank_perch()
	_show_title()
	if not _capture_directory.is_empty():_capture_combined.call_deferred(_capture_directory)
	else:
		for arg in OS.get_cmdline_user_args():
			if arg=="--riverside-validate":_start_observing();_validate.call_deferred()

func _build_ui()->void:
	super._build_ui()
	var river:=VBoxContainer.new();river.name="川";_sections.add_child(river);_sections.move_child(river,3)
	for item in [["川と大木を眺める","river_overview"],["岸へ寄る","river_bank"],["流れに沿って見る","river_along"],["上から川の形を見る","river_plan"]]:river.add_child(_button(item[0],_set_view.bind(item[1])))
	river.add_child(_button("川辺の蝉を眺める",_view_river_cicada))
	_river_check=CheckButton.new();_river_check.text="川を表示（OFFで元の草原）";_river_check.set_pressed_no_signal(true);_river_check.toggled.connect(_set_river_enabled);river.add_child(_river_check)
	_river_revision=OptionButton.new();_river_revision.add_item("川：最初の形 v001");_river_revision.add_item("川：岸と浅瀬を改良 v002");_river_revision.item_selected.connect(_set_river_version);river.add_child(_river_revision)
	_river_flow_check=CheckButton.new();_river_flow_check.text="水面の動き";_river_flow_check.set_pressed_no_signal(true);_river_flow_check.toggled.connect(func(value:bool)->void:if is_instance_valid(_river_world):_river_world.flow_enabled=value);river.add_child(_river_flow_check)
	var hint:=Label.new();hint.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;hint.custom_minimum_size.x=290;hint.text="川の形と水深を見比べられます。\n裏に回すと描画頻度を抑えます。";river.add_child(hint)
	_pilot_check=CheckButton.new();_pilot_check.text="蝉を操作する（小さな試作）";_pilot_check.toggled.connect(_set_pilot_enabled);_observe_box.add_child(_pilot_check)
	_observe_box.add_child(_button("操作の出発点へ戻る",_reset_pilot))
	_pilot_info=Label.new();_pilot_info.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;_pilot_info.custom_minimum_size.x=290;_pilot_info.add_theme_font_size_override("font_size",12);_observe_box.add_child(_pilot_info)
	_pilot_info.text="WASD／矢印：移動　J：離陸・着地\n飛行中 E：上昇／Q：下降\nSpace：停止　右ドラッグ：視点"

func _set_river_enabled(value:bool)->void:
	if not is_instance_valid(_river_world):return
	_set_pilot_enabled(false)
	if _motion.get_status().get("perch")=="river_bank":_motion.place("stump")
	_river_world.set_enabled(value);_river_check.set_pressed_no_signal(value)
	if value:_refresh_bank_perch.call_deferred()

func _set_river_version(value:int)->void:
	if not is_instance_valid(_river_world):return
	_set_pilot_enabled(false)
	if _motion.get_status().get("perch")=="river_bank":_motion.place("stump")
	if _river_world.set_version(value):_river_revision.select(value);_refresh_bank_perch.call_deferred()

func _update_environment_visibility()->void:
	super._update_environment_visibility()
	if is_instance_valid(_river_world):_river_world.sync_visibility()

func _sync_tree_visibility()->void:
	# 隠す木へ戻す旧自動配置は、操作の持ち主を戻してから実行する。
	if is_instance_valid(_pilot) and _pilot.enabled:_set_pilot_enabled(false)
	super._sync_tree_visibility()

func river_camera_floor(point:Vector3)->float:
	return _river_world.floor_height(point) if is_instance_valid(_river_world) else 0.0

func pilot_surface_allowed(point:Vector3)->bool:
	return point.is_finite() and (not is_instance_valid(_river_world) or not _river_world.contains_water(point))

func _refresh_bank_perch()->void:
	if not is_instance_valid(_river_world) or not _river_world.enabled:return
	await get_tree().physics_frame;await get_tree().physics_frame
	var z:=_bank_gap_z() if _river_world.version==1 else 2.0
	var x:float=LANDSCAPE.PROFILE.center(z)-LANDSCAPE.PROFILE.widths(z).x-LANDSCAPE.PROFILE.bank_widths(z).x-.08 if _river_world.version==1 else 12.8+1.1*sin(z*.17+.5)+.25*sin(z*.47)-(.95+.13*sin(z*.23+.4))-1.25-.08
	var hit:Dictionary=_perch_setup._ray(Vector3(x,3,z),Vector3(x,-3,z))
	if hit.is_empty():return
	var normal:Vector3=hit["normal"]
	var forward:=Vector3.RIGHT-normal*normal.dot(Vector3.RIGHT)
	var perch:=Transform3D(Basis.looking_at(forward.normalized(),normal),hit["position"]+normal*(_perch_setup._foot_distance+.001))
	_motion._perches["river_bank"]=perch
	var target:=perch.origin+normal*.035
	var eye:=target+Vector3(-.30,.015,.11)
	_manifest["cameras"]["river_cicada"]={"position":[eye.x,eye.y,eye.z],"target":[target.x,target.y,target.z],"fov_deg":46}

func _bank_gap_z()->float:
	# 草の根と接写カメラの距離を比べ、既存の草を消さずに隙間を選ぶ。
	var grass:=_river_world.variants[1].find_child("RiverBankGrass",true,false) as MeshInstance3D
	var arrays:Array=grass.mesh.surface_get_arrays(0)
	var vertices:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var colors:PackedColorArray=arrays[Mesh.ARRAY_COLOR]
	var roots:Array[Vector2]=[]
	for i in vertices.size():
		if colors[i].g<.01:
			var point:Vector3=grass.global_transform*vertices[i];roots.append(Vector2(point.x,point.z))
	var best_z:=2.0;var best_score:=-INF
	for i in 61:
		var z:float=-4.0+i*.2
		var x:float=LANDSCAPE.PROFILE.center(z)-LANDSCAPE.PROFILE.widths(z).x-LANDSCAPE.PROFILE.bank_widths(z).x-.08
		var point:=Vector2(x,z);var eye:=point+Vector2(-.30,.11)
		var gap:=.60
		for plant in roots:gap=minf(gap,minf(plant.distance_to(point),plant.distance_to(eye)))
		var score:=gap-absf(z-2)*.004
		if score>best_score:best_score=score;best_z=z
	return best_z

func _view_river_cicada()->void:
	if _watch_running:return
	_set_pilot_enabled(false);_set_river_enabled(true);await _refresh_bank_perch()
	if _motion._perches.has("river_bank"):_set_paused(false);_motion.place("river_bank");_set_view("river_cicada")

func _set_pilot_enabled(value:bool)->void:
	if not is_instance_valid(_pilot):return
	if value and (_watch_running or (is_instance_valid(_cover) and _cover.visible)):_pilot_check.set_pressed_no_signal(false);return
	if value==_pilot.enabled:return
	if value:_pilot_living_before=_living_enabled;_pilot_contact_before=_contact.active
	var accepted:bool=_pilot.set_enabled(value)
	_pilot_check.set_pressed_no_signal(_pilot.enabled)
	if not accepted:return
	_living_enabled=false if value else _pilot_living_before
	_contact.active=false if value else _pilot_contact_before
	_player.speed_scale=1.0
	if value:_motion.set_process(false);_set_view("closeup")
	else:_pilot_info.text="WASD／矢印：移動　J：離陸・着地\n飛行中 E：上昇／Q：下降\nSpace：停止　右ドラッグ：視点"

func _reset_pilot()->void:
	if is_instance_valid(_pilot) and _pilot.enabled:_pilot.reset_trial();_set_view("closeup")

func _set_paused(value:bool)->void:
	super._set_paused(value)
	if is_instance_valid(_pilot) and _pilot.enabled:_motion.set_process(false)

func _process(delta:float)->void:
	super._process(delta)
	if not _capture_driving and not _live_report_path.is_empty() and _live_report_path.is_absolute_path() and _combined_ready:
		_live_report_time+=delta
		if _live_report_time>.5:
			_live_report_time=0
			var file:=FileAccess.open(_live_report_path,FileAccess.WRITE)
			if file:file.store_string(JSON.stringify({"pilot":_pilot.get_stats(),"budget":_render_budget.get_stats(),"paused":_paused,"view":_view_name,"mode":get_window().mode,"focused":get_window().has_focus(),"screen":get_window().current_screen,"position":str(get_window().position),"size":str(get_window().size),"errors":_errors}))
	if not is_instance_valid(_pilot) or not _pilot.enabled:return
	_motion.set_process(false);_player.speed_scale=1.0
	var stats:Dictionary=_pilot.get_stats()
	var mode_name:String={"ground":"地上","flying":"飛行","landing":"着地中","perched":"幹に着地"}.get(stats.get("mode",""),"")
	_pilot_info.text="操作中：%s\nWASD／矢印：移動　J：離陸・着地\nE：上昇／Q：下降　Space：停止\n%s" % [mode_name,stats.get("message","")]
	_selected_place.disabled=true;_selected_fly.disabled=true

func _physics_process(delta:float)->void:
	if _capture_driving:return
	if not is_instance_valid(_pilot) or not _pilot.enabled:return
	if _cover.visible or get_viewport().gui_get_focus_owner() is LineEdit:return
	var input_dir:=Vector2(float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT))-float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)),float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN))-float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)))
	var vertical:=float(Input.is_physical_key_pressed(KEY_E))-float(Input.is_physical_key_pressed(KEY_Q))
	_pilot.step(delta,input_dir,vertical)

func _unhandled_input(event:InputEvent)->void:
	if is_instance_valid(_pilot) and _pilot.enabled and not _cover.visible and not get_viewport().gui_get_focus_owner() is LineEdit and event is InputEventKey:
		if _pilot.handle_key(event):get_viewport().set_input_as_handled();return
	super._unhandled_input(event)

func _set_state(index:int)->void:
	if is_instance_valid(_pilot) and _pilot.enabled:_set_pilot_enabled(false)
	super._set_state(index)

func _place(key:String)->void:
	_set_pilot_enabled(false);super._place(key)

func _place_selected_tree()->void:
	_set_pilot_enabled(false);super._place_selected_tree()

func _fly_selected_tree()->void:
	_set_pilot_enabled(false);super._fly_selected_tree()

func _view_shell_pair()->void:
	_set_pilot_enabled(false);super._view_shell_pair()

func _toggle_watch()->void:
	_set_pilot_enabled(false);super._toggle_watch()

func _reset_observation()->void:
	_set_pilot_enabled(false);super._reset_observation()
	if is_instance_valid(_river_world):
		_river_world.flow_time=0;_river_world.flow_enabled=true;_river_flow_check.set_pressed_no_signal(true);_set_river_enabled(true)

func _journal_context()->Dictionary:
	var context:=super._journal_context()
	if is_instance_valid(_pilot) and _pilot.enabled:context["action"]=_pilot.get_stats().get("action","");context["perch"]="player_trial"
	if is_instance_valid(_river_world):context["river"]=_river_world.get_stats()["version"] if _river_world.enabled else "off"
	return context

func _ground_stats()->Dictionary:
	var stats:=super._ground_stats()
	if is_instance_valid(_river_world):stats["geometry_changed"]=_river_world.enabled;stats["river"]=_river_world.get_stats()["version"]
	return stats

func _report()->Dictionary:
	var result:=super._report();result["stage"]="riverside_observation_v%03d" % development_stage
	result["river"]=_river_world.get_stats() if is_instance_valid(_river_world) else {}
	result["pilot"]=_pilot.get_stats() if is_instance_valid(_pilot) else {}
	result["render_budget"]=_render_budget.get_stats() if is_instance_valid(_render_budget) else {}
	result["combined_checks"]=_combined_checks;result["river_benchmarks"]=_river_benchmarks
	result["window_minimization_probe"]=_minimization_probe
	result["comparison_note"]="川を最新の観察へ統合し、岸・水深・風を比較。直接操作は小さな仮の試作。"
	return result

func _capture_combined(directory:String)->void:
	if DisplayServer.get_name()=="headless" or not directory.is_absolute_path():get_tree().quit(1);return
	DirAccess.make_dir_recursive_absolute(directory);await get_tree().create_timer(1.0).timeout
	await _save_frame(directory.path_join("title.png"));_start_observing();await _input_smoke()
	_begin_input_smoke();_capture_driving=true
	_reset_observation();_prepare_light_still();_panel.hide();_restore_button.hide()
	for revision in _river_world.variants.size():
		_set_river_version(revision);await get_tree().physics_frame;await get_tree().physics_frame
		for key in ["river_overview","river_bank","river_along","river_plan"]:
			_set_view(key);await get_tree().create_timer(.2).timeout
			await _save_frame(directory.path_join("%s_%s.png" % [key,"v001" if revision==0 else "v002"]))
	_set_river_version(_river_world.variants.size()-1);await _view_river_cicada();_prepare_light_still()
	await _save_frame(directory.path_join("cicada_by_river.png"))
	_set_view("river_bank");_apply_lighting("evening");await _save_frame(directory.path_join("river_evening.png"));_apply_lighting("noon")
	# 同じ画角・画質・描画上限で短い比較。速度向上の判定は行わない。
	_render_budget.measurement_mode=true;_render_budget._sync()
	for view in ["river_overview","river_bank"]:
		_set_view(view)
		for on in [false,true]:
			_set_river_enabled(on);await get_tree().create_timer(.6).timeout
			_frame_ms.clear();_measure=true;await get_tree().create_timer(2.0).timeout;_measure=false
			var stats:Dictionary=super._report()
			_river_benchmarks.append({"view":view,"river":on,"mean_ms":stats["frame_ms_mean"],"p95_ms":stats["frame_ms_p95"],"samples":stats["sample_count"],"cap":Engine.max_fps,"focused":get_window().has_focus(),"draw_calls":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)})
	_set_river_enabled(true);_set_paused(false);_set_pilot_enabled(true)
	_render_budget.measurement_mode=false;_render_budget._sync()
	var before:Vector3=_cicada.global_position
	for i in 30:_pilot.step(1.0/60.0,Vector2(0,-1),0)
	_combined_checks["player_walks"]=_cicada.global_position.distance_to(before)>.01
	_pilot.takeoff_or_land();_set_paused(true);_player.seek(.1,true);_update_camera();await get_tree().process_frame
	await _save_frame(directory.path_join("player_flight.png"))
	_combined_checks["flight_uses_wings"]=_player.current_animation=="Fly"
	_panel.show();_details.show();_sections.current_tab=0;_fit_panel();await get_tree().process_frame
	await _save_frame(directory.path_join("pilot_ui.png"))
	_set_pilot_enabled(false);_set_view("river_bank");_note.text="川の流れと、木陰の蝉を眺めた。"
	_sections.current_tab=3;_fit_panel();await get_tree().process_frame
	await _save_frame(directory.path_join("river_ui.png"))
	var photo:Dictionary=await _take_photo();_combined_checks["photo_saved"]=photo.get("ok",false);_combined_checks["photo_chosen"]=_choose_keepsake()
	_finish_visit();await _save_frame(directory.path_join("ending.png"));_combined_checks["ending_photo"]=_cover_image.texture!=null
	# 実ウィンドウの最小化と復帰を確認し、試験終了時は必ず通常モードへ戻す。
	var previous_mode:=get_window().mode;get_window().mode=Window.MODE_MINIMIZED
	await get_tree().create_timer(2.0).timeout;_render_budget._sync()
	_minimization_probe={"requested":true,"native_minimized":get_window().mode==Window.MODE_MINIMIZED,"focused":get_window().has_focus(),"fps_cap":Engine.max_fps}
	_combined_checks["inactive_fps_cap"]=Engine.max_fps==12 and not get_window().has_focus()
	get_window().mode=previous_mode;await get_tree().create_timer(.4).timeout;_render_budget._sync()
	_combined_checks["restored_fps_cap"]=Engine.max_fps in [12,60]
	_show_title();_write_report(directory)
	_end_input_smoke();_capture_driving=false
	print("RIVERSIDE_DONE "+JSON.stringify(_combined_checks))
	var passed:bool=_errors.is_empty() and _combined_checks.values().all(func(value:bool)->bool:return value)
	if _live_report_path.is_empty() or not passed:get_tree().quit(0 if passed else 1)
