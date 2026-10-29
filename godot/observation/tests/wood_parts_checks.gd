extends SceneTree
## 部位の切替と、共有資源を汚さない樹皮の凹凸切替をheadlessで確認する。

const PARTS = preload("res://observation/wood_parts.gd")
const EXPECTED_GAME_TRIANGLES := {"trunk": 55851, "branches": 29160, "leaves": 165888, "flakes": 0}
var _checks: Dictionary = {}
var _asset_stats: Dictionary = {}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_fixture_checks()
	var fixture_only := "--fixture-only" in OS.get_cmdline_user_args()
	if not fixture_only: _asset_checks()
	var failures: Array[String] = []
	for key in _checks:
		if not _checks[key]: failures.append(key)
	print("WOOD_PARTS_CHECKS " + JSON.stringify({"count": _checks.size(), "failed": failures, "checks": _checks, "assets": _asset_stats, "fixture_only": fixture_only}))
	quit(0 if failures.is_empty() else 1)


func _fixture_checks() -> void:
	var controller := PARTS.new()
	var fresh := Node3D.new()
	var legacy := Node3D.new()
	var reference := Node3D.new()
	var bark := StandardMaterial3D.new()
	bark.resource_name = "Bark_Closeup_v003"
	bark.normal_enabled = false
	var image := Image.create(4, 4, false, Image.FORMAT_RGB8)
	image.fill(Color(0.5, 0.5, 1.0))
	bark.normal_texture = ImageTexture.create_from_image(image)
	var leaf_material := StandardMaterial3D.new()
	leaf_material.resource_name = "Leaf_fixture"
	leaf_material.normal_enabled = true
	var trunk := _mesh(fresh, "TreeWoodGame", bark)
	var branch := _mesh(fresh, "TreeBranchesGame", bark)
	var leaves := _mesh(fresh, "TreeLeavesGame", leaf_material)
	var unknown := _mesh(fresh, "Unrecognized_tree_detail", leaf_material)
	var old_trunk := _mesh(legacy, "TreeWoodGame", bark)
	var reference_trunk := _mesh(reference, "Kusunoki / fused trunk, buttresses and main limbs", bark)
	var reference_branches := _mesh(reference, "Kusunoki / secondary branches and twigs", leaf_material)
	var reference_sprays := _mesh(reference, "Kusunoki / fine connected leaf sprays", leaf_material)
	var reference_leaves := _mesh(reference, "Kusunoki / individual folded leaves", leaf_material)
	var reference_flakes := _mesh(reference, "Kusunoki / shallow physical bark flakes", leaf_material)
	controller.configure({"new": fresh, "legacy": legacy, "reference": reference})
	var initial: Dictionary = controller.get_stats("new")
	_check("fixture_counts_all_meshes", initial["mesh_count"] == 4 and initial["triangles"] == 48)
	_check("unrecognized_mesh_reported", initial["ungrouped_nodes"] == ["Unrecognized_tree_detail"])
	_check("unrecognized_mesh_not_hidden", unknown.visible)
	_check("game_groups_each_one_mesh", initial["groups"]["trunk"]["meshes"] == 1 and initial["groups"]["branches"]["meshes"] == 1 and initial["groups"]["leaves"]["meshes"] == 1)
	_check("reference_groups_sprays_with_branches", controller.get_stats("reference")["groups"]["branches"]["meshes"] == 2)
	_check("reference_flakes_separate", controller.get_stats("reference")["groups"]["flakes"]["meshes"] == 1)
	_check("new_has_private_bark_materials", initial["bark_material_count"] == 2 and initial["bark_relief_available"])
	var trunk_private := trunk.get_active_material(0) as BaseMaterial3D
	var branch_private := branch.get_active_material(0) as BaseMaterial3D
	_check("material_duplicate_is_per_instance", trunk_private != bark and branch_private != bark and trunk_private != branch_private)
	_check("original_material_unchanged_after_configure", not bark.normal_enabled)
	_check("legacy_material_not_overridden", old_trunk.get_surface_override_material(0) == null and old_trunk.get_active_material(0) == bark)
	_check("reference_material_not_overridden", reference_trunk.get_surface_override_material(0) == null and reference_trunk.get_active_material(0) == bark)
	_check("non_bark_material_not_overridden", leaves.get_surface_override_material(0) == null and leaves.get_active_material(0) == leaf_material)
	_check("normal_texture_retained", trunk_private.normal_texture != null and branch_private.normal_texture != null)
	_check("bark_starts_enabled_on_private_materials", trunk_private.normal_enabled and branch_private.normal_enabled)
	controller.set_bark_relief_enabled(false)
	_check("relief_off_affects_private_materials", not trunk_private.normal_enabled and not branch_private.normal_enabled)
	_check("relief_does_not_change_geometry", controller.get_stats("new")["triangles"] == initial["triangles"])
	_check("relief_leaves_non_bark_alone", leaf_material.normal_enabled)
	_check("relief_leaves_original_alone", not bark.normal_enabled)
	_check("legacy_relief_unavailable", not controller.get_stats("legacy")["bark_relief_available"])
	_check("reference_relief_unavailable", not controller.get_stats("reference")["bark_relief_available"])
	_check("disable_trunk_accepted", controller.set_part_enabled("trunk", false))
	_check("trunk_hidden_across_variants", not trunk.visible and not old_trunk.visible and not reference_trunk.visible)
	_check("trunk_toggle_preserves_other_parts", branch.visible and leaves.visible and reference_flakes.visible)
	_check("disable_branches_accepted", controller.set_part_enabled("branches", false))
	_check("branches_and_sprays_both_hidden", not branch.visible and not reference_branches.visible and not reference_sprays.visible)
	_check("disable_leaves_accepted", controller.set_part_enabled("leaves", false))
	_check("leaves_hidden_but_flakes_kept", not leaves.visible and not reference_leaves.visible and reference_flakes.visible)
	_check("disable_flakes_accepted", controller.set_part_enabled("flakes", false))
	_check("only_flakes_hidden", not reference_flakes.visible and unknown.visible)
	_check("empty_enabled_counts", controller.get_stats("reference")["enabled_triangles"] == 0 and controller.get_stats("reference")["enabled_mesh_count"] == 0)
	var before_invalid: Dictionary = controller.get_stats("new")
	_check("unknown_part_rejected", not controller.set_part_enabled("not_a_part", true))
	_check("unknown_part_keeps_state", controller.get_stats("new") == before_invalid)
	_check("unknown_variant_empty", controller.get_stats("missing").is_empty())
	fresh.visible = false
	controller.reset_parts()
	_check("reset_restores_all_local_parts", trunk.visible and branch.visible and leaves.visible and reference_flakes.visible)
	_check("reset_does_not_change_parent_visibility", not fresh.visible)
	_check("reset_restores_private_bark", trunk_private.normal_enabled and branch_private.normal_enabled)
	_check("reset_keeps_source_material", not bark.normal_enabled and reference_trunk.get_active_material(0) == bark)
	var poisoned: Dictionary = controller.get_stats("new")
	poisoned["groups"]["trunk"]["nodes"].clear()
	poisoned["groups"]["trunk"]["triangles"] = -100
	_check("stats_are_independent_copy", controller.get_stats("new")["groups"]["trunk"]["nodes"].size() == 1 and controller.get_stats("new")["groups"]["trunk"]["triangles"] == 12)
	controller.set_part_enabled("leaves", false)
	controller.set_bark_relief_enabled(false)
	controller.configure({"new": fresh, "reference": reference})
	_check("reconfigure_preserves_part_selection", not leaves.visible and not reference_leaves.visible)
	_check("reconfigure_preserves_relief_selection", not (trunk.get_active_material(0) as BaseMaterial3D).normal_enabled)
	_check("reconfigure_removes_old_variant_index", controller.get_stats("legacy").is_empty())
	controller.configure({})
	_check("empty_configuration_safe", controller.get_stats("new").is_empty())
	controller.reset_parts()
	controller.set_bark_relief_enabled(false)
	fresh.free()
	legacy.free()
	reference.free()


func _asset_checks() -> void:
	var instances: Dictionary = {}
	for entry in [["legacy", "tree_game_v002.glb"], ["reference", "tree_reference_v002.glb"], ["new", "tree_game_v003.glb"]]:
		var path: String = "res://models/environment/" + entry[1]
		if not ResourceLoader.exists(path):
			_check(str(entry[0]) + "_asset_imported", false)
			continue
		var scene := load(path) as PackedScene
		_check(str(entry[0]) + "_asset_imported", scene != null)
		if scene != null: instances[entry[0]] = scene.instantiate() as Node3D
	var controller := PARTS.new()
	controller.configure(instances)
	for variant in instances:
		var stats: Dictionary = controller.get_stats(variant)
		_asset_stats[variant] = stats
		_check(variant + "_no_unclassified_meshes", stats["ungrouped_nodes"].is_empty())
		_check(variant + "_has_three_core_parts", stats["groups"]["trunk"]["meshes"] == 1 and stats["groups"]["branches"]["meshes"] >= 1 and stats["groups"]["leaves"]["meshes"] == 1)
		_check(variant + "_counts_sum_to_total", _group_sum(stats, "meshes") == stats["mesh_count"] and _group_sum(stats, "triangles") == stats["triangles"])
		if variant in ["new", "legacy"]:
			for key in EXPECTED_GAME_TRIANGLES:
				_check(variant + "_raw_glb_triangles_" + key, stats["groups"][key]["triangles"] == EXPECTED_GAME_TRIANGLES[key])
		if variant == "reference":
			_check("reference_retains_physical_flakes", stats["groups"]["flakes"]["meshes"] == 1 and stats["groups"]["flakes"]["triangles"] > 0)
		if variant == "new":
			_check("new_relief_material_recognized", stats["bark_material_count"] == 1 and stats["bark_relief_available"])
			var relief_has_texture := false
			var relief_uses_private_override := false
			var other_surfaces_untouched := true
			for child in (instances[variant] as Node3D).find_children("*", "MeshInstance3D", true, false):
				var mesh := child as MeshInstance3D
				for surface in mesh.mesh.get_surface_count():
					var material := mesh.get_active_material(surface) as BaseMaterial3D
					if material and material.resource_name == "Bark_Closeup_v003":
						relief_has_texture = material.normal_texture != null and material.normal_enabled
						relief_uses_private_override = material == mesh.get_surface_override_material(surface) and material != mesh.mesh.surface_get_material(surface)
					else:
						other_surfaces_untouched = other_surfaces_untouched and mesh.get_surface_override_material(surface) == null
			_check("new_relief_has_normal_texture", relief_has_texture)
			_check("new_imported_bark_uses_private_override", relief_uses_private_override)
			_check("new_other_surfaces_unmodified", other_surfaces_untouched)
	for part in ["trunk", "branches", "leaves", "flakes"]:
		controller.set_part_enabled(part, false)
		for variant in instances:
			var stats: Dictionary = controller.get_stats(variant)
			var grouped: Array = stats["groups"][part]["nodes"]
			for child in (instances[variant] as Node3D).find_children("*", "MeshInstance3D", true, false):
				if str(child.name) in grouped:
					_check(variant + "_actual_hidden_" + part + "_" + str(child.name), not (child as MeshInstance3D).visible)
	controller.reset_parts()
	for variant in instances:
		_check(variant + "_all_actual_parts_restored", (instances[variant] as Node3D).find_children("*", "MeshInstance3D", true, false).all(func(child: Node) -> bool: return (child as MeshInstance3D).visible))
		(instances[variant] as Node3D).free()


func _group_sum(stats: Dictionary, key: String) -> int:
	var total := 0
	for group in stats["groups"].values(): total += int(group[key])
	return total


func _mesh(parent: Node3D, node_name: String, material: Material) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = node_name
	var mesh := BoxMesh.new()
	mesh.material = material
	instance.mesh = mesh
	parent.add_child(instance)
	return instance


func _check(key: String, passed: bool) -> void:
	_checks[key] = passed
