extends SceneTree
## 第16段階の統合契約。木の共有資産と、木ごとの状態を分けて検査する。
var checks: Dictionary = {}
var config := "/tmp/semifinal-trees-%d.cfg" % OS.get_process_id()
var scene: Node3D

func _initialize() -> void:
	create_timer(90).timeout.connect(func() -> void:
		push_error("tree instances test timeout")
		quit(1))
	run.call_deferred()

func check(key: String, passed: bool) -> void:
	checks[key] = passed

func near(a: float, b: float, tolerance: float = .00001) -> bool:
	return absf(a - b) < tolerance

func sync_trees() -> void:
	for tree in scene._trees:
		tree.tick_shared_world()
		tree.wind.apply_clock()

func _unit_basis(basis: Basis) -> bool:
	return basis.is_finite() and basis.get_scale().is_equal_approx(Vector3.ONE) and near(basis.determinant(), 1.0)

func run() -> void:
	scene = load("res://observation/trees_observation.tscn").instantiate() as Node3D
	scene._automated = true
	scene._preferences_path = config
	root.add_child(scene)
	while not scene._trees_ready:
		if not scene._errors.is_empty():
			check("scene_ready", false)
			print("TREE_STARTUP_ERRORS " + JSON.stringify(scene._errors))
			finish()
			return
		await physics_frame
	check("scene_no_errors", scene._errors.is_empty())
	check("three_instances", scene._trees.size() == 3)
	if scene._trees.size() != 3:
		finish()
		return
	scene._reset_observation()
	scene._set_paused(true)
	scene._set_tree_count(3)
	var trees: Array = scene._trees
	var main: Node3D = trees[0]
	var west: Node3D = trees[1]
	var east: Node3D = trees[2]
	var old_perches: Dictionary = scene._perches.duplicate(true)
	var old_main_transform: Transform3D = main.wood.global_transform
	var old_main_mesh: Mesh = main.wood.mesh
	var foot_distance: float = -scene._skeleton.get_bone_global_rest(scene._skeleton.find_bone("Root")).origin.y
	check("original_three_perches_retained", old_perches.size() == 3 and old_perches.has_all(["stump", "trunk", "ground"]))
	check("original_tree_position_retained", main.wood.global_position.distance_to(Vector3(-3, .0414125063, -4)) < .0001)
	check("distinct_instance_roots", main != west and west != east and main != east)
	check("additional_roots_are_trunk_pivots", west.wood.global_position.distance_to(west.global_position) < .0001 and east.wood.global_position.distance_to(east.global_position) < .0001)
	check("placements_exercise_rotation_and_scale", not west.basis.is_equal_approx(Basis.IDENTITY) and not east.basis.is_equal_approx(Basis.IDENTITY) and west.global_position.distance_to(east.global_position) > 10)
	check("wind_materials_are_private", main.leaves.material_override != west.leaves.material_override and west.leaves.material_override != east.leaves.material_override)
	check("bark_materials_are_private", main.wood.material_override != west.wood.material_override and west.wood.material_override != east.wood.material_override)
	check("leaf_states_are_private", main.leaf_detail != west.leaf_detail and west.leaf_detail != east.leaf_detail)
	check("falling_states_are_private", main.falling != west.falling and west.falling != east.falling)
	# 同じ共有風を渡し、草の表示を切り替えても古い草時計を読まない。
	scene._set_capture_time(7.5, .5)
	sync_trees()
	for i in trees.size():
		var wind: Dictionary = trees[i].wind.get_stats()
		check("shared_time_" + str(i), near(wind["wind_time"], 7.5))
		check("shared_effective_wind_" + str(i), near(wind["wind_strength"], .95))
	check("base_wind_kept_for_settings", near(scene._settings_snapshot()["wind_strength"], .5))
	for mode in ["legacy", "mixed", "short"]:
		scene._apply_grass_mode(mode)
		sync_trees()
		var strength: float = scene._gust.get_stats()["effective_strength"]
		check(mode + "_all_use_active_grass", trees.all(func(tree: Node3D) -> bool: return near(tree.wind.get_stats()["wind_strength"], strength) and near(tree.wind.get_stats()["wind_time"], scene._grass.get_stats()["wind_time"])))
	scene._apply_grass_mode("mixed")
	# 1本の見た目を変更しても他の木へ書き込まない。
	west.set_leaf_mode("simple")
	east.set_leaf_mode("near")
	check("independent_lod_modes", west.leaf_detail.get_stats()["level"] == "simple" and east.leaf_detail.get_stats()["level"] == "near")
	check("lod_meshes_remain_distinct", west.leaves.mesh != east.leaves.mesh)
	west.set_leaf_mode("auto")
	east.set_leaf_mode("auto")
	west.leaf_detail.update_distance(36)
	east.leaf_detail.update_distance(20)
	check("independent_lod_distances", west.leaf_detail.get_stats()["level"] == "simple" and east.leaf_detail.get_stats()["level"] == "near")
	west.leaf_detail.update_distance(32)
	check("lod_hysteresis_holds", west.leaf_detail.get_stats()["level"] == "simple")
	west.leaf_detail.update_distance(29)
	check("lod_returns_near", west.leaf_detail.get_stats()["level"] == "near")
	var main_leaf_material: Material = main.leaves.material_override
	var east_leaf_material: Material = east.leaves.material_override
	west.set_wind_enabled(false)
	check("wind_off_is_local", not west.wind.get_stats()["enabled"] and main.wind.get_stats()["enabled"] and east.wind.get_stats()["enabled"] and main.leaves.material_override == main_leaf_material and east.leaves.material_override == east_leaf_material)
	west.set_wind_enabled(true)
	west.set_bark_relief(false)
	check("bark_relief_is_local", not west.bark.get_stats()["relief"] and main.bark.get_stats()["relief"] and east.bark.get_stats()["relief"])
	west.set_bark_mode("previous")
	check("bark_mode_is_local", west.bark.get_stats()["mode"] == "previous" and main.bark.get_stats()["mode"] == "new" and east.bark.get_stats()["mode"] == "new")
	west.set_bark_mode("new")
	west.set_bark_relief(true)
	west.set_part_enabled("leaves", false)
	check("hidden_canopy_does_not_emit", west.falling.drop_one() == -1)
	check("part_visibility_is_local", not west.leaves.visible and main.leaves.visible and east.leaves.visible)
	west.set_part_enabled("leaves", true)
	var definition: Resource = load("res://observation/trees/kusunoki.tres")
	scene._camera.global_position = west.to_global(definition.bark_patch_local) + Vector3(0, 0, 2)
	west.bark.update_distance()
	east.bark.update_distance()
	check("bark_patch_uses_own_tree_transform", west.bark.get_stats()["flakes_visible"] and not east.bark.get_stats()["flakes_visible"])
	# 風0なら発生位置へ揺れ補正は入らない。樹冠の実メッシュ位置から出ることを確認。
	scene._set_capture_time(0, 0)
	sync_trees()
	var starts: Array[Vector3] = []
	for i in trees.size():
		var tree: Node3D = trees[i]
		tree.falling.set_process(false)
		tree.falling.reset_effect()
		var id: int = tree.falling.drop_one(true)
		check("each_tree_can_drop_" + str(i), id >= 0)
		var point: Variant = tree.falling.focus_position(id)
		if point is Vector3:
			starts.append(point)
			var nearest: float = INF
			var sample_scale: float = 0
			for source in tree.falling._sources:
				var distance: float = point.distance_to(tree.leaves.to_global(source["position"]))
				if distance < nearest:
					nearest = distance
					sample_scale = float(source["scale"])
			check("drop_from_own_transformed_canopy_" + str(i), nearest < .0001)
			check("drop_above_own_trunk_" + str(i), point.y > tree.global_position.y + 3)
			var leaf_transform: Transform3D = tree.falling.snapshot()[0]["transform"]
			check("falling_leaf_scaled_once_" + str(i), near(leaf_transform.basis.get_scale().x, sample_scale * tree.global_basis.get_scale().x))
		check("each_pool_bounded_" + str(i), tree.falling._pool.size() == 8)
	check("drops_come_from_separate_trees", starts.size() == 3 and starts[0].distance_to(starts[1]) > 3 and starts[1].distance_to(starts[2]) > 3)
	check("tree_random_sequences_are_distinct", main.falling.get_stats()["seed"] != west.falling.get_stats()["seed"] and west.falling.get_stats()["seed"] != east.falling.get_stats()["seed"])
	check("automatic_drop_times_are_staggered", main.falling.get_stats()["first_delay_seconds"] != west.falling.get_stats()["first_delay_seconds"] and west.falling.get_stats()["first_delay_seconds"] != east.falling.get_stats()["first_delay_seconds"])
	var before_visibility: Array = west.falling.snapshot()
	scene._update_environment_visibility()
	check("unchanged_visibility_keeps_falling", west.falling.snapshot() == before_visibility)
	west.set_part_enabled("flakes", false)
	west.bark.update_distance()
	check("flakes_off_survives_bark_update", not west.bark.get_stats()["flakes_visible"])
	west.set_part_enabled("flakes", true)
	var main_leaves: Array = main.falling.snapshot()
	var east_leaves: Array = east.falling.snapshot()
	west.set_falling_enabled(false)
	check("clearing_leaves_is_local", west.falling.get_stats()["active"] == 0 and main.falling.snapshot() == main_leaves and east.falling.snapshot() == east_leaves)
	west.set_falling_enabled(true)
	# 物理同期後、回転・縮小したそれぞれの幹へ接触して足場を取得する。
	scene._set_paused(false)
	await physics_frame
	await physics_frame
	for i in trees.size():
		var perch: Variant = trees[i].get_perch(foot_distance)
		check("perch_exists_" + str(i), perch is Transform3D)
		if perch is Transform3D:
			check("perch_basis_keeps_cicada_size_" + str(i), _unit_basis(perch.basis))
			check("perch_belongs_to_tree_" + str(i), perch.origin.distance_to(trees[i].global_position) < 4)
		scene._select_tree(i)
		scene._place_selected_tree()
		check("places_on_selected_tree_" + str(i), perch is Transform3D and scene._cicada.global_position.distance_to(perch.origin) < .001)
		check("placed_cicada_size_" + str(i), _unit_basis(scene._cicada.global_basis))
	# 追加木へ向かう飛行の到着と、木を減らした場合の安全な退避。
	scene._motion.manual_step = true
	scene._select_tree(1)
	scene._fly_selected_tree()
	check("flight_to_selected_tree_starts", scene._motion.is_active())
	for i in 181: scene._motion.step(1.0 / 60.0)
	var west_perch: Variant = west.get_perch(foot_distance)
	check("flight_to_selected_tree_lands", west_perch is Transform3D and not scene._motion.is_active() and scene._cicada.global_position.distance_to(west_perch.origin) < .001)
	scene._set_tree_count(1)
	await physics_frame
	check("one_tree_hides_extras", main.visual.is_visible_in_tree() and not west.visual.is_visible_in_tree() and not east.visual.is_visible_in_tree())
	check("one_tree_evacuates_cicada", scene._motion.get_status()["perch"] == "stump" and scene._cicada.global_position.distance_to(old_perches["stump"].origin) < .001)
	check("one_tree_rejects_extra_leaf_drop", west.falling.drop_one() == -1 and east.falling.drop_one() == -1)
	for i in [1, 2]:
		var bodies: Array = trees[i].find_children("*", "StaticBody3D", true, false)
		check("hidden_tree_collider_disabled_" + str(i), not bodies.is_empty() and bodies.all(func(body: StaticBody3D) -> bool: return body.collision_layer == 0))
	scene._set_tree_count(3)
	await physics_frame
	for i in [1, 2]:
		var bodies: Array = trees[i].find_children("*", "StaticBody3D", true, false)
		check("restored_tree_collider_enabled_" + str(i), not bodies.is_empty() and bodies.all(func(body: StaticBody3D) -> bool: return body.collision_layer == 2))
	scene._select_tree(2)
	scene._fly_selected_tree()
	scene._motion.step(.25)
	scene._set_tree_count(1)
	check("hiding_target_cancels_flight", not scene._motion.is_active() and scene._motion.get_status()["perch"] == "stump")
	scene._set_tree_count(3)
	scene._motion.manual_step = false
	# 共通時計に戻して、全木の葉と風が止まり、再開することを確認。
	scene._reset_observation()
	scene._set_paused(true)
	for tree in trees:
		tree.falling.reset_effect()
		tree.falling.drop_one(true)
		tree.falling.set_process(true)
	scene._set_paused(false)
	await create_timer(.2).timeout
	var clock: float = scene._grass.get_stats()["wind_time"]
	check("all_tree_clocks_advance", clock > 0 and trees.all(func(tree: Node3D) -> bool: return tree.falling.get_stats()["clock"] > 0 and near(tree.wind.get_stats()["wind_time"], clock)))
	scene._set_paused(true)
	var frozen: Array = []
	for tree in trees: frozen.append({"leaves": tree.falling.snapshot(), "wind": tree.wind.get_stats()})
	await create_timer(.2).timeout
	for i in trees.size():
		check("pause_freezes_tree_" + str(i), trees[i].falling.snapshot() == frozen[i]["leaves"] and trees[i].wind.get_stats() == frozen[i]["wind"])
	scene._set_paused(false)
	await create_timer(.2).timeout
	check("resume_advances_all", trees.all(func(tree: Node3D) -> bool: return tree.wind.get_stats()["wind_time"] > clock))
	scene._set_paused(true)
	west.set_leaf_mode("simple")
	west.set_falling_enabled(false)
	east.set_wind_enabled(false)
	scene._set_tree_count(1)
	scene._reset_observation()
	scene._set_paused(true)
	sync_trees()
	check("reset_restores_three_trees", trees.all(func(tree: Node3D) -> bool: return tree.visual.is_visible_in_tree()))
	check("reset_all_effects", trees.all(func(tree: Node3D) -> bool: return tree.wind.get_stats()["enabled"] and tree.falling.get_stats()["enabled"] and tree.falling.get_stats()["active"] == 0 and tree.leaf_detail.get_stats()["mode"] == "auto"))
	check("main_geometry_unchanged", main.wood.mesh == old_main_mesh and main.wood.global_transform.is_equal_approx(old_main_transform))
	check("original_perches_unchanged", scene._perches == old_perches)
	check("cicada_rig_and_actions_retained", scene._skeleton.get_bone_count() == 33 and scene._player.get_animation_list().size() == 7)
	check("no_errors_at_end", scene._errors.is_empty())
	await check_definition_contract(definition, foot_distance)
	print("TREE_INSTANCES_SUMMARY " + JSON.stringify(trees.map(func(tree: Node3D) -> Dictionary: return tree.get_stats())))
	scene.free()
	scene = null
	# 旧観察v015は引き続き独立して起動でき、元の3つの衝突形状を保つ。
	var previous: Node3D = load("res://observation/gust_observation.tscn").instantiate()
	previous._automated = true
	previous._preferences_path = config
	root.add_child(previous)
	while not is_instance_valid(previous._gust):
		if not previous._errors.is_empty(): break
		await physics_frame
	check("previous_scene_still_runs", previous._errors.is_empty() and is_instance_valid(previous._gust))
	check("previous_scene_three_colliders", previous.find_children("ObservationPerchCollider", "StaticBody3D", true, false).size() == 3)
	previous.free()
	finish()


func remap_scene(source: PackedScene, names: Dictionary) -> PackedScene:
	var temporary: Node = source.instantiate()
	for path in names:
		temporary.get_node(path).name = names[path]
	for child in temporary.find_children("*", "", true, false): child.owner = temporary
	var packed := PackedScene.new()
	check("remapped_scene_packs_" + str(checks.size()), packed.pack(temporary) == OK)
	temporary.free()
	return packed

func check_definition_contract(original: Resource, foot_distance: float) -> void:
	var script: Script = load("res://observation/trees/tree_instance.gd")
	var definition_script: Script = load("res://observation/trees/tree_definition.gd")
	var empty: Resource = definition_script.new()
	check("empty_definition_is_diagnosed", not empty.validate().is_empty())
	var broken: Resource = original.duplicate()
	broken.wood_path = NodePath("MissingTrunk")
	var invalid: Node3D = script.new()
	scene.add_child(invalid)
	check("missing_part_rejected", not invalid.configure(scene, scene._camera, broken, "broken") and not invalid.errors.is_empty())
	invalid.free()
	var invalid_scale: Node3D = script.new()
	invalid_scale.scale = Vector3(1, .5, 1)
	scene.add_child(invalid_scale)
	check("nonuniform_scale_rejected", not invalid_scale.configure(scene, scene._camera, original, "invalid_scale") and not invalid_scale.errors.is_empty())
	invalid_scale.free()
	# 全部位を別名にした定義でもコードの変更なしで構築できる。
	var custom: Resource = original.duplicate()
	custom.definition_id = "alternate_paths_fixture"
	custom.display_name = "別名定義の試験"
	custom.visual_scene = remap_scene(original.visual_scene, {original.wood_path: "DifferentTrunk", original.branches_path: "DifferentBranches", original.leaves_path: "DifferentLeaves"})
	custom.wind_scene = remap_scene(original.wind_scene, {original.wind_branches_path: "WeightedBranches", original.wind_near_path: "NearCanopy", original.wind_simple_path: "FarCanopy"})
	custom.bark_scene = remap_scene(original.bark_scene, {original.flakes_path: "BarkPatch"})
	custom.wood_path = NodePath("DifferentTrunk")
	custom.branches_path = NodePath("DifferentBranches")
	custom.leaves_path = NodePath("DifferentLeaves")
	custom.wind_branches_path = NodePath("WeightedBranches")
	custom.wind_near_path = NodePath("NearCanopy")
	custom.wind_simple_path = NodePath("FarCanopy")
	custom.flakes_path = NodePath("BarkPatch")
	var fixture: Node3D = script.new()
	fixture.position = Vector3(18, 0, -18)
	fixture.rotation.y = 1.1
	fixture.scale = Vector3.ONE * .45
	scene.add_child(fixture)
	var configured: bool = fixture.configure(scene, scene._camera, custom, "custom")
	check("alternate_definition_configures", configured)
	if configured:
		check("alternate_definition_diagnostics", fixture.get_stats()["definition_id"] == "alternate_paths_fixture" and fixture.errors.is_empty())
		check("alternate_paths_resolve", fixture.wood.name == "DifferentTrunk" and fixture.leaves.name == "DifferentLeaves")
		fixture.set_leaf_mode("simple")
		check("alternate_definition_lod", fixture.leaf_detail.get_stats()["level"] == "simple")
		fixture.tick_shared_world()
		check("alternate_definition_can_emit", fixture.falling.drop_one(true) >= 0)
		await physics_frame
		await physics_frame
		var perch: Variant = fixture.get_perch(foot_distance)
		check("alternate_definition_perch", perch is Transform3D and _unit_basis(perch.basis))
		var children_before: int = fixture.get_child_count()
		check("configure_twice_rejected", not fixture.configure(scene, scene._camera, custom, "duplicate") and fixture.get_child_count() == children_before)
	fixture.free()
	var unchanged: Node = original.visual_scene.instantiate()
	check("definition_resource_unchanged", original.definition_id == "kusunoki_v001" and original.wood_path == NodePath("TreeWoodGame") and unchanged.get_node_or_null("TreeWoodGame") != null)
	unchanged.free()

func finish() -> void:
	if is_instance_valid(scene): scene.free()
	DirAccess.remove_absolute(config)
	var failed: Array = checks.keys().filter(func(key: String) -> bool: return not checks[key])
	print("TREE_INSTANCES_CHECKS " + JSON.stringify({"count": checks.size(), "failed": failed, "checks": checks}))
	quit(0 if failed.is_empty() else 1)
