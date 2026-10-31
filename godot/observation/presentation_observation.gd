extends "res://observation/sun_path_observation.gd"
var _cover: Control
var _cover_center: CenterContainer
var _cover_box: VBoxContainer
var _cover_title: Label
var _cover_caption: Label
var _cover_image: TextureRect
var _cover_note: Label
var _cover_primary: Button
var _cover_memory: Button
var _cover_records: Button
var _cover_home: Button
var _presentation_mode:="observing"
var _presentation_dir:=""
var _presentation_checks: Dictionary={}

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--presentation-captures="):
			_automated=true; _presentation_dir=arg.trim_prefix("--presentation-captures=")
			_photos_dir=_presentation_dir.path_join("photos")
		elif arg=="--presentation-validate": _automated=true
		elif arg.begins_with("--presentation-photo-directory="): _photos_dir=arg.trim_prefix("--presentation-photo-directory=")
	await super._ready()
	if not _errors.is_empty(): return
	_manifest["cameras"]["title_landscape"]={"position":[4.2,3.1,6.8],"target":[-2.8,1.3,-3],"fov_deg":48}
	_build_presentation(); _show_title()
	if not _presentation_dir.is_empty(): _capture_presentation.call_deferred(_presentation_dir)
	else:
		for arg in OS.get_cmdline_user_args():
			if arg=="--presentation-validate": _start_observing(); _validate.call_deferred()

func _build_ui() -> void:
	super._build_ui()
	_observe_box.add_child(_button("今日はここまで",_finish_visit))
	_observe_box.add_child(_button("タイトルへ戻る",_show_title))

func _build_presentation() -> void:
	var layer:=CanvasLayer.new(); layer.layer=10; add_child(layer)
	_cover=Control.new(); layer.add_child(_cover); _cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_cover.mouse_filter=Control.MOUSE_FILTER_STOP
	var tint:=ColorRect.new(); tint.color=Color(.018,.035,.024,.66); _cover.add_child(tint); tint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); tint.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var margin:=MarginContainer.new(); _cover.add_child(margin); margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left","top","right","bottom"]: margin.add_theme_constant_override("margin_"+side,36)
	var scroll:=ScrollContainer.new(); scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED; margin.add_child(scroll)
	_cover_center=CenterContainer.new(); _cover_center.size_flags_horizontal=Control.SIZE_EXPAND_FILL; scroll.add_child(_cover_center)
	_cover_box=VBoxContainer.new(); _cover_box.add_theme_constant_override("separation",14); _cover_center.add_child(_cover_box)
	_cover_title=Label.new(); _cover_title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; _cover_title.add_theme_font_size_override("font_size",54); _cover_box.add_child(_cover_title)
	_cover_caption=Label.new(); _cover_caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; _cover_caption.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; _cover_caption.add_theme_font_size_override("font_size",17); _cover_box.add_child(_cover_caption)
	_cover_image=TextureRect.new(); _cover_image.expand_mode=TextureRect.EXPAND_IGNORE_SIZE; _cover_image.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED; _cover_box.add_child(_cover_image)
	_cover_note=Label.new(); _cover_note.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; _cover_note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; _cover_note.add_theme_font_size_override("font_size",14); _cover_box.add_child(_cover_note)
	_cover_primary=_button("観察をはじめる",_primary_presentation); _cover_box.add_child(_cover_primary)
	_cover_memory=_button("思い出の一枚を見る",_show_memory); _cover_box.add_child(_cover_memory)
	_cover_records=_button("写真を選ぶ",_open_records); _cover_box.add_child(_cover_records)
	_cover_home=_button("タイトルへ",_show_title); _cover_box.add_child(_cover_home)
	_cover_box.add_child(_button("終了する",_quit_presentation))
	for child in _cover_box.get_children():
		if child is Button: child.custom_minimum_size.y=42; child.add_theme_font_size_override("font_size",17)
	var style:=StyleBoxFlat.new(); style.bg_color=Color(.24,.34,.20); style.corner_radius_top_left=5; style.corner_radius_top_right=5; style.corner_radius_bottom_left=5; style.corner_radius_bottom_right=5
	_cover_primary.add_theme_stylebox_override("normal",style)
	get_viewport().size_changed.connect(_fit_presentation); _fit_presentation()

func _fit_presentation() -> void:
	if not is_instance_valid(_cover): return
	var size:=get_viewport().get_visible_rect().size
	_cover_box.custom_minimum_size.x=minf(470,maxf(240,size.x-80))
	_cover_center.custom_minimum_size.y=maxf(0,size.y-72)
	_cover_image.custom_minimum_size.y=clampf(size.y*.23,100,210)

func _show_presentation(mode:String) -> void:
	if not is_instance_valid(_cover): return
	_presentation_mode=mode; _set_paused(true); _dragging=false; _drag_button=MOUSE_BUTTON_NONE
	_panel.hide(); _restore_button.hide(); _cover.show()
	var has_photo: bool=is_instance_valid(_keepsake_image.texture)
	_cover_image.texture=_keepsake_image.texture
	_cover_image.visible=has_photo and mode!="title"
	_cover_memory.visible=mode=="title"; _cover_memory.disabled=not has_photo
	_cover_records.visible=mode=="ending"; _cover_home.visible=mode!="title"
	if mode=="title":
		_cover_title.text="蝉Final"; _cover_caption.text="夏の木陰に、しばらく。"
		_cover_primary.text="観察をはじめる"; _cover_note.text="前に選んだ一枚も、ここから眺められます。" if has_photo else "右ドラッグ・2本指で回転。Shiftで平行移動、Pで写真を残せます。"
	elif mode=="memory":
		_cover_title.text="思い出の一枚"; _cover_caption.text="あの木陰を、もう一度。"; _cover_primary.text="タイトルへ"
		_cover_note.text=str(_keepsake.selected.get("note","")).left(160) if has_photo else "写真が見つかりません。観察は続けられます。"
	else:
		_cover_title.text="今日は、ここまで。"; _cover_caption.text="木陰で過ごした時間を、一枚に。"; _cover_primary.text="観察を続ける"
		_cover_note.text=str(_keepsake.selected.get("note","")).left(160) if has_photo else "写真はまだ選ばれていません。撮影や選択は、あとからでも。"
	_cover_primary.grab_focus(); _fit_presentation()

func _show_title() -> void:
	if not is_instance_valid(_cover): return
	_set_view("title_landscape"); _show_presentation("title")

func _show_memory() -> void:
	if _keepsake_image.texture!=null: _show_presentation("memory")

func _primary_presentation() -> void:
	if _presentation_mode=="memory": _show_title()
	else: _start_observing()

func _start_observing() -> void:
	_presentation_mode="observing"
	if is_instance_valid(_cover): _cover.hide()
	_panel.show(); _restore_button.hide(); _set_paused(false)
	if is_instance_valid(get_viewport().gui_get_focus_owner()): get_viewport().gui_get_focus_owner().release_focus()

func _open_records() -> void:
	_presentation_mode="observing"; _cover.hide(); _panel.show(); _restore_button.hide()
	_set_paused(true); _details.show(); _details_button.text="詳細を閉じる"; _sections.current_tab=2; _fit_panel()

func _finish_visit() -> void:
	if _watch_running: _stop_watch()
	_show_presentation("ending")

func _quit_presentation() -> void:
	_save_preferences(); get_tree().quit()

func _advance_watch(delta:float) -> void:
	var was_running:=_watch_running
	super._advance_watch(delta)
	if was_running and not _watch_running and _watch_elapsed>=WATCH_SECONDS: _show_presentation("ending")

func _reset_observation() -> void:
	super._reset_observation()
	if is_instance_valid(_cover): _presentation_mode="observing"; _cover.hide(); _panel.show(); _restore_button.hide()

func _input(event:InputEvent) -> void:
	if is_instance_valid(_cover) and _cover.visible: return
	super._input(event)

func _unhandled_input(event:InputEvent) -> void:
	if is_instance_valid(_cover) and _cover.visible: return
	super._unhandled_input(event)

func _window_gesture_input(event:InputEvent) -> void:
	if is_instance_valid(_cover) and _cover.visible: return
	super._window_gesture_input(event)

func _take_photo() -> Dictionary:
	if is_instance_valid(_cover) and _cover.visible: return {"ok":false,"error":"観察画面で撮影できます"}
	return await super._take_photo()

func _report() -> Dictionary:
	var result:=super._report(); result["stage"]="presentation_observation_v030"
	result["presentation"]={"mode":_presentation_mode,"photo_available":is_instance_valid(_keepsake_image) and _keepsake_image.texture!=null,"checks":_presentation_checks}
	result["comparison_note"]="地面の小物、幹の抜け殻、ゆっくり移る木漏れ日、タイトルと選んだ一枚の終了画面を追加した観察試作。"
	result["benchmark_note"]="今回の追加要素の描画時間比較は未計測。三角形数は各部品の情報を参照。"
	return result

func _capture_presentation(directory:String) -> void:
	if DisplayServer.get_name()=="headless" or not directory.is_absolute_path(): get_tree().quit(1); return
	DirAccess.make_dir_recursive_absolute(directory); await get_tree().create_timer(1.0).timeout
	await _save_frame(directory.path_join("title.png"))
	_start_observing(); await _input_smoke(); _reset_observation(); _prepare_light_still()
	_panel.hide(); _restore_button.hide(); _set_view("litter")
	_ground_details.hide(); await _save_frame(directory.path_join("litter_off.png"))
	_ground_details.show(); await _save_frame(directory.path_join("litter_on.png"))
	_view_exuvia(); await _save_frame(directory.path_join("exuvia.png"))
	_view_shell_pair(); _prepare_light_still(); await _save_frame(directory.path_join("shell_and_cicada.png"))
	_set_view("shade"); _sun_elapsed=0; _apply_sun_path(); await _save_frame(directory.path_join("shade_000.png"))
	_sun_elapsed=180; _apply_sun_path(); await _save_frame(directory.path_join("shade_180.png"))
	_presentation_checks["light_moves"]=not ($Sun as DirectionalLight3D).rotation_degrees.is_equal_approx(LIGHT_PRESETS["noon"]["rotation"])
	_set_view("closeup"); _note.text="抜け殻のそばで、夏の木陰を眺めた。"
	var photo: Dictionary=await _take_photo(); var chosen:=_choose_keepsake()
	_presentation_checks["photo_saved"]=photo.get("ok",false); _presentation_checks["photo_chosen"]=chosen
	_show_title(); await _save_frame(directory.path_join("title_with_memory.png"))
	_show_memory(); await _save_frame(directory.path_join("memory.png"))
	_start_observing(); _toggle_watch(); _advance_watch(180)
	_presentation_checks["watch_opens_ending"]=_presentation_mode=="ending" and _paused and _cover_image.texture!=null
	await _save_frame(directory.path_join("ending.png"))
	_open_records(); _presentation_checks["records_accessible"]=_sections.current_tab==2 and not _cover.visible
	await _save_frame(directory.path_join("records.png"))
	var old_size:=get_window().size; get_window().size=Vector2i(Vector2(720,540)*_ui_scale)
	_show_presentation("ending"); await get_tree().create_timer(.3).timeout
	await _save_frame(directory.path_join("small_window.png"))
	get_window().size=old_size; _show_title()
	_write_report(directory)
	print("PRESENTATION_DONE "+JSON.stringify(_presentation_checks))
	if not OS.get_cmdline_user_args().has("--presentation-stay-open"): get_tree().quit(0 if _presentation_checks.values().all(func(v:bool)->bool:return v) else 1)
