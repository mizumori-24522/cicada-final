"""草原右側の小川を別版で試作。原本の高さは川の外で保持する。"""
import argparse, hashlib, json, math, random, sys
from pathlib import Path
import bpy
from mathutils import Vector, Matrix

ROOT = Path(__file__).resolve().parents[2]
SOURCE = ROOT / 'blender/environment/Meadow_Observation_v004.blend'
OUT = ROOT / 'godot/models/environment/river'
parser=argparse.ArgumentParser();parser.add_argument('--render',action='store_true');parser.add_argument('--version',default='v001')
args=parser.parse_args(sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else [])
if len(args.version)!=4 or args.version[0]!='v' or not args.version[1:].isdigit():raise ValueError('versionはv001形式にしてください')
BLEND=ROOT/f'blender/environment/River_Prototype_{args.version}.blend'
CHECK=ROOT/f'docs/development/checks/river_{args.version}'
if BLEND.exists(): raise RuntimeError('既存の版は上書きしません。次の版名へ更新してください。')
OUT.mkdir(parents=True,exist_ok=True);CHECK.mkdir(parents=True,exist_ok=True)
source_sha=hashlib.sha256(SOURCE.read_bytes()).hexdigest()
bpy.ops.wm.open_mainfile(filepath=str(SOURCE))
scene=bpy.context.scene
random.seed(731)

def smooth(a,b,v):
    t=max(0,min(1,(v-a)/(b-a)));return t*t*(3-2*t)
def center(z):return 12.8+1.1*math.sin(z*.17+.5)+.25*math.sin(z*.47)
def halfwidth(z):return .95+.13*math.sin(z*.23+.4)
def water(z):return -.20-.003*(z+20)
def original_height(x,z):return .10*math.sin(.52*x+.3)*math.cos(.44*(-z))+.055*math.sin(.9*(-z)+.3*x)
def ground_height(x,z):
    d=abs(x-center(z));h=halfwidth(z)
    if d<h:return water(z)-.25*(1-smooth(.30*h,h,d))
    return water(z)+(original_height(x,z)-water(z))*smooth(h,h+1.4,d)
def bank_mask(x,z):return 1-smooth(halfwidth(z)+.4,halfwidth(z)+1.45,abs(x-center(z)))
def vec(x,z,height):return (x,-z,height)

def material(name,color,roughness=.9):
    m=bpy.data.materials.new(name);m.diffuse_color=(*color,1);m.use_nodes=True
    bsdf=next(n for n in m.node_tree.nodes if n.type=='BSDF_PRINCIPLED')
    bsdf.inputs['Base Color'].default_value=(*color,1);bsdf.inputs['Roughness'].default_value=roughness
    return m
col=bpy.data.collections.new('River_Prototype_'+args.version);scene.collection.children.link(col)
def mesh_object(name,verts,faces,mats):
    mesh=bpy.data.meshes.new(name);mesh.from_pydata(verts,[],faces);mesh.update()
    ob=bpy.data.objects.new(name,mesh);col.objects.link(ob)
    for m in mats:mesh.materials.append(m)
    return ob

# 同じgrid/UVで川の範囲だけを下げる。元の地面は比較用に保持。
original=bpy.data.objects['MeadowGround']
ground=original.copy();ground.data=original.data.copy();ground.name='RiverGround';col.objects.link(ground)
changed=0;outside_unchanged=True
for old,new in zip(original.data.vertices,ground.data.vertices):
    x=old.co.x;z=-old.co.y;d=abs(x-center(z));h=halfwidth(z)
    if d<h+1.4:new.co.z=ground_height(x,z);changed+=1
    else:outside_unchanged &= new.co==old.co
ground.data.update()
mud=[material('River sand %d'%i,c) for i,c in enumerate([(.24,.19,.115),(.30,.255,.17),(.18,.16,.115),(.36,.30,.20)])]
ground.data.materials.clear()
preview=bpy.data.materials.new('RiverGround preview');preview.use_nodes=True
nodes=preview.node_tree.nodes;links=preview.node_tree.links
bsdf=next(n for n in nodes if n.type=='BSDF_PRINCIPLED');bsdf.inputs['Roughness'].default_value=.96
image=nodes.new('ShaderNodeTexImage');image.image=bpy.data.images.load(str(ROOT/'godot/models/environment/meadow_ground_color_v004.png'),check_existing=True);image.image.pack()
attribute=nodes.new('ShaderNodeVertexColor');attribute.layer_name='RiverBank'
mix=nodes.new('ShaderNodeMixRGB');mix.blend_type='MIX'
links.new(image.outputs['Color'],mix.inputs[1]);links.new(attribute.outputs['Color'],mix.inputs[2]);links.new(attribute.outputs['Alpha'],mix.inputs[0]);links.new(mix.outputs[0],bsdf.inputs['Base Color'])
ground.data.materials.append(preview)
colors=ground.data.color_attributes.new(name='RiverBank',type='FLOAT_COLOR',domain='CORNER')
for poly in ground.data.polygons:
    for li in poly.loop_indices:
        v=ground.data.vertices[ground.data.loops[li].vertex_index].co
        shade=.92+.08*math.sin(v.x*9.1+v.y*12.3)
        colors.data[li].color=(.29*shade,.235*shade,.15*shade,bank_mask(v.x,-v.y))

# 水面は川幅に沿う薄い帯。UVは横断方向と流下距離（m）。
verts=[];faces=[];uvs=[]
rows=145;cross=9;arc=0;last=None
for i in range(rows):
    z=-20+36*i/(rows-1);x=center(z)
    if last:arc+=math.hypot(x-last[0],z-last[1])
    last=(x,z)
    for j in range(cross):
        u=j/(cross-1);verts.append(vec(x+(2*u-1)*halfwidth(z),z,water(z)+.006));uvs.append((u,arc))
    if i:
        for j in range(cross-1):
            a=(i-1)*cross+j;b=a+1;c=i*cross+j+1;d=i*cross+j
            faces.append((a,d,c,b))
wm=material('River water preview',(.055,.20,.16),.24)
bsdf=next(n for n in wm.node_tree.nodes if n.type=='BSDF_PRINCIPLED');bsdf.inputs['Metallic'].default_value=.0
bsdf.inputs['Transmission Weight'].default_value=.28
surface=mesh_object('RiverWater',verts,faces,[wm])
uv=surface.data.uv_layers.new(name='FlowUV')
for loop in surface.data.loops:uv.data[loop.index].uv=uvs[loop.vertex_index]
for poly in surface.data.polygons:poly.use_smooth=True

# 小石は両岸と浅瀬へ偏らせる。1オブジェクトにまとめて書き出す。
stones=[]
stone_mats=[material('River stone %d'%i,c,.82) for i,c in enumerate([(.22,.24,.205),(.34,.33,.27),(.18,.20,.19),(.43,.40,.31)])]
for i in range(104):
    z=random.uniform(-19.6,15.6);side=-1 if i%2 else 1
    d=halfwidth(z)*random.uniform(.68,1.65);x=center(z)+side*d
    r=random.uniform(.065,.21);h=ground_height(x,z)
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1,radius=1,location=vec(x,z,h+r*.32))
    ob=bpy.context.object;ob.name='RiverPebble';ob.scale=(r*random.uniform(1,1.7),r*random.uniform(.8,1.4),r*.65)
    ob.rotation_euler=(random.uniform(-.2,.2),random.uniform(-.2,.2),random.uniform(0,math.tau));ob.data.materials.append(random.choice(stone_mats));stones.append(ob)
bpy.ops.object.select_all(action='DESELECT')
for ob in stones:ob.select_set(True)
bpy.context.view_layer.objects.active=stones[0];bpy.ops.object.join();rocks=bpy.context.object;rocks.name='RiverPebbles'
for c in list(rocks.users_collection):c.objects.unlink(rocks)
col.objects.link(rocks)

# 岸の小さな草群。大木と蝉の前景には入れない。
gv=[];gf=[];gmi=[]
grass_mats=[material('River bank grass %d'%i,c) for i,c in enumerate([(.10,.20,.045),(.19,.29,.075),(.27,.34,.10)])]
for i in range(190):
    z=random.uniform(-19.6,15.6);x=center(z)+(-1 if i%2 else 1)*(halfwidth(z)+random.uniform(.70,1.7));h=ground_height(x,z)
    for j in range(random.randint(3,6)):
        angle=random.uniform(0,math.tau);height=random.uniform(.14,.38);width=random.uniform(.018,.04);n=len(gv)
        dx=math.cos(angle)*width;dz=math.sin(angle)*width
        gv.extend([vec(x-dx,z-dz,h),vec(x+dx,z+dz,h),vec(x+math.sin(angle)*.07,z+math.cos(angle)*.07,h+height)])
        gf.append((n,n+1,n+2));gmi.append(random.randrange(3))
bank_grass=mesh_object('RiverBankGrass',gv,gf,grass_mats)
for p,mi in zip(bank_grass.data.polygons,gmi):p.material_index=mi

bpy.ops.object.select_all(action='DESELECT')
for ob in col.objects:ob.select_set(True)
bpy.context.view_layer.objects.active=ground
bpy.ops.export_scene.gltf(filepath=str(OUT/f'river_landscape_{args.version}.glb'),export_format='GLB',use_selection=True,export_yup=True,export_animations=False)

# Blenderで比較するための画面。原本には保存しない。
original.hide_render=True;original.hide_set(True)
ref=bpy.data.collections.get('Export_Tree_Reference')
if ref:ref.hide_render=True;ref.hide_viewport=True
for name,pos,scale,yaw in [('west',(-12,12,original_height(-12,-12)),.62,-32),('east',(9,9,original_height(9,-9)),.78,37)]:
    placement=Matrix.Translation(Vector(pos))@Matrix.Rotation(math.radians(yaw),4,'Z')@Matrix.Scale(scale,4)@Matrix.Translation(Vector((3,-4,-.0414125063)))
    for source in list(bpy.data.collections['Export_Tree_Game'].objects):
        ob=source.copy();ob.name='RiverContext_%s_%s'%(name,source.name);scene.collection.objects.link(ob);ob.matrix_world=placement@source.matrix_world

def camera(name,eye,target,lens):
    data=bpy.data.cameras.new(name);data.lens=lens;ob=bpy.data.objects.new(name,data);scene.collection.objects.link(ob)
    ob.location=vec(eye[0],eye[2],eye[1]);point=Vector(vec(target[0],target[2],target[1]));ob.rotation_euler=(point-ob.location).to_track_quat('-Z','Y').to_euler();return ob
cameras=[camera('River_Overview',(23,10,14),(5,2,-3),35),camera('River_Bank',(16.3,1.7,6),(12.8,-.1,1),35),camera('River_Along',(13.7,1.6,13),(12.5,-.1,-7),32),camera('River_Plan',(12.8,29,2),(12.8,0,0),36)]
scene.camera=cameras[0]
try:scene.render.engine='CYCLES'
except TypeError:pass
scene.cycles.samples=12;scene.render.resolution_x=1920;scene.render.resolution_y=1200;scene.render.resolution_percentage=100
for screen in bpy.data.screens:
    for area in screen.areas:
        if area.type=='VIEW_3D':
            area.spaces.active.region_3d.view_perspective='CAMERA';area.spaces.active.shading.type='MATERIAL'
bpy.ops.wm.save_as_mainfile(filepath=str(BLEND))
report={'version':'river_'+args.version,'source':str(SOURCE),'source_sha256':source_sha,'blend':str(BLEND),'glb':str(OUT/f'river_landscape_{args.version}.glb'),'length_z_m':36,'water_width_m':[1.64,2.16],'water_drop_m':.108,'central_depth_m':.25,'ground_vertices_changed':changed,'ground_outside_unchanged':outside_unchanged,'pebbles':104,'bank_grass_clumps':190,'mesh_stats':{},'samples':[],'cameras':{o.name:{'eye':[o.location.x,o.location.z,-o.location.y],'target':t} for o,t in zip(cameras,[[5,2,-3],[12.8,-.1,1],[12.5,-.1,-7],[12.8,0,0]])}}
for ob in col.objects:
    ob.data.calc_loop_triangles();report['mesh_stats'][ob.name]={'vertices':len(ob.data.vertices),'triangles':len(ob.data.loop_triangles)}
for z in [-18,-9,0,9,14]:report['samples'].append({'z':z,'center_x':center(z),'halfwidth':halfwidth(z),'water_y':water(z),'bed_y':ground_height(center(z),z)})
assert hashlib.sha256(SOURCE.read_bytes()).hexdigest()==source_sha
(OUT/f'river_manifest_{args.version}.json').write_text(json.dumps(report,ensure_ascii=False,indent=2)+'\n')
print('RIVER_ASSET_REPORT '+json.dumps(report,ensure_ascii=False),flush=True)
if args.render:
    for cam,label in zip(cameras,['overview','bank','along','plan']):
        scene.camera=cam;scene.render.filepath=str(CHECK/('blender_'+label+'.png'));bpy.ops.render.render(write_still=True)
