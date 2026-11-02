extends SceneTree
## 第41段階：最期の見せ方（riverside_v041・cicada_pilot_v041）の点検（headless）。
## 実行: Godot --headless --path godot --script res://observation/tests/ending_checks.gd
var checks: Dictionary = {}
var notes: Dictionary = {}

func _initialize() -> void:
	create_timer(90).timeout.connect(func() -> void: push_error("ending checks timeout"); quit(1))
	run.call_deferred()

func check(key: String, passed: bool) -> void:
	checks[key] = passed

func frames(n: int) -> void:
	for _i in n: await process_frame

func run() -> void:
	var scene := load("res://observation/riverside_v041.tscn").instantiate() as Node3D
	scene._automated = true
	scene._preferences_path = "/tmp/semifinal-ending-checks.cfg"
	root.add_child(scene)
	while not scene._combined_ready and scene._errors.is_empty(): await physics_frame
	for _i in 6: await physics_frame
	await process_frame
	check("ready_without_errors", scene._errors.is_empty())
	if not scene._errors.is_empty(): notes["errors"] = scene._errors; finish(); return
	scene._capture_driving = true
	scene.ending_hold = 0.2
	scene.ending_rise = 0.6
	check("title_v041", str(scene.title_text).ends_with("v041"))
	check("card_hidden_at_start", not scene._ending_card.visible)
	scene._start_observing()
	scene._set_pilot_enabled(true)
	var pilot: Node = scene._pilot
	# 一生の記録：歩く・飛ぶ
	var fwd: Vector3 = pilot._heading
	for _i in 30: pilot._walk(0.05, fwd)
	for _i in 20: pilot.step(0.05, Vector2(0, -1))
	pilot.takeoff_or_land()
	for _i in 20: pilot.step(0.05, Vector2.ZERO)
	var life: Dictionary = pilot.get_stats()["life"]
	notes["life_before_death"] = life
	check("records_walk", float(life["walk_m"]) > 0.005)
	check("records_flight", float(life["flight_s"]) > 0.5)
	check("records_alive", float(life["alive_s"]) >= float(life["flight_s"]))
	# 動かなくなると、最期の見せ方が始まる
	pilot._die()
	await frames(2)
	check("ending_starts_on_dead", scene.ending_active and not scene._ending_card.visible)
	var light_before: String = scene._lighting
	await create_timer(1.3).timeout          # 間0.2秒＋引き0.6秒＋余裕（headless はコマが速いので実時間で待つ）
	notes["camera_goal_distance_pitch"] = [scene._distance_goal, scene._pitch_goal]
	check("camera_pulls_up", scene._distance_goal > 1.8 and scene._pitch_goal > 0.75)
	check("light_turns_evening", scene._lighting == "evening")
	check("veil_warms", scene._ending_veil.color.a > 0.1)
	check("card_shows", scene._ending_card.visible and scene.ending_card_shown)
	var text: String = scene._ending_record.text
	notes["record_text"] = text
	check("record_has_life", text.contains("生きていた時間") and text.contains("飛んだ時間") and text.contains("セミファイナル"))
	check("not_following_when_dead", not scene.following)
	# もう一度：出発点から・光と画面が戻る
	scene._ending_again()
	await frames(3)
	check("again_revives", pilot.enabled and pilot.get_stats()["mode"] == "ground")
	check("again_hides_card", not scene.ending_active and not scene._ending_card.visible and scene._ending_veil.color.a == 0.0)
	check("again_restores_light", scene._lighting == light_before)
	check("again_resets_life", float(pilot.get_stats()["life"]["flight_s"]) == 0.0 and int(pilot.get_stats()["life"]["finals"]) == 0)
	# 観察に戻る：操作を終える
	pilot._die()
	await create_timer(1.3).timeout
	scene._ending_back()
	await frames(3)
	check("back_ends_pilot", not pilot.enabled and not scene.ending_active and not scene._ending_card.visible)
	check("back_restores_light", scene._lighting == light_before)
	scene.queue_free()
	await process_frame
	finish()

func finish() -> void:
	var failed: Array = checks.keys().filter(func(key: String) -> bool: return not checks[key])
	print("ENDING_CHECKS " + JSON.stringify({"count": checks.size(), "failed": failed, "notes": notes}))
	quit(0 if failed.is_empty() else 1)
