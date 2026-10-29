"""比較用blendを読み、葉単位の接続・端点・色・面の向きを照合する。"""
from pathlib import Path
import bpy,json,math
ROOT=Path(__file__).resolve().parents[2]
bpy.ops.wm.open_mainfile(filepath=str(ROOT/'blender/environment/Tree_Leaves_LOD_v001.blend'))
a=bpy.data.objects['TreeLeavesGame'];b=bpy.data.objects['TreeLeavesSimple']
checks={};errors=[];worst_area=0;max_centroid=0
count=len(a.data.vertices)//6
checks['leaf_count']=len(b.data.vertices)==count*4==165888
checks['transform']=all(abs(a.matrix_world[i][j]-b.matrix_world[i][j])<1e-7 for i in range(4) for j in range(4))
for k in range(count):
    old=[a.data.vertices[k*6+j].co for j in range(6)]
    new=[b.data.vertices[k*4+j].co for j in range(4)]
    old_faces=[a.data.polygons[k*4+j] for j in range(4)]
    new_faces=[b.data.polygons[k*2+j] for j in range(2)]
    topology=all(tuple(p.vertices)==(6*k,6*k+j+1,6*k+j+2) for j,p in enumerate(old_faces))
    color=all(p.material_index==old_faces[0].material_index for p in old_faces+new_faces)
    endpoints=(old[0]-new[0]).length<1e-7 and (old[3]-new[2]).length<1e-7
    finite=all(math.isfinite(v) for pt in new for v in pt)
    old_area=sum(p.area for p in old_faces);new_area=sum(p.area for p in new_faces)
    error=abs(old_area-new_area)/old_area;worst_area=max(error,worst_area)
    normals=all(p.area>1e-8 and p.normal.dot(old_faces[0].normal)>.98 for p in new_faces)
    if not all([topology,color,endpoints,finite,normals,error<.0001]):errors.append(k)
    old_center=sum(old,old[0]*0)/6;new_center=sum(new,new[0]*0)/4
    max_centroid=max(max_centroid,(old_center-new_center).length)
checks['all_leaf_topology_endpoints_material_area_normals']=not errors
checks['small_centroid_change']=max_centroid<.005
checks['six_materials']=len(a.data.materials)==len(b.data.materials)==6
checks['same_material_resources']=all(x==y for x,y in zip(a.data.materials,b.data.materials))
report={'checks':checks,'failed':[k for k,v in checks.items() if not v],'leaf_count':count,'bad_leaf_indices':errors[:20],'max_area_error':worst_area,'max_centroid_delta_m':max_centroid}
(ROOT/'docs/development/checks/stage10_leaf_checks.json').write_text(json.dumps(report,ensure_ascii=False,indent=2))
print('LEAF_ASSET_CHECKS '+json.dumps(report,ensure_ascii=False),flush=True)
assert not report['failed']
