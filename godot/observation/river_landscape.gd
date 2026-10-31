extends Node3D
## 川の資産・地面衝突・水面・岸草を一つの部品で管理。旧版資産は変更しない。
const MEADOW=preload("res://models/environment/meadow_ground_color_v004.png")
const PROFILE=preload("res://observation/river_profile_v002.gd")
var variants: Array[Node3D]=[]
var ground_bodies: Array[StaticBody3D]=[]
var collisions: Array[CollisionShape3D]=[]
var waters: Array[ShaderMaterial]=[]
var bank_material: ShaderMaterial
var enabled:=true
var version:=1
var flow_enabled:=true
var flow_speed:=.16
var flow_time:=0.0
var _world: Node3D
var _old_ground: MeshInstance3D
var _old_shapes: Array[Node]=[]
var _floor_exclude: Array[RID]=[]
var _stage:=35

func configure(world:Node3D,stage:int) -> bool:
	_world=world;_stage=stage;process_priority=12
	_old_ground=world._environment.find_child("MeadowGround",true,false) as MeshInstance3D
	if _old_ground==null:return false
	_old_shapes=_old_ground.find_children("*","CollisionShape3D",true,false)
	for n in (2 if stage>=32 else 1):
		var revision:="v001" if n==0 else "v002"
		var asset:=load("res://models/environment/river/river_landscape_"+revision+".glb") as PackedScene
		if asset==null:return false
		var instance:=asset.instantiate() as Node3D;instance.name="River_"+revision;add_child(instance);variants.append(instance)
		var ground:=instance.find_child("RiverGround",true,false) as MeshInstance3D
		var water:=instance.find_child("RiverWater",true,false) as MeshInstance3D
		if ground==null or water==null:return false
		var material:=ShaderMaterial.new();material.shader=load("res://observation/river_ground"+("_v002" if n==1 else "")+".gdshader");material.set_shader_parameter("meadow_color",MEADOW);ground.material_override=material
		var water_material:=ShaderMaterial.new();water_material.shader=load("res://observation/river_water"+("_v002" if n==1 and stage>=33 else "")+".gdshader");water.material_override=water_material;waters.append(water_material)
		water.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var body:=StaticBody3D.new();body.name="RiverGroundCollider";body.collision_layer=2;body.collision_mask=0;ground.add_child(body);ground_bodies.append(body)
		var shape:=CollisionShape3D.new();shape.shape=ground.mesh.create_trimesh_shape();body.add_child(shape);collisions.append(shape)
		if n==1 and stage>=34:
			var bank:=instance.find_child("RiverBankGrass",true,false) as MeshInstance3D
			bank_material=ShaderMaterial.new();bank_material.shader=load("res://observation/river_bank_grass_v002.gdshader");bank.material_override=bank_material
	# 床を求めるレイから幹・切り株だけを外し、川床と元地面は残す。
	for collider in world.find_children("*","CollisionObject3D",true,false):
		if collider.get_parent()!=_old_ground and not ground_bodies.has(collider):_floor_exclude.append(collider.get_rid())
	version=1 if variants.size()>1 else 0
	set_enabled(true);return true

func set_enabled(value:bool) -> void:
	enabled=value
	if value and _world._environment_variant!="new":_world._apply_environment_variant("new")
	sync_visibility()

func set_version(value:int) -> bool:
	if value<0 or value>=variants.size():return false
	version=value;sync_visibility();return true

func sync_visibility() -> void:
	if not is_instance_valid(_old_ground):return
	_old_ground.visible=not enabled
	for shape in _old_shapes:shape.set_deferred("disabled",enabled)
	for i in variants.size():
		variants[i].visible=enabled and version==i
		collisions[i].set_deferred("disabled",not (enabled and version==i))
	_world._variant_choice.disabled=enabled;_world._ground_choice.disabled=enabled

func _process(delta:float) -> void:
	if not is_instance_valid(_world):return
	if not _world._paused and enabled and flow_enabled and is_finite(delta) and delta>0:flow_time+=delta
	for material in waters:
		material.set_shader_parameter("flow_time",flow_time);material.set_shader_parameter("flow_speed",flow_speed)
	if is_instance_valid(bank_material):
		var gust:Dictionary=_world._gust.get_stats()
		var direction:Variant=_world._grass._material.get_shader_parameter("wind_direction")
		bank_material.set_shader_parameter("wind_time",float(_world._grass.get_stats()["wind_time"]))
		bank_material.set_shader_parameter("wind_strength",float(gust["effective_strength"]))
		bank_material.set_shader_parameter("wind_direction",direction if direction is Vector2 else Vector2(.92,.39))

func floor_height(point:Vector3) -> float:
	var query:=PhysicsRayQueryParameters3D.create(Vector3(point.x,4,point.z),Vector3(point.x,-3,point.z),2,_floor_exclude)
	query.hit_back_faces=true
	var hit:=get_world_3d().direct_space_state.intersect_ray(query)
	var height:float=hit["position"].y if not hit.is_empty() else 0.0
	if contains_water(point):height=maxf(height,water_height(point.z))
	return height

func water_height(z:float) -> float:
	return PROFILE.water_height(z) if version==1 else -.20-.003*(z+20)

func contains_water(point:Vector3) -> bool:
	if not enabled or point.z < -20 or point.z >16:return false
	if version==1:
		var width:Vector2=PROFILE.widths(point.z)
		var d:=point.x-PROFILE.center(point.z)
		return d>=-width.x and d<=width.y
	return absf(point.x-(12.8+1.1*sin(point.z*.17+.5)+.25*sin(point.z*.47)))<=.95+.13*sin(point.z*.23+.4)

func get_stats() -> Dictionary:
	return {"enabled":enabled,"version":"v002" if version==1 else "v001","flow_time":flow_time,"flow_enabled":flow_enabled,"flow_speed":flow_speed,"wind_connected":is_instance_valid(bank_material),"stage":_stage,"ground_colliders":collisions.size()}
