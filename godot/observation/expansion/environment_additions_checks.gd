extends SceneTree
const COMPONENT = preload("res://observation/expansion/environment_additions.gd")
var checks: Dictionary = {}
var notes: Dictionary = {}

func _initialize() -> void:
	create_timer(90).timeout.connect(func() -> void: push_error("environment expansion timeout"); quit(1))
	run.call_deferred()

func run() -> void:
	var scene := load("res://observation/riverside_v041.tscn").instantiate() as Node3D
	scene._automated = true; scene._preferences_path = "/tmp/cicada-environment-expansion-checks.cfg"
	root.add_child(scene)
	while not scene._combined_ready and scene._errors.is_empty(): await physics_frame
	for i in 12: await physics_frame
	checks["base_ready"] = scene._errors.is_empty()
	if not checks["base_ready"]: finish(scene); return
	scene._capture_driving = true
	var component := COMPONENT.new(); scene.add_child(component)
	checks["configured"] = component.configure(scene)
	checks["configure_twice_rejected"] = not component.configure(scene)
	checks["default_natural"] = component.variant == "natural"
	var stats := component.get_stats(); notes["stats"] = stats
	checks["moss_conforms_to_trunk"] = stats["counts"]["moss"] > 20
	checks["rain_patches_and_drops"] = stats["counts"]["rain"] >= 12
	checks["residential_created"] = stats["counts"]["residential"] == 1
	checks["park_created"] = stats["counts"]["park"] == 3
	checks["no_new_collisions"] = stats["collisions_added"] == 0
	var road_vertices: PackedVector3Array = component._road.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var road_follows_ground := true
	for index in range(0,road_vertices.size(),17):
		var point: Vector3 = component._road.to_global(road_vertices[index])
		var hit: Dictionary = component._ground(point)
		if hit.is_empty() or absf(point.y-float(hit["position"].y)-.028) > .005: road_follows_ground = false
	checks["pavement_subdivided"] = road_vertices.size() >= 1700
	checks["pavement_follows_ground"] = road_follows_ground
	var upward := true
	for draw: MeshInstance3D in component._groups["rain"].get_children():
		if draw.name.begins_with("LastDrop"): continue
		var normals: PackedVector3Array = draw.mesh.surface_get_arrays(0)[Mesh.ARRAY_NORMAL]
		for normal in normals:
			if normal.y < .5: upward = false
	checks["wet_patch_normals_upward"] = upward
	for id: String in component.VARIANTS:
		checks["variant_"+id] = component.set_variant(id)
		var active := 0
		for key: String in component._groups:
			if component._groups[key].visible: active += 1
		checks["only_one_group_"+id] = active == 1
	checks["unknown_rejected"] = not component.set_variant("unknown")
	checks["cameras_present"] = component.cameras().size() == 4
	component.set_variant("residential")
	var flower_masks := 0
	for entry: Dictionary in component._grass_masks:
		if str(entry["node"].name).begins_with("Flowers_"): flower_masks += int(entry["count"])
	checks["existing_flowers_cleared_from_pavement"] = flower_masks >= 3
	component.set_variant("natural")
	# 舗装の中と外にテスト用草を置き、コピーだけを変えることと復元を確認。
	var probe := MultiMeshInstance3D.new(); probe.name = "GrassChunk_RoadProbe"
	var original := MultiMesh.new(); original.transform_format = MultiMesh.TRANSFORM_3D; original.mesh = BoxMesh.new(); original.instance_count = 2
	var road_point: Vector3 = component._road.to_global(Vector3(-1,0,0))
	original.set_instance_transform(0,Transform3D(Basis.IDENTITY,road_point))
	original.set_instance_transform(1,Transform3D(Basis.IDENTITY,road_point+Vector3(10,0,0)))
	probe.set_meta("source_transforms",[Transform3D(Basis.IDENTITY,road_point),Transform3D(Basis.IDENTITY,road_point+Vector3(10,0,0))])
	probe.multimesh = original; scene.add_child(probe)
	component.set_variant("residential")
	checks["road_masks_private_copy"] = probe.multimesh != original and component.get_stats()["grass_hidden_at_road"] >= 1
	checks["road_preserves_original"] = original.get_instance_transform(0).basis == Basis.IDENTITY
	checks["road_preserves_outside_grass"] = probe.multimesh.get_instance_transform(1) == original.get_instance_transform(1)
	checks["road_mask_count"] = component.get_stats()["grass_hidden_at_road"] >= 1
	var changed_shape := SphereMesh.new()
	probe.multimesh.mesh = changed_shape
	component.set_variant("natural")
	checks["road_restores_original_resource"] = probe.multimesh == original
	checks["road_preserves_shape_selection_while_masked"] = probe.multimesh.mesh == changed_shape
	component.set_variant("residential")
	var rebuilt: MultiMesh = component._copy_multimesh(probe,original)
	probe.multimesh = rebuilt
	component._process(0)
	checks["road_handles_grass_rebuild"] = probe.multimesh != rebuilt and component.get_stats()["grass_hidden_at_road"] >= 1
	component.set_variant("park")
	checks["road_restores_rebuilt_resource"] = probe.multimesh == rebuilt
	probe.queue_free()
	component.set_variant("rain")
	scene._set_paused(false); component._process(.25)
	var clock: float = component._clock
	scene._set_paused(true); component._process(.25)
	checks["pause_freezes_drops"] = is_equal_approx(clock,component._clock)
	scene._set_paused(false); component._process(.25)
	checks["resume_continues_drops"] = component._clock > clock
	component.set_variant("natural")
	clock = component._clock; component._process(.25)
	checks["hidden_rain_does_not_advance"] = is_equal_approx(clock,component._clock)
	var bad_points := 0
	for placement: Dictionary in component._placements:
		var p: Vector3 = placement["point"]
		if not p.is_finite(): bad_points += 1
	checks["finite_placements"] = bad_points == 0
	finish(scene)

func finish(scene: Node) -> void:
	var failed := []
	for key in checks:
		if not checks[key]: failed.append(key)
	print(JSON.stringify({"checks":checks,"failed":failed,"notes":notes},"  "))
	scene.queue_free(); await process_frame; quit(0 if failed.is_empty() else 1)
