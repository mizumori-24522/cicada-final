extends SceneTree
## 3分間の実描画。30秒ごとに同じ飛行・落下・リセットを行い、時間と資源数を残す。

var _scene: Node3D
var _output := ""


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--soak-output="): _output = arg.trim_prefix("--soak-output=")
	_run.call_deferred()


func _run() -> void:
	if DisplayServer.get_name() == "headless" or _output.is_empty():
		push_error("描画可能な起動と --soak-output=絶対パス が必要です")
		quit(1)
		return
	_scene = load("res://observation/observation_session.tscn").instantiate()
	_scene._automated = true
	_scene._preferences_path = OS.get_cache_dir().path_join("semifinal_soak_%d.cfg" % OS.get_process_id())
	root.add_child(_scene)
	await create_timer(5.0).timeout
	if not is_instance_valid(_scene._motion) or not _scene._errors.is_empty():
		push_error("長時間確認の場面を初期化できません")
		quit(1)
		return
	_scene._reset_observation()
	await create_timer(1.0).timeout
	var samples: Array[Dictionary] = []
	var started := Time.get_ticks_msec()
	for interval in 6:
		var interval_start := Time.get_ticks_msec()
		_scene._frame_ms.clear()
		_scene._measure = true
		_scene._set_state(2)
		await create_timer(3.0).timeout
		_scene._set_state(3)
		await create_timer(1.2).timeout
		_scene._reset_observation()
		var remaining := 30.0 - float(Time.get_ticks_msec() - interval_start) / 1000.0
		if remaining > 0.0: await create_timer(remaining).timeout
		_scene._measure = false
		var report: Dictionary = _scene._report()
		var sample := {"elapsed_s": float(Time.get_ticks_msec() - started) / 1000.0,
			"frame_ms_mean": report["frame_ms_mean"], "frame_ms_p95": report["frame_ms_p95"],
			"frame_count": report["sample_count"], "node_count": get_node_count(),
			"orphan_nodes": int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)),
			"resources": int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)),
			"static_memory_bytes": int(Performance.get_monitor(Performance.MEMORY_STATIC)),
			"motion": _scene._motion.get_status(), "errors": _scene._errors.duplicate()}
		samples.append(sample)
		print("SOAK_SAMPLE " + JSON.stringify(sample))
	var first: Dictionary = samples[0]
	var last: Dictionary = samples[-1]
	var checks := {"node_count_stable": first["node_count"] == last["node_count"],
		"orphan_count_stable": first["orphan_nodes"] == last["orphan_nodes"],
		"ends_idle_on_stump": last["motion"]["action"] == "Idle" and last["motion"]["perch"] == "stump",
		"no_scene_errors": _scene._errors.is_empty()}
	DirAccess.make_dir_recursive_absolute(_output)
	var file := FileAccess.open(_output.path_join("soak_report.json"), FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify({"duration_s": float(Time.get_ticks_msec() - started) / 1000.0,
			"renderer": RenderingServer.get_current_rendering_method(), "display": DisplayServer.get_name(),
			"window_pixels": [root.size.x, root.size.y], "vsync": DisplayServer.window_get_vsync_mode(),
			"checks": checks, "samples": samples,
			"note": "同一場面で30秒ごとに飛行・落下・リセットを反復。VSyncありの実測値。静的メモリはGodotのmonitor値で、GPU・OS全体の使用量や無期限の漏れを保証しない。"}, "\t"))
		file.close()
	var test_settings: String = _scene._preferences_path
	if is_instance_valid(_scene._save_timer): _scene._save_timer.stop()
	if FileAccess.file_exists(test_settings): DirAccess.remove_absolute(test_settings)
	var passed := checks.values().all(func(value: bool) -> bool: return value)
	print("SOAK_DONE " + JSON.stringify(checks))
	quit(0 if passed and file != null else 1)
