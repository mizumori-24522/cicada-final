extends SceneTree
const AUDIO = preload("res://observation/observation_audio.gd")
var checks: Dictionary = {}
var folder := "/tmp/semifinal-audio-check-%d" % OS.get_process_id()

func _initialize() -> void:
	create_timer(30).timeout.connect(func() -> void: push_error("audio check timeout"); quit(1))
	run.call_deferred()

func check(key: String, passed: bool) -> void:
	checks[key] = passed

func save_json(name: String, value: Variant) -> String:
	var path := folder.path_join(name)
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(value))
	file.close()
	return path

func run() -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	var buses_before := AudioServer.bus_count
	var audio := AUDIO.new()
	root.add_child(audio)
	check("missing_catalog_is_silent", not audio.load_catalog(folder.path_join("missing.json")))
	check("four_bounded_players", audio.get_child_count() == 4)
	check("default_catalog_unselected", audio.load_catalog("res://sounds/observation_audio.json") and audio.get_stats()["channels"].values().all(func(v: Dictionary) -> bool: return not v["loaded"]))
	audio.sync("Sing", false, Vector3.ZERO, .5, .1)
	check("missing_sources_do_not_play", audio.get_stats()["channels"].values().all(func(v: Dictionary) -> bool: return not v["playing"]))
	check("malformed_catalog_rejected", not audio.load_catalog(save_json("bad.json", [1, 2])))
	check("wrong_schema_rejected", not audio.load_catalog(save_json("schema.json", {"schema": 2, "sources": {}})))
	var entry := {"approved": true, "path": "res://sounds/missing.ogg", "source_url": "https://example.invalid/source", "license": "test only"}
	audio.load_catalog(save_json("missing_asset.json", {"schema": 1, "sources": {"sing": entry}}))
	check("missing_asset_reported", audio.status["sing"] == "選定済み・ファイル未配置")
	entry["path"] = "res://sounds/../models/test.ogg"
	audio.load_catalog(save_json("outside.json", {"schema": 1, "sources": {"sing": entry}}))
	check("outside_audio_directory_rejected", audio.status["sing"] == "音源パスを確認してください")
	entry["path"] = "res://sounds/missing.mp3"
	audio.load_catalog(save_json("format.json", {"schema": 1, "sources": {"sing": entry}}))
	check("unsupported_format_rejected", audio.status["sing"] == "音源パスを確認してください")
	entry["path"] = "res://sounds/missing.ogg"; entry["license"] = ""
	audio.load_catalog(save_json("no_license.json", {"schema": 1, "sources": {"sing": entry}}))
	check("source_conditions_required", audio.status["sing"] == "出典・利用条件が未記録")
	entry["approved"] = false
	audio.load_catalog(save_json("unapproved.json", {"schema": 1, "sources": {"sing": entry}}))
	check("unselected_source_ignored", audio.status["sing"] == "素材未選定")
	# 無音PCMをメモリ内で生成。外部素材とスピーカーの試聴は行わない。
	var sample := AudioStreamWAV.new()
	sample.format = AudioStreamWAV.FORMAT_16_BITS
	sample.mix_rate = 16000
	var pcm := PackedByteArray(); pcm.resize(32000); pcm.fill(0)
	sample.data = pcm
	for role: String in audio.ROLES:
		check("assign_" + role, audio.set_source(role, sample))
	check("source_cache_unchanged", sample.loop_mode == AudioStreamWAV.LOOP_DISABLED)
	check("private_loop_stream", audio._players["sing"].stream != sample and audio._players["sing"].stream.loop_mode == AudioStreamWAV.LOOP_FORWARD and audio._players["sing"].stream.loop_end == 16000)
	check("reaction_is_one_shot", audio._players["reaction"].stream.loop_mode == AudioStreamWAV.LOOP_DISABLED)
	check("unknown_role_rejected", not audio.set_source("bad", sample))
	check("generator_rejected", not audio.set_source("sing", AudioStreamGenerator.new()))
	var emitter := Vector3(1, 2, 3)
	audio.sync("Sing", false, emitter, .5, .2)
	await process_frame
	var state := audio.get_stats()
	check("sing_starts", state["channels"]["sing"]["playing"] and state["channels"]["sing"]["envelope"] == 1.0)
	check("reaction_not_substituted", not state["channels"]["reaction"]["playing"])
	check("ambient_started", state["channels"]["distant"]["playing"] and state["channels"]["wind"]["playing"])
	check("emitter_follows_cicada", audio._players["sing"].global_position == emitter)
	check("spatial_distance_configured", audio._players["sing"].unit_size == 1 and audio._players["sing"].max_distance == 45)
	audio.set_distant_position(Vector3(10, 3, -5))
	check("distant_separate_position", audio._players["distant"].global_position == Vector3(10, 3, -5))
	audio.sync("Sing", true, emitter, 0.0, 1.0)
	state = audio.get_stats()
	check("pause_freezes_envelopes", state["channels"]["sing"]["envelope"] == 1.0 and state["wind_strength"] == .5)
	# 未再生の短音にはGodot側に停止するplaybackがまだ存在しない。
	check("pause_active_players", state["paused"] and state["channels"].values().all(func(v: Dictionary) -> bool: return not v["playing"] or v["paused"]))
	audio.sync("Sing", false, emitter, .5, 0.0)
	check("resume_all_players", audio.get_stats()["channels"].values().all(func(v: Dictionary) -> bool: return not v["paused"]))
	audio.sync("Idle", false, emitter, .5, .1)
	check("leaving_sing_fades", is_equal_approx(audio.get_stats()["channels"]["sing"]["envelope"], .5))
	audio.sync("Idle", false, emitter, 0.0, .2)
	await process_frame
	state = audio.get_stats()
	check("idle_stops_sing", not state["channels"]["sing"]["playing"])
	check("no_wind_stops_wind_only", not state["channels"]["wind"]["playing"] and state["channels"]["distant"]["playing"])
	audio.sync("Final", false, emitter, 1.0, .2)
	await process_frame
	check("final_uses_reaction", audio.get_stats()["channels"]["reaction"]["playing"] and not audio.get_stats()["channels"]["sing"]["playing"])
	# 同じFinalが続く間、終了した短音をフレームごとに再発音しない。
	audio._players["reaction"].stop()
	audio.sync("Final", false, emitter, 1.0, .1)
	check("reaction_not_retriggered", not audio.get_stats()["channels"]["reaction"]["playing"])
	audio.set_level("master", 0.0)
	check("master_mute", audio.get_stats()["channels"].values().all(func(v: Dictionary) -> bool: return v["volume_db"] <= -79.9))
	audio.set_level("master", 1.0); audio.set_level("environment", 0.0)
	check("environment_independent", audio.get_stats()["channels"]["distant"]["volume_db"] <= -79.9)
	check("level_clamped", audio.set_level("cicada", 100.0) and audio.levels["cicada"] == 1.0)
	check("nonfinite_level_rejected", not audio.set_level("master", NAN))
	check("unknown_level_rejected", not audio.set_level("bad", .5))
	var before: Dictionary = audio.get_stats()
	audio.sync("Sing", false, emitter, .5, -1.0)
	check("invalid_delta_keeps_state", audio.get_stats() == before)
	audio.reset()
	state = audio.get_stats()
	check("reset_stops_all", state["channels"].values().all(func(v: Dictionary) -> bool: return not v["playing"] and not v["paused"] and v["envelope"] == 0.0))
	check("reset_levels", audio.levels == audio.DEFAULT_LEVELS)
	check("reset_preserves_sources", state["channels"].values().all(func(v: Dictionary) -> bool: return v["loaded"]))
	check("audio_buses_unchanged", AudioServer.bus_count == buses_before)
	audio.clear_sources()
	audio.free()
	sample = null
	# AudioServerのmix側に残った参照の解放を待ってから終了する。
	await create_timer(.1).timeout
	var failed := checks.keys().filter(func(key: String) -> bool: return not checks[key])
	print("AUDIO_CHECKS " + JSON.stringify({"count": checks.size(), "checks": checks, "failed": failed, "real_materials_auditioned": false}))
	quit.call_deferred(0 if failed.is_empty() else 1)
