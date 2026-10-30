extends "res://observation/saved_observation.gd"
const MOTTLE = preload("res://observation/wing_mottle.gdshader")
var _wing_materials: Array[ShaderMaterial] = []
var _wing_pattern := true
var _wing_toggle: CheckButton

func _ready() -> void:
	await super._ready()
	if not _errors.is_empty(): return
	for node in _model.find_children("Wing_*", "MeshInstance3D", true, false):
		for surface in node.mesh.get_surface_count():
			var original: Material = node.get_active_material(surface)
			if not original is StandardMaterial3D or "veins" in original.resource_name.to_lower(): continue
			var material := ShaderMaterial.new()
			material.shader = MOTTLE
			material.set_shader_parameter("base_color", original.albedo_color)
			material.set_shader_parameter("roughness_value", original.roughness)
			node.set_surface_override_material(surface, material)
			_wing_materials.append(material)
	_set_wing_pattern(_extra_settings["wing_pattern"])

func _build_ui() -> void:
	super._build_ui()
	_wing_toggle = CheckButton.new(); _wing_toggle.text = "翅に控えめなまだら模様"
	_wing_toggle.toggled.connect(_set_wing_pattern); _wood_box.add_child(_wing_toggle)

func _set_wing_pattern(value: bool) -> void:
	_wing_pattern = value
	_wing_toggle.set_pressed_no_signal(value)
	for material in _wing_materials: material.set_shader_parameter("pattern_strength", 1.0 if value else 0.0)
	_queue_preferences()

func _extra_snapshot() -> Dictionary:
	var result := super._extra_snapshot(); result["wing_pattern"] = _wing_pattern; return result

func _reset_preferences() -> void:
	_set_wing_pattern(true)
	super._reset_preferences()

func _report() -> Dictionary:
	var result := super._report(); result["stage"] = "patterned_observation_v023"
	result["wing_pattern"] = {"enabled":_wing_pattern,"surfaces":_wing_materials.size(),"source":"authored procedural shader; no reference photos"}
	return result
