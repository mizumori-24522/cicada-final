extends "res://observation/leaf_observation.gd"
const TREE_WIND = preload("res://observation/tree_wind.gd")
const WIND_ASSET = preload("res://models/environment/tree_wind_v001.glb")
var _tree_wind: Node
var _tree_wind_toggle: CheckButton
var _wind_capture_dir := ""
var _wind_checks := {}
var _wind_benchmarks: Array[Dictionary] = []

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--wind-captures="):
			_automated = true; _wind_capture_dir = arg.trim_prefix("--wind-captures=")
		elif arg == "--wind-validate": _automated = true
	await super._ready()
	if not _errors.is_empty(): return
	var asset := WIND_ASSET.instantiate() as Node3D
	var branches := _tree_game.get_node("TreeBranchesGame") as MeshInstance3D
	var source_branches := asset.find_child("TreeBranchesGame",true,false) as MeshInstance3D
	var source_near := asset.find_child("TreeLeavesGame",true,false) as MeshInstance3D
	var source_simple := asset.find_child("TreeLeavesSimple",true,false) as MeshInstance3D
	if source_branches==null or source_near==null or source_simple==null:
		_errors.append("風用の枝と葉が揃っていません");asset.free();get_tree().quit(1);return
	_check_wind("wind_transforms_match",branches.transform.is_equal_approx(source_branches.transform) and _leaf_node.transform.is_equal_approx(source_near.transform) and _leaf_node.transform.is_equal_approx(source_simple.transform))
	branches.mesh=source_branches.mesh
	_leaf_detail.replace_meshes(source_near.mesh,source_simple.mesh)
	asset.free()
	_tree_wind=TREE_WIND.new();add_child(_tree_wind)
	_check_wind("wind_configured",_tree_wind.configure(self,branches,_leaf_node))
	_manifest["cameras"]["leaves"]={"position":[-6.0,9.2,-1.5],"target":[-5.4,9.4,-5.5],"fov_deg":45.0}
	if not _wind_capture_dir.is_empty(): _wind_capture.call_deferred(_wind_capture_dir)
	else:
		for arg in OS.get_cmdline_user_args():
			if arg=="--wind-validate":_validate.call_deferred()

func _build_ui() -> void:
	super._build_ui()
	for child in _ui_box.get_children():
		if child is Label and child.text=="草の風の強さ":child.text="風の強さ（草・木）"
	var row := _header.get_child(3) as HBoxContainer
	row.add_child(_button("葉 L",_set_view.bind("leaves")))
	_tree_wind_toggle=CheckButton.new();_tree_wind_toggle.text="木の風揺れ"
	_tree_wind_toggle.tooltip_text="新版の木の細枝と葉へ適用。風の強さは草と共通です。"
	_tree_wind_toggle.set_pressed_no_signal(true)
	_tree_wind_toggle.toggled.connect(_set_tree_wind)
	_ui_box.add_child(_tree_wind_toggle);_ui_box.move_child(_tree_wind_toggle,3)

func _set_tree_wind(value: bool) -> void:
	if is_instance_valid(_tree_wind):_tree_wind.set_enabled(value)
	_tree_wind_toggle.set_pressed_no_signal(value)

func _update_environment_visibility() -> void:
	super._update_environment_visibility()
	if is_instance_valid(_tree_wind_toggle):_tree_wind_toggle.disabled=_tree_mode!="game" or _environment_variant!="new"

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_L:
		_set_view("leaves");get_viewport().set_input_as_handled();return
	super._unhandled_input(event)

func _reset_observation() -> void:
	super._reset_observation()
	if is_instance_valid(_tree_wind):_set_tree_wind(true);_tree_wind.apply_clock()

func _report() -> Dictionary:
	var result := super._report();result["stage"]="wind_observation_v011"
	result["tree_wind"]=_tree_wind.get_stats() if is_instance_valid(_tree_wind) else {}
	result["wind_checks"]=_wind_checks
	result["wind_benchmarks"]=_wind_benchmarks
	result["comparison_note"]="同じ時計・風向・強さを草から読み、幹に近い細枝を固定し先端と葉を揺らす。太い幹と蝉の足場は静止。葉の近/簡略メッシュで根元/先端に同じ重みを付ける。"
	return result

func _check_wind(key: String, passed: bool) -> void:
	_wind_checks[key]=passed
	if not passed:_errors.append("木の風の確認に失敗: "+key)

func _validate() -> void:
	_check_wind("two_wind_targets",int(_tree_wind.get_stats()["targets"])==2)
	await super._validate()

func _set_capture_time(time: float, strength: float) -> void:
	for grass in [_new_grass,_legacy_grass]:
		grass._wind_time=time;grass._apply_clock();grass.set_wind_strength(strength)
	_tree_wind.apply_clock()

func _wind_capture(directory: String) -> void:
	if DisplayServer.get_name()=="headless" or not directory.is_absolute_path():get_tree().quit(1);return
	DirAccess.make_dir_recursive_absolute(directory)
	await get_tree().create_timer(1.5).timeout
	await _input_smoke()
	await _inject_key(KEY_L)
	_check_wind("leaf_view_key",_view_name=="leaves")
	_begin_input_smoke() # 比較の間にOSのマウス移動が混ざらないようにする。
	_reset_observation();_prepare_light_still();_set_view("leaves")
	_panel.hide();_restore_button.hide()
	_set_capture_time(0,0)
	_set_tree_wind(false)
	await _save_frame(directory.path_join("baseline.png"))
	_set_tree_wind(true)
	await _save_frame(directory.path_join("wind_zero.png"))
	var temporary := "/tmp/semifinal-wind-frames-%d" % OS.get_process_id()
	DirAccess.make_dir_recursive_absolute(temporary)
	var camera := _camera.global_transform
	for i in 16:
		_set_capture_time(i*0.2,1.0)
		await _save_frame(temporary.path_join("frame_%02d.png" % i))
		if i in [0,5,10,15]:await _save_frame(directory.path_join("wind_%02d.png" % i))
	_check_wind("capture_camera_fixed",_camera.global_transform.is_equal_approx(camera))
	_set_capture_time(1,1)
	_set_leaf_mode("near");await _save_frame(directory.path_join("wind_near.png"))
	_set_leaf_mode("simple");await _save_frame(directory.path_join("wind_simple.png"))
	_check_wind("lod_preserves_wind_clock",is_equal_approx(float(_tree_wind.get_stats()["wind_time"]),1.0))
	_set_leaf_mode("auto");_apply_lighting("evening")
	await _save_frame(directory.path_join("wind_evening.png"))
	# 通常の時間進行・停止も実描画の起動で確認する。
	_set_paused(false)
	await get_tree().create_timer(0.3).timeout
	_check_wind("wind_clock_advances",float(_tree_wind.get_stats()["wind_time"])>1.0)
	_set_paused(true)
	var frozen:float=_tree_wind.get_stats()["wind_time"]
	await get_tree().create_timer(0.3).timeout
	_check_wind("pause_freezes_wind",is_equal_approx(float(_tree_wind.get_stats()["wind_time"]),frozen))
	_reset_observation();_player.active=false
	for enabled in [false,true]:
		_set_tree_wind(enabled)
		await get_tree().create_timer(0.5).timeout
		_frame_ms.clear();_measure=true
		await get_tree().create_timer(2.0).timeout
		_measure=false
		var stats:=super._report()
		_wind_benchmarks.append({"wind_enabled":enabled,"frame_ms_mean":stats["frame_ms_mean"],"frame_ms_p95":stats["frame_ms_p95"],"sample_count":stats["sample_count"],"note":"全景・昼・風0.5。蝉だけ停止し草の時計は進行。0.5秒準備後2秒採取。"})
		await _save_frame(directory.path_join("overview_wind_on.png" if enabled else "overview_wind_off.png"))
	_reset_observation();_set_view("leaves")
	_check_wind("reset_wind_on",_tree_wind.get_stats()["enabled"] and _tree_wind_toggle.button_pressed)
	_panel.show();_details.show();_details_button.text="詳細を閉じる";_fit_panel()
	await _save_frame(directory.path_join("ui.png"))
	_end_input_smoke()
	_write_report(directory)
	var file:=FileAccess.open(directory.path_join("frames_path.txt"),FileAccess.WRITE)
	if file:file.store_string(temporary)
	print("WIND_STAGE11_DONE "+JSON.stringify({"errors":_errors,"frames":temporary}))
	if not _stay_open or not _errors.is_empty():get_tree().quit(0 if _errors.is_empty() else 1)
	else:
		if is_instance_valid(_save_timer):_save_timer.stop()
		_preferences_path="user://observation_session.cfg";_restore_preferences();_automated=false
