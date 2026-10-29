extends "res://observation/falling_leaf_observation.gd"
const WIND_GUST = preload("res://observation/wind_gust.gd")
const GUST_TREE_WIND = preload("res://observation/gust_tree_wind.gd")
var _gust:Node
var _gust_toggle:CheckButton
var _gust_status:Label
var _gust_checks:Dictionary={}
var _gust_capture_dir:=""

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--gust-captures="):
			_automated=true;_gust_capture_dir=arg.trim_prefix("--gust-captures=")
		elif arg=="--gust-validate":_automated=true
	await super._ready()
	if not _errors.is_empty():return
	_gust=WIND_GUST.new();add_child(_gust);_gust.configure(self)
	# 旧シーン・旧ヘルパーの資源は編集せず、このシーンだけ差し替える。
	_tree_wind.set_enabled(false);_tree_wind.free()
	_tree_wind=GUST_TREE_WIND.new();add_child(_tree_wind)
	_check_gust("tree_adapter_configured",_tree_wind.configure(self,_tree_game.get_node("TreeBranchesGame"),_leaf_node))
	_sync_gust_ui()
	if not _gust_capture_dir.is_empty():_gust_capture.call_deferred(_gust_capture_dir)
	else:
		for arg in OS.get_cmdline_user_args():
			if arg=="--gust-validate":_validate.call_deferred()

func _build_ui() -> void:
	super._build_ui()
	for node in _ui_box.get_children():
		if node is Label and node.text=="風の強さ（草・木）":node.text="風の強さ（基準）"
	var section:=VBoxContainer.new()
	_gust_toggle=CheckButton.new();_gust_toggle.text="風にゆらぎを加える"
	_gust_toggle.set_pressed_no_signal(true);_gust_toggle.toggled.connect(_set_gust_enabled)
	section.add_child(_gust_toggle)
	section.add_child(_button("ひと吹き試す",_try_gust))
	_gust_status=Label.new();_gust_status.add_theme_font_size_override("font_size",12)
	section.add_child(_gust_status)
	_ui_box.add_child(section);_ui_box.move_child(section,3)

func _process(delta:float) -> void:
	super._process(delta);_sync_gust_ui()

func _sync_gust_ui() -> void:
	if not is_instance_valid(_gust):return
	var stats:Dictionary=_gust.get_stats()
	_gust_toggle.set_pressed_no_signal(stats["enabled"])
	_gust_status.text="今の風 %.2f ／ 基準 %.2f\nGで草、Lで枝葉を観察できます。" % [stats["effective_strength"],stats["base_strength"]]

func _set_gust_enabled(value:bool) -> void:
	if is_instance_valid(_gust):_gust.set_enabled(value);_tree_wind.apply_clock();_sync_gust_ui()

func _try_gust() -> void:
	if is_instance_valid(_gust):_gust.trigger();_tree_wind.apply_clock();_sync_gust_ui()

func _apply_grass_mode(mode:String) -> bool:
	var accepted:=super._apply_grass_mode(mode)
	if accepted and is_instance_valid(_gust):_gust.apply_clock();_tree_wind.apply_clock()
	return accepted

func _reset_observation() -> void:
	super._reset_observation()
	if is_instance_valid(_gust):_gust.reset();_tree_wind.apply_clock();_sync_gust_ui()

func _set_capture_time(time:float,strength:float) -> void:
	super._set_capture_time(time,strength)
	if is_instance_valid(_gust):_gust.apply_clock();_tree_wind.apply_clock();_sync_gust_ui()

func _report() -> Dictionary:
	var result:=super._report();result["stage"]="gust_observation_v015"
	result["wind_gust"]=_gust.get_stats() if is_instance_valid(_gust) else {}
	result["gust_checks"]=_gust_checks
	result["comparison_note"]="草と共通時計の7秒の風の波を24秒ごとに加える。保存する基準風量は固定し、描画風量だけを草・枝葉・落ち葉へ共通化。音は未導入。"
	return result

func _check_gust(key:String,passed:bool) -> void:
	_gust_checks[key]=passed
	if not passed:_errors.append("風のゆらぎの確認に失敗: "+key)

func _validate() -> void:
	_check_gust("base_preserved",is_equal_approx(float(_settings_snapshot()["wind_strength"]),float(_gust.get_stats()["base_strength"])))
	await super._validate()

func _gust_capture(directory:String) -> void:
	if DisplayServer.get_name()=="headless" or not directory.is_absolute_path():get_tree().quit(1);return
	DirAccess.make_dir_recursive_absolute(directory)
	await get_tree().create_timer(1.5).timeout
	await _input_smoke()
	_begin_input_smoke();_reset_observation();_prepare_light_still()
	_falling.set_process(false)
	_panel.hide();_restore_button.hide()
	var frames:="/tmp/semifinal-gust-frames-%d" % OS.get_process_id()
	DirAccess.make_dir_recursive_absolute(frames)
	_set_view("grass");_set_capture_time(0,.5);_gust.trigger()
	var camera:=_camera.global_transform
	for i in 40:
		_set_capture_time(i*.2,.5)
		await _save_frame(frames.path_join("frame_%02d.png" % i))
		if i in [0,17,35]:await _save_frame(directory.path_join("grass_%02d.png" % i))
	_check_gust("grass_camera_fixed",_camera.global_transform.is_equal_approx(camera))
	# 同じ位相の一定風とゆらぎのピークを、草と枝葉のそれぞれで比べる。
	for view in ["grass","leaves"]:
		_set_view(view)
		_gust.reset();_set_capture_time(0,.5);_gust.trigger();_set_capture_time(3.5,.5)
		await _save_frame(directory.path_join(view+"_peak.png"))
		var peak:float=_gust.get_stats()["effective_strength"]
		_check_gust(view+"_grass_tree_same_peak",is_equal_approx(float(_grass._material.get_shader_parameter("wind_strength")),peak) and is_equal_approx(float(_tree_wind.get_stats()["wind_strength"]),peak))
		# OFFへの遷移を進めず、一定風の比較は専用ヘルパーを一時的に止めて描画する。
		_gust.set_process(false)
		for grass in [_new_grass,_legacy_grass]:grass._material.set_shader_parameter("wind_strength",.5)
		for item in _tree_wind._items:item["wind"].set_shader_parameter("wind_strength",.5)
		_tree_wind.set_process(false)
		await _save_frame(directory.path_join(view+"_constant.png"))
		_tree_wind.set_process(true);_gust.set_process(true);_gust.apply_clock();_tree_wind.apply_clock()
	# 動く落ち葉も同じ実効風量を読む。段階14と同じ固定刻みで確認する。
	_gust.reset();_set_capture_time(0,.5);_gust.trigger();_falling.reset_effect();_preview_leaf()
	var start:Vector3=_falling.focus_position(_fall_focus)
	for i in 40:
		_set_capture_time((i+1)*.1,.5)
		_falling.advance(.1,float(_gust.get_stats()["effective_strength"]),Vector2(.92,.39))
	var point:Vector3=_falling.focus_position(_fall_focus);_target=point;_update_camera()
	await _save_frame(directory.path_join("leaf_in_gust.png"))
	_check_gust("falling_leaf_drifts",point.x>start.x+.3 and point.y<start.y-1)
	_apply_lighting("evening");_set_view("grass")
	await _save_frame(directory.path_join("grass_evening.png"))
	_set_paused(false);_falling._last_grass_clock=float(_grass.get_stats()["wind_time"]);_falling.set_process(true)
	var before:float=_gust.get_stats()["wind_time"]
	await get_tree().create_timer(.25).timeout
	_check_gust("shared_clock_advances",float(_gust.get_stats()["wind_time"])>before)
	_set_paused(true);var frozen:Dictionary=_gust.get_stats();var leaf_state:Array=_falling.snapshot()
	await get_tree().create_timer(.25).timeout
	_check_gust("pause_freezes_gust_and_leaves",_gust.get_stats()==frozen and _falling.snapshot()==leaf_state)
	_set_capture_time(5,0)
	_check_gust("zero_wind_reaches_all",is_zero_approx(float(_gust.get_stats()["effective_strength"])) and is_zero_approx(float(_tree_wind.get_stats()["wind_strength"])) and is_zero_approx(float(_grass._material.get_shader_parameter("wind_strength"))))
	_reset_observation();_set_view("grass")
	_panel.show();_details.show();_details_button.text="詳細を閉じる";_fit_panel()
	await _save_frame(directory.path_join("ui.png"))
	_check_gust("reset_on_base_half",_gust.get_stats()["enabled"] and is_equal_approx(float(_gust.get_stats()["effective_strength"]),.5))
	_end_input_smoke();_write_report(directory)
	var file:=FileAccess.open(directory.path_join("frames_path.txt"),FileAccess.WRITE)
	if file:file.store_string(frames)
	print("GUST_STAGE15_DONE "+JSON.stringify({"errors":_errors,"window_screen":get_window().current_screen,"frames":frames}))
	if not _stay_open or not _errors.is_empty():get_tree().quit(0 if _errors.is_empty() else 1)
	else:
		if is_instance_valid(_save_timer):_save_timer.stop()
		_preferences_path="user://observation_session.cfg";_restore_preferences();_automated=false
