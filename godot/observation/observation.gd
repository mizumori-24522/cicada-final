extends Node3D
## 環境付き観察試作。既存の main.tscn は変更せず、別シーンとして起動する。
## --observation-validate は構造検証、--observation-captures=<絶対パス> は描画確認。

const MODEL_PATH := "res://models/aburazemi.glb"
@export_file("*.json") var manifest_path := "res://models/environment/observation_manifest_v001.json"
@export_file("*.glb") var environment_path := "res://models/environment/observation_environment_v001.glb"
const SETTINGS_PATH := "user://observation.cfg"
const STATES := [
	["Idle", "とまる", 0.0], ["Sing", "鳴く", 0.0], ["Fly", "飛ぶ", 0.07],
	["Fall", "落ちる", 0.07], ["OnBack", "仰向け", 0.0],
	["Final", "セミファイナル", 0.0], ["Dead", "動かない", 0.0],
]

@export var title_text := "蝉Final 観察試作 v001"
@export var max_orbit_distance := 20.0

var _ui_box: VBoxContainer

@onready var _camera: Camera3D = $Camera3D
@onready var _cicada: Node3D = $Cicada
@onready var _environment: Node3D = $EnvironmentInstance
var _manifest: Dictionary = {}
var _model: Node3D
var _player: AnimationPlayer
var _skeleton: Skeleton3D
var _errors: Array[String] = []
var _warnings: Array[String] = []
var _buttons: Array[Button] = []
var _status: Label
var _fps: Label
var _view_name := "overview"
var _base_anchor := Vector3.ZERO
var _target := Vector3.ZERO
var _yaw := 0.0
var _pitch := 0.5
var _distance := 8.0
var _yaw_goal := 0.0
var _pitch_goal := 0.5
var _distance_goal := 8.0
var _dragging := false
var _drag_button := MOUSE_BUTTON_NONE
var _ui_scale := 1.0
var _orbit_speed := 0.5
var _state_index := 0
var _height_tween: Tween
var _frame_ms: Array[float] = []
var _measure := false
var _automated := false
var _input_checks: Dictionary = {}
var _panel: PanelContainer
var _recent_gesture_ids: Array[int] = []
var _input_smoke_active := false
var _smoke_previous_accumulation := true


func _ready() -> void:
	get_window().window_input.connect(_window_gesture_input)
	for arg in OS.get_cmdline_user_args():
		if arg == "--observation-validate" or arg.begins_with("--observation-captures="):
			_automated = true
	_load_settings()
	if DisplayServer.get_name() != "headless":
		_ui_scale = DisplayServer.screen_get_scale()
		if _ui_scale > 1.0:
			get_window().size = Vector2i(Vector2(get_window().size) * _ui_scale)
			get_window().content_scale_factor = _ui_scale
			get_window().move_to_center()
	_load_manifest()
	_load_cicada()
	_build_ui()
	if not _errors.is_empty():
		_status.text = "読み込みを確認してください\n" + "\n".join(_errors)
		push_error(_status.text)
		if _automated:
			get_tree().quit(1)
		return
	_set_state(0)
	_set_view("overview")
	for arg in OS.get_cmdline_user_args():
		if arg == "--observation-validate":
			_validate.call_deferred()
		elif arg.begins_with("--observation-captures="):
			_capture.call_deferred(arg.trim_prefix("--observation-captures="))


func _load_settings() -> void:
	_load_settings_from(SETTINGS_PATH)


func _load_settings_from(path: String) -> void:
	# 不正な設定を数値へ暗黙変換せず、読み直すたびに既定値から始める。
	_orbit_speed = 0.5
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		return
	var value: Variant = cfg.get_value("camera", "orbit_deg_per_point", 0.5)
	if typeof(value) != TYPE_INT and typeof(value) != TYPE_FLOAT:
		return
	var numeric_value := float(value)
	if is_finite(numeric_value):
		_orbit_speed = clampf(numeric_value, 0.1, 1.5)


func _load_manifest() -> void:
	if not FileAccess.file_exists(manifest_path):
		_errors.append("配置情報がありません: " + manifest_path)
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(manifest_path))
	if not parsed is Dictionary:
		_errors.append("配置情報を読めません: " + manifest_path)
		return
	_manifest = parsed
	var ci: Dictionary = _manifest.get("cicada", {})
	if not ci.get("anchor") is Array or ci.get("anchor", []).size() != 3:
		_errors.append("配置情報に cicada.anchor の3座標がありません")
		return
	_base_anchor = _vec(ci["anchor"])
	_cicada.position = _base_anchor
	_cicada.rotation.y = float(ci.get("yaw_rad", -0.45))
	var cameras: Dictionary = _manifest.get("cameras", {})
	for key in ["overview", "closeup"]:
		if not cameras.has(key):
			_errors.append("視点がありません: " + key)


func _load_cicada() -> void:
	if not ResourceLoader.exists(MODEL_PATH):
		_errors.append("蝉のモデルがありません: " + MODEL_PATH)
		return
	var packed := load(MODEL_PATH) as PackedScene
	if packed == null:
		_errors.append("蝉のモデルをシーンとして読めません")
		return
	_model = _cicada.get_node_or_null("Model") as Node3D
	if _model == null:
		_model = packed.instantiate() as Node3D
		_cicada.add_child(_model)
	var skeletons := _model.find_children("*", "Skeleton3D", true, false)
	var players := _model.find_children("*", "AnimationPlayer", true, false)
	if skeletons.is_empty():
		_errors.append("蝉の Skeleton3D がありません")
	else:
		_skeleton = skeletons[0] as Skeleton3D
		if _skeleton.find_bone("Root") < 0:
			_errors.append("蝉の Root 骨がありません")
	if players.is_empty():
		_errors.append("蝉の AnimationPlayer がありません")
		return
	_player = players[0] as AnimationPlayer
	for state in STATES:
		if not _player.has_animation(state[0]):
			_errors.append("動作がありません: " + state[0])
		else:
			_player.get_animation(state[0]).loop_mode = Animation.LOOP_NONE if state[0] == "Dead" else Animation.LOOP_LINEAR


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var panel := PanelContainer.new()
	_panel = panel
	panel.position = Vector2(20, 20)
	panel.custom_minimum_size.x = 240
	layer.add_child(panel)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 12)
	panel.add_child(margin)
	var box := VBoxContainer.new()
	_ui_box = box
	box.add_theme_constant_override("separation", 6)
	margin.add_child(box)
	var title := Label.new()
	title.text = title_text
	title.add_theme_font_size_override("font_size", 20)
	box.add_child(title)
	var views := HBoxContainer.new()
	box.add_child(views)
	for info in [["overview", "全景"], ["closeup", "蝉の接写"]]:
		var button := Button.new()
		button.text = info[1]
		button.pressed.connect(_set_view.bind(info[0]))
		views.add_child(button)
	var caption := Label.new()
	caption.text = "動作の確認（数字キー 1〜7）"
	box.add_child(caption)
	for i in STATES.size():
		var b := Button.new()
		b.text = "%d  %s" % [i + 1, STATES[i][1]]
		b.toggle_mode = true
		b.pressed.connect(_set_state.bind(i))
		box.add_child(b)
		_buttons.append(b)
	var speed := HSlider.new()
	speed.min_value = 0.1
	speed.max_value = 1.5
	speed.step = 0.05
	speed.value = _orbit_speed
	speed.tooltip_text = "視点の回る速さ"
	speed.value_changed.connect(func(value: float) -> void:
		_orbit_speed = value
		var cfg := ConfigFile.new()
		cfg.set_value("camera", "orbit_deg_per_point", value)
		cfg.save(SETTINGS_PATH))
	box.add_child(speed)
	_status = Label.new()
	_status.custom_minimum_size.x = 220
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_status)
	var help := Label.new()
	help.text = "右ドラッグ / 2本指: 回す\n左クリック: ボタン操作\nホイール / ピンチ: 寄る・引く\nO: 全景　C: 接写"
	help.add_theme_font_size_override("font_size", 13)
	box.add_child(help)
	_fps = Label.new()
	box.add_child(_fps)


func _set_state(index: int) -> void:
	if _player == null or not _errors.is_empty():
		return
	_state_index = index
	var state: Array = STATES[index]
	_player.play(state[0], 0.25)
	if _height_tween:
		_height_tween.kill()
	var destination := _base_anchor + Vector3(0, float(state[2]), 0)
	if _automated:
		_cicada.position = destination
	else:
		_height_tween = create_tween()
		_height_tween.tween_property(_cicada, "position", destination, 0.35)
	for i in _buttons.size():
		_buttons[i].set_pressed_no_signal(i == index)
	_status.text = "動作確認: " + state[1]
	if index in [2, 3]:
		_status.text += "\n移動経路は今後の工程"


func _set_view(key: String) -> void:
	var cameras: Dictionary = _manifest.get("cameras", {})
	if not cameras.has(key):
		return
	_view_name = key
	var info: Dictionary = cameras[key]
	_target = _vec(info.get("target", [0, 0, 0]))
	var offset := _vec(info.get("position", [3, 3, 5])) - _target
	_distance = clampf(offset.length(), 0.08, max_orbit_distance)
	_yaw = atan2(offset.x, offset.z)
	_pitch = asin(clampf(offset.y / maxf(offset.length(), 0.001), -1, 1))
	_yaw_goal = _yaw
	_pitch_goal = _pitch
	_distance_goal = _distance
	_camera.fov = float(info.get("fov_deg", 40))
	_update_camera()


func _input(event: InputEvent) -> void:
	if _consume_external_smoke_input(event): return
	# ジェスチャーはWindowの元イベントで一度処理済み。Viewportの変換コピーはここで消費する。
	if event is InputEventMagnifyGesture or event is InputEventPanGesture:
		get_viewport().set_input_as_handled()
		return
	if not _dragging:
		return
	if event is InputEventMouseButton and event.button_index == _drag_button and not event.pressed:
		_dragging = false
		_drag_button = MOUSE_BUTTON_NONE
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion:
		var moved: Vector2 = event.screen_relative / _ui_scale
		if event.shift_pressed: _pan_view(moved)
		else: _orbit(moved)
		get_viewport().set_input_as_handled()


func _window_gesture_input(event: InputEvent) -> void:
	if _consume_external_smoke_input(event): return
	if not (event is InputEventMagnifyGesture or event is InputEventPanGesture):
		return
	# Godot 4.6.2では同じGestureがInput内から二重配送される。
	# Windowの段階では元のIDが保たれるので、その再配送だけを除外する。
	# 同じdelta/factorでも別IDの入力はすべて処理する。
	var original_id := event.get_instance_id()
	if _recent_gesture_ids.has(original_id):
		return
	_recent_gesture_ids.append(original_id)
	if _recent_gesture_ids.size() > 64:
		_recent_gesture_ids.pop_front()
	var logical_position: Vector2 = get_viewport().get_final_transform().affine_inverse() * event.position
	if _panel and _panel.is_visible_in_tree() and _panel.get_global_rect().has_point(logical_position):
		return
	if event is InputEventMagnifyGesture:
		_distance_goal = clampf(_distance_goal / maxf(event.factor, 0.01), 0.08, max_orbit_distance)
	else:
		if event.shift_pressed: _pan_view(-event.delta / 0.03)
		else: _orbit(-event.delta / 0.03)


func _unhandled_input(event: InputEvent) -> void:
	var recognized := false
	if event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_RIGHT:
				if not _dragging:
					_dragging = true
					_drag_button = event.button_index
				recognized = true
			MOUSE_BUTTON_WHEEL_UP:
				_distance_goal *= 0.92
				recognized = true
			MOUSE_BUTTON_WHEEL_DOWN:
				_distance_goal *= 1.08
				recognized = true
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_O:
			_set_view("overview")
			recognized = true
		elif event.keycode == KEY_C:
			_set_view("closeup")
			recognized = true
		else:
			var index: int = event.keycode - KEY_1
			if index >= 0 and index < STATES.size():
				_set_state(index)
				recognized = true
	_distance_goal = clampf(_distance_goal, 0.08, max_orbit_distance)
	if recognized:
		# 処理済みのジェスチャーが別の入力経路へ伝わって二重に適用されるのを防ぐ。
		get_viewport().set_input_as_handled()


func _orbit(moved: Vector2) -> void:
	_yaw_goal -= moved.x * deg_to_rad(_orbit_speed)
	_pitch_goal = clampf(_pitch_goal + moved.y * deg_to_rad(_orbit_speed), deg_to_rad(-85 if _view_name == "upward" else 6), deg_to_rad(85))


func _pan_view(moved: Vector2) -> void:
	if not moved.is_finite() or not is_instance_valid(_camera): return
	# 画面を掴んで動かす。距離・画角・Retinaの論理画面高に倍率を合わせる。
	var height := maxf(1.0, get_viewport().get_visible_rect().size.y)
	var units := 2.0 * _distance * tan(deg_to_rad(_camera.fov) * 0.5) / height
	var offset := (-_camera.global_basis.x * moved.x + _camera.global_basis.y * moved.y) * units
	if not offset.is_finite(): return
	_target += offset
	if _view_name in ["tree_falling_leaf", "falling_leaf"]: _view_name = "bookmark"


func _process(delta: float) -> void:
	if _measure:
		_frame_ms.append(delta * 1000)
	if _errors.is_empty() and _model:
		var blend := 1.0 - exp(-18.0 * delta)
		_yaw = lerpf(_yaw, _yaw_goal, blend)
		_pitch = lerpf(_pitch, _pitch_goal, blend)
		_distance = lerpf(_distance, _distance_goal, blend)
		_update_camera()
	if _fps and Engine.get_process_frames() % 30 == 0:
		_fps.text = "%d fps" % Engine.get_frames_per_second()


func _update_camera() -> void:
	var target := _target
	if _view_name == "closeup":
		target += _cicada.position - _base_anchor
	var offset := Vector3(sin(_yaw) * cos(_pitch), sin(_pitch), cos(_yaw) * cos(_pitch)) * _distance
	var eye := target + offset
	# 第1段階は視点高度を制限。幹・地形との衝突回避は後の工程。
	eye.y = maxf(eye.y, 0.03)
	_camera.look_at_from_position(eye, target)


func _vec(values: Array) -> Vector3:
	return Vector3(float(values[0]), float(values[1]), float(values[2]))


func _bounds(root: Node3D) -> AABB:
	var result := AABB()
	var initialized := false
	for child in root.find_children("*", "MeshInstance3D", true, false):
		var mesh := child as MeshInstance3D
		var box: AABB = mesh.global_transform * mesh.get_aabb()
		result = result.merge(box) if initialized else box
		initialized = true
	return result


func _box_dict(box: AABB) -> Dictionary:
	return {"position": [box.position.x, box.position.y, box.position.z], "size": [box.size.x, box.size.y, box.size.z]}


func _report() -> Dictionary:
	var durations := {}
	if _player:
		for state in STATES:
			if _player.has_animation(state[0]):
				durations[state[0]] = _player.get_animation(state[0]).length
	var mean := 0.0
	var p95 := 0.0
	if not _frame_ms.is_empty():
		var sorted := _frame_ms.duplicate()
		sorted.sort()
		for ms in _frame_ms:
			mean += ms
		mean /= _frame_ms.size()
		p95 = sorted[mini(int(ceil(sorted.size() * 0.95)) - 1, sorted.size() - 1)]
	return {
		"scene": scene_file_path, "model_path": MODEL_PATH, "environment_path": environment_path,
		"manifest_path": manifest_path, "errors": _errors, "warnings": _warnings,
		"bone_count": _skeleton.get_bone_count() if _skeleton else 0, "animations_seconds": durations,
		"environment_bounds": _box_dict(_bounds(_environment)), "cicada_bounds": _box_dict(_bounds(_cicada)),
		"cameras": _manifest.get("cameras", {}), "node_count": get_tree().get_node_count(),
		"renderer": RenderingServer.get_current_rendering_method(), "display": DisplayServer.get_name(),
		"viewport_pixels": [get_viewport().get_visible_rect().size.x, get_viewport().get_visible_rect().size.y],
		"window_screen": get_window().current_screen,
		"window_position_pixels": [get_window().position.x, get_window().position.y],
		"input_checks": _input_checks,
		"sample_count": _frame_ms.size(), "frame_ms_mean": mean, "frame_ms_p95": p95,
		"measurement_note": "同一実行内の経過時間。シェーダー準備後に採取。目標fpsの合否判定ではない。"
	}


func _validate() -> void:
	await get_tree().process_frame
	var expected: Dictionary = _manifest.get("cicada", {}).get("expected_durations_seconds", {})
	for state in STATES:
		_set_state(STATES.find(state))
		# 切替の混合を無効にし、各動作の複数時刻の全骨変換を確認する。
		_player.play(state[0], 0.0)
		var animation := _player.get_animation(state[0])
		for phase in [0.0, 0.4, 0.9]:
			_player.seek(animation.length * phase, true)
			_player.advance(0)
			for bone in _skeleton.get_bone_count():
				if not _skeleton.get_bone_global_pose(bone).is_finite():
					_errors.append("骨の姿勢が不正: %s / %s" % [state[0], _skeleton.get_bone_name(bone)])
		if expected.has(state[0]) and absf(_player.get_animation(state[0]).length - float(expected[state[0]])) > 0.03:
			_errors.append("動作秒数が違います: " + state[0])
		if not _cicada.global_transform.is_finite():
			_errors.append("姿勢が不正です: " + state[0])
	if _skeleton.get_bone_count() != 33:
		_errors.append("骨の数が33本ではありません")
	_set_state(0)
	_player.play("Idle", 0.0)
	_player.seek(0.0, true)
	_player.advance(0)
	var size := _bounds(_cicada).size
	if size.length() < 0.01 or size.length() > 0.2:
		_errors.append("蝉の寸法が想定範囲外です（1cm〜20cm）")
	var expected_size: Array = _manifest.get("cicada", {}).get("expected_size_m", [])
	if expected_size.size() == 3:
		if size.distance_to(_vec(expected_size)) > maxf(0.005, _vec(expected_size).length() * 0.2):
			_errors.append("蝉の寸法が書き出し時と一致しません")
	else:
		_warnings.append("蝉の厳密な寸法比較値はmanifest未提供。妥当範囲のみ確認")
	var env_expected: Dictionary = _manifest.get("environment", {}).get("expected_bounds", {})
	if env_expected.has("position") and env_expected.has("size"):
		var env_actual := _bounds(_environment)
		if env_actual.position.distance_to(_vec(env_expected["position"])) > 0.05 or env_actual.size.distance_to(_vec(env_expected["size"])) > 0.05:
			_errors.append("環境の寸法・位置が書き出し時と一致しません")
	else:
		_warnings.append("環境の厳密な寸法比較値はmanifest未提供")
	var report := _report()
	print("OBSERVATION_VALIDATE " + JSON.stringify(report))
	get_tree().quit(0 if _errors.is_empty() else 1)


func _capture(dir: String) -> void:
	if DisplayServer.get_name() == "headless":
		push_error("画像の保存は描画可能な起動で実行してください")
		get_tree().quit(1)
		return
	DirAccess.make_dir_recursive_absolute(dir)
	await get_tree().create_timer(2.0).timeout
	await _input_smoke()
	_measure = true
	for key in ["overview", "closeup"]:
		_set_state(0)
		_set_view(key)
		await get_tree().create_timer(0.4).timeout
		await _save_frame(dir.path_join(key + ".png"))
	for i in STATES.size():
		_set_state(i)
		await get_tree().create_timer(0.9).timeout
		await _save_frame(dir.path_join("state_%s.png" % STATES[i][0]))
	_measure = false
	_set_state(0)
	_player.play("Idle", 0.0)
	_player.seek(0.0, true)
	_player.advance(0)
	_set_view("overview")
	var report := _report()
	var file := FileAccess.open(dir.path_join("report.json"), FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(report, "\t"))
	print("OBSERVATION_CAPTURE " + JSON.stringify(report))
	get_tree().quit(0 if _errors.is_empty() else 1)


func _save_frame(path: String) -> void:
	await RenderingServer.frame_post_draw
	var error := get_viewport().get_texture().get_image().save_png(path)
	if error != OK:
		_errors.append("画像を保存できません: " + path)


func _record_input_check(name: String, passed: bool, actual: Variant, expected: Variant) -> void:
	_input_checks[name] = {"passed": passed, "actual": actual, "expected": expected}
	if not passed:
		_errors.append("入力確認に失敗: " + name)


func _consume_external_smoke_input(event: InputEvent) -> bool:
	# 自動入力の判定中だけ、同時に届いたOS側の入力を混ぜない。
	# 通常の観察ではこのフラグはfalseで、実入力を従来どおり処理する。
	if _input_smoke_active and not event.get_meta("semifinal_test_input", false):
		get_viewport().set_input_as_handled()
		return true
	return false


func _begin_input_smoke() -> void:
	_smoke_previous_accumulation = Input.use_accumulated_input
	_input_smoke_active = true
	# 合成後はタグ付きの移動へOS側のdeltaが混ざり、区別できなくなる。
	Input.use_accumulated_input = false
	Input.flush_buffered_events()


func _end_input_smoke() -> void:
	Input.flush_buffered_events()
	_input_smoke_active = false
	Input.use_accumulated_input = _smoke_previous_accumulation


func _parse_test_input(event: InputEvent) -> void:
	event.set_meta("semifinal_test_input", true)
	Input.parse_input_event(event)


func _inject_key(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	_parse_test_input(event)
	await get_tree().process_frame
	event = event.duplicate() as InputEventKey
	event.pressed = false
	_parse_test_input(event)
	await get_tree().process_frame


func _input_smoke() -> void:
	_begin_input_smoke()
	# イベントの位置はViewportの論理座標。screen_relativeは物理ピクセルなのでRetina倍率を掛ける。
	# ヘッドレスの64px画面ではなく、実際の描画ウィンドウでUIを横切る経路を確認する。
	var outside := get_viewport().get_visible_rect().end - Vector2(48, 48)
	var inside := Vector2(40, 60)
	_set_view("closeup")
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_RIGHT
	press.button_mask = MOUSE_BUTTON_MASK_RIGHT
	press.pressed = true
	press.position = outside
	_parse_test_input(press)
	await get_tree().process_frame
	_record_input_check("drag_started_outside_panel", _dragging, _dragging, true)
	var before_yaw := _yaw_goal
	var motion := InputEventMouseMotion.new()
	motion.button_mask = MOUSE_BUTTON_MASK_RIGHT
	motion.position = inside
	motion.relative = Vector2(-20, 0)
	motion.screen_relative = motion.relative * _ui_scale
	_parse_test_input(motion)
	await get_tree().process_frame
	var actual_turn := rad_to_deg(_yaw_goal - before_yaw)
	_record_input_check("drag_20_points_across_panel", absf(actual_turn - 20.0 * _orbit_speed) < 0.001, actual_turn, 20.0 * _orbit_speed)
	var release := press.duplicate() as InputEventMouseButton
	release.position = inside
	release.button_mask = 0
	release.pressed = false
	_parse_test_input(release)
	await get_tree().process_frame
	_record_input_check("drag_released_over_panel", not _dragging, _dragging, false)

	var before_distance := _distance_goal
	var wheel := InputEventMouseButton.new()
	wheel.position = outside
	wheel.button_index = MOUSE_BUTTON_WHEEL_UP
	wheel.pressed = true
	_parse_test_input(wheel)
	await get_tree().process_frame
	var expected_distance := clampf(before_distance * 0.92, 0.08, max_orbit_distance)
	_record_input_check("wheel_zoom", absf(_distance_goal - expected_distance) < 0.00001, _distance_goal, expected_distance)
	before_distance = _distance_goal
	var pinch := InputEventMagnifyGesture.new()
	pinch.position = outside
	pinch.factor = 2.0
	_parse_test_input(pinch)
	await get_tree().process_frame
	expected_distance = clampf(before_distance / 2.0, 0.08, max_orbit_distance)
	_record_input_check("pinch_zoom", absf(_distance_goal - expected_distance) < 0.00001, _distance_goal, expected_distance)
	before_yaw = _yaw_goal
	var pan := InputEventPanGesture.new()
	pan.position = outside
	pan.delta = Vector2(0.3, 0)
	_parse_test_input(pan)
	await get_tree().process_frame
	actual_turn = rad_to_deg(_yaw_goal - before_yaw)
	_record_input_check("two_finger_pan", absf(actual_turn - 10.0 * _orbit_speed) < 0.001, actual_turn, 10.0 * _orbit_speed)
	# 同値でも別の元イベントは除外しないことを確認する。
	before_yaw = _yaw_goal
	for i in 2:
		var repeated_pan := InputEventPanGesture.new()
		repeated_pan.position = outside
		repeated_pan.delta = Vector2(0.3, 0)
		_parse_test_input(repeated_pan)
		await get_tree().process_frame
	actual_turn = rad_to_deg(_yaw_goal - before_yaw)
	_record_input_check("distinct_identical_pan_events", absf(actual_turn - 20.0 * _orbit_speed) < 0.001, actual_turn, 20.0 * _orbit_speed)
	before_yaw = _yaw_goal
	var panel_pan := InputEventPanGesture.new()
	panel_pan.position = get_viewport().get_final_transform() * _panel.get_global_rect().get_center()
	panel_pan.delta = Vector2(0.3, 0)
	_parse_test_input(panel_pan)
	await get_tree().process_frame
	_record_input_check("pan_over_panel_ignored", is_equal_approx(_yaw_goal, before_yaw), _yaw_goal - before_yaw, 0.0)

	await _inject_key(KEY_O)
	_record_input_check("overview_key", _view_name == "overview", _view_name, "overview")
	await _inject_key(KEY_C)
	_record_input_check("closeup_key", _view_name == "closeup", _view_name, "closeup")
	await _inject_key(KEY_7)
	_record_input_check("dead_key", _state_index == 6, _state_index, 6)
	var dead_loop := _player.get_animation("Dead").loop_mode
	_record_input_check("dead_does_not_loop", dead_loop == Animation.LOOP_NONE, dead_loop, Animation.LOOP_NONE)
	await _inject_key(KEY_1)
	_record_input_check("idle_key", _state_index == 0, _state_index, 0)
	_set_view("overview")
	var pan_target := _target
	var pan_yaw := _yaw_goal
	press.position = outside; press.pressed = true; press.shift_pressed = true
	_parse_test_input(press); await get_tree().process_frame
	motion.position = inside; motion.shift_pressed = true; motion.screen_relative = Vector2(20, 10) * _ui_scale
	_parse_test_input(motion); await get_tree().process_frame
	_record_input_check("shift_right_drag_moves_target", _target.distance_to(pan_target)>0.001, _target.distance_to(pan_target), ">0.001")
	_record_input_check("shift_right_drag_keeps_yaw", is_equal_approx(_yaw_goal,pan_yaw), _yaw_goal, pan_yaw)
	release.shift_pressed = true; _parse_test_input(release); await get_tree().process_frame
	pan_target = _target; pan_yaw = _yaw_goal
	var shifted := InputEventPanGesture.new(); shifted.position = outside; shifted.delta = Vector2(.3,.15); shifted.shift_pressed = true
	_parse_test_input(shifted); await get_tree().process_frame
	_record_input_check("shift_two_fingers_moves_target", _target.distance_to(pan_target)>0.001, _target.distance_to(pan_target), ">0.001")
	_record_input_check("shift_two_fingers_keeps_yaw", is_equal_approx(_yaw_goal,pan_yaw), _yaw_goal, pan_yaw)
	_set_view("overview")
	_end_input_smoke()
	print("OBSERVATION_INPUT_CHECK " + JSON.stringify(_input_checks))
