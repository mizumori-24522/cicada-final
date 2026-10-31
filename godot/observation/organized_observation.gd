extends "res://observation/trees_observation.gd"
var _sections:TabContainer
var _observe_box:VBoxContainer
var _wood_box:VBoxContainer
var _debug_box:VBoxContainer
var _left_start:=Vector2.INF

func _build_ui()->void:
	super._build_ui()
	_sections=TabContainer.new();_sections.custom_minimum_size.x=300
	_observe_box=VBoxContainer.new();_observe_box.name="観察"
	_wood_box=VBoxContainer.new();_wood_box.name="木と風"
	_debug_box=VBoxContainer.new();_debug_box.name="点検"
	for box in [_observe_box,_wood_box,_debug_box]:_sections.add_child(box)
	for child in _ui_box.get_children():child.reparent(_debug_box)
	_ui_box.add_child(_sections)
	_count_choice.get_parent().reparent(_wood_box)
	_gust_toggle.get_parent().reparent(_wood_box)
	for child in _debug_box.get_children():
		if child==_wind_slider or (child is Label and child.text=="風の強さ（基準）"):child.reparent(_wood_box)
	for info in [["蝉へ寄る",_set_view.bind("closeup")],["切り株へ",_place.bind("stump")],["地面へ",_place.bind("ground")],["とまる",_set_state.bind(0)],["鳴く",_set_state.bind(1)]]:
		var button:=_button(info[0],info[1]);_observe_box.add_child(button)
		if info[0] not in ["蝉へ寄る"]:_buttons.append(button)
	var hint:=Label.new();hint.text="蝉を左クリックしても接写できます。\n右ドラッグ／2本指で回転。\nShiftを添えると平行移動、Pで撮影。";hint.add_theme_font_size_override("font_size",12);_observe_box.add_child(hint)
	var chosen:=Label.new();chosen.text="対象の木（下の操作・木と風に適用）";chosen.add_theme_font_size_override("font_size",12)
	_header.add_child(chosen);_header.move_child(chosen,_tree_selector.get_index())

func _unhandled_input(event:InputEvent)->void:
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		if event.pressed:_left_start=event.position
		else:
			if _left_start.is_finite() and event.position.distance_to(_left_start)<4 and _pick_cicada(event.position):get_viewport().set_input_as_handled()
			_left_start=Vector2.INF
	super._unhandled_input(event)

func _pick_cicada(screen:Vector2)->bool:
	var point:=_bounds(_cicada).get_center()
	if _camera.is_position_behind(point):return false
	var radius:=clampf(100.0/maxf(.1,_camera.global_position.distance_to(point)),12,50)
	if screen.distance_to(_camera.unproject_position(point))>radius:return false
	var hit:Dictionary=_perch_setup._ray(_camera.global_position,point)
	if not hit.is_empty() and _camera.global_position.distance_to(hit["position"])+.04<_camera.global_position.distance_to(point):return false
	_set_view("closeup");return true

func _report()->Dictionary:
	var result:=super._report();result["stage"]="organized_observation_v017";return result
