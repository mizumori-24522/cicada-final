extends Node
## UIの表示状態を保ちながら、実際のViewport解像度で写真を保存する。
## capture()は非同期。返値のok/error/pathを呼び出し側で表示する。

const DRAW_TIMEOUT_MS := 2500
var _busy := false
var _sequence := 0


func capture(viewport: Viewport, ui_roots: Array[CanvasItem], directory: String = "user://screenshots") -> Dictionary:
	if _busy:
		return _failure("撮影中です。少し待ってからもう一度お試しください。", true)
	if not is_inside_tree():
		return _failure("撮影を開始できません。画面を開き直してください。")
	if DisplayServer.get_name() == "headless":
		return _failure("写真の保存には描画できる画面が必要です。")
	if not is_instance_valid(viewport):
		return _failure("撮影する画面が見つかりません。")
	if directory.strip_edges().is_empty():
		return _failure("保存先を指定してください。")
	_busy = true
	var previous: Array[Dictionary] = []
	for item in ui_roots:
		if is_instance_valid(item):
			previous.append({"item": item, "visible": item.visible})
	for state in previous:
		if is_instance_valid(state["item"]):
			state["item"].visible = false
	var result := await _capture_image(viewport, directory)
	# 成否にかかわらず、元から非表示だったUIも含めて元の状態へ戻す。
	for state in previous:
		if is_instance_valid(state["item"]):
			state["item"].visible = bool(state["visible"])
	_busy = false
	return result


func is_busy() -> bool:
	return _busy


func _capture_image(viewport: Viewport, directory: String) -> Dictionary:
	var absolute_dir := ProjectSettings.globalize_path(directory).simplify_path()
	if not absolute_dir.is_absolute_path():
		return _failure("保存先には絶対パスを指定してください。")
	var ancestor := absolute_dir
	while not DirAccess.dir_exists_absolute(ancestor):
		if FileAccess.file_exists(ancestor):
			return _failure("保存先の途中に同じ名前のファイルがあります。")
		var parent := ancestor.get_base_dir()
		if parent == ancestor or parent.is_empty(): break
		ancestor = parent
	var mkdir_error := DirAccess.make_dir_recursive_absolute(absolute_dir)
	if mkdir_error != OK and not DirAccess.dir_exists_absolute(absolute_dir):
		return _failure("保存先のフォルダを作れませんでした。")
	var drawn := {"ready": false}
	var on_draw := func() -> void: drawn["ready"] = true
	RenderingServer.frame_post_draw.connect(on_draw, CONNECT_ONE_SHOT)
	var started := Time.get_ticks_msec()
	# 一時停止中にも描画・SceneTreeのフレーム通知は届く。描画停止時は期限で戻る。
	while not bool(drawn["ready"]) and Time.get_ticks_msec() - started < DRAW_TIMEOUT_MS:
		await get_tree().process_frame
	if RenderingServer.frame_post_draw.is_connected(on_draw):
		RenderingServer.frame_post_draw.disconnect(on_draw)
	if not bool(drawn["ready"]):
		return _failure("画面の描画を待てませんでした。もう一度お試しください。")
	if not is_instance_valid(viewport):
		return _failure("撮影する画面が閉じられました。")
	var texture := viewport.get_texture()
	if texture == null:
		return _failure("画面を取得できませんでした。")
	var image := texture.get_image()
	if image == null or image.is_empty():
		return _failure("画面がまだ描画されていません。")
	var path := _unused_filename(absolute_dir)
	if path.is_empty():
		return _failure("重複しないファイル名を用意できませんでした。")
	var save_error := image.save_png(path)
	if save_error != OK:
		return _failure("写真を保存できませんでした。保存先を確認してください。")
	return {"ok": true, "busy": false, "path": path, "width": image.get_width(), "height": image.get_height(), "error": ""}


func _unused_filename(directory: String) -> String:
	var stamp := Time.get_datetime_string_from_system(false, true).replace(":", "-").replace(" ", "_")
	for attempt in 1000:
		_sequence += 1
		var name := "SemiFinal_%s_%d_%04d.png" % [stamp, Time.get_ticks_usec(), _sequence]
		var path := directory.path_join(name)
		if not FileAccess.file_exists(path) and not DirAccess.dir_exists_absolute(path):
			return path
	return ""


func _failure(message: String, busy_rejected: bool = false) -> Dictionary:
	return {"ok": false, "busy": busy_rejected, "path": "", "width": 0, "height": 0, "error": message}
