extends "res://observation/distant_grass_observation.gd"
const KEEPSAKE = preload("res://observation/keepsake_store.gd")
var _keepsake: RefCounted
var _keepsake_image: TextureRect
var _keepsake_info: Label
var _keep_button: Button
var _selected_photo_index := -1
var _finished_prompted := false
var _journey_capture_dir := ""
var _journey_ui_only := false

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--journey-captures="): _automated=true; _journey_capture_dir=arg.trim_prefix("--journey-captures=")
		elif arg.begins_with("--journey-ui-captures="): _automated=true; _journey_ui_only=true; _journey_capture_dir=arg.trim_prefix("--journey-ui-captures=")
		elif arg=="--journey-validate": _automated=true
	await super._ready()
	if not _errors.is_empty(): return
	_keepsake=KEEPSAKE.new()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--keepsake-path="): _keepsake.path=arg.trim_prefix("--keepsake-path=")
	_keepsake.load_selection(); _refresh_keepsake()
	if not _journey_capture_dir.is_empty(): _journey_capture.call_deferred(_journey_capture_dir)
	else:
		for arg in OS.get_cmdline_user_args():
			if arg=="--journey-validate": _validate.call_deferred()

func _build_ui() -> void:
	super._build_ui()
	_keep_button=_button("この写真を思い出の1枚にする",_choose_keepsake); _journal_box.add_child(_keep_button)
	_journal_box.move_child(_keep_button,3)
	_keepsake_info=Label.new(); _keepsake_info.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; _keepsake_info.custom_minimum_size.x=290; _journal_box.add_child(_keepsake_info)
	_journal_box.move_child(_keepsake_info,4)
	_keepsake_image=TextureRect.new(); _keepsake_image.custom_minimum_size=Vector2(290,150); _keepsake_image.expand_mode=TextureRect.EXPAND_IGNORE_SIZE; _keepsake_image.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED; _journal_box.add_child(_keepsake_image)

func _show_history(index:int) -> void:
	super._show_history(index)
	_selected_photo_index=index
	if is_instance_valid(_keep_button): _keep_button.disabled=_history_image.texture==null

func _refresh_history() -> void:
	super._refresh_history()
	if _journal.entries.is_empty():
		_selected_photo_index=-1
		if is_instance_valid(_keep_button): _keep_button.disabled=true

func _choose_keepsake() -> bool:
	if not is_instance_valid(_keepsake) or _selected_photo_index<0 or _selected_photo_index>=_journal.entries.size(): return false
	var ok: bool=_keepsake.choose(_journal.entries[_selected_photo_index],_photos_dir)
	_refresh_keepsake()
	if not ok: _keepsake_info.text=_keepsake.issue
	return ok

func _refresh_keepsake() -> void:
	_keepsake_image.texture=null
	if _keepsake.selected.is_empty():
		_keepsake_info.text=_keepsake.issue if not _keepsake.issue.is_empty() else "写真を撮り、一覧から好きな1枚を選べます。点数はありません。"; return
	var entry: Dictionary=_keepsake.selected
	_keepsake_info.text="思い出の1枚\n"+str(entry.get("note",""))
	var photo: String=str(entry.get("photo","")).simplify_path()
	if not photo.begins_with(ProjectSettings.globalize_path(_photos_dir).simplify_path().trim_suffix("/")+"/") or photo.get_extension().to_lower()!="png":
		_keepsake_info.text+="\n写真の保存場所を確認してください"; return
	var image:=Image.new()
	if FileAccess.file_exists(photo) and image.load(photo)==OK: _keepsake_image.texture=ImageTexture.create_from_image(image)
	else: _keepsake_info.text+="\n写真は見つかりませんが、選んだ記録は残っています。"

func _advance_watch(delta:float) -> void:
	var was_running:=_watch_running
	super._advance_watch(delta)
	if was_running and not _watch_running and _watch_elapsed>=WATCH_SECONDS:
		_finished_prompted=true; _sections.current_tab=2; _details.show(); _details_button.text="詳細を閉じる"
		_watch_status.text="ひと区切りです。記録から思い出の1枚を選べます。写真がなくても、そのまま観察を続けられます。"
		_fit_panel.call_deferred()

func _reset_observation() -> void:
	_finished_prompted=false
	super._reset_observation()

func _report() -> Dictionary:
	var result:=super._report(); result["stage"]="mac_prototype_v026" if title_text.ends_with("v026") else "keepsake_observation_v025"
	result["keepsake"]={"selected":is_instance_valid(_keepsake) and not _keepsake.selected.is_empty(),"prompted":_finished_prompted}
	return result

func _journey_capture(directory:String) -> void:
	# 実描画の確認は、このまとまりの最後に一度で採取する。
	if DisplayServer.get_name()=="headless" or not directory.is_absolute_path(): get_tree().quit(1); return
	DirAccess.make_dir_recursive_absolute(directory)
	_photos_dir=directory.path_join("photos"); _journal.path=directory.path_join("journal.json"); _journal.load_entries(); _refresh_history()
	_keepsake.path=directory.path_join("keepsake.json"); _keepsake.load_selection()
	await get_tree().create_timer(1.5).timeout
	await _input_smoke()
	_reset_observation(); _prepare_light_still(); _set_view("closeup")
	var bench:=[]
	if not _journey_ui_only:
		for enabled in [false,true]:
			_set_wing_pattern(enabled)
			await _save_frame(directory.path_join("wing_%s.png" % ("pattern" if enabled else "plain")))
		for view in ["grass","overview"]:
			_set_view(view)
			for enabled in [false,true]:
				_set_grass_lod(enabled)
				await get_tree().create_timer(.7).timeout
				_frame_ms.clear(); _measure=true; await get_tree().create_timer(2.0).timeout; _measure=false
				var stats:=super._report()
				bench.append({"view":view,"lod":enabled,"mean_ms":stats["frame_ms_mean"],"p95_ms":stats["frame_ms_p95"],"samples":stats["sample_count"],"grass":_new_grass.get_stats()["distance_lod"]})
				await _save_frame(directory.path_join("grass_%s_%s.png" % [view,"lod" if enabled else "full"]))
	_set_view("closeup"); _note.text="夏の木陰で、翅の模様を眺めた"
	var photo: Dictionary=await _take_photo()
	var chosen:=_choose_keepsake()
	_details.show(); _details_button.text="詳細を閉じる"; _sections.current_tab=2
	await _save_frame(directory.path_join("keepsake_ui.png"))
	var old_size:=get_window().size
	get_window().size=Vector2i(Vector2(720,540)*_ui_scale)
	await get_tree().create_timer(.3).timeout; _fit_panel()
	await _save_frame(directory.path_join("small_window.png"))
	var fits: bool=_panel.get_global_rect().end.y<=get_viewport().get_visible_rect().size.y+1
	get_window().size=old_size
	_toggle_watch(); _advance_watch(180)
	await _save_frame(directory.path_join("watch_finished.png"))
	var report:=_report(); report["distance_benchmarks"]=bench
	report["journey_native_checks"]={"photo_saved":photo.get("ok",false),"keepsake_selected":chosen,"small_window_fits":fits,"completion_opens_records":_sections.current_tab==2 and _finished_prompted}
	var file:=FileAccess.open(directory.path_join("report.json"),FileAccess.WRITE); file.store_string(JSON.stringify(report,"\t")); file.close()
	print("JOURNEY_DONE "+JSON.stringify(report["journey_native_checks"]))
	get_tree().quit(0 if report["journey_native_checks"].values().all(func(v:bool)->bool:return v) else 1)
