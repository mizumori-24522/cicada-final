extends Node3D
## 少数の装飾用の落ち葉。草と共通の時計で進め、固定刻みで停止・再開を再現する。
const STEP := 1.0 / 60.0
const MAX_LEAVES := 8
const SEED_VALUE := 14029
var _world: Node3D
var _source: MeshInstance3D
var _sources: Array[Dictionary] = []
var _pool: Array[MeshInstance3D] = []
var _active: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()
var _materials: Array[StandardMaterial3D] = []
var _enabled := true
var _clock := 0.0
var _last_grass_clock := 0.0
var _accumulator := 0.0
var _next_drop := 2.5
var _spawned := 0
var _landed := 0
var _removed := 0
var _last_contact := ""
var _last_id := 0

func configure(world: Node3D, source: MeshInstance3D, source_mesh: Mesh) -> bool:
	if not is_instance_valid(world) or not is_instance_valid(source) or source_mesh==null:return false
	_world=world;_source=source;process_priority=20
	# 簡略葉は2三角形で1枚。元資源は読み取りだけにし、実際の葉の位置を間引いて使う。
	var arrays:=source_mesh.surface_get_arrays(0)
	var vertices:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var indices:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
	if indices.size()%6!=0:return false
	for offset in range(0,indices.size(),6*23):
		var centre:=Vector3.ZERO
		var box:=AABB(vertices[indices[offset]],Vector3.ZERO)
		for i in 6:
			var point:=vertices[indices[offset+i]]
			centre+=point/6.0;box=box.expand(point)
		var length:=box.size.length()
		if not centre.is_finite() or length<.05 or length>.35:continue
		_sources.append({"position":centre,"scale":clampf(length/.15,.7,1.6)})
	if _sources.is_empty():return false
	for color in [Color(.20,.24,.045),Color(.27,.23,.055),Color(.18,.25,.06)]:
		var material:=StandardMaterial3D.new()
		material.albedo_color=color;material.roughness=.95;material.metallic_specular=.18
		material.cull_mode=BaseMaterial3D.CULL_DISABLED;material.vertex_color_use_as_albedo=true
		_materials.append(material)
	var leaf_mesh:=_make_leaf()
	for i in MAX_LEAVES:
		var node:=MeshInstance3D.new();node.name="FallingLeaf_%d" % i
		node.mesh=leaf_mesh;node.hide();add_child(node);_pool.append(node)
	reset_effect()
	return true

func _make_leaf() -> ArrayMesh:
	var surface:=SurfaceTool.new();surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var points:=[Vector3(0,0,-.07),Vector3(-.028,-.003,-.025),Vector3(-.022,-.003,.027),Vector3(0,0,.07),Vector3(.022,-.003,.027),Vector3(.028,-.003,-.025)]
	for index in [0,1,5,1,2,5,2,4,5,2,3,4]:
		surface.set_color(Color(.84,.9,.7) if index in [0,3] else Color.WHITE)
		surface.add_vertex(points[index])
	surface.generate_normals();return surface.commit()

func _allowed() -> bool:
	return _enabled and is_instance_valid(_source) and _source.is_visible_in_tree()

func _process(_delta:float) -> void:
	if not is_instance_valid(_world):return
	var grass:Node=_world._grass
	var current:float=grass.get_stats()["wind_time"]
	var elapsed:=current-_last_grass_clock;_last_grass_clock=current
	visible=_allowed()
	if not visible or _world._paused or elapsed<=0:return
	var wind:Dictionary=_world._tree_wind.get_stats()
	var direction:Vector2=Vector2(wind["wind_direction"][0],wind["wind_direction"][1])
	# 復帰時に数秒分を一度に発生させない。通常は共通時計の経過差をそのまま進める。
	advance(minf(elapsed,1.0),float(wind["wind_strength"]),direction)

func set_enabled(value:bool) -> void:
	_enabled=value
	if not value:_clear_leaves()
	_next_drop=_clock+2.5
	visible=_allowed()
	if is_instance_valid(_world):_last_grass_clock=float(_world._grass.get_stats()["wind_time"])

func reset_effect() -> void:
	_clear_leaves();_rng.seed=SEED_VALUE
	_clock=0;_accumulator=0;_next_drop=2.5;_spawned=0;_landed=0;_removed=0;_last_contact="";_last_id=0
	if is_instance_valid(_world):_last_grass_clock=float(_world._grass.get_stats()["wind_time"])

func _clear_leaves() -> void:
	for node in _pool:node.hide()
	_active.clear()

func drop_one(prefer_low:bool=false) -> int:
	if not _allowed() or _active.size()>=MAX_LEAVES:return -1
	var source_index:=_rng.randi_range(0,_sources.size()-1)
	if prefer_low:
		# 観察ボタンは葉のある低い外縁から。木の中へ入らないよう手前側も優先する。
		var best:=INF
		for i in _sources.size():
			var point:Vector3=_source.to_global(_sources[i]["position"])
			var score:float=point.distance_squared_to(Vector3(-3,7.5,-.5))
			if score<best:best=score;source_index=i
	var sample:Dictionary=_sources[source_index]
	var node:MeshInstance3D
	for item in _pool:
		if not item.visible:node=item;break
	if node==null:return -1
	var start:Vector3=_source.to_global(sample["position"])
	# 発生位置を既存の枝葉の揺れと同じ時計へ合わせる（最大数cm）。
	var wind:Dictionary=_world._tree_wind.get_stats()
	var time:float=wind["wind_time"];var phase:=start.x*.45+start.z*.32
	var direction:=Vector3(float(wind["wind_direction"][0]),0,float(wind["wind_direction"][1])).normalized()
	start+=direction*.025*float(wind["wind_strength"])*(.65*sin(time*1.8+phase)+.35*sin(time*.73+phase*1.7))
	node.global_position=start;node.scale=Vector3.ONE*float(sample["scale"])
	node.rotation=Vector3(.15,_rng.randf_range(-PI,PI),.2)
	node.material_override=_materials[_rng.randi_range(0,_materials.size()-1)];node.show()
	_last_id+=1
	_active.append({"node":node,"id":_last_id,"age":0.0,"velocity":Vector3.ZERO,"phase":_rng.randf_range(0,TAU),"spin":_rng.randf_range(.45,1.0),"scale":float(sample["scale"]),"landed":false,"rest_age":0.0})
	_spawned+=1
	return _last_id

func advance(delta:float,strength:float,direction:Vector2) -> bool:
	if not is_finite(delta) or delta<0 or delta>1.0 or not is_finite(strength) or not direction.is_finite():return false
	if not _allowed():return true
	_accumulator+=delta
	while _accumulator>=STEP-1e-9:
		_accumulator=maxf(0,_accumulator-STEP);_clock+=STEP
		_step(clampf(strength,0,2),direction.normalized() if direction.length_squared()>.0001 else Vector2.ZERO)
		if _clock>=_next_drop:
			drop_one();_next_drop=_clock+_rng.randf_range(6.0,10.0)
	return true

func _step(strength:float,direction:Vector2) -> void:
	for i in range(_active.size()-1,-1,-1):
		var item:Dictionary=_active[i];var node:MeshInstance3D=item["node"]
		item["age"]+=STEP
		if item["landed"]:
			item["rest_age"]+=STEP
			var scale_factor:=1.0-smoothstep(4.0,6.0,float(item["rest_age"]))
			node.scale=Vector3.ONE*float(item["scale"])*maxf(.001,scale_factor)
			if item["rest_age"]>=6.0:_release(i)
			continue
		var age:float=item["age"];var phase:float=item["phase"]
		var target:=Vector3(direction.x,0,direction.y)*strength*.30
		target+=Vector3(-direction.y,0,direction.x)*sin(age*2.1+phase)*strength*.18
		var velocity:Vector3=item["velocity"]
		velocity.x=lerpf(velocity.x,target.x,2.0*STEP);velocity.z=lerpf(velocity.z,target.z,2.0*STEP)
		velocity.y=maxf(-.72,velocity.y-1.5*STEP)
		item["velocity"]=velocity
		var before:=node.global_position;var after:=before+velocity*STEP
		var query:=PhysicsRayQueryParameters3D.create(before+Vector3.UP*.002,after-Vector3.UP*.003,2)
		query.hit_back_faces=true
		var hit:=get_world_3d().direct_space_state.intersect_ray(query)
		if not hit.is_empty():
			var normal:Vector3=hit["normal"]
			if normal.dot(velocity)>0:normal=-normal
			var tangent:=Vector3(cos(phase),0,sin(phase));tangent-=normal*tangent.dot(normal)
			if tangent.length_squared()<.00001:tangent=normal.cross(Vector3.RIGHT)
			node.global_transform=Transform3D(Basis.looking_at(tangent.normalized(),normal).scaled(Vector3.ONE*float(item["scale"])),hit["position"]+normal*.003)
			item["landed"]=true;_landed+=1
			var collider:Node=hit["collider"];_last_contact=str(collider.get_parent().name)
		else:
			node.global_position=after
			node.rotation=Vector3(.15+.55*strength*sin(age*2.8+phase),phase+age*float(item["spin"]),.40*strength*sin(age*2.1+phase*.6))
		if age>38.0:_release(i)

func _release(index:int) -> void:
	_active[index]["node"].hide();_active.remove_at(index);_removed+=1

func focus_position(id:int) -> Variant:
	for item in _active:
		if item["id"]==id:return item["node"].global_position
	return null

func get_stats() -> Dictionary:
	return {"enabled":_enabled,"visible":visible,"active":_active.size(),"max_leaves":MAX_LEAVES,"source_points":_sources.size(),"clock":_clock,"spawned":_spawned,"landed":_landed,"removed":_removed,"last_contact":_last_contact,"interval_seconds":[6,10],"rest_seconds":6,"seed":SEED_VALUE,"persisted":false,"triangles_per_leaf":4}

func snapshot() -> Array[Dictionary]:
	var result:Array[Dictionary]=[]
	for item in _active:
		var node:MeshInstance3D=item["node"]
		result.append({"id":item["id"],"transform":node.global_transform,"age":item["age"],"landed":item["landed"],"velocity":item["velocity"]})
	return result
