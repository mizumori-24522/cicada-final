extends SceneTree
## v007と足場を照合し、木の比較が姿勢・時計・設定・共有資産を変えないことを確認。

const PARTS := ["trunk", "branches", "leaves", "flakes"]
const SETTINGS_KEYS := ["details_open", "grass_enabled", "tree_enabled", "tree_mode", "wind_strength"]
# GLBの材質分割でGodotの頂点圧縮が変わる。接地の比較許容値を明示する。
const POSITION_TOLERANCE_M := 0.0001
const ANGLE_TOLERANCE_DEG := 0.1
var _checks: Dictionary = {}
var _summary: Dictionary = {}
var _settings_path := "/tmp/semifinal-stage8-scene-%d.cfg" % OS.get_process_id()


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	# 古いシーンと同じworldを共有しないよう、足場を採取した後で丸ごと解放する。
	var previous := load("res://observation/grass_observation.tscn").instantiate() as Node3D
	previous._automated = true
	previous._preferences_path = _settings_path
	root.add_child(previous)
	if not await _wait_for(previous, "_legacy_grass"):
		_check("v007_ready", false)
		_finish()
		return
	var previous_perches: Dictionary = previous._perches.duplicate(true)
	var previous_hits: Dictionary = previous._perch_setup.get_info()["hits"].duplicate(true)
	_check("v007_has_three_perches", previous_perches.size() == 3)
	previous.free()
	await physics_frame
	await physics_frame
	var scene := load("res://observation/wood_observation.tscn").instantiate() as Node3D
	scene._automated = true
	scene._preferences_path = _settings_path
	root.add_child(scene)
	if not await _wait_for(scene, "_wood_parts"):
		_check("v008_ready", false)
		_finish()
		return
	_check("scene_no_errors", scene._errors.is_empty())
	scene._reset_observation()
	var parts: RefCounted = scene._wood_parts
	var perch_info: Dictionary = scene._perch_setup.get_info()
	var initial_perches: Dictionary = scene._perches.duplicate(true)
	_check("three_reported_colliders", int(perch_info["collision_count"]) == 3)
	_check("three_actual_colliders", _colliders(scene).size() == 3)
	_check("new_ground_stump_colliders_only", _colliders(scene._environment).size() == 2)
	_check("new_trunk_collider_only", _colliders(scene._tree_game).size() == 1)
	_check("legacy_and_reference_have_no_colliders", _colliders(scene._legacy_base).is_empty() and _colliders(scene._legacy_tree).is_empty() and _colliders(scene._tree_reference).is_empty())
	var baseline_differences: Dictionary = {}
	for key in ["stump", "trunk", "ground"]:
		var current: Transform3D = scene._perches[key]
		var prior: Transform3D = previous_perches[key]
		var position_delta := current.origin.distance_to(prior.origin)
		var orientation_delta := _basis_delta_degrees(current.basis, prior.basis)
		baseline_differences[key] = {"anchor_delta_m": position_delta, "orientation_delta_degrees": orientation_delta}
		_check(key + "_anchor_matches_v007", position_delta <= POSITION_TOLERANCE_M)
		_check(key + "_orientation_matches_v007", orientation_delta <= ANGLE_TOLERANCE_DEG)
	for key in ["trunk", "ground"]:
		var point_delta := _vec(perch_info["hits"][key]["point"]).distance_to(_vec(previous_hits[key]["point"]))
		var normal_delta := rad_to_deg(_vec(perch_info["hits"][key]["normal"]).angle_to(_vec(previous_hits[key]["normal"])))
		baseline_differences[key]["ray_point_delta_m"] = point_delta
		baseline_differences[key]["ray_normal_delta_degrees"] = normal_delta
		_check(key + "_ray_point_matches_v007", point_delta <= POSITION_TOLERANCE_M)
		_check(key + "_ray_normal_matches_v007", normal_delta <= ANGLE_TOLERANCE_DEG)
	_check("runtime_node_names_point_to_new_assets", scene.get_node("TreeGame") == scene._tree_game and scene.get_node("EnvironmentInstance") == scene._environment)
	_check("new_bark_relief_is_available", parts.get_stats("new")["bark_relief_available"])
	_check("new_game_has_no_bark_flakes", parts.get_stats("new")["groups"]["flakes"]["meshes"] == 0)
	_check("reference_has_bark_flakes", int(parts.get_stats("reference")["groups"]["flakes"]["meshes"]) > 0)
	for variant in ["new", "legacy", "reference"]:
		_check(variant + "_all_meshes_classified", parts.get_stats(variant)["ungrouped_nodes"].is_empty())
	# 停止中に比較しても、蝉やカメラを移動せず風・光・しおりを保持する。
	scene._place("trunk")
	scene._apply_lighting("evening")
	scene._set_paused(true)
	var invariant := _invariant_snapshot(scene)
	var old_settings: Dictionary = scene._settings_snapshot().duplicate(true)
	var original_materials := _material_snapshot(scene._cicada)
	original_materials.merge(_material_snapshot(scene._environment))
	original_materials.merge(_material_snapshot(scene._legacy_tree))
	original_materials.merge(_material_snapshot(scene._tree_reference))
	var asset := load("res://models/environment/tree_game_v003.glb").instantiate() as Node3D
	var asset_materials := _material_snapshot(asset)
	for variant in ["legacy", "new", "legacy", "new"]:
		_check("variant_" + variant + "_accepted_" + str(_checks.size()), scene._apply_environment_variant(variant))
		await physics_frame
		_check("variant_" + variant + "_preserves_pose_clock_light_" + str(_checks.size()), _same_invariants(scene, invariant))
		_check("variant_" + variant + "_keeps_pause_" + str(_checks.size()), scene._paused and not scene._player.active)
		_check("variant_" + variant + "_keeps_settings_" + str(_checks.size()), scene._settings_snapshot() == old_settings)
	var variant_before: String = scene._environment_variant
	_check("unknown_variant_rejected", not scene._apply_environment_variant("missing"))
	_check("unknown_variant_keeps_state", scene._environment_variant == variant_before and _same_invariants(scene, invariant))
	for part in PARTS:
		_check(part + "_off_accepted", parts.set_part_enabled(part, false))
		for variant in ["new", "legacy", "reference"]:
			scene._tree_mode = "reference" if variant == "reference" else "game"
			scene._apply_environment_variant("legacy" if variant == "legacy" else "new")
			var active: Node3D = scene._tree_reference if variant == "reference" else (scene._legacy_tree if variant == "legacy" else scene._tree_game)
			var group: Dictionary = parts.get_stats(variant)["groups"][part]
			_check(variant + "_" + part + "_hidden_in_tree", _part_visible_count(active, group) == 0)
			_check(variant + "_" + part + "_other_groups_visible", _other_parts_visible(active, parts.get_stats(variant)["groups"], part))
		_check(part + "_toggle_does_not_reconfigure_colliders", _colliders(scene).size() == 3 and scene._perches == initial_perches)
		parts.set_part_enabled(part, true)
		_check(part + "_toggle_keeps_pause_and_body", scene._paused and scene._cicada.global_transform.is_equal_approx(invariant["body"]))
	for variant in ["new", "legacy", "reference"]:
		scene._tree_mode = "reference" if variant == "reference" else "game"
		scene._apply_environment_variant("legacy" if variant == "legacy" else "new")
		scene._show_tree = false
		scene._update_environment_visibility()
		_check(variant + "_whole_tree_off_hides_all_variants", not scene._tree_game.is_visible_in_tree() and not scene._legacy_tree.is_visible_in_tree() and not scene._tree_reference.is_visible_in_tree())
		scene._show_tree = true
		scene._update_environment_visibility()
		var active: Node3D = scene._tree_reference if variant == "reference" else (scene._legacy_tree if variant == "legacy" else scene._tree_game)
		_check(variant + "_whole_tree_on_restores_enabled_parts", _other_parts_visible(active, parts.get_stats(variant)["groups"], ""))
	_check("all_switching_preserves_camera_and_body", _same_invariants(scene, invariant))
	# 凹凸OFFはprivate overrideだけを変え、GLBや他の表示物の共有材質を書き換えない。
	var triangles_before: int = parts.get_stats("new")["triangles"]
	parts.set_bark_relief_enabled(false)
	_check("relief_off_keeps_geometry", parts.get_stats("new")["triangles"] == triangles_before)
	_check("relief_off_changes_private_material", _bark_flags(scene._tree_game).size() > 0 and _bark_flags(scene._tree_game).all(func(value: bool) -> bool: return not value))
	_check("relief_off_preserves_imported_asset", _material_snapshot(asset) == asset_materials)
	var materials_after := _material_snapshot(scene._cicada)
	materials_after.merge(_material_snapshot(scene._environment))
	materials_after.merge(_material_snapshot(scene._legacy_tree))
	materials_after.merge(_material_snapshot(scene._tree_reference))
	_check("relief_off_preserves_other_scene_materials", materials_after == original_materials)
	parts.set_bark_relief_enabled(true)
	_check("relief_on_restores_private_material", _bark_flags(scene._tree_game).all(func(value: bool) -> bool: return value))
	asset.free()
	# 新しい比較選択を従来の設定ファイルへ紛れ込ませない。
	var settings_keys: Array = scene._settings_snapshot().keys()
	settings_keys.sort()
	_check("settings_schema_is_unchanged", settings_keys == SETTINGS_KEYS)
	scene._set_paused(false)
	scene._apply_environment_variant("legacy")
	scene._apply_grass_mode("tall")
	scene._apply_lighting("evening")
	scene._place("trunk")
	scene._save_bookmark(0)
	var bookmarks_before: Array = scene._bookmarks.duplicate(true)
	parts.set_part_enabled("leaves", false)
	parts.set_bark_relief_enabled(false)
	scene._set_paused(true)
	scene._reset_observation()
	_check("reset_selects_new_environment", scene._environment_variant == "new" and scene._environment.visible and not scene._legacy_base.visible)
	_check("reset_selects_game_tree", scene._tree_mode == "game" and scene._tree_game.visible and not scene._legacy_tree.visible and not scene._tree_reference.visible)
	_check("reset_enables_all_parts", PARTS.all(func(key: String) -> bool: return parts.get_stats("new")["groups"][key]["enabled"]))
	_check("reset_enables_bark_relief", parts.get_stats("new")["bark_relief_enabled"] and _bark_flags(scene._tree_game).all(func(value: bool) -> bool: return value))
	_check("reset_restores_noon_and_mixed_grass", scene._lighting == "noon" and scene._grass_mode == "mixed")
	_check("reset_resumes_stump_idle", not scene._paused and scene._motion.get_status()["perch"] == "stump" and scene._motion.get_status()["action"] == "Idle")
	_check("reset_keeps_bookmarks", scene._bookmarks == bookmarks_before)
	_check("reset_keeps_ui_synced", scene._variant_choice.selected == 0 and (scene._relief_button as CheckButton).button_pressed and PARTS.all(func(key: String) -> bool: return (scene._part_buttons[key] as CheckButton).button_pressed))
	scene._save_preferences()
	var config := ConfigFile.new()
	_check("settings_saved_to_test_path", config.load(scene._preferences_path) == OK and scene._preferences_path != "user://observation_session.cfg")
	var persisted: Dictionary = config.get_value("state", "settings", {})
	var persisted_keys: Array = persisted.keys()
	persisted_keys.sort()
	_check("saved_settings_schema_is_unchanged", persisted_keys == SETTINGS_KEYS)
	_summary = {"perches": _perch_values(scene._perches), "hits": perch_info["hits"], "colliders": perch_info["collision_meshes"],
		"v007_tolerance": {"position_m": POSITION_TOLERANCE_M, "angle_degrees": ANGLE_TOLERANCE_DEG}, "v007_differences": baseline_differences,
		"source_version": "v007", "scene": "wood_observation.tscn", "settings_path": scene._preferences_path}
	scene.free()
	DirAccess.remove_absolute(_settings_path)
	_finish()


func _wait_for(scene: Node3D, field: String) -> bool:
	var start := Time.get_ticks_msec()
	while not is_instance_valid(scene.get(field)):
		if not scene._errors.is_empty() or Time.get_ticks_msec() - start > 5000: return false
		await physics_frame
	return true


func _colliders(node: Node) -> Array[Node]:
	return node.find_children("ObservationPerchCollider", "StaticBody3D", true, false)


func _vec(value: Array) -> Vector3:
	return Vector3(float(value[0]), float(value[1]), float(value[2]))


func _basis_delta_degrees(a: Basis, b: Basis) -> float:
	# Quaternion.angle_toは単精度の丸めで同一姿勢にも約0.04°を返す場合がある。
	# 相対回転の反対称成分からsinθも使うと、ゼロ付近を安定して測れる。
	var relative := a.orthonormalized() * b.orthonormalized().transposed()
	var sine_axis := Vector3(relative.y.z - relative.z.y, relative.z.x - relative.x.z, relative.x.y - relative.y.x) * 0.5
	var cosine := clampf((relative.x.x + relative.y.y + relative.z.z - 1.0) * 0.5, -1.0, 1.0)
	return rad_to_deg(atan2(sine_axis.length(), cosine))


func _invariant_snapshot(scene: Node3D) -> Dictionary:
	return {"body": scene._cicada.global_transform, "camera": scene._camera.global_transform,
		"wind_time": scene._grass.get_stats()["wind_time"], "lighting": scene._lighting_snapshot(), "perches": scene._perches.duplicate(true)}


func _same_invariants(scene: Node3D, snapshot: Dictionary) -> bool:
	return scene._cicada.global_transform.is_equal_approx(snapshot["body"]) and scene._camera.global_transform.is_equal_approx(snapshot["camera"]) and is_equal_approx(float(scene._grass.get_stats()["wind_time"]), snapshot["wind_time"]) and scene._lighting_snapshot() == snapshot["lighting"] and scene._perches == snapshot["perches"]


func _part_visible_count(tree: Node3D, group: Dictionary) -> int:
	var count := 0
	for mesh in tree.find_children("*", "MeshInstance3D", true, false):
		if str(mesh.name) in group["nodes"] and (mesh as MeshInstance3D).is_visible_in_tree(): count += 1
	return count


func _other_parts_visible(tree: Node3D, groups: Dictionary, excluded: String) -> bool:
	for key in PARTS:
		if key != excluded and _part_visible_count(tree, groups[key]) != int(groups[key]["meshes"]): return false
	return true


func _material_snapshot(node: Node3D) -> Dictionary:
	var result: Dictionary = {}
	for child in node.find_children("*", "MeshInstance3D", true, false):
		var mesh := child as MeshInstance3D
		if mesh.mesh == null: continue
		for index in mesh.mesh.get_surface_count():
			var material := mesh.get_active_material(index) as BaseMaterial3D
			if material:
				result[material.get_instance_id()] = {"normal": material.normal_enabled, "albedo": material.albedo_color, "texture": material.albedo_texture.get_instance_id() if material.albedo_texture else 0}
	return result


func _bark_flags(tree: Node3D) -> Array[bool]:
	var result: Array[bool] = []
	for child in tree.find_children("*", "MeshInstance3D", true, false):
		var mesh := child as MeshInstance3D
		if mesh.mesh == null: continue
		for index in mesh.mesh.get_surface_count():
			var material := mesh.get_active_material(index) as BaseMaterial3D
			if material and material.resource_name == "Bark_Closeup_v003": result.append(material.normal_enabled)
	return result


func _perch_values(perches: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	for key in perches:
		var pose: Transform3D = perches[key]
		result[key] = {"position": [pose.origin.x, pose.origin.y, pose.origin.z], "basis": str(pose.basis)}
	return result


func _check(key: String, passed: bool) -> void:
	_checks[key] = passed


func _finish() -> void:
	var failures: Array[String] = []
	for key in _checks:
		if not _checks[key]: failures.append(key)
	print("WOOD_OBSERVATION_CHECKS " + JSON.stringify({"count": _checks.size(), "failed": failures, "checks": _checks, "summary": _summary}))
	quit(0 if failures.is_empty() else 1)
