"""第42〜45段階の自作小物。単位m、Godot上向きYの座標で記述する。"""
import bpy, json, math, sys
from pathlib import Path
from mathutils import Vector

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / 'godot/observation/expansion/assets'
BLEND = ROOT / 'blender/environment/Environment_Additions_v001.blend'
OUT.mkdir(parents=True, exist_ok=True)
if BLEND.exists(): raise RuntimeError('既存版を上書きしません')
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.unit_settings.system = 'METRIC'
mats = []
for name, color in [('Wood honey',(.29,.16,.065)), ('Wood light',(.40,.24,.10)), ('Iron',(.075,.095,.085)), ('Curb concrete',(.42,.43,.39)), ('Asphalt',(.105,.12,.12)), ('Moss olive',(.105,.19,.045)), ('Moss light',(.19,.29,.07))]:
    m = bpy.data.materials.new(name); m.diffuse_color = (*color,1); m.use_nodes = True
    bsdf = next(n for n in m.node_tree.nodes if n.type=='BSDF_PRINCIPLED')
    bsdf.inputs['Base Color'].default_value = (*color,1); bsdf.inputs['Roughness'].default_value = .86
    mats.append(m)
assets=[]
def box(name, loc, dims, mi, parts):
    bpy.ops.mesh.primitive_cube_add(size=1, location=(loc[0],-loc[2],loc[1]))
    ob=bpy.context.object;ob.name=name;ob.scale=(dims[0],dims[2],dims[1]);bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    ob.data.materials.append(mats[mi]);parts.append(ob)
def finish(name, parts):
    bpy.ops.object.select_all(action='DESELECT')
    for ob in parts:ob.select_set(True)
    bpy.context.view_layer.objects.active=parts[0];bpy.ops.object.join()
    ob=bpy.context.object;ob.name=name;scene.cursor.location=(0,0,0);bpy.ops.object.origin_set(type='ORIGIN_CURSOR')
    assets.append(ob);return ob
p=[]
for z in [-.18,-.06,.06,.18]:box('Seat',(0,.46,z),(1.6,.055,.10),0,p)
for y in [.68,.83,.98]:box('Back',(0,y,.23),(1.6,.10,.045),1,p)
for x in [-.62,.62]:
    for z in [-.17,.19]:box('Leg',(x,.22,z),(.055,.44,.055),2,p)
    box('Brace',(x,.40,0),(.06,.06,.51),2,p)
    box('Back support',(x,.72,.27),(.05,.62,.055),2,p)
finish('ParkBench',p)
p=[]
for x in [-1,0,1]:box('Post',(x,.38,0),(.09,.76,.09),0,p)
for y in [.29,.61]:box('Rail',(0,y,0),(2.1,.085,.065),1,p)
finish('LowFence',p)
p=[]
for i in range(6):box('Curb',(0,.075,i*.67-1.675),(.18,.15,.65),3,p)
box('Pavement',(-1.16,.005,0),(2.12,.04,4.0),4,p)
finish('ResidentialEdge',p)
# 局所座標Y上の、薄い不規則な苔片。Godotで幹の法線へ合わせる。
verts=[(0,0.001,0)];count=9
for i in range(count):
    a=math.tau*i/count;r=.020*(.75+.24*math.sin(i*7.1))
    verts.append((math.cos(a)*r,0,math.sin(a)*r))
faces=[(0,(i+1)%count+1,i+1) for i in range(count)]
me=bpy.data.meshes.new('MossPatch');me.from_pydata([(x,-z,y) for x,y,z in verts],[],faces);me.update()
ob=bpy.data.objects.new('MossPatch',me);scene.collection.objects.link(ob)
for m in mats[5:]:me.materials.append(m)
for i,face in enumerate(me.polygons):face.material_index=i%2
assets.append(ob)
bpy.ops.object.select_all(action='DESELECT')
for ob in assets:ob.select_set(True)
bpy.context.view_layer.objects.active=assets[0]
bpy.ops.export_scene.gltf(filepath=str(OUT/'environment_additions_v001.glb'),export_format='GLB',use_selection=True,export_yup=True,export_animations=False)
report={'version':1,'provenance':'自作の手続き型メッシュと単色材質。写真・ダウンロード素材なし。','unit':'m','assets':{}}
for ob in assets:
    ob.data.calc_loop_triangles();report['assets'][ob.name]={'triangles':len(ob.data.loop_triangles),'dimensions_blender':list(ob.dimensions)}
(OUT/'manifest_v001.json').write_text(json.dumps(report,ensure_ascii=False,indent=2)+'\n')
# 元の原型を保持し、見本だけ配置する。
for ob in assets:ob.hide_render=True;ob.hide_set(True)
for source,loc,scale in [(assets[0],(-1.1,0,0),1),(assets[1],(1.2,.7,0),1),(assets[2],(1.5,-1.8,0),.65),(assets[3],(-.7,-.9,.02),12)]:
    ob=source.copy();ob.data=source.data;scene.collection.objects.link(ob);ob.name='Preview_'+source.name;ob.hide_render=False;ob.hide_set(False);ob.location=loc;ob.scale=(scale,)*3
bpy.ops.mesh.primitive_plane_add(size=200);bpy.context.object.data.materials.append(mats[3]);bpy.context.object.name='Preview floor'
light=bpy.data.lights.new('Softbox','AREA');light.energy=400;light.size=5
ob=bpy.data.objects.new('Softbox',light);scene.collection.objects.link(ob);ob.location=(1,-2,6)
world=bpy.data.worlds.new('World');world.use_nodes=True
background=world.node_tree.nodes.new('ShaderNodeBackground');background.inputs[0].default_value=(.22,.28,.32,1);background.inputs[1].default_value=.6
world_output=world.node_tree.nodes.new('ShaderNodeOutputWorld');world.node_tree.links.new(background.outputs[0],world_output.inputs['Surface']);scene.world=world
camera=bpy.data.cameras.new('MaterialsCamera');cam=bpy.data.objects.new('MaterialsCamera',camera);scene.collection.objects.link(cam);cam.location=(5,-7,6);cam.rotation_euler=(Vector((.25,-.5,.2))-cam.location).to_track_quat('-Z','Y').to_euler();camera.type='ORTHO';camera.ortho_scale=6;scene.camera=cam
scene.render.engine='CYCLES';scene.cycles.samples=16;scene.render.resolution_x=1200;scene.render.resolution_y=900;scene.render.resolution_percentage=100
bpy.ops.wm.save_as_mainfile(filepath=str(BLEND))
scene.render.filepath=str(OUT/'blender_preview_v001.png');bpy.ops.render.render(write_still=True)
print('EXPANSION_ASSETS '+json.dumps(report),flush=True)
