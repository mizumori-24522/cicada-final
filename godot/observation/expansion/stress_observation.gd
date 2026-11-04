extends Node3D
## 第51段階。既存の蝉モデルを20体、地面を面積4倍にした独立した比較場面。
## CPU処理時間と画面更新間隔は区別し、headlessの数値でGPU性能を語らない。
const MODEL_PATH := "res://models/aburazemi.glb"
var large := false
var lod_enabled := false
var fog_enabled := false
var render_scale := 1.0
var samples: Array[Dictionary] = []
var report_path := "user://stress_v051.json"
var _world: Node3D
var _camera: Camera3D
var _environment: Environment
var _cicadas: Array[Node3D] = []
var _grass: MultiMeshInstance3D
var _label: Label
var _time := 0.0
var _duration := 5.0
var _recording := false
var _frames: Array[float] = []
var _cpu: Array[float] = []
var _model_missing := false
var _measurement_configuration: Dictionary = {}
var _controls: Array[Control] = []
var _mode_option: OptionButton
var _scale_option: OptionButton
var _lod_check: CheckButton
var _fog_check: CheckButton
var _save_error := ""
var _capture_path := ""
var _grass_source: Array[Transform3D] = []
var _grass_ordered: Array[Transform3D] = []
var _grass_near_count := 0

func _ready() -> void:
	name = "StressComparison"
	var env := WorldEnvironment.new()
	_environment = Environment.new()
	_environment.background_mode = Environment.BG_COLOR
	_environment.background_color = Color("acd4df")
	_environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_environment.ambient_light_color = Color("d4e2cf")
	_environment.ambient_light_energy = 0.7
	_environment.fog_light_color = Color("b8c9c2")
	_environment.fog_density = 0.018
	env.environment = _environment
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -25, 0)
	sun.shadow_enabled = true
	add_child(sun)
	_camera = Camera3D.new()
	_camera.position = Vector3(0, 1.5, 2.0)
	add_child(_camera)
	_camera.look_at(Vector3(0, 0.05, -1.0))
	_camera.far = 130
	_build_ui()
	configure(false)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--stress-report="): report_path = arg.trim_prefix("--stress-report=")
		if arg.begins_with("--stress-capture="): _capture_path = arg.trim_prefix("--stress-capture=")
		if arg == "--stress-large": configure(true)
		if arg == "--stress-auto": _auto_compare.call_deferred()

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var panel := PanelContainer.new()
	panel.position = Vector2(16, 16)
	panel.custom_minimum_size = Vector2(440, 0)
	layer.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)
	var title := Label.new()
	title.text = "蝉Final｜広さと描画の比較 v051"
	title.add_theme_font_size_override("font_size", 23)
	box.add_child(title)
	var mode := OptionButton.new()
	_mode_option = mode
	mode.add_item("基準：36m四方・蝉1匹")
	mode.add_item("広域：72m四方（面積4倍）・蝉20匹")
	mode.item_selected.connect(func(i: int) -> void: configure(i == 1))
	box.add_child(mode)
	_controls.append(mode)
	var scale_button := OptionButton.new()
	_scale_option = scale_button
	scale_button.add_item("描画解像度：100%")
	scale_button.add_item("描画解像度：50%")
	scale_button.item_selected.connect(func(i: int) -> void: set_render_scale(1.0 if i == 0 else 0.5))
	box.add_child(scale_button)
	_controls.append(scale_button)
	var lod := CheckButton.new()
	_lod_check = lod
	lod.text = "遠景を簡略化（草の本数・遠い蝉の省略）"
	lod.toggled.connect(set_lod)
	box.add_child(lod)
	_controls.append(lod)
	var fog := CheckButton.new()
	_fog_check = fog
	fog.text = "遠景のかすみ（速度改善は保証しません）"
	fog.toggled.connect(set_fog)
	box.add_child(fog)
	_controls.append(fog)
	var near_button := Button.new()
	near_button.text = "蝉の近景／地面の広さを見る"
	near_button.pressed.connect(func() -> void:
		if _camera.position.y < 10:
			_camera.position = Vector3(0, 55, 55)
			_camera.look_at(Vector3.ZERO)
		else:
			_camera.position = Vector3(0, 1.5, 2)
			_camera.look_at(Vector3(0, 0.05, -1))
		set_lod(lod_enabled))
	box.add_child(near_button)
	_controls.append(near_button)
	var measure := Button.new()
	measure.text = "同じ条件で5秒計測し、記録を保存"
	measure.pressed.connect(func() -> void: start_measurement())
	box.add_child(measure)
	_controls.append(measure)
	var back := Button.new()
	back.text = "川辺の観察へ戻る"
	back.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://observation/expansion/loading_observation.tscn"))
	box.add_child(back)
	_controls.append(back)
	_label = Label.new()
	_label.custom_minimum_size.x = 440
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_label)

func configure(wide: bool) -> void:
	large = wide
	if is_instance_valid(_mode_option): _mode_option.select(1 if large else 0)
	if is_instance_valid(_world):
		remove_child(_world)
		_world.free()
	_world = Node3D.new()
	_world.name = "DeterministicStressWorld"
	add_child(_world)
	_cicadas.clear()
	var width := 72.0 if large else 36.0
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(width, width)
	ground.mesh = plane
	var soil := StandardMaterial3D.new()
	soil.albedo_color = Color("64744b")
	soil.roughness = 1.0
	ground.material_override = soil
	_world.add_child(ground)
	_grass = MultiMeshInstance3D.new()
	_grass.multimesh = MultiMesh.new()
	_grass.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	var blade := PrismMesh.new()
	blade.size = Vector3(0.06, 0.22, 0.04)
	var green := StandardMaterial3D.new()
	green.albedo_color = Color("75904f")
	blade.material = green
	_grass.multimesh.mesh = blade
	_grass.multimesh.instance_count = 8000 if large else 2000
	var rng := RandomNumberGenerator.new()
	rng.seed = 510130
	_grass_source.clear()
	for i in _grass.multimesh.instance_count:
		var p := Vector3(rng.randf_range(-width / 2, width / 2), 0.11, rng.randf_range(-width / 2, width / 2))
		_grass_source.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU), p))
	_world.add_child(_grass)
	var packed: PackedScene
	if ResourceLoader.exists(MODEL_PATH): packed = load(MODEL_PATH) as PackedScene
	_model_missing = packed == null
	for i in (20 if large else 1):
		var insect: Node3D
		if packed != null:
			insect = packed.instantiate() as Node3D
			var players := insect.find_children("*", "AnimationPlayer", true, false)
			if not players.is_empty() and (players[0] as AnimationPlayer).has_animation("Idle"):
				(players[0] as AnimationPlayer).play("Idle")
		else:
			var replacement := MeshInstance3D.new()
			var placeholder := BoxMesh.new()
			placeholder.size = Vector3(0.025, 0.015, 0.06)
			replacement.mesh = placeholder
			insect = replacement
		_world.add_child(insect)
		# 1体目の位置は基準と広域で共通。残りは遠近を混ぜて固定配置。
		insect.position = Vector3.ZERO if i == 0 else Vector3(((i % 5) - 2) * 2.8, 0, -1.5 - floori(i / 5.0) * 4.5)
		insect.position.y = 0.018
		_cicadas.append(insect)
	set_lod(lod_enabled)
	_refresh_label()

func set_render_scale(value: float) -> void:
	render_scale = clampf(value, 0.5, 1.0)
	get_viewport().scaling_3d_scale = render_scale
	if is_instance_valid(_scale_option): _scale_option.select(1 if render_scale < 0.75 else 0)

func set_lod(on: bool) -> void:
	lod_enabled = on
	if is_instance_valid(_lod_check): _lod_check.set_pressed_no_signal(on)
	if is_instance_valid(_grass):
		# 手前18mは全て保持。遠方だけ4本に1本を残す。
		var kept: Array[Transform3D] = []
		var omitted: Array[Transform3D] = []
		var far_index := 0
		_grass_near_count = 0
		for transform in _grass_source:
			var near := Vector2(transform.origin.x - _camera.position.x, transform.origin.z - _camera.position.z).length() <= 18.0
			if near:
				_grass_near_count += 1
				kept.append(transform)
			elif far_index % 4 == 0:
				kept.append(transform)
				far_index += 1
			else:
				omitted.append(transform)
				far_index += 1
		_grass_ordered = kept + omitted
		for i in _grass_ordered.size(): _grass.multimesh.set_instance_transform(i, _grass_ordered[i])
		_grass.multimesh.visible_instance_count = kept.size() if on else -1
	for model in _cicadas:
		for node in model.find_children("*", "GeometryInstance3D", true, false):
			(node as GeometryInstance3D).visibility_range_end = 12.0 if on else 0.0

func set_fog(on: bool) -> void:
	fog_enabled = on
	_environment.fog_enabled = on
	if is_instance_valid(_fog_check): _fog_check.set_pressed_no_signal(on)

func configuration() -> Dictionary:
	return {"terrain_width_m": 72 if large else 36, "terrain_area_m2": 5184 if large else 1296, "cicadas": _cicadas.size(), "grass_instances": _grass.multimesh.instance_count, "grass_visible": _grass.multimesh.visible_instance_count, "near_grass_preserved": _grass_near_count, "near_radius_m": 18.0, "far_grass_fraction": 0.25 if lod_enabled else 1.0, "render_scale": render_scale, "lod": lod_enabled, "fog": fog_enabled, "camera": [_camera.position.x, _camera.position.y, _camera.position.z], "camera_rotation": [_camera.rotation.x, _camera.rotation.y, _camera.rotation.z], "missing_model_placeholder": _model_missing}

func start_measurement(seconds := 5.0) -> void:
	if _recording: return
	_duration = maxf(seconds, 0.1)
	_time = -1.5 # ウォームアップは記録しない
	_frames.clear()
	_cpu.clear()
	_measurement_configuration = configuration()
	_recording = true
	for control in _controls: control.set("disabled", true)
	_refresh_label()

func _process(delta: float) -> void:
	if not _recording: return
	_time += delta
	if _time >= 0:
		_frames.append(delta * 1000.0)
		_cpu.append(float(Performance.get_monitor(Performance.TIME_PROCESS)) * 1000.0)
	if _time >= _duration: finish_measurement()

func finish_measurement() -> Dictionary:
	_recording = false
	for control in _controls: control.set("disabled", false)
	var record := {"configuration": _measurement_configuration, "frames": _frames.size(), "frame_ms": summarize(_frames), "cpu_process_ms": summarize(_cpu), "render": {"draw_calls": Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), "primitives": Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), "objects": Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME), "video_mem_bytes": Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)}, "viewport": [get_viewport().get_visible_rect().size.x, get_viewport().get_visible_rect().size.y], "renderer": RenderingServer.get_current_rendering_method(), "display": DisplayServer.get_name(), "vsync": DisplayServer.window_get_vsync_mode(), "headless_not_gpu_benchmark": DisplayServer.get_name() == "headless", "seconds": _time, "notes": "画面更新間隔はVSync・上限fpsを含む。CPU processはPerformance.TIME_PROCESS。GPU時間は未計測。"}
	samples.append(record)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(report_path).get_base_dir())
	var f := FileAccess.open(report_path, FileAccess.WRITE)
	_save_error = ""
	if f != null: f.store_string(JSON.stringify({"schema": 1, "stage": 51, "samples": samples}, "\t"))
	else: _save_error = "記録を保存できません: " + error_string(FileAccess.get_open_error())
	_refresh_label()
	return record

static func summarize(values: Array[float]) -> Dictionary:
	if values.is_empty(): return {"mean": 0.0, "p95": 0.0, "max": 0.0}
	var sorted := values.duplicate()
	sorted.sort()
	var sum := 0.0
	for value in sorted: sum += value
	return {"mean": sum / sorted.size(), "p95": sorted[clampi(ceili(sorted.size() * 0.95) - 1, 0, sorted.size() - 1)], "max": sorted.back()}

func _refresh_label() -> void:
	if not is_instance_valid(_label): return
	_label.text = "広さ %dm × %dm・蝉 %d匹\n" % [72 if large else 36, 72 if large else 36, _cicadas.size()]
	_label.text += "素材不足：蝉は仮の箱で表示中。\n" if _model_missing else "元モデルを共有して配置。ゲーム本編とは別の試験場面です。\n"
	_label.text += "計測中（最初の1.5秒は準備）" if _recording else "計測記録：%d件\n保存先：%s" % [samples.size(), ProjectSettings.globalize_path(report_path)]
	if not _save_error.is_empty(): _label.text += "\n" + _save_error

func _auto_compare() -> void:
	# 4条件は同じカメラ・時間。headlessは構造確認専用。
	for preset in [{"wide": false, "lod": false, "scale": 1.0, "fog": false}, {"wide": true, "lod": false, "scale": 1.0, "fog": false}, {"wide": true, "lod": true, "scale": 0.5, "fog": false}, {"wide": true, "lod": true, "scale": 0.5, "fog": true}]:
		configure(preset.wide)
		set_lod(preset.lod)
		set_render_scale(preset.scale)
		set_fog(preset.fog)
		start_measurement()
		while _recording: await get_tree().process_frame
	print("STRESS_REPORT " + JSON.stringify({"path": report_path, "samples": samples.size()}))
	if not _capture_path.is_empty() and DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		DirAccess.make_dir_recursive_absolute(_capture_path.get_base_dir())
		get_viewport().get_texture().get_image().save_png(_capture_path)
	get_tree().quit()
