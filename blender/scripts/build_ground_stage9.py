"""地面の色だけをv004へ更新。形・UV・足場・旧版を保持する。外部写真は使わない。"""
from pathlib import Path
import hashlib
import json
import math
import sys
import argparse
import bpy
import numpy as np

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / 'godot/models/environment'
SOURCE = ROOT / 'blender/environment/Meadow_Observation_v003.blend'
BLEND = ROOT / 'blender/environment/Meadow_Observation_v004.blend'
IMAGE = OUT / 'meadow_ground_color_v004.png'
REPORT = ROOT / 'docs/development/checks/stage9_asset_report.json'
parser = argparse.ArgumentParser()
parser.add_argument('--render', action='store_true')
args = parser.parse_args(sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else [])
for file in [BLEND, IMAGE]:
    if file.exists(): raise RuntimeError(f'既存の版への上書きを拒否: {file}')
bpy.ops.wm.open_mainfile(filepath=str(SOURCE))
source_sha = hashlib.sha256(SOURCE.read_bytes()).hexdigest()
ground = bpy.data.objects['MeadowGround']

def geometry_hash(obj):
    h = hashlib.sha256(np.asarray(obj.matrix_world, dtype='<f4').tobytes())
    for v in obj.data.vertices: h.update(np.asarray(v.co, dtype='<f4').tobytes())
    for p in obj.data.polygons: h.update(np.asarray(p.vertices, dtype='<i4').tobytes())
    for uv in obj.data.uv_layers:
        for item in uv.data: h.update(np.asarray(item.uv, dtype='<f4').tobytes())
    return h.hexdigest()

before = {o.name: geometry_hash(o) for o in bpy.context.scene.objects if o.type == 'MESH'}
resolution = 2048
# 既存GroundUVの範囲はx=-18..18、Blender y=-16..20。
x, y = np.meshgrid(-18 + (np.arange(resolution, dtype=np.float32)+.5)*36/resolution,
                   -16 + (np.arange(resolution, dtype=np.float32)+.5)*36/resolution)

def smooth(a, b, v):
    t = np.clip((v-a)/(b-a), 0, 1)
    return t*t*(3-2*t)

def noise(x, y, size, salt):
    u, v = x/size, y/size
    i, j = np.floor(u).astype(np.int32), np.floor(v).astype(np.int32)
    tx, ty = smooth(0,1,u-i), smooth(0,1,v-j)
    def lattice(dx,dy):
        n = (i+dx).astype(np.uint32)*np.uint32(1597334677) ^ (j+dy).astype(np.uint32)*np.uint32(3812015801) ^ np.uint32(salt)
        n = (n ^ (n>>16))*np.uint32(2246822519)
        return (n & 0xFFFFFF).astype(np.float32)/16777216
    a=lattice(0,0)*(1-tx)+lattice(1,0)*tx
    b=lattice(0,1)*(1-tx)+lattice(1,1)*tx
    return a*(1-ty)+b*ty

# 大きな色の差を小さくし、筋や等高線を生まない緩い変化にする。
broad = noise(x,y,3.5,7123)-.5
medium = noise(x,y,.75,3471)-.5
fine = noise(x,y,.11,9127)-.5
variation = .08*broad + .035*medium + .012*fine
grass_color = np.array([.165,.245,.060], dtype=np.float32)
soil_color = np.array([.245,.170,.092], dtype=np.float32)
grass = grass_color[None,None,:]*(1+variation[...,None])
grass += broad[...,None]*np.array([.010,.004,-.003])
soil = soil_color[None,None,:]*(1+(.05*medium+.015*fine)[...,None])
path_distance = np.abs(x-(.55*np.sin(.4*y)+.13*y))
# 草の根は0.70mから。0.42..1.02mの色の遷移に根元が重なる。
path_weight = 1-smooth(.42,1.02,path_distance)
stump_metric = np.sqrt(((x+.85)/.63)**2+((y+.2)/.60)**2)
stump_weight = .70*(1-smooth(.65,1.45,stump_metric))
tree_radius = np.sqrt((x+3)**2+(y-4)**2)
tree_weight = .65*(1-smooth(.95,2.05,tree_radius))
soil_weight = np.maximum(path_weight,np.maximum(stump_weight,tree_weight))
linear = grass*(1-soil_weight[...,None])+soil*soil_weight[...,None]
encoded = np.where(linear<=.0031308,12.92*linear,1.055*np.power(linear,1/2.4)-.055)
rgba = np.concatenate([encoded,np.ones((resolution,resolution,1),dtype=np.float32)],axis=-1).astype(np.float32)
img = bpy.data.images.new('meadow_ground_color_v004',width=resolution,height=resolution,alpha=True)
img.colorspace_settings.name='sRGB'
img.pixels.foreach_set(rgba.reshape(-1))
img.filepath_raw=str(IMAGE);img.file_format='PNG';img.save();img.pack()
material=bpy.data.materials.new('Meadow_Ground_v004');material.use_nodes=True
nodes=material.node_tree.nodes;links=material.node_tree.links
principled=next(n for n in nodes if n.type=='BSDF_PRINCIPLED')
principled.inputs['Roughness'].default_value=.96
principled.inputs['Specular IOR Level'].default_value=.2
uv=nodes.new('ShaderNodeUVMap');uv.uv_map='GroundUV'
tex=nodes.new('ShaderNodeTexImage');tex.image=img;tex.extension='EXTEND'
links.new(uv.outputs['UV'],tex.inputs['Vector']);links.new(tex.outputs['Color'],principled.inputs['Base Color'])
ground.data.materials.clear();ground.data.materials.append(material)
for poly in ground.data.polygons: poly.material_index=0
assert before == {o.name:geometry_hash(o) for o in bpy.context.scene.objects if o.type=='MESH'}
uv_error=max(abs(ground.data.uv_layers['GroundUV'].data[loop.index].uv[k] - ((ground.data.vertices[loop.vertex_index].co.x+18)/36,(ground.data.vertices[loop.vertex_index].co.y+16)/36)[k]) for loop in ground.data.loops for k in [0,1])
assert uv_error<1e-6
ground.data.calc_loop_triangles()
report={'source':str(SOURCE),'source_sha256':source_sha,'blend':str(BLEND),'texture':str(IMAGE),
    'resolution':[resolution,resolution], 'geometry_and_uv_unchanged':True,'verified_meshes':len(before),
    'ground_geometry_hash':before[ground.name],'ground_triangles':len(ground.data.loop_triangles),'uv_max_error':uv_error,
    'path_center':'x=0.55*sin(0.4*y)+0.13*y (Blender x/y)', 'path_transition_m':[.42,1.02], 'grass_root_clearance_m':.70,
    'stump_ellipse_m':[.63,.60],'tree_bare_radius_m':[.95,2.05], 'linear_colors':{'grass':grass_color.tolist(),'soil':soil_color.tolist()},
    'linear_rgb_min':linear.reshape(-1,3).min(axis=0).tolist(),'linear_rgb_max':linear.reshape(-1,3).max(axis=0).tolist(),
    'notes':['既存v003 GLBの地面メッシュにGodot側で専用材質を上書きする。GLBの再出力はしない。','遠景の丘・草の形/配置・蝉・木・切り株・接触判定は維持。','草は11×12m試験区画のままで地面全体へ増やさない。','自作の色画像のみ。写真/外部素材なし。']}
REPORT.parent.mkdir(parents=True,exist_ok=True);REPORT.write_text(json.dumps(report,ensure_ascii=False,indent=2))
if args.render:
    scene=bpy.context.scene;scene.render.engine='CYCLES';scene.cycles.samples=16;scene.cycles.use_denoising=True
    scene.render.resolution_x=1440;scene.render.resolution_y=900;scene.render.resolution_percentage=100
    scene.camera=bpy.data.objects['Check_overview'];scene.render.image_settings.file_format='PNG'
    folder=ROOT/'docs/development/checks/stage9_blender';folder.mkdir(parents=True,exist_ok=True)
    scene.render.filepath=str(folder/'overview_v004.png');bpy.ops.render.render(write_still=True)
bpy.ops.wm.save_as_mainfile(filepath=str(BLEND))
assert hashlib.sha256(SOURCE.read_bytes()).hexdigest()==source_sha
print('STAGE9_GROUND_OK '+json.dumps(report,ensure_ascii=False),flush=True)
