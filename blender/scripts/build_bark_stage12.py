"""接写の幹・根・太枝へ三方向投影用座標と薄い樹皮片を加える。原本は読取専用。"""
from pathlib import Path
import bpy, hashlib, json, math, random, array
from mathutils import Vector
from mathutils.bvhtree import BVHTree
ROOT=Path(__file__).resolve().parents[2]
SOURCE=ROOT/'blender/environment/Meadow_Observation_v004.blend'
BLEND=ROOT/'blender/environment/Tree_Bark_Closeup_v001.blend'
GLB=ROOT/'godot/models/environment/tree_bark_closeup_v001.glb'
for p in [BLEND,GLB]:
    if p.exists():raise RuntimeError(f'過去版を上書きしません: {p}')
sha=hashlib.sha256(SOURCE.read_bytes()).hexdigest()
bpy.ops.wm.open_mainfile(filepath=str(SOURCE))
wood=bpy.data.objects['TreeWoodGame'];bpy.context.view_layer.update()
def geom(o):
    h=hashlib.sha256()
    for v in o.data.vertices:h.update(array.array('f',v.co).tobytes())
    for p in o.data.polygons:h.update(array.array('i',p.vertices).tobytes())
    h.update(array.array('f',[x for row in o.matrix_world for x in row]).tobytes());return h.hexdigest()
before=geom(wood)
bvh=BVHTree.FromPolygons([v.co for v in wood.data.vertices],[p.vertices for p in wood.data.polygons],all_triangles=False)
anchor=wood.matrix_world.inverted()@Vector((-3,2.896063,1.3))
rng=random.Random(12013);verts=[];faces=[];depths=[];centres=[]
# 足場近辺の幹面だけ。全周や上部へ細片を複製せず、最大高さ2mmの浅い板。
for iz in range(42):
    z=.58+iz*.033+rng.uniform(-.009,.009)
    for ia in range(45):
        a=-math.pi/2+(ia-22)*.022+rng.uniform(-.006,.006)
        radial=Vector((math.cos(a),math.sin(a),0))
        hit,normal,idx,dist=bvh.ray_cast(radial*2.0+Vector((0,0,z)),-radial,1.7)
        if hit is None or normal.dot(radial)<.55 or (hit-anchor).length<.055:continue
        tangent=Vector((0,0,1)).cross(normal).normalized();up=normal.cross(tangent).normalized()
        width=rng.uniform(.009,.018);height=rng.uniform(.023,.038);depth=rng.uniform(.00045,.0013)
        # 角を実際の幹へ再投影。傾斜した根や元メッシュの面境界でも浮かせない。
        points=[]
        for x,y,lift in [(-.5,-.5,0),(.5,-.5,0),(-.46,.5,0),(.45,.5,0),(0,-.24,1),(0,.30,.8)]:
            guess=hit+tangent*(x*width)+up*(y*height)
            loc,n,_,_=bvh.find_nearest(guess)
            points.append(loc+n*(.00008+depth*lift))
        start=len(verts);verts.extend(points)
        faces.extend(tuple(start+j for j in f) for f in [(0,1,4),(1,3,5,4),(3,2,5),(2,0,4,5)])
        depths.append(depth);centres.append(list(hit))
mesh=bpy.data.meshes.new('BarkFlakesCloseup');mesh.from_pydata(verts,[],faces);mesh.update()
flakes=bpy.data.objects.new('BarkFlakesCloseup',mesh);bpy.context.scene.collection.objects.link(flakes);flakes.matrix_world=wood.matrix_world.copy()
# Blenderでも画像＋box projectionで接写確認できる。Godotは同じ作者生成画像を三方向混合。
mat=bpy.data.materials.new('Bark_Triplanar_v012');mat.use_nodes=True
nodes=mat.node_tree.nodes;links=mat.node_tree.links
bsdf=next(n for n in nodes if n.type=='BSDF_PRINCIPLED');bsdf.inputs['Roughness'].default_value=.94
bsdf.inputs['Specular IOR Level'].default_value=.22
coords=nodes.new('ShaderNodeTexCoord');mapping=nodes.new('ShaderNodeVectorMath');mapping.operation='MULTIPLY';mapping.inputs[1].default_value=(2.5,2.5,1.25)
links.new(coords.outputs['Object'],mapping.inputs[0])
tex=nodes.new('ShaderNodeTexImage');tex.image=bpy.data.images.get('bark_closeup_color_v003');tex.projection='BOX';tex.projection_blend=.25
links.new(mapping.outputs['Vector'],tex.inputs['Vector']);links.new(tex.outputs['Color'],bsdf.inputs['Base Color'])
wood.data.materials.clear();wood.data.materials.append(mat);mesh.materials.append(mat)
for poly in wood.data.polygons:poly.material_index=0
assert geom(wood)==before
bpy.ops.object.select_all(action='DESELECT')
for o in [wood,flakes]:o.hide_set(False);o.hide_render=False;o.select_set(True)
bpy.context.view_layer.objects.active=wood
bpy.ops.export_scene.gltf(filepath=str(GLB),export_format='GLB',use_selection=True,export_animations=False,export_cameras=False,export_lights=False,export_vertex_color='NONE')
mesh.calc_loop_triangles()
report={'source_sha256':sha,'wood_geometry_hash':before,'wood_geometry_unchanged':True,'flakes':len(depths),'triangles':len(mesh.loop_triangles),'height_m':[min(depths),max(depths)],'max_surface_offset_m':max(depths)+.00008,'anchor_exclusion_m':.055,'region_local_z_m':[.58,1.96],'region_angle_radians':[-2.0658,-1.0758],'notes':['足場の周囲55mmは細片を避ける。衝突と蝉の足場は元の幹のまま。','細片は幹の近くの小領域だけ。カメラ距離による表示はGodotで制御。','Blenderはbox投影、Godotは法線も含む三方向混合。完全に同じレンダーではない。']}
(ROOT/'docs/development/checks/stage12_asset_report.json').write_text(json.dumps(report,ensure_ascii=False,indent=2))
for o in list(bpy.context.scene.objects):
    if o not in [wood,flakes]:bpy.data.objects.remove(o,do_unlink=True)
bpy.data.orphans_purge(do_recursive=True)
bpy.ops.wm.save_as_mainfile(filepath=str(BLEND))
assert hashlib.sha256(SOURCE.read_bytes()).hexdigest()==sha
print('BARK_STAGE12_ASSET '+json.dumps(report),flush=True)
