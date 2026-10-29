"""元の形に風の重みをUVとして付ける。太い幹への近さで枝の付け根を固定する。"""
from pathlib import Path
import hashlib,json,array
import bpy
from mathutils.bvhtree import BVHTree
ROOT=Path(__file__).resolve().parents[2]
SOURCE=ROOT/'blender/environment/Meadow_Observation_v004.blend'
BLEND=ROOT/'blender/environment/Tree_Wind_v001.blend';GLB=ROOT/'godot/models/environment/tree_wind_v001.glb'
for file in [BLEND,GLB]:
    if file.exists():raise RuntimeError(f'過去版を上書きしません: {file}')
sha=hashlib.sha256(SOURCE.read_bytes()).hexdigest();bpy.ops.wm.open_mainfile(filepath=str(SOURCE))
wood=bpy.data.objects['TreeWoodGame'];branches=bpy.data.objects['TreeBranchesGame'];near=bpy.data.objects['TreeLeavesGame']
with bpy.data.libraries.load(str(ROOT/'blender/environment/Tree_Leaves_LOD_v001.blend')) as (available,loaded):loaded.objects=['TreeLeavesSimple']
simple=loaded.objects[0];bpy.context.scene.collection.objects.link(simple)
bpy.context.view_layer.update() # 追加直後のmatrix_worldを評価してから幹までの距離を測る。
items=[branches,near,simple]
bvh=BVHTree.FromPolygons([v.co for v in wood.data.vertices],[p.vertices for p in wood.data.polygons],all_triangles=False)
inverse=wood.matrix_world.inverted()
def weight(obj,co):
    distance=bvh.find_nearest(inverse@(obj.matrix_world@co))[3]
    t=max(0,min(1,(distance-.01)/.65));return t*t*(3-2*t)
def geometry_hash(obj):
    h=hashlib.sha256()
    for v in obj.data.vertices:h.update(array.array('f',v.co).tobytes())
    for p in obj.data.polygons:h.update(array.array('i',p.vertices).tobytes())
    return h.hexdigest()
before={o.name:geometry_hash(o) for o in items};stats={}
for obj in items:
    uv=obj.data.uv_layers.new(name='WindWeights')
    values=[]
    if obj==branches:
        values=[(weight(obj,v.co),0.0) for v in obj.data.vertices]
    else:
        stride=6 if obj==near else 4;tip=3 if stride==6 else 2
        for k in range(len(obj.data.vertices)//stride):
            points=[obj.data.vertices[k*stride+j].co for j in range(stride)]
            a,b=points[0],points[tip];axis=b-a
            root_weight,tip_weight=weight(obj,a),weight(obj,b)
            for co in points:
                along=max(0,min(1,(co-a).dot(axis)/axis.length_squared))
                values.append((root_weight*(1-along)+tip_weight*along,along))
    for loop in obj.data.loops:uv.data[loop.index].uv=values[loop.vertex_index]
    obj.data.uv_layers.active=uv
    stats[obj.name]={'vertices':len(values),'weight_min':min(x[0] for x in values),'weight_max':max(x[0] for x in values),
        'anchored_vertices':sum(x[0]<1e-6 for x in values),'tip_min':min(x[1] for x in values),'tip_max':max(x[1] for x in values)}
    assert geometry_hash(obj)==before[obj.name]
bpy.ops.object.select_all(action='DESELECT')
for obj in items:obj.hide_set(False);obj.hide_render=False;obj.select_set(True)
bpy.context.view_layer.objects.active=near
bpy.ops.export_scene.gltf(filepath=str(GLB),export_format='GLB',use_selection=True,export_animations=False,export_cameras=False,export_lights=False)
report={'source':str(SOURCE),'source_sha256':sha,'blend':str(BLEND),'glb':str(GLB),'geometry_hashes':before,'geometry_unchanged':True,
    'items':stats,'anchor_weight_distance_m':[.01,.66],'notes':['UV.xは太い幹からの距離で決めた枝揺れの重み。UV.yは葉の根元0/先端1。','GodotのglTF取込UVではYが反転するため、flutterに1-UV.yを使う。','元の形、材質、配置、葉の数を保持。太い幹のメッシュには風を加えない。']}
(ROOT/'docs/development/checks/stage11_asset_report.json').write_text(json.dumps(report,ensure_ascii=False,indent=2))
for obj in list(bpy.context.scene.objects):
    if obj not in items:bpy.data.objects.remove(obj,do_unlink=True)
simple.hide_render=True;simple.hide_set(True)
bpy.data.orphans_purge(do_recursive=True);bpy.ops.wm.save_as_mainfile(filepath=str(BLEND))
assert hashlib.sha256(SOURCE.read_bytes()).hexdigest()==sha
print('TREE_WIND_ASSETS '+json.dumps(report,ensure_ascii=False),flush=True)
