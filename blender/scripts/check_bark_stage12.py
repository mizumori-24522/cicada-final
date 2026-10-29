"""保存後の形・細片の浮き・足場周囲を独立検証しBlender接写を記録。"""
from pathlib import Path
import bpy,hashlib,json,array,math
from mathutils import Vector
from mathutils.bvhtree import BVHTree
ROOT=Path(__file__).resolve().parents[2]
SOURCE=ROOT/'blender/environment/Meadow_Observation_v004.blend'
BLEND=ROOT/'blender/environment/Tree_Bark_Closeup_v001.blend'
def geom(o):
    h=hashlib.sha256()
    for v in o.data.vertices:h.update(array.array('f',v.co).tobytes())
    for p in o.data.polygons:h.update(array.array('i',p.vertices).tobytes())
    h.update(array.array('f',[x for row in o.matrix_world for x in row]).tobytes());return h.hexdigest()
bpy.ops.wm.open_mainfile(filepath=str(SOURCE));source_hash=geom(bpy.data.objects['TreeWoodGame'])
bpy.ops.wm.open_mainfile(filepath=str(BLEND));wood=bpy.data.objects['TreeWoodGame'];flakes=bpy.data.objects['BarkFlakesCloseup']
bvh=BVHTree.FromPolygons([v.co for v in wood.data.vertices],[p.vertices for p in wood.data.polygons])
offsets=[bvh.find_nearest(v.co)[3] for v in flakes.data.vertices]
anchor=wood.matrix_world.inverted()@Vector((-3,2.896063,1.3))
minimum=min((v.co-anchor).length for v in flakes.data.vertices)
checks={'wood_geometry_unchanged':geom(wood)==source_hash,'finite_vertices':all(math.isfinite(c) for v in flakes.data.vertices for c in v.co),'surface_offset_below_1_5mm':max(offsets)<.0015,'footprint_clearance_above_3cm':minimum>.03,'no_degenerate_faces':all(p.area>1e-10 for p in flakes.data.polygons),'one_flakes_object':len([o for o in bpy.data.objects if o.type=='MESH'])==2}
report={'checks':checks,'surface_offset_m':[min(offsets),max(offsets)],'nearest_flake_vertex_to_anchor_m':minimum}
(ROOT/'docs/development/checks/stage12_asset_checks.json').write_text(json.dumps(report,indent=2));assert all(checks.values()),report
# 製品の材質・形状から接写。Godotの比較画像とは光と法線処理が異なる。
scene=bpy.context.scene;scene.render.engine='CYCLES';scene.cycles.samples=16;scene.cycles.use_denoising=True
scene.render.resolution_x=1920;scene.render.resolution_y=1200;scene.render.resolution_percentage=100
scene.world=bpy.data.worlds.new('CheckWorld');scene.world.use_nodes=True
wn=scene.world.node_tree.nodes;wn.clear();bg=wn.new('ShaderNodeBackground');wo=wn.new('ShaderNodeOutputWorld');scene.world.node_tree.links.new(bg.outputs[0],wo.inputs['Surface']);bg.inputs[0].default_value=(.6,.7,.8,1);bg.inputs[1].default_value=.5
ld=bpy.data.lights.new('CheckSun','SUN');ld.energy=2.0;lo=bpy.data.objects.new('CheckSun',ld);scene.collection.objects.link(lo);lo.rotation_euler=(.5,-.5,-.8)
cd=bpy.data.cameras.new('CheckCamera');co=bpy.data.objects.new('CheckCamera',cd);scene.collection.objects.link(co);scene.camera=co;cd.lens=48;cd.clip_start=.001
out=ROOT/'blender/renders/environment_v012';out.mkdir(parents=True,exist_ok=True)
for name,pos,target in [('bark',(-2.9,2.45,1.40),(-3,2.896063,1.3)),('root',(-2.55,2.04,.53),(-2.75,2.86,.30))]:
    co.location=pos;co.rotation_euler=(Vector(target)-co.location).to_track_quat('-Z','Y').to_euler();scene.render.filepath=str(out/(name+'.png'));bpy.ops.render.render(write_still=True)
print('BARK_ASSET_CHECKS '+json.dumps(report),flush=True)
