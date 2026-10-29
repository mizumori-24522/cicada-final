extends "res://observation/shadow_observation.gd"
const FALLING_LEAVES = preload("res://observation/falling_leaves.gd")
var _falling: Node3D
var _fall_toggle: CheckButton
var _fall_preview: Button
var _fall_focus := -1
var _fall_checks := {}
var _fall_capture_dir := ""

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--falling-captures="):
			_automated=true;_fall_capture_dir=arg.trim_prefix("--falling-captures=")
		elif arg=="--falling-validate":_automated=true
	await super._ready()
	if not _errors.is_empty():return
	_falling=FALLING_LEAVES.new();_falling.name="FallingLeaves";add_child(_falling)
	_check_fall("source_configured",_falling.configure(self,_leaf_node,_leaf_detail._simple))
	_sync_fall_ui()
	if not _fall_capture_dir.is_empty():_fall_capture.call_deferred(_fall_capture_dir)
	else:
		for arg in OS.get_cmdline_user_args():
			if arg=="--falling-validate":_validate.call_deferred()

func _build_ui() -> void:
	super._build_ui()
	var section:=VBoxContainer.new()
	_fall_toggle=CheckButton.new();_fall_toggle.text="時折、葉が落ちる"
	_fall_toggle.set_pressed_no_signal(true);_fall_toggle.toggled.connect(_set_falling_enabled)
	section.add_child(_fall_toggle)
	_fall_preview=_button("一枚落として見る",_preview_leaf);section.add_child(_fall_preview)
	var hint:=Label.new();hint.text="葉を追って観察します。Oで全景へ。";hint.add_theme_font_size_override("font_size",12);section.add_child(hint)
	_ui_box.add_child(section);_ui_box.move_child(section,3)

func _process(delta:float) -> void:
	super._process(delta)
	_sync_fall_ui()
	# 描画だけの子の処理を待たず、前フレームの葉位置へカメラを追従。停止時も回転可能。
	if _view_name=="falling_leaf" and is_instance_valid(_falling):
		var point:Variant=_falling.focus_position(_fall_focus)
		if point is Vector3:
			_target=point;_update_camera()

func _sync_fall_ui() -> void:
	if not is_instance_valid(_falling):return
	var available:=_leaf_node.is_visible_in_tree()
	_fall_preview.disabled=not available
	_fall_toggle.disabled=not available
	_fall_toggle.set_pressed_no_signal(_falling.get_stats()["enabled"])

func _set_falling_enabled(value:bool) -> void:
	if not is_instance_valid(_falling):return
	_falling.set_enabled(value);_sync_fall_ui()

func _preview_leaf() -> void:
	if not is_instance_valid(_falling):return
	_set_falling_enabled(true)
	var id:int=_falling.drop_one(true)
	if id<0:return
	_fall_focus=id
	var point:Vector3=_falling.focus_position(id)
	var eye:=point+Vector3(.7,.45,1.2)
	_manifest["cameras"]["falling_leaf"]={"position":[eye.x,eye.y,eye.z],"target":[point.x,point.y,point.z],"fov_deg":45.0}
	_set_view("falling_leaf")

func _reset_observation() -> void:
	super._reset_observation()
	_fall_focus=-1
	if is_instance_valid(_falling):
		_falling.set_enabled(true);_falling.reset_effect();_sync_fall_ui()

func _report() -> Dictionary:
	var result:=super._report();result["stage"]="falling_leaf_observation_v014"
	result["falling_leaves"]=_falling.get_stats() if is_instance_valid(_falling) else {}
	result["falling_checks"]=_fall_checks
	result["comparison_note"]="実際の樹冠の葉位置から少数の装飾用の葉を発生。草と共通の時計で落下・風流れ・接触後の消去を進める。既存の樹冠の枚数・距離表示は変更しない。"
	return result

func _check_fall(key:String,passed:bool) -> void:
	_fall_checks[key]=passed
	if not passed:_errors.append("落ち葉の確認に失敗: "+key)

func _validate() -> void:
	_check_fall("bounded_pool",_falling._pool.size()==8)
	await super._validate()

func _fall_capture(directory:String) -> void:
	if DisplayServer.get_name()=="headless" or not directory.is_absolute_path():get_tree().quit(1);return
	DirAccess.make_dir_recursive_absolute(directory)
	await get_tree().create_timer(1.5).timeout
	await _input_smoke()
	_begin_input_smoke();_reset_observation();_prepare_light_still()
	_falling.set_process(false);_preview_leaf()
	_panel.hide();_restore_button.hide()
	var first:Variant=_falling.focus_position(_fall_focus)
	var body:Transform3D=_cicada.global_transform
	var perches:Dictionary=_perches.duplicate(true)
	var frames:="/tmp/semifinal-falling-frames-%d" % OS.get_process_id()
	DirAccess.make_dir_recursive_absolute(frames)
	# 同じ1枚を実装の固定刻みで進め、保存画像だけでGIFを組む。
	for i in 40:
		_set_capture_time(i*.4,.5)
		if i>0:_falling.advance(.4,.5,Vector2(.92,.39))
		var point:Variant=_falling.focus_position(_fall_focus)
		if point is Vector3:_target=point;_update_camera()
		await _save_frame(frames.path_join("frame_%02d.png" % i))
		if i in [0,10,20,30,39]:await _save_frame(directory.path_join("leaf_%02d.png" % i))
	_check_fall("preview_moved_down",_falling.focus_position(_fall_focus) is Vector3 and _falling.focus_position(_fall_focus).y<first.y-2)
	_check_fall("world_body_perches_unchanged",_cicada.global_transform.is_equal_approx(body) and _perches==perches)
	_apply_lighting("evening");await _save_frame(directory.path_join("leaf_evening.png"))
	_apply_lighting("noon")
	# 実時間でもSpace相当の停止・再開を確かめる。
	_falling._last_grass_clock=float(_grass.get_stats()["wind_time"])
	_falling.set_process(true);_set_paused(false)
	var before:float=_falling.get_stats()["clock"]
	await get_tree().create_timer(.25).timeout
	_check_fall("shared_clock_advances",float(_falling.get_stats()["clock"])>before)
	_set_paused(true)
	var frozen:Array=_falling.snapshot()
	await get_tree().create_timer(.25).timeout
	_check_fall("pause_freezes_leaves",_falling.snapshot()==frozen)
	# 接触・消去まで同じ実装を進めて静止画へ残す。
	_falling.set_process(false)
	for i in 20:_falling.advance(.5,.5,Vector2(.92,.39))
	_check_fall("surface_contact_recorded",_falling.get_stats()["landed"]>0)
	_check_fall("expired_leaves_released",_falling.get_stats()["removed"]>0)
	_set_view("overview");await _save_frame(directory.path_join("overview.png"))
	_reset_observation();_preview_leaf();_set_paused(true)
	_panel.show();_details.show();_details_button.text="詳細を閉じる";_fit_panel()
	await _save_frame(directory.path_join("ui.png"))
	_check_fall("reset_on",_falling.get_stats()["enabled"] and _fall_toggle.button_pressed)
	_end_input_smoke();_falling.set_process(true)
	_write_report(directory)
	var file:=FileAccess.open(directory.path_join("frames_path.txt"),FileAccess.WRITE)
	if file:file.store_string(frames)
	print("FALLING_STAGE14_DONE "+JSON.stringify({"errors":_errors,"window_screen":get_window().current_screen,"frames":frames}))
	if not _stay_open or not _errors.is_empty():get_tree().quit(0 if _errors.is_empty() else 1)
	else:
		if is_instance_valid(_save_timer):_save_timer.stop()
		_preferences_path="user://observation_session.cfg";_restore_preferences();_automated=false;_set_paused(false)
