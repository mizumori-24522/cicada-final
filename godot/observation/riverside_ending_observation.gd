extends "res://observation/riverside_final_observation.gd"
## 川辺の観察 v041：最期の見せ方（第41段階）。操作試作の蝉が動かなくなった（Dead）あと:
##   ① 少し間を置く → ② カメラがゆっくり上へ引いていき、光が夕方へ移る → ③ 終わりの一枚（題名・ひとこと・この蝉の記録）
##   「もう一度」で出発点から、「観察に戻る」で操作を終える。言葉と秒数は仮（持ち主が決める）
const PILOT_V041 = preload("res://observation/cicada_pilot_v041.gd")
const ENDING_LINE := "夏が、ひとつ終わりました。"     # 仮の言葉
var ending_hold := 2.0          # 動かなくなってから、引き始めるまで（秒）
var ending_rise := 6.0          # カメラが引いて光が移る長さ（秒）
var ending_active := false
var ending_card_shown := false
var _ending_t := 0.0
var _light_before := "noon"
var _ending_yaw := 0.0         # 開けた側から引くための向き
var _ending_layer: CanvasLayer
var _ending_veil: ColorRect
var _ending_card: PanelContainer
var _ending_record: Label

func _new_pilot() -> Node:
	return PILOT_V041.new()

func _ready() -> void:
	await super._ready()
	if not _errors.is_empty(): return
	_build_ending_ui()

func _build_ending_ui() -> void:
	_ending_layer = CanvasLayer.new()
	_ending_layer.layer = 40
	add_child(_ending_layer)
	_ending_veil = ColorRect.new()
	_ending_veil.color = Color(0.98, 0.62, 0.30, 0.0)
	_ending_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ending_veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ending_layer.add_child(_ending_veil)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ending_layer.add_child(center)
	_ending_card = PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.07, 0.06, 0.72)
	style.set_corner_radius_all(14)
	style.set_content_margin_all(28)
	_ending_card.add_theme_stylebox_override("panel", style)
	center.add_child(_ending_card)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	_ending_card.add_child(box)
	var title := Label.new()
	title.text = "蝉Final"
	title.add_theme_font_size_override("font_size", 44)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var line := Label.new()
	line.text = ENDING_LINE
	line.add_theme_font_size_override("font_size", 20)
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(line)
	_ending_record = Label.new()
	_ending_record.add_theme_font_size_override("font_size", 15)
	_ending_record.add_theme_color_override("font_color", Color(0.92, 0.88, 0.80))
	_ending_record.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_ending_record)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 14)
	box.add_child(buttons)
	var again := Button.new()
	again.text = "もう一度（出発点から）"
	again.pressed.connect(_ending_again)
	buttons.add_child(again)
	var back := Button.new()
	back.text = "観察に戻る"
	back.pressed.connect(_ending_back)
	buttons.add_child(back)
	_ending_card.visible = false
	_ending_card.modulate.a = 0.0

func _process(delta: float) -> void:
	super._process(delta)
	if not is_instance_valid(_pilot) or not _pilot.enabled:
		if ending_active: _ending_finish()
		return
	var dead := str(_pilot.get_stats().get("mode", "")) == "dead"
	if dead and not ending_active: _ending_start()
	elif not dead and ending_active: _ending_finish()
	if ending_active: _ending_step(delta)

func _ending_start() -> void:
	ending_active = true
	ending_card_shown = false
	_ending_t = 0.0
	_light_before = str(get("_lighting")) if get("_lighting") != null else "noon"
	_ending_record.text = _record_text(_pilot.get_stats().get("life", {}))
	if _view_name != "closeup": _set_view("closeup")
	_ending_yaw = _open_side_yaw()

func _open_side_yaw() -> float:
	"""蝉のまわり8方向で、引いたカメラとの間をさえぎる物が少ない向きを選ぶ（幹の根元で力尽きても景色が見えるように）"""
	var c: Vector3 = _cicada.global_position + Vector3.UP * 0.03
	var best := _yaw
	var best_score := -INF
	for i in 8:
		var yaw := _yaw + TAU * i / 8.0
		var score := 0.0
		for d: float in [0.5, 1.0, 1.6, 2.2]:
			var eye := c + Vector3(sin(yaw) * cos(0.85), sin(0.85), cos(yaw) * cos(0.85)) * d
			if _perch_setup._ray(c, eye).is_empty(): score += 1.0
		score -= absf(wrapf(yaw - _yaw, -PI, PI)) * 0.05     # 同じくらいなら今の向きに近い方
		if score > best_score:
			best_score = score
			best = yaw
	return best

func _ending_step(delta: float) -> void:
	_ending_t += delta
	var u := clampf((_ending_t - ending_hold) / ending_rise, 0.0, 1.0)
	if u <= 0.0: return
	var e := smoothstep(0.0, 1.0, u)
	# カメラ：ゆっくり上へ引いて、少し回り込む（観察カメラの目標を少しずつ動かす）
	_distance_goal = lerpf(0.34, 2.2, e)
	_pitch_goal = lerpf(0.30, 0.85, e)
	_yaw_goal += wrapf(_ending_yaw - _yaw_goal, -PI, PI) * clampf(delta * 1.5, 0.0, 1.0)
	_ending_yaw += delta * 0.05                    # ゆっくり回り込む
	_ending_veil.color.a = 0.22 * e
	if e > 0.35 and get("_lighting") != "evening" and has_method("_apply_lighting"): call("_apply_lighting", "evening")
	if u >= 1.0 and not ending_card_shown:
		ending_card_shown = true
		_ending_card.visible = true
	if ending_card_shown: _ending_card.modulate.a = minf(1.0, _ending_card.modulate.a + delta * 0.8)

func _ending_finish() -> void:
	ending_active = false
	ending_card_shown = false
	_ending_card.visible = false
	_ending_card.modulate.a = 0.0
	_ending_veil.color.a = 0.0
	if has_method("_apply_lighting") and get("_lighting") != _light_before: call("_apply_lighting", _light_before)

func _ending_again() -> void:
	_ending_finish()
	if is_instance_valid(_pilot) and _pilot.enabled: _reset_pilot()

func _ending_back() -> void:
	_ending_finish()
	_set_pilot_enabled(false)

func _record_text(l: Dictionary) -> String:
	var alive := int(round(float(l.get("alive_s", 0.0))))
	var flight := int(round(float(l.get("flight_s", 0.0))))
	return "この蝉の記録\n生きていた時間 %d分%02d秒　　飛んだ時間 %d分%02d秒\n歩いた距離 %.1f cm　　登った高さ %.1f cm　　セミファイナル %d回" % [
		alive / 60, alive % 60, flight / 60, flight % 60,
		float(l.get("walk_m", 0.0)) * 100.0, float(l.get("climb_m", 0.0)) * 100.0, int(l.get("finals", 0))]
