"""第8段階: 木の接写材質と切り株の年輪をv003として別名保存する。

原本とv002を読み取り専用で使う。幹の頂点・面・座標、蝉、足場高さは維持。
作者生成の周期的樹皮画像を40×80cmの実寸UVへ割り当てる。
"""
import argparse
import hashlib
import json
import math
from pathlib import Path
import sys

import bpy
import numpy as np
from mathutils import Vector

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / 'godot/models/environment'
CHECK = ROOT / 'docs/development/checks/stage8_blender'
SOURCE = ROOT / 'blender/environment/Meadow_Observation_v002.blend'
BLEND = ROOT / 'blender/environment/Meadow_Observation_v003.blend'
parser = argparse.ArgumentParser()
parser.add_argument('--render', action='store_true')
args = parser.parse_args(sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else [])
for path in [BLEND, OUT/'tree_game_v003.glb', OUT/'meadow_base_v003.glb']:
    if path.exists():
        raise RuntimeError(f'過去版の上書きを拒否: {path}')
OUT.mkdir(parents=True, exist_ok=True)
CHECK.mkdir(parents=True, exist_ok=True)
source_sha = hashlib.sha256(SOURCE.read_bytes()).hexdigest()
bpy.ops.wm.open_mainfile(filepath=str(SOURCE))
scene = bpy.context.scene
base = bpy.data.collections['Export_Meadow_Base']
game = bpy.data.collections['Export_Tree_Game']
wood = bpy.data.objects['TreeWoodGame']
stump = bpy.data.objects['Cicada perch / small old stump_mesh']

def geometry_hash(obj):
    h = hashlib.sha256()
    for vertex in obj.data.vertices:
        h.update(np.asarray(vertex.co, dtype='<f4').tobytes())
    for poly in obj.data.polygons:
        h.update(np.asarray(poly.vertices, dtype='<i4').tobytes())
    h.update(np.asarray(obj.matrix_world, dtype='<f4').tobytes())
    return h.hexdigest()

unchanged = {obj.name: geometry_hash(obj) for obj in list(game.objects)+[stump]}
old_ring_tris = 0
for obj in list(base.objects):
    if 'growth ring' in obj.name:
        obj.data.calc_loop_triangles()
        old_ring_tris += len(obj.data.loop_triangles)
        bpy.data.objects.remove(obj, do_unlink=True)

# 周期的な細長いVoronoi板と、低周波のうねり。正確に周期的なのでUV継ぎ目を作らない。
res = 2048
u, v = np.meshgrid(np.arange(res, dtype=np.float32)/res, np.arange(res, dtype=np.float32)/res)
nx, ny = 22, 14
x = u*nx + .18*np.sin(2*np.pi*v*3) + .07*np.sin(2*np.pi*(u*2+v*5))
y = v*ny + .14*np.sin(2*np.pi*u*4) + .09*np.sin(2*np.pi*(u*3-v*2))
xi, yi = np.floor(x).astype(np.int32), np.floor(y).astype(np.int32)
f1 = np.full((res,res), np.inf, dtype=np.float32)
f2 = np.full((res,res), np.inf, dtype=np.float32)
plate = np.zeros((res,res), dtype=np.float32)

def hash_grid(a, b, salt):
    # 整数座標のハッシュ。周期はnx,nyセル。
    z = (a.astype(np.uint32)*np.uint32(1597334677) ^ b.astype(np.uint32)*np.uint32(3812015801) ^ np.uint32(salt))
    z = (z ^ (z >> np.uint32(16))) * np.uint32(2246822519)
    z ^= z >> np.uint32(13)
    return (z & np.uint32(0xFFFFFF)).astype(np.float32)/16777216.0

for dy in [-1,0,1]:
    for dx in [-1,0,1]:
        cx, cy = xi+dx, yi+dy
        hx = hash_grid(cx % nx, cy % ny, 7123)
        hy = hash_grid(cx % nx, cy % ny, 18971)
        dist = (x-(cx+.2+.6*hx))**2 + (y-(cy+.2+.6*hy))**2
        closer = dist < f1
        f2 = np.minimum(f2, np.where(closer, f1, dist))
        plate = np.where(closer, hash_grid(cx % nx, cy % ny, 58397), plate)
        f1 = np.minimum(f1, dist)
edge = np.sqrt(f2)-np.sqrt(f1)
t = np.clip(edge/.085, 0, 1)
ridge = t*t*(3-2*t)
grains = .5+.5*np.sin(2*np.pi*(u*89+.15*np.sin(v*2*np.pi*17)))
large = .5+.5*np.sin(2*np.pi*(u*2+.12*np.sin(2*np.pi*v))) * np.sin(2*np.pi*v*3)
height = .00085*ridge + .00013*grains + .00010*large
shade = .70 + .20*plate + .08*large + .02*grains
shade *= .48+.52*ridge
color = np.stack([.205*shade, .165*shade, .119*shade, np.ones_like(shade)],axis=-1).astype(np.float32)
# OpenGL接線法線。UV単位の実寸0.40×0.80mで勾配を計算。
dhdu = (np.roll(height,-1,axis=1)-np.roll(height,1,axis=1))*res/(2*.40)
dhdv = (np.roll(height,-1,axis=0)-np.roll(height,1,axis=0))*res/(2*.80)
normal = np.stack([-dhdu,-dhdv,np.ones_like(height)],axis=-1)
normal /= np.linalg.norm(normal,axis=-1,keepdims=True)
normal_rgba = np.concatenate([normal*.5+.5,np.ones((res,res,1),dtype=np.float32)],axis=-1).astype(np.float32)

def image_from_array(name, array, non_color=False):
    img = bpy.data.images.new(name, width=res, height=res, alpha=True)
    img.colorspace_settings.name = 'Non-Color' if non_color else 'sRGB'
    img.pixels.foreach_set(array.reshape(-1))
    img.filepath_raw = str(OUT/(name+'.png'))
    img.file_format='PNG'
    img.save()
    img.pack()
    return img

# Image buffer saves display encoded values into this generated PNG.
color[..., :3] = np.where(color[..., :3] <= .0031308, color[..., :3]*12.92, 1.055*np.power(color[..., :3],1/2.4)-.055)
color_image = image_from_array('bark_closeup_color_v003',color)
normal_image = image_from_array('bark_closeup_normal_v003',normal_rgba,True)
mat = bpy.data.materials.new('Bark_Closeup_v003')
mat.use_nodes=True
nodes=mat.node_tree.nodes
links=mat.node_tree.links
bsdf=next(n for n in nodes if n.type=='BSDF_PRINCIPLED')
bsdf.inputs['Roughness'].default_value=.94
bsdf.inputs['Specular IOR Level'].default_value=.22
uvnode=nodes.new('ShaderNodeUVMap');uvnode.uv_map='BarkMetresUV'
tex=nodes.new('ShaderNodeTexImage');tex.image=color_image;tex.extension='REPEAT'
links.new(uvnode.outputs['UV'],tex.inputs['Vector'])
# 広い色変化を頂点へ保持し、近接用画像の反復が全景で並ぶのを弱める。
attr=nodes.new('ShaderNodeVertexColor');attr.layer_name='BarkMacroColor'
mix=nodes.new('ShaderNodeMixRGB');mix.blend_type='MULTIPLY';mix.inputs[0].default_value=1
links.new(tex.outputs['Color'],mix.inputs[1]);links.new(attr.outputs['Color'],mix.inputs[2]);links.new(mix.outputs[0],bsdf.inputs['Base Color'])
ntex=nodes.new('ShaderNodeTexImage');ntex.image=normal_image;ntex.extension='REPEAT'
links.new(uvnode.outputs['UV'],ntex.inputs['Vector'])
normalnode=nodes.new('ShaderNodeNormalMap');normalnode.uv_map='BarkMetresUV';normalnode.inputs['Strength'].default_value=.65
links.new(ntex.outputs['Color'],normalnode.inputs['Color']);links.new(normalnode.outputs['Normal'],bsdf.inputs['Normal'])
wood.data.materials.clear()
wood.data.materials.append(mat)
closeup_index=0
# 幹と融合した主枝全体を1材質へ統一し、高さによる色の境目をなくす。
uv=wood.data.uv_layers['BakeUV']
uv.name='BarkMetresUV'
macro=wood.data.color_attributes.new(name='BarkMacroColor',type='FLOAT_COLOR',domain='CORNER')
wood.data.color_attributes.active_color=macro
uv=wood.data.uv_layers['BarkMetresUV']
radius_m = 1.05
repeat_count = round(2*math.pi*radius_m/.40)
period_m = 2*math.pi*radius_m/repeat_count
closeup_faces=0
for poly in wood.data.polygons:
    local_center=poly.center
    poly.material_index=closeup_index
    closeup_faces+=1
    projection_axis=max(range(3),key=lambda axis:abs(poly.normal[axis]))
    angles=[math.atan2(wood.data.vertices[wood.data.loops[li].vertex_index].co.y,wood.data.vertices[wood.data.loops[li].vertex_index].co.x) for li in poly.loop_indices]
    # ±πをまたぐ1面だけunwrap。周回回数が整数なので縦の継ぎ目も同じ色へ戻る。
    if max(angles)-min(angles)>math.pi:
        angles=[a+2*math.pi if a<0 else a for a in angles]
    for li,angle in zip(poly.loop_indices,angles):
        co=wood.data.vertices[wood.data.loops[li].vertex_index].co
        if local_center.z < 5.0:
            uv.data[li].uv=(angle/(2*math.pi)*repeat_count,co.z/.80)
        elif projection_axis==0:
            uv.data[li].uv=(co.y/.40,co.z/.80)
        elif projection_axis==1:
            uv.data[li].uv=(co.x/.40,co.z/.80)
        else:
            uv.data[li].uv=(co.x/.40,co.y/.80)
        # 世界位置ベースの緩い変化、頂点ごとの色。画像タイルの同時反復を弱める。
        variation=.84+.11*math.sin(co.x*1.7+co.y*.9+co.z*.7)*math.sin(co.y*2.1-co.z*.51)
        macro.data[li].color=(variation,variation,variation,1)
# UV0: 主幹は円筒投影、横へ伸びる上部主枝は面の主軸へ実寸平面投影。
wood.data.uv_layers.active=uv

# 平面の細い帯へ置換。接地面(切り株本体)の高さ・頂点は一切変えない。
def simple(name,color):
    m=bpy.data.materials.new(name);m.use_nodes=True
    n=next(n for n in m.node_tree.nodes if n.type=='BSDF_PRINCIPLED');n.inputs['Base Color'].default_value=(*color,1);n.inputs['Roughness'].default_value=.94
    m.diffuse_color=(*color,1)
    return m
ring_mat=simple('Stump_Thin_Rings_v003',(.235,.139,.067))
old_top=stump.data.materials[1]
new_top=old_top.copy();new_top.name='Stump_Endgrain_v003';next(n for n in new_top.node_tree.nodes if n.type=='BSDF_PRINCIPLED').inputs['Base Color'].default_value=(.36,.232,.118,1)
stump.data.materials[1]=new_top
ring_z=float(stump.matrix_world.translation.z+max(v.co.z for v in stump.data.vertices))+.00018
for k,radius in enumerate([.091,.160,.230,.277]):
    vertices=[];faces=[]
    for i in range(64):
        a=i*2*math.pi/64
        ripple=1+.009*math.sin(5*a+k*.8)+.005*math.sin(11*a+k)
        half_width=.00045*(.8+.2*math.sin(7*a+k))
        for rr in [radius*ripple-half_width,radius*ripple+half_width]:
            vertices.append((-.85+rr*1.018*math.cos(a),-.2+rr*.984*math.sin(a),ring_z))
    for i in range(64):
        j=(i+1)%64
        faces.append((2*i,2*i+1,2*j+1,2*j))
    mesh=bpy.data.meshes.new(f'Stump_growth_band_{k+1}_v003');mesh.from_pydata(vertices,[],faces);mesh.materials.append(ring_mat);mesh.update()
    obj=bpy.data.objects.new(f'Stump / growth ring thin {k+1}_v003',mesh);base.objects.link(obj)

# geometry and transforms are identical outside growth-ring replacement.
assert all(geometry_hash(bpy.data.objects[n])==h for n,h in unchanged.items())

def metrics(objects):
    result={'objects':0,'vertices':0,'triangles':0,'faces':0}
    for obj in objects:
        if obj.type!='MESH':continue
        obj.data.calc_loop_triangles()
        result['objects']+=1;result['vertices']+=len(obj.data.vertices);result['triangles']+=len(obj.data.loop_triangles);result['faces']+=len(obj.data.polygons)
    return result

def export(collection,name):
    bpy.ops.object.select_all(action='DESELECT')
    for obj in collection.objects:
        obj.hide_set(False);obj.select_set(True)
    bpy.context.view_layer.objects.active=next(iter(collection.objects))
    bpy.ops.export_scene.gltf(filepath=str(OUT/name),export_format='GLB',use_selection=True,export_animations=False,export_cameras=False,export_lights=False,export_attributes=False,export_all_vertex_colors=False,export_vertex_color='NAME',export_vertex_color_name='BarkMacroColor')

export(base,'meadow_base_v003.glb')
export(game,'tree_game_v003.glb')
manifest=json.loads((OUT/'meadow_manifest_v002.json').read_text())
manifest.update(version='v003',scope='v002のシルエットと接地を維持し、幹・融合主枝全体の作者生成樹皮材質と平面年輪を追加。',parent_source_sha256=source_sha)
manifest['material_notes']=['接写樹皮は作者生成の40×80cm周期画像。幹の実周長約6.60mに対し16回の整数反復で縦の継ぎ目を合わせる。','幹と融合主枝全体を1つの新材質に統一し、高さによる色の境目を作らない。','樹皮の凹凸は法線画像。独立した樹皮片のgeometryは追加しない。','上部主枝の太枝はTreeWoodGameと融合したまま。独立した枝はTreeBranchesGame。','細かな画像は繰返し素材で、マクロの頂点色を重ねて反復を弱める。']
manifest['known_limitations']=['主幹5m以下は円筒UV、上部主枝は面の主軸へ平面投影。上部の投影軸が変わる面では細かな柄の継ぎ目が残る。','繰返し画像へ広い頂点色を重ねる方法なので、広い接写では周期を認識できる場合がある。','円筒UVを根張りへ投影するため、広がった根では柄が伸びる。','法線の細かな陰影は追加したが、木の輪郭や接地を変える樹皮片geometryは追加していない。','葉は従来の両面不透明材質。透過とSSSは未導入。']
manifest['environment_meshes']=[{'name':o.name,'vertices':len(o.data.vertices),'faces':len(o.data.polygons)} for o in base.objects if o.type=='MESH']
manifest['stage8']={'tree_groups':{'wood':'TreeWoodGame','branches':'TreeBranchesGame','leaves':'TreeLeavesGame'},'bark_material':'Bark_Closeup_v003','bark_detail_toggle':'StandardMaterial3D.normal_enabled','bark_color_remains_when_detail_off':True,'closeup_faces':closeup_faces,'period_m':[period_m,.8],'normal_strength':.65,'stump_ring_width_m':[.00054,.00090],'stump_ring_height_m':ring_z,'stump_top_height_m':ring_z-.00018,'geometry_hashes_unchanged':unchanged}
(OUT/'meadow_manifest_v003.json').write_text(json.dumps(manifest,ensure_ascii=False,indent=2))
report={'source':str(SOURCE),'source_sha256':source_sha,'blend':str(BLEND),'files':{n:(OUT/n).stat().st_size for n in ['tree_game_v003.glb','meadow_base_v003.glb','bark_closeup_color_v003.png','bark_closeup_normal_v003.png']},'tree':metrics(game.objects),'base':metrics(base.objects),'tree_groups':{o.name:metrics([o]) for o in game.objects},'geometry_hashes_unchanged':unchanged,'old_ring_triangles':old_ring_tris,'new_ring_triangles':512,'known_limitations':manifest['known_limitations'],'material_notes':manifest['material_notes'],'closeup_faces':closeup_faces,'ring_z':ring_z}
(ROOT/'docs/development/checks/stage8_asset_report.json').write_text(json.dumps(report,ensure_ascii=False,indent=2))
# Blender確認レンダーはローポリの面陰影と新材質のスケールを見る。
if args.render:
    for o in bpy.data.collections['Export_Tree_Reference'].objects:o.hide_render=True;o.hide_set(True)
    scene.render.engine='CYCLES';scene.cycles.samples=16;scene.cycles.use_denoising=True
    scene.render.resolution_x=1440;scene.render.resolution_y=900;scene.render.resolution_percentage=100
    scene.render.image_settings.file_format='PNG'
    from mathutils import Vector
    for name,pos,target in [('trunk',(-2.9,2.35,1.48),(-3,2.896,1.3)),('stump',(-.64,-.58,.5027),(-.85,-.2,.337))]:
        cam=bpy.data.objects['Check_closeup'];cam.location=pos;cam.rotation_euler=(Vector(target)-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.lens=45;scene.camera=cam
        scene.render.filepath=str(CHECK/(name+'_v003.png'));bpy.ops.render.render(write_still=True)
scene.camera=bpy.data.objects['Check_overview']
if args.render:
    scene.render.filepath=str(CHECK/'overview_v003.png')
    bpy.ops.render.render(write_still=True)
bpy.ops.wm.save_as_mainfile(filepath=str(BLEND))
assert hashlib.sha256(SOURCE.read_bytes()).hexdigest()==source_sha
print('STAGE8_ASSETS_OK '+json.dumps(report,ensure_ascii=False),flush=True)
