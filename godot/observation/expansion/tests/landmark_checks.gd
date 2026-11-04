extends SceneTree
const STORE = preload("res://observation/expansion/landmark_store.gd")
var checks := {}
func _initialize() -> void:
	var path := "/tmp/cicada-landmark-check-%d.json" % OS.get_process_id()
	var store := STORE.new()
	var camera := {"position": [1.0, 2.0, 3.0], "target": [0.0, 0.0, 0.0], "fov_deg": 40.0}
	store.configure({"overview": camera}, path)
	checks.builtin_exists = store.entries.has("切り株")
	checks.builtin_protected = store.add("切り株", camera) == ERR_ALREADY_EXISTS and store.remove("切り株") != OK
	checks.named_save = store.add("川の向こう", camera) == OK
	var other := STORE.new(); other.configure({}, path)
	checks.reopen_saved = other.camera_for("川の向こう") == camera
	checks.empty_name_rejected = store.add("   ", camera) != OK
	checks.bad_camera_rejected = store.add("壊れた視点", {"position": [1, 2, 3]}) != OK
	var bad := camera.duplicate(true); bad.position[0] = NAN
	checks.nonfinite_rejected = store.add("NaN", bad) != OK
	bad = camera.duplicate(true); bad.target = bad.position.duplicate()
	checks.same_eye_target_rejected = store.add("重なる点", bad) != OK
	for i in 15: store.add("視点" + str(i), camera)
	checks.bounded = store.entries.size() == 16 and store.add("上限超え", camera) != OK
	checks.delete_persisted = store.remove("川の向こう") == OK
	other.configure({}, path)
	checks.deleted_after_reopen = not other.entries.has("川の向こう")
	var file := FileAccess.open(path, FileAccess.WRITE); file.store_string("{broken"); file.close()
	other.configure({}, path)
	checks.corrupt_file_fallback = other.entries.is_empty()
	DirAccess.remove_absolute(path)
	var failed: Array = checks.keys().filter(func(key): return not checks[key])
	print("LANDMARK_CHECKS " + JSON.stringify({"count": checks.size(), "failed": failed}))
	quit(0 if failed.is_empty() else 1)
