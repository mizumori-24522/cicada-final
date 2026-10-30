extends "res://observation/watch_observation.gd"
const EXTENDED = preload("res://observation/experience_preferences.gd")
var _extended := EXTENDED.new()
var _extended_ready := false
var _extra_settings := EXTENDED.EXTRA_DEFAULTS.duplicate()
var _outer_scroll: ScrollContainer

func _ready() -> void:
	if _preferences_path == "user://observation_session.cfg": _preferences_path = "user://observation_v022.cfg"
	await super._ready()
	if not _errors.is_empty(): return
	# Metalの初回pipeline準備中に草のMultiMeshを解放しない。
	# 最初の描画を終えてから保存された画質を適用する。
	if DisplayServer.get_name() != "headless": await get_tree().create_timer(.4).timeout
	_extra_settings = _extended.load_extra(_preferences_path)
	_set_quality(_extra_settings["quality"])
	_set_tree_count(_extra_settings["tree_count"])
	_apply_grass_mode(_extra_settings["species"])
	_extended_ready = true
	_quality_choice.item_selected.connect(func(_i:int)->void: _queue_preferences())
	_count_choice.item_selected.connect(func(_i:int)->void: _queue_preferences())
	_grass_choice.item_selected.connect(func(_i:int)->void: _queue_preferences())
	# 小さい画面では基本操作も含めて縦にスクロールできる。
	var content := _panel.get_child(0)
	_panel.remove_child(content)
	_outer_scroll = ScrollContainer.new()
	_outer_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_outer_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_panel.add_child(_outer_scroll)
	_outer_scroll.add_child(content)
	_fit_panel.call_deferred()

func _restore_preferences() -> void:
	var destination := _preferences_path
	if destination == "user://observation_v022.cfg" and not FileAccess.file_exists(destination):
		_preferences_path = "user://observation_session.cfg"
	super._restore_preferences()
	_preferences_path = destination

func _extra_snapshot() -> Dictionary:
	var result := _extra_settings.duplicate()
	result["quality"] = _quality
	result["tree_count"] = 3 if _tree_count == 3 else 1
	result["species"] = _grass_mode
	return result

func _save_preferences() -> bool:
	if not _extended_ready or _restoring_preferences: return false
	if is_instance_valid(_save_timer): _save_timer.stop()
	var error := _extended.save_extended(_preferences_path, _settings_snapshot(), _bookmarks, _extra_snapshot())
	if error != OK:
		_session_status.text = "設定を保存できませんでした"
		_photo_status.text = "設定を保存できませんでした。今回の変更は次回に残りません。"
	return error == OK

func _reset_preferences() -> void:
	_extra_settings = EXTENDED.EXTRA_DEFAULTS.duplicate()
	_set_quality("standard"); _set_tree_count(3); _apply_grass_mode("mixed")
	super._reset_preferences()

func _take_photo() -> Dictionary:
	var result: Dictionary=await super._take_photo()
	if result.get("ok",false):
		_photo_status.text="写真を保存しました（%d × %d）\n記録タブで写真を振り返れます。" % [result["width"],result["height"]]
		_fit_panel.call_deferred()
	return result

func _fit_panel() -> void:
	super._fit_panel()
	if not is_instance_valid(_outer_scroll): return
	var available := get_viewport().get_visible_rect().size - Vector2(40,40)
	_outer_scroll.custom_minimum_size = Vector2(minf(342, available.x), maxf(100, minf(available.y, _header.get_combined_minimum_size().y + (_details.custom_minimum_size.y if _details.visible else 0) + 30)))
	_panel.size = Vector2.ZERO

func _report() -> Dictionary:
	var result := super._report(); result["stage"] = "saved_observation_v022"
	result["extended_settings"] = _extra_snapshot()
	return result
