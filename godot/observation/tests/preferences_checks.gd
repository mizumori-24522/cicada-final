extends SceneTree
## 実際の利用者設定を使わず、一意なfixtureフォルダだけで保存と復帰を確認。

const PREFERENCES = preload("res://observation/observation_preferences.gd")
var _prefs := PREFERENCES.new()
var _directory := ""
var _checks: Dictionary = {}


func _initialize() -> void:
	_directory = ProjectSettings.globalize_path("user://prefs_fixture_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()])
	if DirAccess.make_dir_recursive_absolute(_directory) != OK:
		push_error("fixtureフォルダを作れません")
		quit(1)
		return
	var path := _directory.path_join("preferences.cfg")
	var first: Dictionary = _prefs.load_state(path)
	_check("first_launch_defaults", first["settings"] == PREFERENCES.DEFAULTS)
	_check("first_launch_three_empty_slots", first["bookmarks"] == [{}, {}, {}])
	_check("first_launch_no_issues", first["issues"].is_empty())
	var settings := {"tree_mode": "reference", "tree_enabled": false, "grass_enabled": false, "wind_strength": 0.75, "details_open": true}
	var slots := [_bookmark("stump"), _bookmark("trunk"), _bookmark("ground")]
	_check("roundtrip_save", _prefs.save_state(path, settings, slots) == OK)
	var loaded: Dictionary = _prefs.load_state(path)
	_check("roundtrip_settings", loaded["settings"] == settings)
	_check("roundtrip_three_bookmarks", loaded["bookmarks"] == slots)
	_check("roundtrip_no_issues", loaded["issues"].is_empty())
	var boundary := _bookmark("ground")
	boundary["target"] = Vector3(100, 0, 0)
	boundary["yaw"] = TAU * 1000.0
	boundary["pitch"] = deg_to_rad(85.0)
	boundary["distance"] = 0.08
	boundary["fov"] = 90.0
	_prefs.save_state(path, {}, [boundary])
	_check("schema_boundary_inclusive", _prefs.load_state(path)["bookmarks"][0] == boundary)
	_prefs.save_state(path, settings, slots)
	var cfg := ConfigFile.new()
	cfg.load(path)
	_check("writes_version_one", cfg.get_value("meta", "version") == 1)
	_check("atomic_replace_existing", _prefs.save_state(path, {}, [{}]) == OK and _prefs.load_state(path)["settings"] == PREFERENCES.DEFAULTS)
	_check("short_bookmarks_filled", _prefs.load_state(path)["bookmarks"] == [{}, {}, {}])
	_write_raw(path, {"tree_mode": "wrong", "tree_enabled": "false", "grass_enabled": 0, "details_open": "true", "wind_strength": 9.0}, slots)
	loaded = _prefs.load_state(path)
	_check("strict_tree_mode", loaded["settings"]["tree_mode"] == "game")
	_check("strict_boolean_fields", loaded["settings"]["tree_enabled"] and loaded["settings"]["grass_enabled"] and not loaded["settings"]["details_open"])
	_check("wind_upper_clamped", loaded["settings"]["wind_strength"] == 1.0)
	_check("invalid_settings_reported", loaded["issues"].size() >= 4)
	_write_raw(path, {"wind_strength": -0.5}, [])
	_check("wind_lower_clamped", _prefs.load_state(path)["settings"]["wind_strength"] == 0.0)
	_write_raw(path, {"wind_strength": "0.8"}, [])
	_check("numeric_string_rejected", _prefs.load_state(path)["settings"]["wind_strength"] == 0.5)
	_check("save_nonfinite_wind_sanitized", _prefs.save_state(path, {"wind_strength": NAN}, slots) == OK and _prefs.load_state(path)["settings"]["wind_strength"] == 0.5)
	_write_raw(path, [], "invalid")
	loaded = _prefs.load_state(path)
	_check("wrong_collections_default", loaded["settings"] == PREFERENCES.DEFAULTS and loaded["bookmarks"] == [{}, {}, {}] and loaded["issues"].size() == 2)
	for entry in [
		["target", Vector3(101, 0, 0)], ["target", Vector3(INF, 0, 0)],
		["yaw", TAU * 1001.0], ["pitch", -1.5], ["distance", 0.01], ["distance", 81.0],
		["fov", 91.0], ["tracking", "true"], ["perch", "unknown"], ["distance", "1.0"],
		["allow_below_horizon", "true"],
	]:
		var invalid := _bookmark("stump")
		invalid[entry[0]] = entry[1]
		# save側も同じ型・範囲を検証し、不正なslotだけを空にする。
		_prefs.save_state(path, {}, [invalid, _bookmark("trunk")])
		loaded = _prefs.load_state(path)
		_check("invalid_bookmark_%d" % _checks.size(), loaded["bookmarks"][0].is_empty() and loaded["bookmarks"][1] == _bookmark("trunk"))
	var missing_field := _bookmark("stump")
	missing_field.erase("yaw")
	_write_raw(path, {}, [missing_field, 42, {}])
	loaded = _prefs.load_state(path)
	_check("load_invalid_slots_empty", loaded["bookmarks"] == [{}, {}, {}] and loaded["issues"].size() == 2)
	_write_raw(path, {}, slots + [_bookmark("stump")])
	loaded = _prefs.load_state(path)
	_check("only_three_slots_loaded", loaded["bookmarks"] == slots and not loaded["issues"].is_empty())
	_write_raw(path, settings, slots, 2)
	loaded = _prefs.load_state(path)
	_check("future_schema_defaults", loaded["settings"] == PREFERENCES.DEFAULTS and loaded["bookmarks"] == [{}, {}, {}] and not loaded["issues"].is_empty())
	_write_raw(path, settings, slots, "1")
	_check("invalid_schema_type_defaults", _prefs.load_state(path)["settings"] == PREFERENCES.DEFAULTS)
	_write_raw(path, settings, slots, 0)
	_check("legacy_version_zero", _prefs.load_state(path)["settings"] == settings)
	cfg = ConfigFile.new()
	for key in settings: cfg.set_value("state", key, settings[key])
	cfg.set_value("state", "bookmarks", slots)
	cfg.save(path)
	_check("legacy_missing_version_direct_fields", _prefs.load_state(path)["settings"] == settings)
	var old_upward := _bookmark("stump")
	old_upward.erase("allow_below_horizon")
	old_upward["pitch"] = -1.0
	_write_raw(path, {}, [old_upward])
	_check("old_negative_pitch_keeps_upward_mode", _prefs.load_state(path)["bookmarks"][0].get("allow_below_horizon", false))
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string("[state\nbroken=")
	file.close()
	loaded = _prefs.load_state(path)
	_check("malformed_file_defaults", loaded["settings"] == PREFERENCES.DEFAULTS and loaded["bookmarks"] == [{}, {}, {}] and not loaded["issues"].is_empty())
	_check("empty_save_path_rejected", _prefs.save_state("", {}, []) == ERR_INVALID_PARAMETER)
	var blocker := _directory.path_join("not_a_directory")
	file = FileAccess.open(blocker, FileAccess.WRITE)
	file.store_string("fixture")
	file.close()
	_check("save_failure_returned", _prefs.save_state(blocker.path_join("preferences.cfg"), {}, []) != OK)
	var listing := DirAccess.open(_directory)
	var temporary_count := 0
	for name in listing.get_files():
		if name.contains(".tmp_"): temporary_count += 1
	_check("no_temporary_files_left", temporary_count == 0)
	for name in listing.get_files(): DirAccess.remove_absolute(_directory.path_join(name))
	DirAccess.remove_absolute(_directory)
	var failed := 0
	for passed in _checks.values():
		if not passed: failed += 1
	print("PREFERENCES_CHECKS " + JSON.stringify({"count": _checks.size(), "failed": failed, "checks": _checks}))
	quit(0 if failed == 0 else 1)


func _bookmark(perch: String) -> Dictionary:
	return {"target": Vector3(1, 2, 3), "yaw": 0.2, "pitch": 0.4,
		"distance": 0.3, "fov": 35.0, "tracking": false, "perch": perch, "allow_below_horizon": false}


func _write_raw(path: String, settings: Variant, bookmarks: Variant, version: Variant = 1) -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("meta", "version", version)
	cfg.set_value("state", "settings", settings)
	cfg.set_value("state", "bookmarks", bookmarks)
	cfg.save(path)


func _check(key: String, passed: bool) -> void:
	_checks[key] = passed
