from pathlib import Path
import bpy,json
ROOT=Path(__file__).resolve().parents[2]
bpy.ops.wm.open_mainfile(filepath=str(ROOT/'blender/environment/Tree_Wind_v001.blend'))
near=bpy.data.objects['TreeLeavesGame'];simple=bpy.data.objects['TreeLeavesSimple'];branches=bpy.data.objects['TreeBranchesGame']
def vertex_uv(obj):
    values={}
    for loop in obj.data.loops:values[loop.vertex_index]=obj.data.uv_layers['WindWeights'].data[loop.index].uv.copy()
    return values
n,s=vertex_uv(near),vertex_uv(simple)
max_root_error=0;max_tip_error=0;bad=0
for k in range(41472):
    max_root_error=max(max_root_error,(n[k*6]-s[k*4]).length)
    max_tip_error=max(max_tip_error,(n[k*6+3]-s[k*4+2]).length)
    if n[k*6].y!=0 or n[k*6+3].y!=1 or s[k*4].y!=0 or s[k*4+2].y!=1:bad+=1
checks={'all_root_tip_weights':bad==0,'root_weight_agrees':max_root_error<1e-6,'tip_weight_agrees':max_tip_error<1e-6,
    'branch_anchors':any(uv.x==0 for uv in vertex_uv(branches).values()),'all_finite_weights':all(uv.x>=0 and uv.x<=1 and uv.y>=0 and uv.y<=1 for uv in list(n.values())+list(s.values()))}
report={'checks':checks,'failed':[k for k,v in checks.items() if not v],'leaf_count':41472,'max_root_weight_error':max_root_error,'max_tip_weight_error':max_tip_error}
(ROOT/'docs/development/checks/stage11_weight_checks.json').write_text(json.dumps(report,ensure_ascii=False,indent=2))
print('WIND_WEIGHT_CHECKS '+json.dumps(report),flush=True)
assert not report['failed']
