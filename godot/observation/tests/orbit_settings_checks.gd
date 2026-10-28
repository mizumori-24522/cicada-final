extends SceneTree
## 実際の読込関数を、一時ファイルだけで確認する。利用者の observation.cfg は触らない。

const OBSERVATION = preload("res://observation/observation.gd")
var _checks: Dictionary = {}
var _fixture_dir: String
var _fixture_path: String
var _observation: Node3D


func _initialize() -> void:
	_fixture_dir = OS.get_cache_dir().path_join("semifinal_orbit_settings_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()])
	_fixture_path = _fixture_dir.path_join("fixture.cfg")
	if DirAccess.make_dir_recursive_absolute(_fixture_dir) != OK:
		push_error("回転感度の検証用フォルダを作れません: " + _fixture_dir)
		quit(1)
		return
	# Treeへ追加しないので、モデル・画面・本物の設定は読み込まない。
	_observation = OBSERVATION.new()
	_expect_value("float_kept", 0.65, 0.65)
	_expect_value("integer_kept", 1, 1.0)
	_expect_value("minimum_kept", 0.1, 0.1)
	_expect_value("maximum_kept", 1.5, 1.5)
	_expect_value("below_range_clamped", -4.0, 0.1)
	_expect_value("above_range_clamped", 100.0, 1.5)
	_expect_value("zero_clamped", 0, 0.1)
	_expect_value("numeric_string_rejected", "0.75", 0.5)
	_expect_value("arbitrary_string_rejected", "fast", 0.5)
	_expect_value("bool_rejected", true, 0.5)
	_expect_value("null_rejected", null, 0.5)
	_expect_value("array_rejected", [0.75], 0.5)
	_expect_value("dictionary_rejected", {"value": 0.75}, 0.5)
	_expect_value("vector_rejected", Vector3.ONE, 0.5)
	_expect_value("nan_rejected", NAN, 0.5)
	_expect_value("positive_infinity_rejected", INF, 0.5)
	_expect_value("negative_infinity_rejected", -INF, 0.5)
	var cfg := ConfigFile.new()
	cfg.set_value("other", "unrelated", 1.2)
	_check("missing_camera_fixture_written", cfg.save(_fixture_path) == OK)
	_load_and_expect("missing_camera_defaults", _fixture_path, 0.5)
	cfg.set_value("camera", "other_key", 1.2)
	_check("missing_key_fixture_written", cfg.save(_fixture_path) == OK)
	_load_and_expect("missing_key_defaults", _fixture_path, 0.5)
	DirAccess.remove_absolute(_fixture_path)
	_load_and_expect("missing_file_defaults", _fixture_path, 0.5)
	_load_and_expect("directory_cannot_load_defaults", _fixture_dir, 0.5)
	var malformed := FileAccess.open(_fixture_path, FileAccess.WRITE)
	_check("malformed_fixture_opened", malformed != null)
	if malformed != null:
		malformed.store_string("[camera\norbit_deg_per_point=1.0\n")
		malformed.close()
		_load_and_expect("malformed_file_defaults", _fixture_path, 0.5)
	_observation.free()
	DirAccess.remove_absolute(_fixture_path)
	DirAccess.remove_absolute(_fixture_dir)
	var failed := 0
	for passed in _checks.values():
		if not passed:
			failed += 1
	print("ORBIT_SETTINGS_CHECKS " + JSON.stringify({"count": _checks.size(), "failed": failed, "checks": _checks}))
	quit(0 if failed == 0 else 1)


func _expect_value(key: String, value: Variant, expected: float) -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("camera", "orbit_deg_per_point", value)
	_check(key + "_fixture_written", cfg.save(_fixture_path) == OK)
	_load_and_expect(key, _fixture_path, expected)


func _load_and_expect(key: String, path: String, expected: float) -> void:
	# 読めない場合にも前の値が残らないことを同時に確かめる。
	_observation.set("_orbit_speed", 1.2)
	_observation.call("_load_settings_from", path)
	var actual: float = _observation.get("_orbit_speed")
	_check(key, is_finite(actual) and is_equal_approx(actual, expected))


func _check(key: String, passed: bool) -> void:
	_checks[key] = passed
