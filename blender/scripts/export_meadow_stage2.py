"""原草原を読み取り、地面・木の比較版をv002へ書き出す。既存版への上書きを拒否。"""
import argparse,sys,json,math,hashlib,time
from pathlib import Path
import bpy
from mathutils import Vector
p=argparse.ArgumentParser();p.add_argument('--source',type=Path,required=True);p.add_argument('--render',action='store_true');a=p.parse_args(sys.argv[sys.argv.index('--')+1:])
ROOT=Path(__file__).resolve().parents[2]; OUT=ROOT/'godot/models/environment'; CHECK=ROOT/'docs/development/checks/stage2_blender'; BLEND=ROOT/'blender/environment/Meadow_Observation_v002.blend';OUT.mkdir(parents=True,exist_ok=True);CHECK.mkdir(parents=True,exist_ok=True)
if BLEND.exists():raise RuntimeError('既存blendを上書きしません。次の版を指定するスクリプトへ更新してください。')
sha=hashlib.sha256(a.source.read_bytes()).hexdigest();bpy.ops.wm.open_mainfile(filepath=str(a.source));S=bpy.context.scene;S.frame_set(0);bpy.context.view_layer.update()
source_objects=list(S.objects);anchor=bpy.data.objects['Aburazemi'].matrix_world.translation.copy();yaw=bpy.data.objects['Aburazemi'].rotation_euler.z
cols={}
for n in ['Export_Meadow_Base','Export_Tree_Reference','Export_Tree_Game']:
 c=bpy.data.collections.new(n);S.collection.children.link(c);cols[n]=c
base=cols['Export_Meadow_Base'];ref=cols['Export_Tree_Reference'];game=cols['Export_Tree_Game']
def take(o,col):
 for c in list(o.users_collection):c.objects.unlink(o)
 col.objects.link(o)
def dup(o,name,col):
 q=o.copy();q.data=o.data.copy();q.name=name;q.parent=None;q.matrix_world=o.matrix_world.copy();col.objects.link(q);return q
# sourceの変換を保持して木を参照コレクションへ移す。
tree=[o for o in source_objects if o.type=='MESH' and o.name.startswith('Kusunoki /')]
for o in tree:
 mw=o.matrix_world.copy();o.parent=None;o.matrix_world=mw;take(o,ref)
base_objects=[o for o in source_objects if o.type in ['MESH','CURVE'] and (o.name=='Ground / 36m meadow' or o.name.startswith(('Cicada perch','Stump /','Trail pebble','Wildflower','Distant meadow rise')))]
# 遠景は地面境界外にも広がるが、原本の景観を含む独立部品として残す。
for o in base_objects:take(o,base)
for o in list(base.objects):
 if o.type=='CURVE' or len(o.modifiers):
  mesh=bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get()));q=bpy.data.objects.new(o.name+'_mesh',mesh);q.matrix_world=o.matrix_world.copy();base.objects.link(q);bpy.data.objects.remove(o,do_unlink=True)
# 環境から蝉・草・空・カメラを除き、あとで比較用蝉だけ別に読み込む。
for o in list(S.objects):
 if o.name not in base.objects and o.name not in ref.objects:bpy.data.objects.remove(o,do_unlink=True)
S.render.engine='CYCLES';S.cycles.device='CPU';S.cycles.samples=8

def bake_color(o,name,res):
 bpy.ops.object.select_all(action='DESELECT');o.select_set(True);bpy.context.view_layer.objects.active=o
 if not o.data.uv_layers:
  o.data.uv_layers.new(name='BakeUV')
  bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT');bpy.ops.uv.smart_project(angle_limit=math.radians(66),island_margin=.003);bpy.ops.object.mode_set(mode='OBJECT')
 image=bpy.data.images.new(name,width=res,height=res)
 for mat in o.data.materials:
  mat.use_nodes=True;node=mat.node_tree.nodes.new('ShaderNodeTexImage');node.image=image;mat.node_tree.nodes.active=node
 bpy.ops.object.bake(type='DIFFUSE',pass_filter={'COLOR'},use_clear=True,margin=4)
 image.filepath_raw=str(OUT/(name+'.png'));image.file_format='PNG';image.save();image.pack()
 for mat in o.data.materials:
  node=next(n for n in reversed(list(mat.node_tree.nodes)) if n.type=='TEX_IMAGE' and n.image==image);principled=next(n for n in mat.node_tree.nodes if n.type=='BSDF_PRINCIPLED');mat.node_tree.links.new(node.outputs['Color'],principled.inputs['Base Color'])
  for link in list(principled.inputs['Normal'].links):mat.node_tree.links.remove(link)
 return image

ground=next(o for o in base.objects if o.name.startswith('Ground /'));ground.name='MeadowGround'
uv=ground.data.uv_layers.new(name='GroundUV')
for loop in ground.data.loops:
 v=ground.data.vertices[loop.vertex_index].co;uv.data[loop.index].uv=((v.x+18)/36,(v.y+16)/36)
print('BAKE_GROUND',flush=True);bake_color(ground,'meadow_ground_color_v002',2048)
wood=next(o for o in ref.objects if 'fused trunk' in o.name)
# 幹の色のみ1024pxへベイク。細枝は単純色近似の別材質を使う。
original_bark=wood.data.materials[0];wood.data.materials[0]=original_bark.copy();wood.data.materials[0].name='Baked_Bark_v002'
print('BAKE_BARK',len(wood.data.polygons),flush=True);bake_color(wood,'kusunoki_bark_color_v002',1024)

def simple(name,color,rough=.9):
 m=bpy.data.materials.new(name);m.use_nodes=True;n=next(n for n in m.node_tree.nodes if n.type=='BSDF_PRINCIPLED');n.inputs['Base Color'].default_value=color;n.inputs['Roughness'].default_value=rough;m.diffuse_color=color;m.use_backface_culling=False;return m
branch_mat=simple('Tree_branch_brown_v002',(.14,.11,.075,1))
leaf=next(o for o in ref.objects if 'individual folded leaves' in o.name)
leaf_mats=[]
for i,m in enumerate(list(leaf.data.materials)):
 n=next(n for n in m.node_tree.nodes if n.type=='BSDF_PRINCIPLED');leaf_mats.append(simple('Tree_leaf_%s_v002'%i,tuple(n.inputs['Base Color'].default_value),.7))
leaf.data.materials.clear()
for m in leaf_mats:leaf.data.materials.append(m)
for o in ref.objects:
 if o!=wood and o!=leaf:
  o.data.materials.clear();o.data.materials.append(branch_mat)
# 同じ葉色・同じ輪郭のまま比較する軽量版。葉先や枝位置は変更しない。
for o in list(ref.objects):
 if 'fine connected leaf sprays' in o.name or 'shallow physical bark flakes' in o.name:continue
 if o==leaf:
  vs=[];fs=[];mis=[]
  for k in range(0,len(o.data.vertices)//7,2):
   start=len(vs);vs.extend(tuple(o.data.vertices[k*7+j].co) for j in range(6))
   fs.extend([(start,start+1,start+2),(start,start+2,start+3),(start,start+3,start+4),(start,start+4,start+5)])
   mis.extend([o.data.polygons[k*6].material_index]*4)
  mesh=bpy.data.meshes.new('Game_flat_leaves_v002');mesh.from_pydata(vs,[],fs);mesh.update()
  q=bpy.data.objects.new('TreeLeavesGame',mesh);q.matrix_world=o.matrix_world.copy();game.objects.link(q)
  for m in leaf_mats:mesh.materials.append(m)
  for p,mi in zip(mesh.polygons,mis):p.material_index=mi
 else:
  q=dup(o,'TreeWoodGame' if o==wood else 'TreeBranchesGame',game)
  if o==wood:
   mod=q.modifiers.new('Game_mesh_reduction','DECIMATE');mod.ratio=.55;bpy.context.view_layer.objects.active=q;bpy.ops.object.modifier_apply(modifier=mod.name)

def coords(v):return [round(v[0],7),round(v[2],7),round(-v[1],7)]
def bounds(objects):
 pts=[Vector(coords(o.matrix_world@Vector(c))) for o in objects if o.type=='MESH' for c in o.bound_box];lo=Vector([min(p[i] for p in pts) for i in range(3)]);hi=Vector([max(p[i] for p in pts) for i in range(3)]);return {'position':list(lo),'size':list(hi-lo)}
def metrics(objects):
 meshes=[o for o in objects if o.type=='MESH']
 for o in meshes:o.data.calc_loop_triangles()
 return {'faces':sum(len(o.data.polygons) for o in meshes),'triangles':sum(len(o.data.loop_triangles) for o in meshes),'vertices':sum(len(o.data.vertices) for o in meshes),'objects':len(objects),'bounds':bounds(objects)}
def export(col,name):
 bpy.ops.object.select_all(action='DESELECT')
 for o in col.objects:o.select_set(True)
 bpy.context.view_layer.objects.active=next(iter(col.objects))
 bpy.ops.export_scene.gltf(filepath=str(OUT/name),export_format='GLB',use_selection=True,export_animations=False,export_cameras=False,export_lights=False)
 print('EXPORTED',name,(OUT/name).stat().st_size,flush=True)
export(base,'meadow_base_v002.glb');export(ref,'tree_reference_v002.glb');export(game,'tree_game_v002.glb')
cameras={
 'overview':{'position':coords((17,-24,16)),'target':coords((-2,3,7.5)),'fov_deg':40},
 'closeup':{'position':coords((-.64,-.58,anchor.z+.17)),'target':coords(anchor+Vector((0,0,.005))),'fov_deg':35},
 'upward':{'position':coords((-2.9,1.55,.691)),'target':coords((-3,4.1,6.3)),'fov_deg':75}}
manifest=json.loads((OUT/'observation_manifest_v001.json').read_text());manifest.update(version='v002',scope='36m草原＋切り株・小物＋大木（原型／軽量比較）。草はGodot側MultiMesh。',source_sha256=sha,cameras=cameras,environment={'expected_bounds':bounds(list(base.objects))},tree_bounds={'reference':bounds(list(ref.objects)),'game':bounds(list(game.objects))},tree_metrics={'reference':metrics(list(ref.objects)),'game':metrics(list(game.objects))},known_limitations=['細枝は単純色近似','葉の透過・SSSは未移植、両面不透明色','樹皮の凹凸は色ベイクのみ','軽量版は葉半数・平面4tri、細い葉柄・樹皮片を省略'])
manifest['environment_meshes']=[{'name':o.name,'vertices':len(o.data.vertices),'faces':len(o.data.polygons)} for o in base.objects if o.type=='MESH']
manifest['cicada']['anchor']=coords(anchor);manifest['cicada']['yaw_rad']=yaw
(OUT/'meadow_manifest_v002.json').write_text(json.dumps(manifest,ensure_ascii=False,indent=2))
report={'source':str(a.source),'source_sha256':sha,'base':metrics(list(base.objects)),'reference':metrics(list(ref.objects)),'game':metrics(list(game.objects)),'files':{n:(OUT/n).stat().st_size for n in ['meadow_base_v002.glb','tree_reference_v002.glb','tree_game_v002.glb']},'material_notes':manifest['known_limitations']}
(ROOT/'docs/development/checks/stage2_asset_report.json').write_text(json.dumps(report,ensure_ascii=False,indent=2))
# 完成版の見た目には軽量木を表示。参照木は保存するがrender/viewportとも非表示。
for o in ref.objects:o.hide_render=True;o.hide_set(True)
with bpy.data.libraries.load(str(ROOT/'blender/Aburazemi_LowPoly_v7.blend'),link=False) as (avail,loaded):loaded.objects=[n for n in avail.objects if n in ['Aburazemi','Aburazemi_Rig','Head','Thorax','Abdomen','Operculum_L','Operculum_R','Wing_FL','Wing_FR','Wing_HL','Wing_HR'] or n.startswith(('Leg_L','Leg_R'))]
for o in loaded.objects:
 if o:S.collection.objects.link(o)
r=bpy.data.objects['Aburazemi'];r.location=anchor;r.rotation_euler.z=yaw;rig=bpy.data.objects['Aburazemi_Rig'];rig.animation_data_create();rig.animation_data.use_nla=False;rig.animation_data.action=bpy.data.actions['Idle']
if rig.animation_data.action.slots:rig.animation_data.action_slot=rig.animation_data.action.slots[0]
S.render.fps=60;S.frame_set(0)
S.world.use_nodes=True;bg=next(n for n in S.world.node_tree.nodes if n.type=='BACKGROUND')
for l in list(bg.inputs['Color'].links):S.world.node_tree.links.remove(l)
bg.inputs['Color'].default_value=(.7,.8,.9,1);bg.inputs['Strength'].default_value=.6
bpy.ops.object.light_add(type='SUN',location=(0,0,20));sun=bpy.context.object;sun.data.energy=2;sun.data.angle=.1;sun.rotation_euler=(math.radians(28),math.radians(-24),math.radians(-35))
for name,info in cameras.items():
 p=info['position'];t=info['target'];bpy.ops.object.camera_add(location=(p[0],-p[2],p[1]));cam=bpy.context.object;cam.name='Check_'+name;target=Vector((t[0],-t[2],t[1]));cam.rotation_euler=(target-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.sensor_fit='VERTICAL';cam.data.lens=cam.data.sensor_height/(2*math.tan(math.radians(info['fov_deg'])/2));cam.data.clip_start=.003;S.camera=cam
 if a.render:
  S.render.resolution_x=1200;S.render.resolution_y=750;S.render.resolution_percentage=100;S.cycles.samples=16;S.cycles.use_denoising=True;S.render.image_settings.file_format='PNG';S.render.filepath=str(CHECK/f'{name}_v002.png');bpy.ops.render.render(write_still=True)
S.camera=bpy.data.objects['Check_overview'];bpy.ops.wm.save_as_mainfile(filepath=str(BLEND))
assert hashlib.sha256(a.source.read_bytes()).hexdigest()==sha
print('STAGE2_ASSETS_OK',json.dumps(report,ensure_ascii=False),flush=True)
