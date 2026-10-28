extends SceneTree
## 草の種類・配置・時計を、利用者の設定や描画ウィンドウを使わず確認する。

const GRASS = preload("res://observation/grass_patch_v007.gd")
const SPECIES := ["short", "tall", "clump"]
const HEIGHTS := {"short": Vector2(0.07, 0.13), "tall": Vector2(0.22, 0.32), "clump": Vector2(0.12, 0.20)}
var _checks: Dictionary = {}
var _summary: Dictionary = {}


func _initialize() -> void:
	# Treeへ追加しないので、手動deltaと自動processが混ざらない。
	var grass := GRASS.new()
	var repeated := GRASS.new()
	grass.build()
	repeated.build()
	var initial: Dictionary = grass.get_stats()
	var inspected := _inspect(grass)
	var again := _inspect(repeated)
	_check("default_is_mixed", grass.species_mode == "mixed")
	_check("mixed_has_all_three_species", SPECIES.all(func(kind: String) -> bool: return inspected["counts"][kind] > 0))
	_check("mixed_nonempty", initial["instances"] > 0)
	_check("same_seed_exact_roots", inspected["roots"] == again["roots"])
	_check("same_seed_type_counts", initial["type_counts"] == repeated.get_stats()["type_counts"])
	_check("same_seed_checksum", is_equal_approx(initial["position_checksum"], repeated.get_stats()["position_checksum"]))
	_check("three_distinct_meshes", inspected["mesh_ids"].values().size() == 3 and _unique_count(inspected["mesh_ids"].values()) == 3)
	_check("three_distinct_silhouettes", _unique_count(inspected["mesh_shapes"].values()) == 3)
	_validate_inspection("mixed", inspected, initial)
	# 場面の標準候補32でも、形状・接地・配置の再現性を同じ条件で点検する。
	var dense := GRASS.new()
	var dense_repeat := GRASS.new()
	dense.density = 32.0
	dense_repeat.density = 32.0
	dense.build()
	dense_repeat.build()
	var dense_stats: Dictionary = dense.get_stats()
	var dense_inspected := _inspect(dense)
	var dense_again := _inspect(dense_repeat)
	_check("density32_has_three_species", SPECIES.all(func(kind: String) -> bool: return dense_inspected["counts"][kind] > 0))
	_check("density32_same_seed_exact_roots", dense_inspected["roots"] == dense_again["roots"])
	_check("density32_same_seed_type_counts", dense_stats["type_counts"] == dense_repeat.get_stats()["type_counts"])
	_check("density32_same_seed_checksum", is_equal_approx(dense_stats["position_checksum"], dense_repeat.get_stats()["position_checksum"]))
	_validate_inspection("density32", dense_inspected, dense_stats)
	for kind in SPECIES:
		_check("density32_" + kind + "_mode_accepted", dense.set_species_mode(kind))
		_check("density32_" + kind + "_keeps_roots", _inspect(dense)["roots"] == dense_inspected["roots"])
		_check("density32_" + kind + "_keeps_checksum", is_equal_approx(dense.get_stats()["position_checksum"], dense_stats["position_checksum"]))
	dense.free()
	dense_repeat.free()
	_check("clock_starts_zero", is_zero_approx(initial["wind_time"]))
	grass._process(0.375)
	grass.set_paused(true)
	grass._process(2.0)
	_check("paused_clock_holds", is_equal_approx(grass.get_stats()["wind_time"], 0.375))
	_check("all_materials_hold_clock", _all_uniforms(grass, "wind_time", 0.375))
	grass.seed_value += 1
	grass.build()
	_check("new_seed_changes_roots", _inspect(grass)["roots"] != inspected["roots"])
	_check("rebuild_keeps_pause", grass.get_stats()["paused"])
	_check("rebuild_keeps_clock", is_equal_approx(grass.get_stats()["wind_time"], 0.375))
	_check("rebuilt_uniform_clock_matches", _all_uniforms(grass, "wind_time", 0.375))
	grass.seed_value = repeated.seed_value
	grass.build()
	_check("restoring_seed_restores_roots", _inspect(grass)["roots"] == inspected["roots"])
	for kind in SPECIES:
		_check(kind + "_mode_accepted", grass.set_species_mode(kind))
		var stats: Dictionary = grass.get_stats()
		var selected := _inspect(grass)
		_check(kind + "_keeps_exact_root_layout", selected["roots"] == inspected["roots"])
		_check(kind + "_keeps_checksum", is_equal_approx(stats["position_checksum"], initial["position_checksum"]))
		_check(kind + "_only_requested_species", SPECIES.all(func(other: String) -> bool: return selected["counts"][other] == (int(initial["instances"]) if other == kind else 0)))
		_validate_inspection(kind, selected, stats)
	_check("return_to_mixed_accepted", grass.set_species_mode("mixed"))
	_check("return_to_mixed_restores_counts", grass.get_stats()["type_counts"] == initial["type_counts"])
	var before_invalid: Dictionary = grass.get_stats().duplicate(true)
	_check("unknown_mode_rejected", not grass.set_species_mode("unknown"))
	_check("unknown_mode_changes_nothing", grass.get_stats() == before_invalid)
	grass.set_grass_enabled(false)
	_check("hide_all_chunks", grass.get_children().all(func(child: Node) -> bool: return not child is MultiMeshInstance3D or not (child as MultiMeshInstance3D).visible))
	grass.build()
	_check("rebuild_keeps_hidden", grass.get_children().all(func(child: Node) -> bool: return not child is MultiMeshInstance3D or not (child as MultiMeshInstance3D).visible))
	grass.set_grass_enabled(true)
	_check("show_all_chunks", grass.get_children().all(func(child: Node) -> bool: return not child is MultiMeshInstance3D or (child as MultiMeshInstance3D).visible))
	grass.set_wind_strength(2.0)
	_check("wind_uniform_shared_maximum", _all_uniforms(grass, "wind_strength", 2.0))
	grass.set_paused(false)
	grass._process(0.125)
	_check("resume_uses_only_new_delta", is_equal_approx(grass.get_stats()["wind_time"], 0.5))
	grass.set_paused(true)
	grass.reset_clock()
	_check("reset_clock_keeps_pause", grass.get_stats()["paused"] and is_zero_approx(grass.get_stats()["wind_time"]))
	_check("reset_uniform_matches", _all_uniforms(grass, "wind_time", 0.0))
	grass.density = 0.0
	grass.build()
	var empty: Dictionary = grass.get_stats()
	_check("density_zero_no_instances", empty["instances"] == 0 and empty["triangles"] == 0)
	_check("density_zero_no_chunk_nodes", _inspect(grass)["chunks"] == 0)
	_check("density_zero_keeps_pause_clock", empty["paused"] and is_zero_approx(empty["wind_time"]))
	_check("empty_mode_switch_valid", grass.set_species_mode("short") and grass.get_stats()["instances"] == 0)
	_summary = {"default_stats": initial, "density32_stats": dense_stats, "observed_triangles": inspected["triangles"], "observed_species": inspected["counts"],
		"position_validation": inspected["position_source"]}
	grass.free()
	repeated.free()
	var failures: Array[String] = []
	for key in _checks:
		if not _checks[key]: failures.append(key)
	print("GRASS_VARIANTS_CHECKS " + JSON.stringify({"count": _checks.size(), "failed": failures, "checks": _checks, "summary": _summary}))
	quit(0 if failures.is_empty() else 1)


func _validate_inspection(prefix: String, sample: Dictionary, stats: Dictionary) -> void:
	_check(prefix + "_finite_transforms", sample["finite"])
	_check(prefix + "_cpu_transform_records_complete", sample["cpu_transforms_complete"])
	_check(prefix + "_roots_on_ground", sample["grounded"])
	_check(prefix + "_roots_outside_reserved_cores", sample["outside_cores"])
	_check(prefix + "_roots_in_source_range", sample["in_range"])
	_check(prefix + "_heights_in_species_range", sample["heights"])
	_check(prefix + "_roots_have_zero_wind_uv", sample["root_uv"])
	_check(prefix + "_tips_have_full_wind_uv", sample["tip_uv"])
	_check(prefix + "_one_shared_material", sample["material_ids"].size() == 1)
	_check(prefix + "_culling_covers_max_wind", sample["wind_bounds"])
	_check(prefix + "_count_matches_instances", sample["roots"].size() == int(stats["instances"]))
	_check(prefix + "_chunks_match_nodes", sample["chunks"] == int(stats["chunks"]))
	_check(prefix + "_species_counts_match", sample["counts"] == stats["type_counts"])
	_check(prefix + "_triangles_match_meshes", sample["triangles"] == int(stats["triangles"]))
	_check(prefix + "_per_type_triangles_match", SPECIES.all(func(kind: String) -> bool: return sample["counts"][kind] == 0 or sample["per_type_triangles"][kind] == int(stats["type_triangles"][kind])))


func _inspect(grass: Node3D) -> Dictionary:
	var result := {"roots": [], "counts": {"short": 0, "tall": 0, "clump": 0}, "triangles": 0, "chunks": 0,
		"mesh_ids": {}, "mesh_shapes": {}, "per_type_triangles": {}, "material_ids": {},
		"finite": true, "grounded": true, "outside_cores": true, "in_range": true,
		"heights": true, "root_uv": true, "tip_uv": true, "wind_bounds": true,
		"cpu_transforms_complete": true,
		"position_source": "CPU生成値。dummy rendererのMultiMesh readbackは未使用" if DisplayServer.get_name() == "headless" else "描画rendererのMultiMesh readback"}
	for child in grass.get_children():
		if not child is MultiMeshInstance3D: continue
		var chunk := child as MultiMeshInstance3D
		var mm := chunk.multimesh
		if mm == null or mm.mesh == null:
			result["finite"] = false
			continue
		var kind := str(chunk.get_meta("species", ""))
		if not kind in SPECIES:
			result["finite"] = false
			continue
		result["chunks"] += 1
		result["mesh_ids"][kind] = mm.mesh.get_instance_id()
		var mesh_box := mm.mesh.get_aabb()
		result["mesh_shapes"][kind] = str(mesh_box)
		var per_instance := _triangles(mm.mesh)
		result["per_type_triangles"][kind] = per_instance
		result["triangles"] += per_instance * mm.instance_count
		result["counts"][kind] += mm.instance_count
		if chunk.material_override:
			result["material_ids"][chunk.material_override.get_instance_id()] = true
		else:
			result["finite"] = false
		var uv_checks := _mesh_uv(mm.mesh)
		result["root_uv"] = result["root_uv"] and uv_checks["roots"]
		result["tip_uv"] = result["tip_uv"] and uv_checks["tips"]
		var source_transforms: Array = chunk.get_meta("source_transforms", [])
		if source_transforms.size() != mm.instance_count:
			result["cpu_transforms_complete"] = false
			continue
		for i in mm.instance_count:
			# dummy rendererはgetterがidentityを返すため、CPU生成の配置を独立の式で検査する。
			# 実rendererで実行した場合はGPU側のreadbackを使い、CPU生成値とも比較する。
			var transform: Transform3D = source_transforms[i] if DisplayServer.get_name() == "headless" else mm.get_instance_transform(i)
			if DisplayServer.get_name() != "headless":
				result["cpu_transforms_complete"] = result["cpu_transforms_complete"] and transform.is_equal_approx(source_transforms[i])
			var point := chunk.transform * transform.origin
			var source_y := -point.z
			result["finite"] = result["finite"] and transform.is_finite() and point.is_finite()
			var ground := 0.10 * sin(0.52 * point.x + 0.3) * cos(0.44 * source_y) + 0.055 * sin(0.9 * source_y + 0.3 * point.x)
			result["grounded"] = result["grounded"] and absf(point.y - ground) < 0.0002
			var road_core := absf(point.x - (0.55 * sin(source_y * 0.4) + 0.13 * source_y)) < 0.47
			var stump_core := Vector2(point.x + 0.85, source_y + 0.2).length() < 0.33
			var trunk_core := Vector2(point.x + 3.0, source_y - 4.0).length() < 1.4
			result["outside_cores"] = result["outside_cores"] and not (road_core or stump_core or trunk_core)
			result["in_range"] = result["in_range"] and point.x >= -6.0001 and point.x <= 5.0001 and source_y >= -5.0001 and source_y <= 7.0001
			var instance_box: AABB = transform * mesh_box
			var limits: Vector2 = HEIGHTS[kind]
			result["heights"] = result["heights"] and instance_box.size.y >= limits.x - 0.0002 and instance_box.size.y <= limits.y + 0.0002
			result["wind_bounds"] = result["wind_bounds"] and mm.custom_aabb.encloses(instance_box.grow(0.24))
			result["roots"].append("%.6f/%.6f/%.6f" % [point.x, point.y, point.z])
	result["roots"].sort()
	return result


func _triangles(mesh: Mesh) -> int:
	var count := 0
	for surface in mesh.get_surface_count():
		var arrays: Array = mesh.surface_get_arrays(surface)
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		count += (indices.size() if not indices.is_empty() else vertices.size()) / 3
	return count


func _mesh_uv(mesh: Mesh) -> Dictionary:
	var roots := true
	var tips := false
	var saw_root := false
	for surface in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(surface)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
		if vertices.size() != uvs.size(): return {"roots": false, "tips": false}
		for i in vertices.size():
			if absf(vertices[i].y) < 0.00001:
				saw_root = true
				roots = roots and is_zero_approx(uvs[i].y)
			if is_equal_approx(uvs[i].y, 1.0): tips = true
	return {"roots": roots and saw_root, "tips": tips}


func _all_uniforms(grass: Node3D, key: String, expected: float) -> bool:
	var found := false
	for child in grass.get_children():
		if not child is MultiMeshInstance3D: continue
		found = true
		var material := (child as MultiMeshInstance3D).material_override as ShaderMaterial
		if material == null or not is_equal_approx(float(material.get_shader_parameter(key)), expected):
			return false
	return found


func _unique_count(values: Array) -> int:
	var unique: Dictionary = {}
	for value in values: unique[value] = true
	return unique.size()


func _check(key: String, passed: bool) -> void:
	_checks[key] = passed
