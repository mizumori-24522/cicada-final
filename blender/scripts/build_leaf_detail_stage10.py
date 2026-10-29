"""葉の枚数と面積を保ち、6点4triの輪郭を4点2triへ簡略化する比較資産。"""
from pathlib import Path
import bpy
import json
import hashlib
from mathutils import Vector

ROOT=Path(__file__).resolve().parents[2]
SOURCE=ROOT/'blender/environment/Meadow_Observation_v004.blend'
BLEND=ROOT/'blender/environment/Tree_Leaves_LOD_v001.blend'
GLB=ROOT/'godot/models/environment/tree_leaves_simple_v001.glb'
REPORT=ROOT/'docs/development/checks/stage10_asset_report.json'
for file in [BLEND,GLB]:
    if file.exists():raise RuntimeError(f'過去版を上書きしません: {file}')
sha=hashlib.sha256(SOURCE.read_bytes()).hexdigest()
bpy.ops.wm.open_mainfile(filepath=str(SOURCE))
source=bpy.data.objects['TreeLeavesGame']
assert len(source.data.vertices)%6==0
count=len(source.data.vertices)//6
assert len(source.data.polygons)==count*4
vs=[];fs=[];materials=[];max_area_error=0;max_width_scale=0;total_area=0
for index in range(count):
    points=[source.data.vertices[index*6+j].co.copy() for j in range(6)]
    area=sum((points[j]-points[0]).cross(points[j+1]-points[0]).length*.5 for j in range(1,5))
    a,c=points[0],points[3]
    middle=(a+c)*.5
    b=(points[1]+points[2])*.5
    d=(points[4]+points[5])*.5
    simple_area=((b-a).cross(c-a).length+(c-a).cross(d-a).length)*.5
    assert simple_area>1e-8
    scale=area/simple_area
    b=middle+(b-middle)*scale;d=middle+(d-middle)*scale
    new_area=((b-a).cross(c-a).length+(c-a).cross(d-a).length)*.5
    max_area_error=max(max_area_error,abs(new_area-area)/area)
    max_width_scale=max(max_width_scale,scale);total_area+=area
    start=len(vs);vs.extend([tuple(a),tuple(b),tuple(c),tuple(d)])
    fs.extend([(start,start+1,start+2),(start,start+2,start+3)])
    materials.extend([source.data.polygons[index*4].material_index]*2)
assert max_area_error<.0001
mesh=bpy.data.meshes.new('TreeLeavesSimple_mesh');mesh.from_pydata(vs,[],fs);mesh.update()
for material in source.data.materials:mesh.materials.append(material)
for face,material in zip(mesh.polygons,materials):face.material_index=material
simple=bpy.data.objects.new('TreeLeavesSimple',mesh);bpy.context.scene.collection.objects.link(simple)
simple.matrix_world=source.matrix_world.copy()
def bounds(obj):
    points=[obj.matrix_world@Vector(v) for v in obj.bound_box]
    return {'min':[min(p[k] for p in points) for k in range(3)],'max':[max(p[k] for p in points) for k in range(3)]}
source.data.calc_loop_triangles();mesh.calc_loop_triangles()
bpy.ops.object.select_all(action='DESELECT');simple.select_set(True);bpy.context.view_layer.objects.active=simple
bpy.ops.export_scene.gltf(filepath=str(GLB),export_format='GLB',use_selection=True,export_animations=False,export_cameras=False,export_lights=False)
report={'source':str(SOURCE),'source_sha256':sha,'blend':str(BLEND),'glb':str(GLB),'leaf_count':count,
    'near_triangles':len(source.data.loop_triangles),'simple_triangles':len(mesh.loop_triangles),
    'material_slots':len(source.data.materials),'used_material_indices':sorted(set(p.material_index for p in source.data.polygons)),
    'near_vertices':len(source.data.vertices),'simple_vertices':len(mesh.vertices),
    'near_bounds_blender':bounds(source),'simple_bounds_blender':bounds(simple),'relative_leaf_area_max_error':max_area_error,
    'max_width_scale':max_width_scale,'total_leaf_area_m2':total_area,'file_bytes':GLB.stat().st_size,
    'notes':['葉の枚数・根元・先端・面積・色を保持。間引かず輪郭を簡略化。','幹と枝はv003を再利用し、葉メッシュだけをGodot側で交換。','両面不透明の元の使用材質を保持。Blenderは6材質枠、元GLBで使用中は1色。透過画像や外部写真なし。','葉1枚の輪郭と細かな影は変わる。距離と画像比較で採用範囲を判断する。']}
REPORT.parent.mkdir(parents=True,exist_ok=True);REPORT.write_text(json.dumps(report,ensure_ascii=False,indent=2))
# 単独の比較用.blend。原環境・蝉は保存元のまま保持し、ここへ複製しない。
for obj in list(bpy.context.scene.objects):
    if obj not in [source,simple]:bpy.data.objects.remove(obj,do_unlink=True)
source.hide_render=True;source.hide_set(True)
bpy.data.orphans_purge(do_recursive=True)
bpy.ops.wm.save_as_mainfile(filepath=str(BLEND))
assert hashlib.sha256(SOURCE.read_bytes()).hexdigest()==sha
print('LEAF_DETAIL_ASSET '+json.dumps(report,ensure_ascii=False),flush=True)
