extends SceneTree
## 第38段階：夏の花（flower_field.gd・riverside_v038）の点検（headless）。
## 実行: Godot --headless --path godot --script res://observation/tests/flower_checks.gd
var checks: Dictionary = {}
var notes: Dictionary = {}

func _initialize() -> void:
	create_timer(90).timeout.connect(func() -> void: push_error("flower checks timeout"); quit(1))
	run.call_deferred()

func check(key: String, passed: bool) -> void:
	checks[key] = passed

func run() -> void:
	var scene := load("res://observation/riverside_v038.tscn").instantiate() as Node3D
	scene._automated = true
	scene._preferences_path = "/tmp/semifinal-flower-checks.cfg"
	root.add_child(scene)
	while not scene._combined_ready and scene._errors.is_empty(): await physics_frame
	for _i in 6: await physics_frame
	await process_frame
	check("ready_without_errors", scene._errors.is_empty())
	notes["errors"] = scene._errors
	if not scene._errors.is_empty(): finish(); return
	scene._capture_driving = true
	var flowers: Node3D = scene._flowers
	check("flowers_exist", is_instance_valid(flowers))
	var stats: Dictionary = flowers.get_stats()
	notes["stats"] = stats
	var c: Dictionary = stats["counts"]
	check("sunflowers_placed", c["sunflower"] >= 7)
	check("himejoon_placed", c["himejoon"] >= 130)
	check("tsuyukusa_placed", c["tsuyukusa"] >= 120)
	check("triangle_budget", stats["triangles"] < 120000)
	# 水の中・急な斜面に置かれていない、地面に接している
	var in_water := 0
	var floating := 0
	var setup: Node = scene._perch_setup
	for kind in flowers.KINDS:
		for t in flowers.positions(kind):
			var p: Vector3 = t.origin
			if not scene.pilot_surface_allowed(p): in_water += 1
			var hit: Dictionary = setup._ray(p + Vector3.UP * 0.5, p + Vector3.DOWN * 0.5)
			if hit.is_empty() or absf(float(hit["position"].y) - p.y) > 0.02: floating += 1
	notes["in_water_floating"] = [in_water, floating]
	check("none_in_water", in_water == 0)
	check("all_on_ground", floating == 0)
	# ツユクサは水際だけ
	var far := 0
	for t in flowers.positions("tsuyukusa"):
		if not flowers._near_water(t.origin): far += 1
	check("tsuyukusa_near_water", far == 0)
	# 主木の根元と操作の出発点は空けてある
	var blocked := 0
	for kind in flowers.KINDS:
		for t in flowers.positions(kind):
			if not flowers._clear(t.origin): blocked += 1
	check("keeps_clear_zones", blocked == 0)
	# 同じ種の数値で毎回同じ配置
	var first: Vector3 = flowers.positions("himejoon")[0].origin
	flowers.rebuild()
	check("placement_repeatable", flowers.positions("himejoon")[0].origin.is_equal_approx(first))
	# 時期の切り替え：形だけ差し替わる
	var mmi: MultiMeshInstance3D = flowers._instances["sunflower"]
	var count_before: int = mmi.multimesh.instance_count
	check("state_bud", flowers.set_state("bud") and mmi.multimesh.mesh == flowers._meshes["sunflower_bud"])
	check("state_wilt", flowers.set_state("wilt") and mmi.multimesh.mesh == flowers._meshes["sunflower_wilt"])
	check("state_keeps_positions", mmi.multimesh.instance_count == count_before)
	check("unknown_state_rejected", not flowers.set_state("winter"))
	flowers.set_state("bloom")
	# 見える距離・影
	check("small_flowers_fade_far", flowers._instances["tsuyukusa"].visibility_range_end <= 20.0 and flowers._instances["himejoon"].visibility_range_end <= 30.0)
	check("small_flowers_no_shadow", flowers._instances["tsuyukusa"].cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	# 風：草と同じ時計で動く
	scene._start_observing()
	for _i in 30: await process_frame
	var grass_time: float = float(scene._grass.get_stats()["wind_time"])
	var flower_time: float = float(flowers.get_stats()["wind_time"])
	notes["wind_time_grass_flower"] = [grass_time, flower_time]
	check("wind_follows_grass_clock", grass_time > 0.0 and absf(grass_time - flower_time) < 0.1)
	# 画面の欄
	check("tab_exists", scene._sections.find_child("花", false, false) != null)
	check("state_select_3", scene._flower_state.item_count == 3)
	scene._flower_state.select(2)
	scene._flower_state.item_selected.emit(2)
	check("select_changes_state", flowers.state == "wilt")
	scene._flower_check.toggled.emit(false)
	check("toggle_hides", not flowers.visible)
	scene._flower_check.toggled.emit(true)
	check("view_keys", scene._manifest["cameras"].has("flowers_sunflower") and scene._manifest["cameras"].has("flowers_bank"))
	# 川を消すと置き直す（水の中だった場所も地面になる）
	scene._set_river_enabled(false)
	for _i in 6: await physics_frame
	await process_frame
	check("river_off_rebuild", flowers.get_stats()["counts"]["himejoon"] >= 130)
	scene._set_river_enabled(true)
	for _i in 6: await physics_frame
	# 操作試作（v037）はそのまま使える
	check("pilot_still_v037", scene._pilot.has_method("set_profile"))
	scene.queue_free()
	await process_frame
	finish()

func finish() -> void:
	var failed: Array = checks.keys().filter(func(key: String) -> bool: return not checks[key])
	print("FLOWER_CHECKS " + JSON.stringify({"count": checks.size(), "failed": failed, "notes": notes}))
	quit(0 if failed.is_empty() else 1)
