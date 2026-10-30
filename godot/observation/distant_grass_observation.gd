extends "res://observation/patterned_observation.gd"
var _lod_toggle: CheckButton

func _ready() -> void:
	await super._ready()
	if not _errors.is_empty(): return
	_new_grass.configure_distance_lod()
	_set_grass_lod(_extra_settings["grass_lod"])

func _build_ui() -> void:
	super._build_ui()
	_lod_toggle=CheckButton.new(); _lod_toggle.text="遠くの草を段階的に減らす"
	_lod_toggle.toggled.connect(_set_grass_lod); _wood_box.add_child(_lod_toggle)

func _set_grass_lod(value:bool) -> void:
	_new_grass.lod_enabled=value; _new_grass.update_lod(_camera.global_position)
	_lod_toggle.set_pressed_no_signal(value); _queue_preferences()

func _extra_snapshot() -> Dictionary:
	var result := super._extra_snapshot(); result["grass_lod"]=_new_grass.lod_enabled; return result

func _reset_preferences() -> void:
	_set_grass_lod(true)
	super._reset_preferences()

func _report() -> Dictionary:
	var result := super._report(); result["stage"]="distant_grass_observation_v024"; return result
