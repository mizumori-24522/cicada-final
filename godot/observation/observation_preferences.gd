extends RefCounted
## 観察用の設定と3つの視点しおり。型と範囲を確認してから使用・保存する。

const VERSION := 1
const DEFAULTS := {
	"tree_mode": "game", "tree_enabled": true, "grass_enabled": true,
	"wind_strength": 0.5, "details_open": false,
}
const PERCHES := ["stump", "trunk", "ground"]
const NUMBER_RANGES := {
	"yaw": [-TAU * 1000.0, TAU * 1000.0],
	"pitch": [-deg_to_rad(85.0), deg_to_rad(85.0)], "distance": [0.08, 80.0],
	"fov": [15.0, 90.0],
}


func load_state(path: String) -> Dictionary:
	var issues: Array[String] = []
	var cfg := ConfigFile.new()
	var error := cfg.load(path)
	if error != OK:
		# 初回起動の未保存は正常。読み取り不能・構文異常だけを開発用に残す。
		if error != ERR_FILE_NOT_FOUND:
			issues.append("設定ファイルを読めませんでした（error=%d）" % error)
		return _result(DEFAULTS.duplicate(true), [{}, {}, {}], issues)
	var version: Variant = cfg.get_value("meta", "version", 0)
	if typeof(version) != TYPE_INT or version < 0 or version > VERSION:
		issues.append("対応していない設定バージョンです。既定値を使用します")
		return _result(DEFAULTS.duplicate(true), [{}, {}, {}], issues)
	var raw_settings: Variant = cfg.get_value("state", "settings", {})
	if not cfg.has_section_key("state", "settings"):
		# versionなし／0の古い形式で、state直下にある既知の値も読む。
		raw_settings = {}
		for key in DEFAULTS:
			if cfg.has_section_key("state", key):
				raw_settings[key] = cfg.get_value("state", key)
	var settings := _sanitize_settings(raw_settings, issues)
	var bookmarks := _sanitize_bookmarks(cfg.get_value("state", "bookmarks", []), issues)
	return _result(settings, bookmarks, issues)


func save_state(path: String, settings: Dictionary, bookmarks: Array) -> Error:
	if path.strip_edges().is_empty():
		return ERR_INVALID_PARAMETER
	var absolute := ProjectSettings.globalize_path(path).simplify_path()
	if not absolute.is_absolute_path():
		return ERR_INVALID_PARAMETER
	var issues: Array[String] = []
	var cfg := ConfigFile.new()
	cfg.set_value("meta", "version", VERSION)
	cfg.set_value("state", "settings", _sanitize_settings(settings, issues))
	cfg.set_value("state", "bookmarks", _sanitize_bookmarks(bookmarks, issues))
	# 同じフォルダへ書き終えてからrenameする。失敗時は以前の設定を残す。
	var temporary := ""
	for attempt in 100:
		var candidate := "%s.tmp_%d_%d_%d" % [absolute, OS.get_process_id(), Time.get_ticks_usec(), attempt]
		if not FileAccess.file_exists(candidate) and not DirAccess.dir_exists_absolute(candidate):
			temporary = candidate
			break
	if temporary.is_empty():
		return ERR_ALREADY_EXISTS
	var error := cfg.save(temporary)
	if error != OK:
		if FileAccess.file_exists(temporary): DirAccess.remove_absolute(temporary)
		return error
	error = DirAccess.rename_absolute(temporary, absolute)
	if error != OK and FileAccess.file_exists(temporary):
		DirAccess.remove_absolute(temporary)
	return error


func _sanitize_settings(raw: Variant, issues: Array[String]) -> Dictionary:
	var settings := DEFAULTS.duplicate(true)
	if not raw is Dictionary:
		issues.append("settingsは辞書である必要があります")
		return settings
	if raw.has("tree_mode"):
		if typeof(raw["tree_mode"]) == TYPE_STRING and raw["tree_mode"] in ["game", "reference"]:
			settings["tree_mode"] = raw["tree_mode"]
		else:
			issues.append("tree_modeが不正です。gameを使用します")
	for key in ["tree_enabled", "grass_enabled", "details_open"]:
		if not raw.has(key): continue
		if typeof(raw[key]) == TYPE_BOOL:
			settings[key] = raw[key]
		else:
			issues.append("%sはboolである必要があります" % key)
	if raw.has("wind_strength"):
		if _is_number(raw["wind_strength"]) and is_finite(float(raw["wind_strength"])):
			settings["wind_strength"] = clampf(float(raw["wind_strength"]), 0.0, 1.0)
		else:
			issues.append("wind_strengthは有限な数値である必要があります")
	return settings


func _sanitize_bookmarks(raw: Variant, issues: Array[String]) -> Array[Dictionary]:
	var result: Array[Dictionary] = [{}, {}, {}]
	if not raw is Array:
		issues.append("bookmarksは配列である必要があります")
		return result
	if raw.size() > 3:
		issues.append("bookmarksの4件目以降は使用しません")
	for i in mini(raw.size(), 3):
		result[i] = _sanitize_bookmark(raw[i], i, issues)
	return result


func _sanitize_bookmark(raw: Variant, index: int, issues: Array[String]) -> Dictionary:
	var prefix := "bookmarks[%d]" % index
	if not raw is Dictionary:
		issues.append(prefix + "は辞書である必要があります")
		return {}
	if raw.is_empty(): return {}
	var target: Variant = raw.get("target")
	if typeof(target) != TYPE_VECTOR3 or not target.is_finite() or target.length() > 100.0:
		issues.append(prefix + ".targetは原点から100m以内の有限なVector3が必要です")
		return {}
	var result := {"target": target}
	for key in NUMBER_RANGES:
		var value: Variant = raw.get(key)
		var limits: Array = NUMBER_RANGES[key]
		if not _is_number(value) or not is_finite(float(value)) or float(value) < limits[0] or float(value) > limits[1]:
			issues.append(prefix + "." + key + "の型または範囲が不正です")
			return {}
		result[key] = float(value)
	if typeof(raw.get("tracking")) != TYPE_BOOL:
		issues.append(prefix + ".trackingはboolである必要があります")
		return {}
	if typeof(raw.get("perch")) != TYPE_STRING or not raw.get("perch") in PERCHES:
		issues.append(prefix + ".perchが不正です")
		return {}
	result["tracking"] = raw["tracking"]
	result["perch"] = raw["perch"]
	var below_horizon: Variant = raw.get("allow_below_horizon", not raw["tracking"] and float(raw["pitch"]) < 0.0)
	if typeof(below_horizon) != TYPE_BOOL:
		issues.append(prefix + ".allow_below_horizonはboolである必要があります")
		return {}
	result["allow_below_horizon"] = below_horizon
	return result


func _is_number(value: Variant) -> bool:
	return typeof(value) == TYPE_INT or typeof(value) == TYPE_FLOAT


func _result(settings: Dictionary, bookmarks: Array[Dictionary], issues: Array[String]) -> Dictionary:
	return {"settings": settings, "bookmarks": bookmarks, "issues": issues}
