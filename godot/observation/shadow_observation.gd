extends "res://observation/bark_observation.gd"
const SHADOW_DETAIL = preload("res://observation/shadow_detail.gd")
var _shadow_detail: RefCounted
var _shadow_toggle: CheckButton
var _shadow_checks := {}
var _shadow_photos := {}
var _shadow_capture_dir := ""

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shadow-captures="):
			_automated = true; _shadow_capture_dir = arg.trim_prefix("--shadow-captures=")
		elif arg == "--shadow-validate": _automated = true
	await super._ready()
	if not _errors.is_empty(): return
	_shadow_detail = SHADOW_DETAIL.new()
	_check_shadow("shadow_configured", _shadow_detail.configure($Sun))
	_shadow_detail.apply_distance(_shadow_distance())
	if not _shadow_capture_dir.is_empty(): _shadow_capture.call_deferred(_shadow_capture_dir)
	else:
		for arg in OS.get_cmdline_user_args():
			if arg == "--shadow-validate": _validate.call_deferred()

func _build_ui() -> void:
	super._build_ui()
	_shadow_toggle = CheckButton.new()
	_shadow_toggle.text = "接写に合わせた影"
	_shadow_toggle.tooltip_text = "近づくと蝉の足元の影を細かく描きます。OFFは第11段階までの影。遠くの木の影は65mまで保持します。"
	_shadow_toggle.set_pressed_no_signal(true)
	_shadow_toggle.toggled.connect(func(value: bool) -> void: _set_shadow_mode("tuned" if value else "previous"))
	_ui_box.add_child(_shadow_toggle); _ui_box.move_child(_shadow_toggle, 3)

func _shadow_distance() -> float:
	var target:=_target
	if _view_name=="closeup":target+=_cicada.position-_base_anchor
	return _camera.global_position.distance_to(target)

func _process(delta: float) -> void:
	super._process(delta)
	if is_instance_valid(_shadow_detail): _shadow_detail.apply_distance(_shadow_distance())

func _apply_lighting(name: String) -> bool:
	if not super._apply_lighting(name): return false
	if is_instance_valid(_shadow_detail): _shadow_detail.apply_distance(_shadow_distance())
	return true

func _set_shadow_mode(value: String) -> bool:
	if not is_instance_valid(_shadow_detail) or not _shadow_detail.set_mode(value): return false
	_shadow_detail.apply_distance(_shadow_distance())
	_shadow_toggle.set_pressed_no_signal(value == "tuned")
	return true

func _reset_observation() -> void:
	super._reset_observation()
	if is_instance_valid(_shadow_detail): _set_shadow_mode("tuned")

func _check_shadow(key: String, passed: bool) -> void:
	_shadow_checks[key] = passed
	if not passed: _errors.append("光と影の確認に失敗: " + key)

func _report() -> Dictionary:
	var result := super._report(); result["stage"] = "shadow_observation_v013"
	result["shadow_detail"] = _shadow_detail.get_stats() if is_instance_valid(_shadow_detail) else {}
	result["shadow_checks"] = _shadow_checks
	result["shadow_photos"] = _shadow_photos
	result["benchmark_note"]="今回は同条件の画質比較のみ。速度計測は行っていない。"
	result["comparison_note"] = "影の到達範囲65mと昼夕の光・環境光は維持し、カメラ距離0.75〜8mで分割とbiasを連続補間。接写では最初の影範囲が1m、全景は従来6.5m。写真は同じカメラ・姿勢・風の時計で旧新を比較。画質や速度の改善は全環境を保証しない。"
	return result

func _validate() -> void:
	_check_shadow("shadow_range_retained", is_equal_approx(float(_shadow_detail.get_stats()["directional_shadow_max_distance"]), 65.0))
	await super._validate()

func _shadow_capture(directory: String) -> void:
	if DisplayServer.get_name() == "headless" or not directory.is_absolute_path(): get_tree().quit(1); return
	if DirAccess.make_dir_recursive_absolute(directory) != OK: get_tree().quit(1); return
	await get_tree().create_timer(1.5).timeout
	await _input_smoke()
	_begin_input_smoke()
	_reset_observation(); _prepare_light_still(); _set_capture_time(1.0, 0.5)
	_panel.hide(); _restore_button.hide()
	var perches: Dictionary = _perches.duplicate(true)
	# 旧新の影を同条件で比較。根元・枝は接写専用視点で蝉の足場は動かさない。
	for view in ["trunk", "root", "branch", "ground", "stump", "overview"]:
		if view in ["trunk", "ground", "stump"]:
			_motion.place(view); _set_view("closeup")
		else: _set_view(view)
		_prepare_light_still(); _set_capture_time(1.0, 0.5)
		var eye: Transform3D = _camera.global_transform
		var body: Transform3D = _cicada.global_transform
		for light in ["noon", "evening"]:
			_apply_lighting(light)
			_set_bark_mode("new")
			for mode in ["previous", "tuned"]:
				_set_shadow_mode(mode)
				await _save_shadow_photo(directory, view + "_" + light + "_" + mode)
				_check_shadow(view + "_" + light + "_" + mode + "_fixed", _camera.global_transform.is_equal_approx(eye) and _cicada.global_transform.is_equal_approx(body) and is_equal_approx(float(_grass.get_stats()["wind_time"]), 1.0))
			# 第12段階の材質・樹皮片も同じ影と構図で比較する。
			if view in ["trunk", "root", "branch"]:
				_set_bark_mode("previous")
				await _save_shadow_photo(directory, "bark_" + view + "_" + light + "_previous")
				_set_bark_mode("new")
				await _save_shadow_photo(directory, "bark_" + view + "_" + light + "_new")
				_check_shadow("bark_" + view + "_" + light + "_fixed", _camera.global_transform.is_equal_approx(eye) and _cicada.global_transform.is_equal_approx(body) and is_equal_approx(float(_grass.get_stats()["wind_time"]), 1.0))
	# 立体片と画像の凹凸を個別にOFFにして接写を確認する。
	_motion.place("trunk");_set_view("closeup");_prepare_light_still();_apply_lighting("noon")
	_set_bark_mode("new");_set_shadow_mode("tuned");_bark.update_distance()
	_set_bark_relief(false)
	await _save_shadow_photo(directory,"trunk_no_normal")
	_set_bark_relief(true)
	_bark.set_process(false);_bark._flakes.hide()
	await _save_shadow_photo(directory,"trunk_no_flakes")
	_bark.set_process(true);_bark.update_distance()
	_check_shadow("colliders_and_perches_unchanged", _perches == perches and _perch_setup.get_info()["collision_count"] == 3)
	_set_shadow_mode("previous"); _reset_observation()
	_check_shadow("reset_tuned_noon", _shadow_detail.get_stats()["mode"] == "tuned" and _lighting == "noon" and _shadow_toggle.button_pressed)
	_check_shadow("all_comparison_photos", _shadow_photos.size() == 38)
	_panel.show(); _details.show(); _details_button.text = "詳細を閉じる"; _fit_panel()
	await _save_frame(directory.path_join("ui.png"))
	_end_input_smoke()
	_write_report(directory)
	print("SHADOW_STAGE13_DONE " + JSON.stringify({"errors": _errors, "photos": _shadow_photos.size(), "window_screen": get_window().current_screen}))
	if not _stay_open or not _errors.is_empty(): get_tree().quit(0 if _errors.is_empty() else 1)
	else:
		if is_instance_valid(_save_timer): _save_timer.stop()
		_preferences_path = "user://observation_session.cfg"; _restore_preferences(); _automated = false

func _save_shadow_photo(directory: String, key: String) -> void:
	await get_tree().create_timer(0.12).timeout
	await _save_frame(directory.path_join(key + ".png"))
	_shadow_photos[key] = {"shadow": _shadow_detail.get_stats(), "lighting": _lighting, "bark": _bark.get_stats(), "draw_calls": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), "rendered_primitives": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)}
