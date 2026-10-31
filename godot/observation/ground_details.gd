extends Node3D
## 小物は描画だけ。足場・カメラの衝突形状は増やさない。
const ASSETS = preload("res://models/environment/details/meadow_details_v001.glb")
var placements: Array[Dictionary] = []
var seed_value := 27031

func configure(world: Node3D) -> bool:
	if not placements.is_empty(): return false
	var library := ASSETS.instantiate()
	var rng := RandomNumberGenerator.new(); rng.seed=seed_value
	var clusters := [Vector2(-1.85,-1.55),Vector2(-4.7,-2.3),Vector2(-.15,1.05),Vector2(-1.65,.8),Vector2(1.0,2.1),Vector2(-4.9,-5.4)]
	for asset in ["DryLeaf_A","DryLeaf_B","Twig_A","Twig_B","Pebble_A","Pebble_B"]:
		var source := library.find_child(asset,true,false) as MeshInstance3D
		if source==null: library.free(); return false
		var transforms: Array[Transform3D]=[]
		var count:=24 if asset.begins_with("DryLeaf") else 10
		for i in count:
			var center: Vector2=clusters[(i+asset.length())%clusters.size()]
			var p:=Vector3(center.x+rng.randf_range(-.42,.42),0,center.y+rng.randf_range(-.32,.32))
			# 地面の生体足場と切り株の直近は空ける。
			if Vector2(p.x,p.z).distance_to(Vector2(0,.8))<.26 or Vector2(p.x,p.z).distance_to(Vector2(-.85,.32))<.35: continue
			var hit: Dictionary=world._perch_setup._ray(p+Vector3.UP*3,p+Vector3.DOWN*2)
			if hit.is_empty() or not world._perch_setup._hit_mesh_name(hit).to_lower().contains("meadowground"): continue
			var normal: Vector3=hit["normal"]
			var forward:=Vector3.FORWARD-normal*normal.dot(Vector3.FORWARD)
			var basis:=Basis.looking_at(forward.normalized(),normal).rotated(normal,rng.randf_range(0,TAU))
			var size:=rng.randf_range(.72,1.2)
			var t:=Transform3D(basis.scaled(Vector3.ONE*size),hit["position"]+normal*.001)
			transforms.append(t); placements.append({"asset":asset,"transform":t,"point":hit["position"]})
		var mm:=MultiMesh.new(); mm.transform_format=MultiMesh.TRANSFORM_3D; mm.mesh=source.mesh; mm.instance_count=transforms.size()
		for i in transforms.size(): mm.set_instance_transform(i,transforms[i])
		var draw:=MultiMeshInstance3D.new(); draw.name=asset; draw.multimesh=mm; add_child(draw)
	library.free()
	return not placements.is_empty()

func get_stats() -> Dictionary:
	var triangles:=0
	for child in get_children():
		var mm: MultiMesh=child.multimesh
		var per_mesh:=0
		for i in mm.mesh.get_surface_count():
			var indices: int=mm.mesh.surface_get_array_index_len(i)
			per_mesh+=(indices if indices>0 else mm.mesh.surface_get_array_len(i))/3
		triangles+=per_mesh*mm.instance_count
	return {"instances":placements.size(),"batches":get_child_count(),"triangles":triangles,"seed":seed_value,"collisions_added":0,"enabled":visible}
