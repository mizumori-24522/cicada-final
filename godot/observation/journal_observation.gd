extends "res://observation/living_observation.gd"
const JOURNAL=preload("res://observation/observation_journal.gd")
var _journal:RefCounted
var _journal_box:VBoxContainer
var _note:LineEdit
var _history:ItemList
var _history_image:TextureRect
var _history_info:Label
func _ready()->void:
	await super._ready()
	if not _errors.is_empty():return
	_journal=JOURNAL.new()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--journal-path="):_journal.path=arg.trim_prefix("--journal-path=")
	_journal.load_entries();_refresh_history()
func _build_ui()->void:
	super._build_ui()
	_journal_box=VBoxContainer.new();_journal_box.name="記録";_sections.add_child(_journal_box)
	_sections.move_child(_journal_box,2)
	_note=LineEdit.new();_note.placeholder_text="観察メモ（任意）";_note.max_length=500;_journal_box.add_child(_note)
	_journal_box.add_child(_button("メモを残す",_save_note))
	_history=ItemList.new();_history.custom_minimum_size=Vector2(290,120);_history.item_selected.connect(_show_history);_journal_box.add_child(_history)
	_history_image=TextureRect.new();_history_image.custom_minimum_size=Vector2(290,170);_history_image.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;_history_image.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;_journal_box.add_child(_history_image)
	_history_info=Label.new();_history_info.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;_history_info.custom_minimum_size.x=290;_history_info.add_theme_font_size_override("font_size",12);_journal_box.add_child(_history_info)
func _journal_context()->Dictionary:
	return {"action":_motion.get_status()["action"],"perch":_motion.get_status()["perch"],"tree":str(_selected_tree().instance_id),"light":_lighting,"quality":_quality}
func _save_note()->bool:
	if not is_instance_valid(_journal):return false
	var ok:bool=_journal.add(_note.text,"",_journal_context())
	if ok:_note.clear();_refresh_history()
	else:_history_info.text=_journal.issue
	return ok
func _take_photo()->Dictionary:
	var context:=_journal_context();var note_text:=_note.text
	var result:Dictionary=await super._take_photo()
	if result.get("ok",false) and is_instance_valid(_journal):
		if _journal.add(note_text,result["path"],context):
			if _note.text==note_text:_note.clear()
			_refresh_history()
		else:_photo_status.text+="\n写真は保存済みですが観察記録を保存できません："+_journal.issue
	return result
func _refresh_history()->void:
	_history.clear()
	for entry in _journal.entries:_history.add_item(str(entry["time"]).replace("T"," ")+" "+("写真 " if not entry["photo"].is_empty() else "メモ ")+str(entry["note"]).left(16))
	if _journal.entries.is_empty():_history_image.texture=null;_history_info.text=_journal.issue if not _journal.issue.is_empty() else "まだ記録はありません。Pで写真を残せます。"
	else:_history.select(_journal.entries.size()-1);_show_history(_journal.entries.size()-1)
func _show_history(index:int)->void:
	if not is_instance_valid(_journal) or index<0 or index>=_journal.entries.size():return
	var entry:Dictionary=_journal.entries[index];_history_image.texture=null
	_history_info.text=str(entry["note"])+"\n"+str(entry.get("context",{}).get("action",""))+" ／ "+str(entry.get("context",{}).get("light",""))
	var photo:String=str(entry["photo"]).simplify_path()
	if photo.is_empty():return
	if not photo.begins_with(ProjectSettings.globalize_path(_photos_dir).trim_suffix("/")+"/") or photo.get_extension().to_lower()!="png":_history_info.text+="\nこの写真は現在の写真フォルダの外にあります";return
	var image:=Image.new()
	if not FileAccess.file_exists(photo) or image.load(photo)!=OK:_history_info.text+="\n写真が見つかりません（メモは残っています）";return
	_history_image.texture=ImageTexture.create_from_image(image)
func _input(event:InputEvent)->void:
	if get_viewport().gui_get_focus_owner() is LineEdit:
		if event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE:get_viewport().gui_get_focus_owner().release_focus();get_viewport().set_input_as_handled()
		return
	super._input(event)
func _report()->Dictionary:
	var result:=super._report();result["stage"]="journal_observation_v020";result["journal_entries"]=_journal.entries.size() if is_instance_valid(_journal) else 0;return result
