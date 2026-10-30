extends "res://observation/observation_preferences.gd"
const EXTRA_DEFAULTS := {"quality":"standard", "tree_count":3, "species":"mixed", "wing_pattern":true, "grass_lod":true}

func load_extra(path: String) -> Dictionary:
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK: return EXTRA_DEFAULTS.duplicate()
	var raw: Variant = cfg.get_value("experience", "settings", {})
	return sanitize_extra(raw)

func sanitize_extra(raw: Variant) -> Dictionary:
	var result := EXTRA_DEFAULTS.duplicate()
	if not raw is Dictionary: return result
	for key in ["quality", "species"]:
		var allowed: Array = ["low","standard","high"] if key == "quality" else ["mixed","short","tall","clump","legacy"]
		if raw.get(key) is String and raw[key] in allowed: result[key] = raw[key]
	if typeof(raw.get("tree_count")) == TYPE_INT and raw["tree_count"] in [1,3]: result["tree_count"] = raw["tree_count"]
	for key in ["wing_pattern", "grass_lod"]:
		if typeof(raw.get(key)) == TYPE_BOOL: result[key] = raw[key]
	return result

func save_extended(path: String, settings: Dictionary, bookmarks: Array, extra: Dictionary) -> Error:
	var absolute := ProjectSettings.globalize_path(path)
	var temp := absolute + ".extended_%d" % OS.get_process_id()
	var error := save_state(temp, settings, bookmarks)
	if error != OK: return error
	var cfg := ConfigFile.new()
	error = cfg.load(temp)
	if error == OK:
		cfg.set_value("experience", "settings", sanitize_extra(extra))
		error = cfg.save(temp)
	if error == OK: error = DirAccess.rename_absolute(temp, absolute)
	if error != OK and FileAccess.file_exists(temp): DirAccess.remove_absolute(temp)
	return error
