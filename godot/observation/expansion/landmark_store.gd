extends RefCounted
## 案075：対象の名前が付いた視点。蝉を移動させずカメラだけ戻す。
const LIMIT := 16
var entries: Dictionary = {}
var path := "user://landmarks_v049.json"

func configure(cameras: Dictionary, destination: String = "user://landmarks_v049.json") -> void:
	path = destination
	entries.clear()
	for item in [["主木", "upward"], ["切り株", "overview"], ["川辺", "river_overview"], ["ひまわり", "flowers_sunflower"]]:
		if cameras.has(item[1]):
			entries[item[0]] = {"camera": cameras[item[1]].duplicate(true), "builtin": true}
	if not FileAccess.file_exists(path): return
	var parser := JSON.new()
	if parser.parse(FileAccess.get_file_as_string(path)) != OK: return
	var parsed: Variant = parser.data
	if not parsed is Dictionary: return
	for key in parsed:
		if entries.size() >= LIMIT: break
		if key is String and _valid_name(key) and not entries.has(key) and _valid_camera(parsed[key]):
			entries[key] = {"camera": parsed[key].duplicate(true), "builtin": false}

func add(label: String, camera: Dictionary) -> Error:
	label = label.strip_edges()
	if not _valid_name(label) or not _valid_camera(camera): return ERR_INVALID_PARAMETER
	if entries.has(label) and entries[label]["builtin"]: return ERR_ALREADY_EXISTS
	if not entries.has(label) and entries.size() >= LIMIT: return ERR_OUT_OF_MEMORY
	var before := entries.duplicate(true)
	entries[label] = {"camera": camera.duplicate(true), "builtin": false}
	var error := _save()
	if error != OK: entries = before
	return error

func remove(label: String) -> Error:
	if not entries.has(label) or entries[label]["builtin"]: return ERR_INVALID_PARAMETER
	var before := entries.duplicate(true)
	entries.erase(label)
	var error := _save()
	if error != OK: entries = before
	return error

func camera_for(label: String) -> Dictionary:
	return entries.get(label, {}).get("camera", {}).duplicate(true)

func _save() -> Error:
	var data := {}
	for key in entries:
		if not entries[key]["builtin"]: data[key] = entries[key]["camera"]
	var temporary := path + ".tmp_" + str(OS.get_process_id())
	var file := FileAccess.open(temporary, FileAccess.WRITE)
	if file == null: return FileAccess.get_open_error()
	file.store_string(JSON.stringify(data))
	file.flush()
	var error := file.get_error()
	file.close()
	if error == OK: error = DirAccess.rename_absolute(ProjectSettings.globalize_path(temporary), ProjectSettings.globalize_path(path))
	if error != OK: DirAccess.remove_absolute(ProjectSettings.globalize_path(temporary))
	return error

func _valid_name(label: String) -> bool:
	return not label.strip_edges().is_empty() and label.length() <= 32 and not "\n" in label

func _valid_camera(value: Variant) -> bool:
	if not value is Dictionary: return false
	for key in ["position", "target"]:
		if not value.get(key) is Array or value[key].size() != 3: return false
		for n in value[key]:
			if not (n is float or n is int) or not is_finite(float(n)) or absf(float(n)) > 200.0: return false
	var fov: Variant = value.get("fov_deg", 40.0)
	if not (fov is float or fov is int) or not is_finite(float(fov)) or float(fov) < 15.0 or float(fov) > 90.0: return false
	return Vector3(value.position[0], value.position[1], value.position[2]).distance_to(Vector3(value.target[0], value.target[1], value.target[2])) > 0.02
