extends Control
## 第50段階。UIを先に表示し、モデルと場面は別スレッドで読む。
const PREFLIGHT = preload("res://observation/expansion/asset_preflight.gd")
@export_file("*.tscn") var target_scene := "res://observation/riverside_v051.tscn"
@export var auto_start := true
var errors: Array[String] = []
var state := "idle"
var _path := ""
var _label: Label
var _bar: ProgressBar
var _retry: Button
var _fallback: Button

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var overlay := CanvasLayer.new()
	overlay.layer = 100
	add_child(overlay)
	var bg := ColorRect.new()
	bg.color = Color("172920")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(bg)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)
	var panel := VBoxContainer.new()
	panel.custom_minimum_size = Vector2(620, 0)
	panel.add_theme_constant_override("separation", 18)
	center.add_child(panel)
	var title := Label.new()
	title.text = "蝉Final｜風景の準備"
	title.add_theme_font_size_override("font_size", 30)
	panel.add_child(title)
	_label = Label.new()
	_label.text = "素材を確認しています…"
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.custom_minimum_size.x = 620
	panel.add_child(_label)
	_bar = ProgressBar.new()
	panel.add_child(_bar)
	_retry = Button.new()
	_retry.text = "もう一度確認する"
	_retry.pressed.connect(begin)
	panel.add_child(_retry)
	_fallback = Button.new()
	_fallback.text = "素材点検用の風景へ（不足素材は仮表示）"
	_fallback.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://observation/expansion/stress_observation.tscn"))
	panel.add_child(_fallback)
	_retry.hide()
	_fallback.hide()
	if auto_start: begin.call_deferred()

func begin() -> void:
	errors = PREFLIGHT.missing_files(PREFLIGHT.REQUIRED_FILES + [target_scene])
	_retry.hide()
	_fallback.hide()
	_bar.value = 0
	if not errors.is_empty(): _fail(); return
	state = "model"
	_request("res://models/aburazemi.glb")

func _request(path: String) -> void:
	_path = path
	var result := ResourceLoader.load_threaded_request(path)
	if result != OK:
		errors.append("読み込みを開始できません: %s (%s)" % [path, error_string(result)])
		_fail()

func _process(_delta: float) -> void:
	if state not in ["model", "scene"]: return
	var progress: Array = []
	var status := ResourceLoader.load_threaded_get_status(_path, progress)
	var amount := float(progress[0]) if not progress.is_empty() else 0.0
	_bar.value = amount * 25.0 if state == "model" else 25.0 + amount * 75.0
	_label.text = ("蝉の形と動作を確認中…" if state == "model" else "川辺の風景を読み込み中…") + " %d%%" % int(_bar.value)
	if status == ResourceLoader.THREAD_LOAD_FAILED or status == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
		errors.append("素材を読み込めません: " + _path)
		_fail()
	elif status == ResourceLoader.THREAD_LOAD_LOADED:
		var packed := ResourceLoader.load_threaded_get(_path) as PackedScene
		if packed == null:
			errors.append("場面として読み込めません: " + _path)
			_fail(); return
		if state == "model":
			var model := packed.instantiate()
			errors.append_array(PREFLIGHT.model_errors(model))
			model.free()
			if not errors.is_empty(): _fail(); return
			state = "scene"
			_request(target_scene)
		else:
			state = "constructing"
			_bar.value = 100
			_label.text = "読み込み完了。風景を配置しています…"
			_enter_scene.call_deferred(packed)

func _enter_scene(packed: PackedScene) -> void:
	# リソース読み込みの後、ノードの組立てはGodotのメインスレッドで行う。
	await get_tree().process_frame
	var scene := packed.instantiate()
	get_tree().root.add_child(scene)
	var started := Time.get_ticks_msec()
	# 観察シーンの_readyは物理フレームを待つ。配置完了まで入口を残す。
	while is_instance_valid(scene):
		var scene_errors: Variant = scene.get("_errors")
		if scene_errors is Array and not scene_errors.is_empty():
			for message in scene_errors: errors.append(str(message))
			scene.queue_free()
			_fail()
			return
		if scene.get("expansion_ready") == true: break
		if Time.get_ticks_msec() - started > 90000:
			errors.append("風景の配置を90秒待ちました。素材と実行中のアプリを確認して、再試行してください。")
			scene.queue_free()
			_fail()
			return
		await get_tree().process_frame
	if not is_instance_valid(scene):
		errors.append("読み込み中に風景が終了しました")
		_fail()
		return
	get_tree().current_scene = scene
	queue_free()

func _fail() -> void:
	state = "failed"
	_label.text = "風景を開けませんでした。ファイルを元の場所へ戻して、もう一度お試しください。\n\n" + "\n".join(errors)
	_retry.show()
	_fallback.show()
