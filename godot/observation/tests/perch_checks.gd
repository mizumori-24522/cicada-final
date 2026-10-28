extends SceneTree
var helper: Node
var scene: Node3D
func _init():
 # assert失敗でテスト関数だけが止まった場合も、CIを待たせず失敗終了する。
 create_timer(5.0).timeout.connect(func():
  push_error("PERCH_CHECK_TIMEOUT")
  quit(1))
 _run.call_deferred()
func _mesh(parent:Node3D,name:String,shape:Mesh,pos:Vector3):
 var mesh=MeshInstance3D.new();mesh.name=name;mesh.mesh=shape;mesh.position=pos;parent.add_child(mesh)
func _run():
 scene=Node3D.new();root.add_child(scene)
 var base=Node3D.new();base.name='EnvironmentInstance';scene.add_child(base)
 var tree=Node3D.new();tree.name='TreeGame';scene.add_child(tree)
 var ground=PlaneMesh.new();ground.size=Vector2(36,36);_mesh(base,'MeadowGround',ground,Vector3.ZERO)
 var stump=CylinderMesh.new();stump.top_radius=.3;stump.bottom_radius=.3;stump.height=.35;_mesh(base,'Cicada perch _ small old stump_mesh',stump,Vector3(-.85,.175,.32))
 var wood=BoxMesh.new();wood.size=Vector3(2,5,2);_mesh(tree,'TreeWoodGame',wood,Vector3(-3,2.5,-4))
 helper=load('res://observation/perch_setup.gd').new();scene.add_child(helper)
 var ok=await helper.configure(scene,Transform3D(Basis.IDENTITY,Vector3(-.85,.3663,.32)))
 var p=helper.get_perches();assert(ok);assert(p.size()==3);assert(p['ground'].basis.y.dot(Vector3.UP)>.99);assert((-p['trunk'].basis.z).dot(Vector3.UP)>.99)
 assert(p['trunk'].origin.z>-3.0);assert(p['trunk'].basis.y.dot(Vector3.BACK)>.99)
 var counts=helper.get_info()['collision_count'];assert(counts==3)
 ok=await helper.configure(scene,Transform3D(Basis.IDENTITY,Vector3(-.85,.3663,.32)))
 assert(ok);assert(helper.get_info()['collision_count']==3)
 var bodies=scene.find_children('*','StaticBody3D',true,false);assert(bodies.size()==3)
 var eye=helper.constrain_camera(Vector3(0,-2,0),Vector3.ZERO);assert(eye.y>.05)
 var wall_block=helper.constrain_camera(Vector3(-3,1.3,-5),Vector3(-3,1.3,-4),Vector3(-3,1.3,0))
 assert(wall_block.z>-2.99 and wall_block.z<0)
 var clear_eye=Vector3(2.5,1.3,-4)
 var clear=helper.constrain_camera(clear_eye,Vector3(-3,1.3,-4),Vector3(2,1.3,-4))
 assert(clear.distance_to(clear_eye)<.00001)
 var floor_block=helper.constrain_camera(Vector3(4,-1,4),Vector3.ZERO,Vector3(4,1,4))
 assert(floor_block.y>=.019)
 var escape_eye=Vector3(-3,1.3,0)
 var escape=helper.constrain_camera(escape_eye,Vector3.ZERO,Vector3(-3,1.3,-3))
 assert(escape.distance_to(escape_eye)<.00001)
 print('PERCH_FIXTURE_OK ',JSON.stringify({'setup':helper.get_info(),'wall_stop':[wall_block.x,wall_block.y,wall_block.z],'floor_stop':[floor_block.x,floor_block.y,floor_block.z]}))
 quit()
