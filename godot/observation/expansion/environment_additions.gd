extends Node3D
## 第42〜45段階。自作の部品と比較用の上乗せだけを管理。元のメッシュ・材質・足場は変更しない。
const MODEL := "res://observation/expansion/assets/environment_additions_v001.glb"
const VARIANTS := ["natural", "moss", "rain", "residential", "park"]
const NAMES := {"natural":"元の川辺", "moss":"幹の苔と小さなくぼみ", "rain":"雨上がり", "residential":"住宅地の縁", "park":"公園の小区画"}
var variant := "natural"
var _host: Node3D
var _groups: Dictionary = {}
var _library: Node3D
var _moss_center := Vector3(-3,1.3,-2.9)
var _moss_normal := Vector3.FORWARD
var _cameras: Dictionary = {}
var _placements: Array[Dictionary] = []
var _drops: Array[MeshInstance3D] = []
var _drop_starts: Array[Vector3] = []
var _rain_material: ShaderMaterial
var _clock := 0.0
var _configured := false
var _road: MeshInstance3D
var _bench: MeshInstance3D
var _grass_masks: Array[Dictionary] = []
var _masked_count := 0

func configure(host: Node3D) -> bool:
	if _configured or not is_instance_valid(host) or not ResourceLoader.exists(MODEL): return false
	_host = host
	var packed := load(MODEL) as PackedScene
	if packed == null: return false
	_library = packed.instantiate()
	for id: String in VARIANTS:
		var group := Node3D.new(); group.name = id; add_child(group); _groups[id] = group
	if not _library.find_child("ParkBench",true,false) or not _library.find_child("MossPatch",true,false):
		_library.free(); return false
	_build_moss()
	_build_rain()
	_place_asset("ResidentialEdge", Vector3(-6.3,0,2.4), "residential", 0)
	_place_asset("ParkBench", Vector3(-6.1,0,-.3), "park", -.30)
	_place_asset("LowFence", Vector3(-6.4,0,-2.0), "park", -.10)
	_place_asset("LowFence", Vector3(-8.5,0,-2.2), "park", -.10)
	_cameras.merge({
		"expansion_rain": {"position":[2.9,1.8,5.5],"target":[.3,.05,2.0],"fov_deg":40},
		"expansion_residential": {"position":[-2.0,2.3,6.6],"target":[-6.5,.2,2.4],"fov_deg":42},
		"expansion_park": {"position":[-3.0,2.0,4.2],"target":[-6.2,.5,-.5],"fov_deg":42}
	})
	_library.free()
	_configured = true
	set_variant("natural")
	return true

func _ground(point: Vector3) -> Dictionary:
	var hit: Dictionary = _host._perch_setup._ray(point + Vector3.UP * 4, point + Vector3.DOWN * 4)
	if hit.is_empty() or (hit["normal"] as Vector3).y < .75: return {}
	if not _host.pilot_surface_allowed(hit["position"]): return {}
	return hit

func _place_asset(asset: String, point: Vector3, group: String, yaw: float) -> void:
	var hit := _ground(point)
	if hit.is_empty(): return
	var source := _library.find_child(asset,true,false) as MeshInstance3D
	if source == null: return
	var draw := MeshInstance3D.new(); draw.name = asset; draw.mesh = source.mesh
	_groups[group].add_child(draw)
	draw.position = hit["position"]
	draw.rotation.y = yaw
	if asset == "ResidentialEdge":
		_road = draw
		_conform_road(draw)
	if asset == "ParkBench": _bench = draw
	_placements.append({"asset":asset,"group":group,"point":draw.position})

func _conform_road(draw: MeshInstance3D) -> void:
	# 舗装は小格子の頂点で地形を追い、縁石6本は一本ごとの接地高に合わせる。
	var asphalt: Material
	var concrete: Material
	for i in draw.mesh.get_surface_count():
		var material := draw.mesh.surface_get_material(i)
		if material.resource_name.to_lower().contains("asphalt"): asphalt = material
		else: concrete = material
	var mesh := ArrayMesh.new()
	var surface := SurfaceTool.new(); surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var grid: Array[Vector3] = []
	for iz in 25:
		for ix in 13:
			var point := Vector3(lerpf(-2.22,-.10,float(ix)/12),0,lerpf(-2.0,2.0,float(iz)/24))
			var hit := _ground(draw.to_global(point))
			if not hit.is_empty(): point.y = draw.to_local(hit["position"]).y + .028
			grid.append(point)
	for iz in 24:
		for ix in 12:
			var a := iz*13+ix
			for index in [a,a+1,a+14,a,a+14,a+13]: surface.add_vertex(grid[index])
	surface.generate_normals(); surface.set_material(asphalt); surface.commit(mesh)
	for s in draw.mesh.get_surface_count():
		var material := draw.mesh.surface_get_material(s)
		if material.resource_name.to_lower().contains("asphalt"): continue
		var arrays: Array = draw.mesh.surface_get_arrays(s)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var heights: Array[float] = []
		for i in 6:
			var p := draw.to_global(Vector3(0,0,-1.675+i*.67))
			var hit := _ground(p)
			heights.append(draw.to_local(hit["position"]).y if not hit.is_empty() else 0.0)
		var curb := SurfaceTool.new(); curb.begin(Mesh.PRIMITIVE_TRIANGLES)
		for index in indices:
			var p := vertices[index]
			var section := clampi(roundi((p.z+1.675)/.67),0,5)
			p.y += heights[section]
			curb.set_normal(normals[index]); curb.add_vertex(p)
		curb.set_material(concrete); curb.commit(mesh)
	draw.mesh = mesh

func _build_moss() -> void:
	var perches: Dictionary = _host._motion._perches if is_instance_valid(_host.get("_motion")) else _host._perch_setup.get_perches()
	if not perches.has("trunk"): return
	var perch: Transform3D = perches["trunk"]
	_moss_center = perch.origin
	_moss_normal = perch.basis.y.normalized()
	var horizontal := Vector3.UP.cross(_moss_normal).normalized()
	var mesh: Mesh = (_library.find_child("MossPatch",true,false) as MeshInstance3D).mesh
	var rng := RandomNumberGenerator.new(); rng.seed = 420113
	for i in 64:
		# 生体の中心は空け、左右と下に苔。くぼみは既存樹皮の上へ暗い細片で足す。
		var cluster: Vector2 = [Vector2(-.12,-.11),Vector2(-.13,.08),Vector2(.13,-.10),Vector2(.12,.08)][i%4]
		var x := cluster.x + rng.randf_range(-.045,.045)
		var y := cluster.y + rng.randf_range(-.055,.055)
		if absf(x) < .055 and absf(y) < .055: continue
		var p := _moss_center + horizontal*x + Vector3.UP*y
		var hit: Dictionary = _host._perch_setup._ray(p + _moss_normal*.22,p - _moss_normal*.30)
		if hit.is_empty() or _host._perch_setup._hit_mesh_name(hit) != "TreeWoodGame": continue
		var normal: Vector3 = hit["normal"]
		var forward := Vector3.UP - normal*Vector3.UP.dot(normal)
		var draw := MeshInstance3D.new(); draw.name = "Moss_%02d" % i; draw.mesh = mesh
		_groups["moss"].add_child(draw)
		draw.basis = Basis.looking_at(forward.normalized(),normal).rotated(normal,rng.randf_range(0,TAU)).scaled(Vector3(.62,1,1.15)*rng.randf_range(.45,1.10))
		draw.position = hit["position"] + normal*.0015
		draw.visibility_range_end = 4.5; draw.visibility_range_end_margin = .6
		draw.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var moss := StandardMaterial3D.new(); moss.albedo_color = Color(.065,.10,.022).lerp(Color(.13,.17,.045),rng.randf()); moss.roughness = 1; moss.cull_mode = BaseMaterial3D.CULL_DISABLED
		draw.material_override = moss
		if i % 7 == 0:
			var dark := StandardMaterial3D.new(); dark.albedo_color = Color(.055,.04,.022); dark.roughness = 1; dark.cull_mode = BaseMaterial3D.CULL_DISABLED
			draw.material_override = dark; draw.scale *= Vector3(.25,1,1.25)
		_placements.append({"asset":"MossPatch","group":"moss","point":draw.position})
	var eye := _moss_center + _moss_normal*.53 + Vector3.UP*.06
	_cameras["expansion_moss"] = {"position":[eye.x,eye.y,eye.z],"target":[_moss_center.x,_moss_center.y,_moss_center.z],"fov_deg":43}

func _surface_patch(center: Vector3, radius: Vector2, material: Material, name_value: String) -> bool:
	var hit := _ground(center)
	if hit.is_empty(): return false
	var points: Array[Vector3] = []
	points.append((hit["position"] as Vector3) + Vector3.UP*.004)
	for i in 16:
		var a := TAU*i/16
		var wobble := .91+.09*sin(float(i)*5.3)
		var edge := _ground(center+Vector3(cos(a)*radius.x,0,sin(a)*radius.y)*wobble)
		if edge.is_empty(): return false
		points.append((edge["position"] as Vector3) + Vector3.UP*.004)
	var surface := SurfaceTool.new(); surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 16:
		# Godot の時計回りの三角形に合わせ、法線を上へ向ける。
		for index in [0,i+1,(i+1)%16+1]:
			surface.set_uv(Vector2(points[index].x-center.x,points[index].z-center.z))
			surface.add_vertex(points[index])
	surface.generate_normals()
	var draw := MeshInstance3D.new(); draw.name = name_value; draw.mesh = surface.commit(); draw.material_override = material; draw.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_groups["rain"].add_child(draw)
	_placements.append({"asset":name_value,"group":"rain","point":points[0]})
	return true

func _build_rain() -> void:
	var wet := StandardMaterial3D.new(); wet.albedo_color = Color(.12,.105,.07,.48); wet.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; wet.roughness = .23; wet.cull_mode = BaseMaterial3D.CULL_DISABLED
	for point: Vector3 in [Vector3(-.3,0,2.0),Vector3(.8,0,2.7),Vector3(-1.6,0,3.3),Vector3(1.8,0,1.6)]:
		_surface_patch(point,Vector2(.70,.36),wet,"WetSoil")
	var shader := Shader.new()
	shader.code = "shader_type spatial; render_mode cull_disabled; uniform float clock=0.0; void fragment(){ float wave=sin(length(UV)*80.0-clock*2.5); ALBEDO=vec3(0.16,0.21,0.22)+wave*0.009; ROUGHNESS=0.12; METALLIC=0.12; ALPHA=0.75; }"
	_rain_material = ShaderMaterial.new(); _rain_material.shader = shader
	for point: Vector3 in [Vector3(.6,0,1.9),Vector3(-.9,0,2.7),Vector3(1.6,0,2.5)]:
		_surface_patch(point,Vector2(.24,.14),_rain_material,"ShallowPuddle")
	var drop_mesh := SphereMesh.new(); drop_mesh.radius = .0013; drop_mesh.height = .006; drop_mesh.radial_segments = 4; drop_mesh.rings = 2
	var drop_material := StandardMaterial3D.new(); drop_material.albedo_color = Color(.65,.78,.82,.7); drop_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; drop_material.roughness = .1
	for i in 6:
		var start := Vector3(-.7+i*.31,.55,2.6+sin(i)*.35)
		var hit := _ground(start)
		if hit.is_empty(): continue
		var draw := MeshInstance3D.new(); draw.name = "LastDrop_%d" % i; draw.mesh = drop_mesh; draw.material_override = drop_material; draw.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_groups["rain"].add_child(draw)
		_drop_starts.append((hit["position"] as Vector3)+Vector3.UP*.55); _drops.append(draw)

func _process(delta: float) -> void:
	if _configured and variant in ["residential","park"]: _mask_road_grass()
	if not _configured or variant != "rain" or bool(_host.get("_paused")): return
	_clock += delta
	_rain_material.set_shader_parameter("clock",_clock)
	for i in _drops.size():
		var t := fmod(_clock+float(i)*.43,3.2)
		_drops[i].visible = t < .75
		_drops[i].position = _drop_starts[i]-Vector3.UP*.52*pow(minf(t/.75,1.0),2)

func set_variant(id: String) -> bool:
	if id not in VARIANTS: return false
	if variant in ["residential","park"] and id != variant: _restore_road_grass()
	variant = id
	for key: String in _groups: _groups[key].visible = key == id
	if id in ["residential","park"]: _mask_road_grass()
	return true

func _grass_draws(node: Node, result: Array[MultiMeshInstance3D]) -> void:
	if node is MultiMeshInstance3D and (node.has_meta("species") or str(node.name).begins_with("GrassChunk") or str(node.name).begins_with("Flowers_")):
		result.append(node)
	for child in node.get_children(): _grass_draws(child,result)

func _mask_road_grass() -> void:
	if not is_instance_valid(_road): return
	# rebuild() が作り直した草も次のフレームで処理。元の MultiMesh 資源へは書き込まない。
	for i in range(_grass_masks.size()-1,-1,-1):
		var entry: Dictionary = _grass_masks[i]
		if not is_instance_valid(entry["node"]) or entry["node"].multimesh != entry["masked"]:
			_masked_count -= int(entry["count"]); _grass_masks.remove_at(i)
	var draws: Array[MultiMeshInstance3D] = []
	_grass_draws(_host,draws)
	for draw in draws:
		if draw.multimesh == null: continue
		var known := false
		for entry: Dictionary in _grass_masks:
			if entry["node"] == draw: known = true; break
		if known: continue
		var original := draw.multimesh
		var indices: Array[int] = []
		for i in original.instance_count:
			var world_point := draw.to_global(_source_transform(draw,original,i).origin)
			var point := _road.to_local(world_point) if variant == "residential" else _bench.to_local(world_point)
			# 路肩・座面下と、風で草が寝る分だけ余裕を取る。
			var inside := point.x > -2.52 and point.x < .39 and absf(point.z) < 2.30 if variant == "residential" else absf(point.x) < .98 and absf(point.z) < .48
			if inside and absf(point.y) < .8: indices.append(i)
		if indices.is_empty():
			_grass_masks.append({"node":draw,"original":original,"masked":original,"count":0})
			continue
		var masked := _copy_multimesh(draw,original)
		for i in indices:
			var transform := _source_transform(draw,original,i)
			transform.basis = Basis(Vector3.ZERO,Vector3.ZERO,Vector3.ZERO)
			masked.set_instance_transform(i,transform)
		draw.multimesh = masked
		_grass_masks.append({"node":draw,"original":original,"masked":masked,"count":indices.size(),"indices":indices})
		_masked_count += indices.size()

func _source_transform(draw: MultiMeshInstance3D, mm: MultiMesh, index: int) -> Transform3D:
	# dummy描画ではgetterがidentityを返す。既存の草が保持するCPU配置を点検に使う。
	var transforms: Array = draw.get_meta("source_transforms",[])
	if transforms.size() == mm.instance_count: return transforms[index]
	# 花はfield側に配置を保持。renderer readbackの初回フレームにも依存しない。
	var flowers: Node = _host.get("_flowers")
	if is_instance_valid(flowers):
		for kind: String in flowers.KINDS:
			if flowers._instances[kind] == draw:
				var positions: Array = flowers.positions(kind)
				if positions.size() == mm.instance_count: return positions[index]
	return mm.get_instance_transform(index)

func _copy_multimesh(draw: MultiMeshInstance3D, source: MultiMesh) -> MultiMesh:
	var result := MultiMesh.new()
	result.transform_format = source.transform_format
	result.use_colors = source.use_colors; result.use_custom_data = source.use_custom_data
	result.mesh = source.mesh; result.instance_count = source.instance_count
	result.custom_aabb = source.custom_aabb; result.visible_instance_count = source.visible_instance_count
	for i in source.instance_count:
		result.set_instance_transform(i,_source_transform(draw,source,i))
		if source.use_colors: result.set_instance_color(i,source.get_instance_color(i))
		if source.use_custom_data: result.set_instance_custom_data(i,source.get_instance_custom_data(i))
	return result

func _restore_road_grass() -> void:
	for entry: Dictionary in _grass_masks:
		if is_instance_valid(entry["node"]) and entry["node"].multimesh == entry["masked"]:
			# マスク中に時期のUIが花のmeshやLODの送出数を変えた場合は、その選択も維持する。
			entry["original"].mesh = entry["masked"].mesh
			entry["original"].visible_instance_count = entry["masked"].visible_instance_count
			entry["node"].multimesh = entry["original"]
	_grass_masks.clear(); _masked_count = 0

func _exit_tree() -> void:
	_restore_road_grass()

func cameras() -> Dictionary:
	return _cameras.duplicate(true)

func get_stats() -> Dictionary:
	var counts := {}
	for key: String in _groups: counts[key] = _groups[key].get_child_count()
	return {"variant":variant,"counts":counts,"placements":_placements.size(),"clock":_clock,"collisions_added":0,"original_materials_changed":false,"grass_hidden_at_road":_masked_count if variant == "residential" else 0,"grass_hidden_under_bench":_masked_count if variant == "park" else 0,"provenance":"authored","configured":_configured}
