"""自作の枯れ葉・小枝・小石・アブラゼミ風の抜け殻を別ファイルへ作る。"""
import argparse, hashlib, json, math, sys
from pathlib import Path
import bpy
from mathutils import Vector

ROOT=Path(__file__).resolve().parents[2]
OUT=ROOT/'godot/models/environment/details'
BLEND=ROOT/'blender/environment/Meadow_Details_v001.blend'
CHECK=ROOT/'docs/development/checks/stages27_30'
parser=argparse.ArgumentParser();parser.add_argument('--render',action='store_true')
args=parser.parse_args(sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else [])
if BLEND.exists():raise RuntimeError('既存版は上書きしません')
OUT.mkdir(parents=True,exist_ok=True);CHECK.mkdir(parents=True,exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
scene=bpy.context.scene
scene.unit_settings.system='METRIC'
def mat(name,color,rough=.85):
    m=bpy.data.materials.new(name);m.diffuse_color=(*color,1);m.use_nodes=True
    n=next(n for n in m.node_tree.nodes if n.type=='BSDF_PRINCIPLED')
    n.inputs['Base Color'].default_value=(*color,1);n.inputs['Roughness'].default_value=rough
    # 薄い葉と開口した殻の裏も描く。写真は使わない。
    m.use_backface_culling=False
    return m
mats=[mat('Leaf ochre',(.21,.105,.025)),mat('Leaf faded',(.30,.21,.065)),mat('Dry vein',(.12,.055,.014)),mat('Twig bark',(.105,.055,.022)),mat('Twig core',(.29,.19,.09)),mat('Stone warm',(.22,.235,.20)),mat('Shell amber',(.32,.14,.035),.5),mat('Shell rim',(.49,.25,.065),.45),mat('Shell interior',(.085,.030,.008),.8)]
collection=bpy.data.collections.new('Export_Details');scene.collection.children.link(collection)
class Mesh:
    def __init__(self):self.v=[];self.f=[];self.mi=[]
    def add(self,vertices,faces,mi):
        n=len(self.v);self.v.extend(vertices);self.f.extend([tuple(n+i for i in face) for face in faces]);self.mi.extend([mi]*len(faces))
    def tube(self,points,radii,mi,sides=6):
        vertices=[]
        for i,p in enumerate(points):
            tangent=Vector(points[min(i+1,len(points)-1)])-Vector(points[max(0,i-1)])
            tangent.normalize();u=tangent.cross(Vector((0,1,0)))
            if u.length<.01:u=tangent.cross(Vector((1,0,0)))
            u.normalize();v=tangent.cross(u)
            vertices.extend([tuple(Vector(p)+radii[i]*(math.cos(j*math.tau/sides)*u+math.sin(j*math.tau/sides)*v)) for j in range(sides)])
        faces=[tuple(range(sides-1,-1,-1))]
        for i in range(len(points)-1):
            for j in range(sides):a=i*sides+j;b=i*sides+(j+1)%sides;faces.append((a,b,b+sides,a+sides))
        faces.append(tuple((len(points)-1)*sides+j for j in range(sides)))
        self.add(vertices,faces,mi)
    def shell(self,rings,mi,gap=False,sides=12):
        # Godot座標で外向き法線。背中に本当の開口を残す。
        vertices=[(rx*math.cos(a*math.tau/sides),cy+ry*math.sin(a*math.tau/sides),z) for z,rx,ry,cy in rings for a in range(sides)]
        faces=[]
        for i in range(len(rings)-1):
            for j in range(sides):
                if gap and j in [2,3]:continue
                a=i*sides+j;b=i*sides+(j+1)%sides;faces.append((a,b,b+sides,a+sides))
        self.add(vertices,faces,mi)
    def finish(self,name):
        # Godot (x,y,z) -> Blender (x,-z,y)
        mesh=bpy.data.meshes.new(name);mesh.from_pydata([(x,-z,y) for x,y,z in self.v],[],self.f);mesh.update()
        ob=bpy.data.objects.new(name,mesh);collection.objects.link(ob)
        for m in mats:mesh.materials.append(m)
        for p,mi in zip(mesh.polygons,self.mi):p.material_index=mi
        return ob
assets=[]
for variant in range(2):
    m=Mesh();length=.085 if variant==0 else .058;width=.023 if variant==0 else .019
    zs=[-length*.5,-length*.29,0,length*.28,length*.5]
    widths=[0,width*.78,width,width*.62,0]
    vertices=[]
    for z,w in zip(zs,widths):
        curl=.003+.006*abs(z/length)*2
        vertices.extend([(-w,curl,z),(0,.002,z),(w,curl*.8,z)])
    faces=[]
    for i in range(4):
        n=i*3;faces.extend([(n,n+1,n+4,n+3),(n+1,n+2,n+5,n+4)])
    m.add(vertices,faces,variant)
    m.tube([(0,.003,-length*.46),(0,.004,0),(0,.004,length*.50)],[.0007,.0009,.0004],2,4)
    for z in [-.018,.0,.018]:
        if abs(z)<length*.4:
            for side in [-1,1]:m.tube([(0,.004,z),(side*width*.48,.006,z-.006)],[.0005,.0002],2,3)
    assets.append(m.finish('DryLeaf_'+('A' if variant==0 else 'B')))
for variant in range(2):
    m=Mesh();length=.17 if variant==0 else .105
    m.tube([(-length*.5,.007,0),(0,.011,.008),(length*.5,.012,-.006)],[.006,.004,.0023],3)
    m.tube([(0,.011,.008),(length*.20,.013,.05)],[.003,.001],3)
    m.tube([(-length*.5-.0001,.007,0),(-length*.5+.001,.007,0)],[.0055,.0055],4)
    assets.append(m.finish('Twig_'+('A' if variant==0 else 'B')))
for variant in range(2):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1,radius=1)
    ob=bpy.context.object;ob.name='Pebble_'+('A' if variant==0 else 'B')
    for c in list(ob.users_collection):c.objects.unlink(ob)
    collection.objects.link(ob)
    for v in ob.data.vertices:v.co=(v.co.x*.024,v.co.y*.018,v.co.z*.013+.010)
    ob.data.materials.append(mats[5]);assets.append(ob)
# 幼虫の殻。体長30mm、6脚、太い前腿、短い翅芽、腹節、背中の開口。
m=Mesh()
abdomen=[(-.001,.0066,.0045,.006),(.001,.0068,.0047,.006),(.003,.0065,.0045,.006),(.005,.006,.0042,.006),(.007,.0055,.004,.006),(.009,.0047,.0035,.006),(.011,.0034,.0027,.006),(.014,.0006,.001,.0055)]
m.shell(abdomen,6)
for z,rx,ry,cy in abdomen[1:-1]:
    points=[(rx*math.cos(j*math.tau/12),cy+ry*math.sin(j*math.tau/12),z) for j in range(13)]
    m.tube(points,[.00022]*13,7,4)
m.shell([(-.010,.0072,.0035,.007),(-.008,.0078,.005,.007),(-.004,.0075,.0052,.007),(-.001,.0066,.0045,.006)],6,True)
# 内側は一段低い暗い壁。背中の裂け目そのものは塞がない。
m.shell([(-.009,.0058,.0032,.006),(-.004,.0060,.0035,.006),(-.001,.0054,.0032,.006)],8,True)
for side in [-1,1]:
    m.tube([(side*.0036,.010,-.010),(side*.0040,.0115,-.006),(side*.0035,.010,-.001)],[.00045]*3,7,4)
    # 畳まれた小さな翅芽は成虫の大きな翅とは区別する。
    first=len(m.v)
    m.shell([(-.007,.001,.001,.006),(-.004,.002,.0013,.006),(.001,.001,.0007,.005)],7)
    m.v[first:]=[(x+side*.0068,y,z) for x,y,z in m.v[first:]]
    # 眼の殻も同じ琥珀色。黒い生体の複眼にはしない。
    m.tube([(side*.005,.007,-.012),(side*.008,.007,-.012)],[.0021,.0018],7,8)
    # 触角7区間、3節目を長くする。微細な毛は省略。
    points=[(side*.004,.008,-.015),(side*.0045,.008,-.0157),(side*.005,.008,-.0164),(side*.006,.008,-.0184),(side*.0064,.0077,-.019),(side*.0068,.0073,-.0197),(side*.0071,.007,-.0203),(side*.0073,.0068,-.0208)]
    m.tube(points,[.00035,.00034,.00032,.00029,.00025,.00021,.00017,.0001],6,4)
    for leg in range(3):
        z=-.009+leg*.004
        a=(side*.004,.004,z);b=(side*(.010 if leg==0 else .009),.006,z-.003)
        c=(side*(.011 if leg==0 else .013),.001,z+(-.007 if leg==0 else .003))
        m.tube([a,b,c],[.0011,.0020 if leg==0 else .00075,.00055],6)
        m.tube([c,(c[0]*.95,-.0001,c[2]-.002)],[.00055,.00015],7,4)
        if leg==0:
            m.tube([(side*.008,.004,z-.001),(side*.0065,.003,z-.004)],[.0012,.0001],7,4)
m.shell([(-.016,.001,.001,.007),(-.014,.0058,.0028,.007),(-.010,.0072,.0035,.007)],6,True)
assets.append(m.finish('Exuvia'))
bpy.ops.object.select_all(action='DESELECT')
for ob in assets:ob.select_set(True)
bpy.context.view_layer.objects.active=assets[-1]
bpy.ops.export_scene.gltf(filepath=str(OUT/'meadow_details_v001.glb'),export_format='GLB',use_selection=True,export_yup=True,export_animations=False)
report={'version':1,'provenance':'authored procedural geometry and solid colors; no downloaded textures','exuvia_body_length_m':.030,'assets':{}}
for ob in assets:
    ob.data.calc_loop_triangles();report['assets'][ob.name]={'triangles':len(ob.data.loop_triangles),'vertices':len(ob.data.vertices)}
(OUT/'details_manifest_v001.json').write_text(json.dumps(report,ensure_ascii=False,indent=2)+'\n')
# 原寸素材は原点・縮尺1のまま保存し、見本だけを別コレクションへ複製する。
collection.hide_render=True;collection.hide_viewport=True
showcase=bpy.data.collections.new('Preview_Showcase');scene.collection.children.link(showcase)
for i,source in enumerate(assets):
    ob=source.copy();ob.name='Preview_'+source.name;showcase.objects.link(ob)
    if i<len(assets)-1:ob.location=((i%3)*.20-.2,(i//3)*.18,0)
    else:ob.location=(0,-.18,0);ob.scale=(3,3,3);ob['preview_scale_only']=3
floor=mat('Preview ground',(.16,.19,.12))
bpy.ops.mesh.primitive_plane_add(size=200);bpy.context.object.data.materials.append(floor)
light=bpy.data.lights.new('Softbox','AREA');light.energy=12;light.shape='DISK';light.size=1
ob=bpy.data.objects.new('Softbox',light);scene.collection.objects.link(ob);ob.location=(.1,-.1,.7)
camera=bpy.data.cameras.new('DetailsCamera');cam=bpy.data.objects.new('DetailsCamera',camera);scene.collection.objects.link(cam)
cam.location=(.35,-.62,.66);cam.rotation_euler=(Vector((0,0,0))-cam.location).to_track_quat('-Z','Y').to_euler();camera.type='ORTHO';camera.ortho_scale=.78;scene.camera=cam
scene.render.engine='CYCLES';scene.cycles.samples=24;scene.render.resolution_x=1920;scene.render.resolution_y=1200;scene.render.resolution_percentage=100
for screen in bpy.data.screens:
    for area in screen.areas:
        if area.type=='VIEW_3D':area.spaces.active.region_3d.view_perspective='CAMERA';area.spaces.active.shading.type='MATERIAL'
bpy.ops.wm.save_as_mainfile(filepath=str(BLEND))
if args.render:
    scene.render.filepath=str(CHECK/'blender_details.png');bpy.ops.render.render(write_still=True)
print('DETAILS_ASSETS '+json.dumps(report),flush=True)
