extends Node3D
# 蝉ビューア: ボタンで蝉の状態（アクション）を切り替えて、動きを確認する。
#
# モデルは Blender 側の scripts/rig_and_animate.py が書き出した .glb を
# models/aburazemi.glb に置いたもの。鳴き声は sounds/sing.ogg があれば流す。
#
# 確認用の画像をまとめて撮る:
#   Godot --path . -- --screenshots=/保存先フォルダ

const MODEL_PATH := "res://models/aburazemi.glb"
const VOICE_PATH := "res://sounds/sing.ogg"
const BLEND_SEC := 0.25
const SETTINGS_PATH := "user://viewer.cfg"
const ORBIT_DEG_PER_POINT := 0.5  # 既定の回る速さ。Godot エディタの3D画面と同じ
const CAMERA_SMOOTHING := 18.0  # 大きいほど視点が手の動きにすぐ追いつく
const PAN_TO_POINTS := 1.0 / 0.03  # macOS の2本指スワイプは 0.03 倍されて届くので元に戻す

# アクション名, ボタンの表示, 説明, 地面からの高さ, 鳴き声を流すか
const STATES := [
	["Idle", "とまる", "じっととまっている", 0.0, false],
	["Sing", "鳴く", "お腹を下げて震わせる（翅では鳴かない）", 0.0, true],
	["Fly", "飛ぶ", "翅を広げて羽ばたく", 0.07, false],
	["Fall", "落ちる", "もがきながら落ちる", 0.07, false],
	["OnBack", "仰向け（生きている）", "脚を開いたまま、ゆっくり動く", 0.0, false],
	["Final", "セミファイナル", "仰向けのまま回りながら暴れて鳴く", 0.0, true],
	["Dead", "仰向け（死んでいる）", "脚を縮めて閉じ、動かない", 0.0, false],
]

var _model: Node3D
var _player: AnimationPlayer
var _voice: AudioStreamPlayer
var _camera: Camera3D
var _yaw := deg_to_rad(40.0)
var _pitch := deg_to_rad(28.0)
var _distance := 0.3
var _yaw_goal := _yaw  # 操作で動かすのは目標値。実際の視点は毎フレーム少しずつ近づける
var _pitch_goal := _pitch
var _distance_goal := _distance
var _ui_scale := 1.0
var _orbit_speed := ORBIT_DEG_PER_POINT  # 1ポイント動かしたときの回転（度）
var _dragging := false
var _fps_label: Label
var _frame_log: Array[float] = []  # 確認用: 1フレームにかかった時間（ミリ秒）
var _logging_frames := false
var _buttons: Array[Button] = []
var _info: Label
var _height_tween: Tween
var _foot_height := 0.0  # モデルの原点（体の中心）から足裏までの距離


func _ready() -> void:
	var settings := ConfigFile.new()
	if settings.load(SETTINGS_PATH) == OK:
		_orbit_speed = settings.get_value("camera", "orbit_deg_per_point", ORBIT_DEG_PER_POINT)
	_fit_window_to_screen()
	_build_world()
	_build_model()
	_build_ui()
	_set_state(0)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--screenshots="):
			_take_screenshots(arg.trim_prefix("--screenshots="))


func _fit_window_to_screen() -> void:
	# Retina では1ポイント=2ピクセルなので、そのままだとウィンドウも文字も半分の大きさになる
	_ui_scale = DisplayServer.screen_get_scale()
	if _ui_scale > 1.0:
		var window := get_window()
		window.size = Vector2i(Vector2(window.size) * _ui_scale)
		window.content_scale_factor = _ui_scale
		window.move_to_center()


func _build_world() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.72, 0.82, 0.9)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.85, 0.9, 1.0)
	env.ambient_light_energy = 0.8
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52.0, -35.0, 0.0)
	sun.light_energy = 1.6
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 1.5
	sun.shadow_bias = 0.01  # 蝉が数センチしかないので、既定値のままだと影が消える
	sun.shadow_normal_bias = 0.3
	add_child(sun)

	var plane := PlaneMesh.new()
	plane.size = Vector2(4.0, 4.0)
	var asphalt := StandardMaterial3D.new()
	asphalt.albedo_color = Color(0.4, 0.4, 0.42)
	asphalt.roughness = 1.0
	plane.material = asphalt
	var ground := MeshInstance3D.new()
	ground.mesh = plane
	add_child(ground)

	_camera = Camera3D.new()
	_camera.fov = 35.0
	_camera.near = 0.005
	_camera.far = 20.0
	add_child(_camera)
	_update_camera()


func _build_model() -> void:
	_model = (load(MODEL_PATH) as PackedScene).instantiate()
	add_child(_model)
	var skeleton: Skeleton3D = _model.find_children("*", "Skeleton3D", true, false)[0]
	_foot_height = -skeleton.get_bone_global_rest(skeleton.find_bone("Root")).origin.y  # Root の骨は足裏の高さにある
	_model.position.y = _foot_height
	_player = _model.find_children("*", "AnimationPlayer", true, false)[0]
	for anim_name in _player.get_animation_list():
		_player.get_animation(anim_name).loop_mode = Animation.LOOP_LINEAR

	_voice = AudioStreamPlayer.new()
	if ResourceLoader.exists(VOICE_PATH):
		_voice.stream = load(VOICE_PATH)
	add_child(_voice)


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var panel := PanelContainer.new()
	panel.position = Vector2(24.0, 24.0)
	panel.custom_minimum_size = Vector2(300.0, 0.0)
	layer.add_child(panel)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 16)
	panel.add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	margin.add_child(box)

	var title := Label.new()
	title.text = "蝉Final ビューア"
	title.add_theme_font_size_override("font_size", 22)
	box.add_child(title)

	for i in STATES.size():
		var button := Button.new()
		button.text = "%d  %s" % [i + 1, STATES[i][1]]
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.toggle_mode = true
		button.pressed.connect(_set_state.bind(i))
		box.add_child(button)
		_buttons.append(button)

	_info = Label.new()
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_info)
	box.add_child(HSeparator.new())

	var speed_label := Label.new()
	speed_label.text = "速さ ×1.0"
	box.add_child(speed_label)
	var speed := HSlider.new()
	speed.min_value = 0.1
	speed.max_value = 2.0
	speed.step = 0.1
	speed.value = 1.0
	speed.value_changed.connect(func(value: float) -> void:
		_player.speed_scale = value
		speed_label.text = "速さ ×%.1f" % value)
	box.add_child(speed)

	var orbit_label := Label.new()
	orbit_label.text = "視点の回る速さ %.2f" % _orbit_speed
	box.add_child(orbit_label)
	var orbit := HSlider.new()
	orbit.min_value = 0.1
	orbit.max_value = 1.5
	orbit.step = 0.05
	orbit.value = _orbit_speed
	orbit.value_changed.connect(func(value: float) -> void:
		_orbit_speed = value
		orbit_label.text = "視点の回る速さ %.2f" % value
		var settings := ConfigFile.new()
		settings.set_value("camera", "orbit_deg_per_point", value)
		settings.save(SETTINGS_PATH))
	box.add_child(orbit)

	var help := Label.new()
	help.text = "ドラッグ / 2本指スワイプ: 回す\nホイール / ピンチ: 寄る・引く\n数字キー 1〜7: 切り替え"
	help.modulate = Color(1.0, 1.0, 1.0, 0.7)
	box.add_child(help)
	_fps_label = Label.new()
	_fps_label.modulate = Color(1.0, 1.0, 1.0, 0.5)
	box.add_child(_fps_label)


func _set_state(index: int) -> void:
	var state: Array = STATES[index]
	_player.play(state[0], BLEND_SEC)
	if _height_tween:
		_height_tween.kill()
	_height_tween = create_tween().set_trans(Tween.TRANS_SINE)
	_height_tween.tween_property(_model, "position:y", _foot_height + state[3], 0.35)
	if state[4] and _voice.stream:
		if not _voice.playing:
			_voice.play()
	else:
		_voice.stop()
	for i in _buttons.size():
		_buttons[i].set_pressed_no_signal(i == index)
	_info.text = state[2]


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_LEFT:
				_dragging = true  # パネルの外で押したときだけここに届く
			MOUSE_BUTTON_WHEEL_UP:
				_distance_goal *= 0.92
			MOUSE_BUTTON_WHEEL_DOWN:
				_distance_goal *= 1.08
	elif event is InputEventMagnifyGesture:
		_distance_goal /= event.factor
	elif event is InputEventPanGesture:
		_orbit(-event.delta * PAN_TO_POINTS)
	elif event is InputEventKey and event.pressed and not event.echo:
		var index: int = event.keycode - KEY_1
		if index >= 0 and index < STATES.size():
			_set_state(index)
	_distance_goal = clampf(_distance_goal, 0.08, 1.5)


func _input(event: InputEvent) -> void:
	# ドラッグ中は、カーソルがパネルの上を通っても回し続ける
	if not _dragging:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		_dragging = false
	elif event is InputEventMouseMotion:
		_orbit(event.screen_relative / _ui_scale)
		get_viewport().set_input_as_handled()


func _orbit(moved: Vector2) -> void:
	# moved は画面上のポイント数。真下からも見られるように、地面より下まで回せる
	var step := deg_to_rad(_orbit_speed)
	_yaw_goal -= moved.x * step
	_pitch_goal = clampf(_pitch_goal + moved.y * step, deg_to_rad(-85.0), deg_to_rad(89.0))


func _process(delta: float) -> void:
	if _logging_frames:
		_frame_log.append(delta * 1000.0)
	var blend := 1.0 - exp(-CAMERA_SMOOTHING * delta)
	_yaw = lerpf(_yaw, _yaw_goal, blend)
	_pitch = lerpf(_pitch, _pitch_goal, blend)
	_distance = lerpf(_distance, _distance_goal, blend)
	_update_camera()  # 飛ぶ・落ちるで蝉が浮くので、毎フレーム追いかける
	if Engine.get_process_frames() % 30 == 0:
		_fps_label.text = "%d fps" % Engine.get_frames_per_second()


func _update_camera() -> void:
	var target := Vector3(0.0, 0.008, 0.015)
	if _model:
		target.y += _model.position.y - _foot_height
	var offset := Vector3(sin(_yaw) * cos(_pitch), sin(_pitch), -cos(_yaw) * cos(_pitch)) * _distance
	_camera.look_at_from_position(target + offset, target)


func _take_screenshots(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	await _check_drag_smoothness()
	for i in STATES.size():
		_set_state(i)
		await get_tree().create_timer(0.9).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(dir.path_join("%d_%s.png" % [i + 1, STATES[i][0]]))
	get_tree().quit()


func _check_drag_smoothness() -> void:
	await get_tree().create_timer(2.0).timeout  # 起動直後の読み込みが落ち着くのを待つ
	# 実際の入力経路でドラッグをまねる: パネルの外で押し、パネルの上を横切って、離す
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = Vector2(800.0, 400.0) * _ui_scale
	Input.parse_input_event(press)
	await get_tree().process_frame
	var start_goal := _yaw_goal
	var steps: Array[float] = []
	_logging_frames = true
	for frame in 600:
		if frame % 3 == 0:  # ゆっくり: 3フレームに1ポイント
			var motion := InputEventMouseMotion.new()
			motion.button_mask = MOUSE_BUTTON_MASK_LEFT
			motion.position = Vector2(800.0 - frame, 400.0) * _ui_scale
			motion.relative = Vector2(-_ui_scale, 0.0)
			motion.screen_relative = motion.relative
			Input.parse_input_event(motion)
		var before := _yaw
		await get_tree().process_frame
		steps.append(absf(rad_to_deg(_yaw - before)))
	_logging_frames = false
	var release := press.duplicate()
	release.pressed = false
	Input.parse_input_event(release)
	await get_tree().process_frame
	var moving := steps.slice(30)
	var slow := _frame_log.filter(func(ms: float) -> bool: return ms > 20.0)
	print("DRAG_CHECK renderer=%s window=%s orbit=%.2f deg/pt | 200 points dragged (across the panel) -> %.1f deg | per-frame turn min %.3f max %.3f deg | released=%s" % [
		RenderingServer.get_current_rendering_method(), get_window().size, _orbit_speed,
		absf(rad_to_deg(_yaw_goal - start_goal)), moving.min(), moving.max(), not _dragging])
	var when: Array[int] = []
	for i in _frame_log.size():
		if _frame_log[i] > 20.0:
			when.append(i)
	print("FRAME_CHECK %d frames, %d slower than 20ms at frames %s, longest %.1fms" % [_frame_log.size(), slow.size(), when, _frame_log.max()])
	_yaw_goal = start_goal
	_yaw = start_goal
