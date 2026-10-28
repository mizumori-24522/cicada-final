"""草原原本から最小の環境を別名で作成する。原本・蝉v7を上書きしない。
Blender -b --python blender/scripts/export_observation_environment.py -- --source <v003.blend>
"""
import argparse
import hashlib
import json
import math
import re
import sys
from pathlib import Path
import bpy
import bmesh
from mathutils import Vector

args = argparse.ArgumentParser()
args.add_argument('--source', type=Path, required=True)
args.add_argument('--render', action='store_true')
args.add_argument('--version', default='v001', help='新しい版。既存blendへの上書きは拒否')
args = args.parse_args(sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else [])
if not re.fullmatch(r'v[0-9]{3}', args.version):
    raise ValueError('--version は v001 の形式で指定してください')
version = args.version
repo = Path(__file__).resolve().parents[2]
output = repo / 'blender/environment'
assets = repo / 'godot/models/environment'
checks = repo / 'docs/development/checks'
for folder in (output, assets, checks):
    folder.mkdir(parents=True, exist_ok=True)
source = args.source.resolve()
source_hash = hashlib.sha256(source.read_bytes()).hexdigest()
blend_path = output / f'Observation_Environment_{version}.blend'
if blend_path.exists():
    raise RuntimeError('既存の環境版は上書きしません。再制作時は版番号を変更してください。')
bpy.ops.wm.open_mainfile(filepath=str(source))
s = bpy.context.scene
source_fps = s.render.fps / s.render.fps_base
source_objects = list(s.objects)
baseline = {
    'source_name': source.name, 'source_sha256': source_hash,
    'source_fps': source_fps, 'source_frame': s.frame_current,
    'mesh_count': sum(o.type == 'MESH' for o in source_objects),
    'base_mesh_faces': sum(len(o.data.polygons) for o in source_objects if o.type == 'MESH'),
    'actions': {a.name: {'frames': list(a.frame_range), 'seconds_at_source_fps': (a.frame_range[1]-a.frame_range[0])/source_fps} for a in bpy.data.actions},
    'objects': [{'name': o.name, 'type': o.type, 'dimensions_m': list(o.dimensions)} for o in source_objects],
}
(checks/f'source_inventory_{version}.json').write_text(json.dumps(baseline, ensure_ascii=False, indent=2))
root = bpy.data.objects.get('Aburazemi')
if root is None:
    raise RuntimeError('蝉の配置用Aburazemiがありません。')
anchor_blender = root.matrix_world.translation.copy()
yaw = root.rotation_euler.z
rig = bpy.data.objects.get('Aburazemi_Rig')
required = ['Idle', 'Sing', 'Fly', 'Fall', 'OnBack', 'Final', 'Dead']
if rig is None or len(rig.data.bones) != 33 or any(bpy.data.actions.get(n) is None for n in required):
    raise RuntimeError('原本の蝉の骨／7動作が前提と異なります。')

def godot(v):
    return [round(v[0], 7), round(v[2], 7), round(-v[1], 7)]

# ゲーム用環境のみを別コレクションにする。原本内のデータを別プロセスで処理。
env = bpy.data.collections.new('Export_Observation_Environment')
s.collection.children.link(env)
keep_names = ['Ground / 36m meadow', 'Cicada perch / small old stump']
selected = [o for o in source_objects if o.name in keep_names or o.name.startswith('Stump / growth ring')]
if len(selected) != 6:
    raise RuntimeError(f'地面・切り株・年輪4本を想定、見つかった数={len(selected)}')
for o in selected:
    for coll in list(o.users_collection):
        coll.objects.unlink(o)
    env.objects.link(o)
# カーブとベベルを実形状へ。再現用の最小版で、原本には適用しない。
for o in selected:
    if o.type == 'CURVE' or len(o.modifiers):
        deps = bpy.context.evaluated_depsgraph_get()
        mesh = bpy.data.meshes.new_from_object(o.evaluated_get(deps))
        new = bpy.data.objects.new(o.name + '_mesh', mesh)
        new.matrix_world = o.matrix_world.copy()
        env.objects.link(new)
        bpy.data.objects.remove(o, do_unlink=True)
# 蝉のモデルは既存GLBを使うため、環境の書き出しに重複させない。
for o in list(s.objects):
    if o.name not in env.objects:
        bpy.data.objects.remove(o, do_unlink=True)
ground = next(o for o in env.objects if o.name.startswith('Ground /'))
ground.name = 'Ground'
stump = next(o for o in env.objects if o.name.startswith('Cicada perch'))
stump.name = 'Stump'
bm = bmesh.new(); bm.from_mesh(ground.data)
# 8m四方。既存頂点を残すので境界は格子間隔分だけ内側になる。
bmesh.ops.delete(bm, geom=[v for v in bm.verts if not (-4 <= v.co.x <= 4 and -4 <= v.co.y <= 4)], context='VERTS')
bm.to_mesh(ground.data); bm.free(); ground.data.update()
uv = ground.data.uv_layers.new(name='EnvironmentUV')
for polygon in ground.data.polygons:
    for loop in polygon.loop_indices:
        co = ground.data.vertices[ground.data.loops[loop].vertex_index].co
        uv.data[loop].uv = ((co.x+4)/8, (co.y+4)/8)

# 手続き型の小道の色を画像へ焼く。色だけをベイクし、影を焼き込まない。
material = ground.data.materials[0]
texture = bpy.data.images.new(f'MeadowGround_BaseColor_{version}', width=1024, height=1024)
node = material.node_tree.nodes.new('ShaderNodeTexImage')
node.image = texture
material.node_tree.nodes.active = node
bpy.ops.object.select_all(action='DESELECT')
ground.select_set(True); bpy.context.view_layer.objects.active = ground
s.render.engine = 'CYCLES'
s.cycles.samples = 8
s.cycles.device = 'CPU'
bpy.ops.object.bake(type='DIFFUSE', pass_filter={'COLOR'}, use_clear=True, margin=8)
texture.filepath_raw = str(assets/f'meadow_ground_basecolor_{version}.png')
texture.file_format = 'PNG'; texture.save()
principled = next(n for n in material.node_tree.nodes if n.type == 'BSDF_PRINCIPLED')
material.node_tree.links.new(node.outputs['Color'], principled.inputs['Base Color'])
for link in list(principled.inputs['Normal'].links):
    material.node_tree.links.remove(link)
# 環境のみ60fpsにする（蝉は元GLBの秒単位動作をGodotで使用）。草の揺れは含めない。
s.render.fps = 60
s.frame_set(0)
anchor = bpy.data.objects.new('CicadaAnchor', None); env.objects.link(anchor)
anchor.location = anchor_blender; anchor.rotation_euler.z = yaw
marker = bpy.data.objects.new('OneMeterMarker', None); env.objects.link(marker)
marker.location = (0,0,0); marker['length_m'] = 1.0
cameras = {
    'overview': {'position': godot((3.6,-5.4,3.1)), 'target': godot((-.65,0,.16)), 'fov_deg': 48.0},
    'closeup': {'position': godot((-.64,-.58,anchor_blender.z+.17)), 'target': godot(anchor_blender+Vector((0,0,.005))), 'fov_deg': 35.0},
}
manifest = {
    'version': version, 'source_name': source.name, 'source_sha256': source_hash,
    'units': 'metres', 'conversion': 'Blender (x,y,z) -> Godot (x,z,-y)',
    'scope': '地面8m区画・切り株・年輪。木と草は次段階。',
    'cicada': {'anchor': godot(anchor_blender), 'yaw_rad': yaw, 'expected_bones': 33,
        'expected_actions': required, 'expected_durations_seconds': {'Idle':4.0,'Sing':3.0,'Fly':.4,'Fall':1.0,'OnBack':4.0,'Final':2.0,'Dead':1.0}},
    'cameras': cameras, 'environment_meshes': [{'name':o.name, 'vertices':len(o.data.vertices), 'faces':len(o.data.polygons)} for o in env.objects if o.type=='MESH'],
    'known_limitations': ['草と大木は未導入','鳴き声なし','蝉元GLBはv7の実寸をそのまま維持','接写は色ベイク済み地面と単純材質の切り株'],
}
(assets/f'observation_manifest_{version}.json').write_text(json.dumps(manifest, ensure_ascii=False, indent=2))
bpy.ops.object.select_all(action='DESELECT')
for o in env.objects: o.select_set(True)
bpy.context.view_layer.objects.active = ground
bpy.ops.export_scene.gltf(filepath=str(assets/f'observation_environment_{version}.glb'), export_format='GLB', use_selection=True, export_animations=False, export_cameras=False, export_lights=False)

# Blender側の確認用に元モデルを読み込むが、環境GLBには含めない。
with bpy.data.libraries.load(str(repo/'blender/Aburazemi_LowPoly_v7.blend'), link=False) as (available, loaded):
    loaded.objects = [n for n in available.objects if n in ['Aburazemi','Aburazemi_Rig','Head','Thorax','Abdomen','Operculum_L','Operculum_R','Wing_FL','Wing_FR','Wing_HL','Wing_HR'] or n.startswith(('Leg_L','Leg_R'))]
for o in loaded.objects:
    if o: s.collection.objects.link(o)
model_root=bpy.data.objects['Aburazemi']
model_root.location=anchor_blender
model_root.rotation_euler.z=yaw
model_rig=bpy.data.objects['Aburazemi_Rig']
model_rig.animation_data_create();model_rig.animation_data.use_nla=False
model_rig.animation_data.action=bpy.data.actions['Idle']
if model_rig.animation_data.action.slots:model_rig.animation_data.action_slot=model_rig.animation_data.action.slots[0]
s.frame_set(0);bpy.context.view_layer.update()
def bounds(objects):
    points=[Vector(godot(o.matrix_world@Vector(c))) for o in objects if o.type=='MESH' for c in o.bound_box]
    low=Vector([min(p[i] for p in points) for i in range(3)])
    high=Vector([max(p[i] for p in points) for i in range(3)])
    return {'position':list(low),'size':list(high-low)}
manifest['environment']={'expected_bounds':bounds(list(env.objects))}
manifest['cicada']['expected_size_m']=bounds([o for o in loaded.objects if o])['size']
(assets/f'observation_manifest_{version}.json').write_text(json.dumps(manifest,ensure_ascii=False,indent=2))
s.world.use_nodes = True
bg = next(n for n in s.world.node_tree.nodes if n.type == 'BACKGROUND')
for link in list(bg.inputs['Color'].links):s.world.node_tree.links.remove(link)
bg.inputs['Color'].default_value = (.72,.82,.9,1); bg.inputs['Strength'].default_value = .6
bpy.ops.object.light_add(type='SUN', location=(0,0,5))
sun = bpy.context.object; sun.rotation_euler = (math.radians(28), math.radians(-24), math.radians(-35)); sun.data.energy=2.0; sun.data.angle=.1
for name, values in cameras.items():
    p=values['position']; t=values['target']; pos=Vector((p[0],-p[2],p[1])); target=Vector((t[0],-t[2],t[1]))
    bpy.ops.object.camera_add(location=pos)
    cam=bpy.context.object; cam.name='Check_'+name;cam.rotation_euler=(target-pos).to_track_quat('-Z','Y').to_euler(); cam.data.type='PERSP';cam.data.lens_unit='FOV';cam.data.sensor_fit='VERTICAL';cam.data.lens=cam.data.sensor_height/(2*math.tan(math.radians(values['fov_deg'])/2));cam.data.clip_start=.003
    s.camera=cam
    if args.render:
        s.render.resolution_x=1200;s.render.resolution_y=800;s.render.resolution_percentage=100;s.cycles.samples=16;s.cycles.use_denoising=True
        s.render.image_settings.file_format='PNG';s.render.filepath=str(checks/f'blender_{name}_{version}.png');bpy.ops.render.render(write_still=True)
s.camera=bpy.data.objects['Check_overview']
texture.pack()
bpy.ops.wm.save_as_mainfile(filepath=str(blend_path))
if hashlib.sha256(source.read_bytes()).hexdigest() != source_hash:
    raise RuntimeError('原本のハッシュが変化しました。')
print('ENVIRONMENT_EXPORT_OK', json.dumps({'blend':str(blend_path),'glb':str(assets/f'observation_environment_{version}.glb'),'source_sha256':source_hash}, ensure_ascii=False))
