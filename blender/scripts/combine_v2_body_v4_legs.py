# 蝉Final: v2 の体と翅に、v4 の脚（腹側の中央から生えて体の下にたたむ形）を組み合わせる
#
# 使い方:
#   Blender -b Aburazemi_LowPoly_v2.blend --python combine_v2_body_v4_legs.py -- <v4.blend> <出力.blend>
#
# v3 以降は体を平たく縮めていた（腹は幅0.8倍・厚み0.75倍）。脚もそれに合わせて小さくなっているので、
# v2 の厚い体に合わせて大きさを戻し、足裏が v2 と同じ高さになるまで下げる。

import bpy
import sys
from mathutils import Matrix

argv = sys.argv[sys.argv.index("--") + 1:]
LEG_SOURCE, OUT_BLEND = argv[0], argv[1]
LEGS = [f"Leg_{s}{i}" for s in "LR" for i in (1, 2, 3)]
LEG_SCALE = 1.25


def lowest(names):
    return min((bpy.data.objects[n].matrix_world @ v.co).z for n in names for v in bpy.data.objects[n].data.vertices)


def remove_object(name):
    o = bpy.data.objects.get(name)
    if o is None:
        return
    mesh = o.data
    bpy.data.objects.remove(o, do_unlink=True)
    if mesh.users == 0:
        bpy.data.meshes.remove(mesh)


root = bpy.data.objects["Aburazemi"]
collection = bpy.data.objects["Abdomen"].users_collection[0]
old_ground = lowest(LEGS)
known_materials = {m.name: m for m in bpy.data.materials}

for name in LEGS + ["Cube"]:
    remove_object(name)

with bpy.data.libraries.load(LEG_SOURCE, link=False) as (src, dst):
    dst.meshes = [n for n in LEGS if n in src.meshes]
assert len(dst.meshes) == len(LEGS), "脚のメッシュが見つからない"

for mesh in dst.meshes:                             # 付け根（最初の輪）の前後位置を保ったまま拡大する
    root_y = sum(v.co.y for v in mesh.vertices[:6]) / 6
    pivot = Matrix.Translation((0, root_y, 0))
    mesh.transform(pivot @ Matrix.Scale(LEG_SCALE, 4) @ pivot.inverted())
new_ground = min(v.co.z for m in dst.meshes for v in m.vertices)
drop = Matrix.Translation((0, 0, old_ground - new_ground))
for name, mesh in zip(LEGS, dst.meshes):
    mesh.transform(drop)
    mesh.name = name
    for i, mat in enumerate(mesh.materials):       # 同じ名前のマテリアルは元からあるものを使う
        base = mat.name.rsplit(".", 1)[0]
        if mat.name not in known_materials and base in known_materials:
            mesh.materials[i] = known_materials[base]
    o = bpy.data.objects.new(name, mesh)
    collection.objects.link(o)
    o.parent = root

for mat in [m for m in bpy.data.materials if m.users == 0 and m.name not in known_materials]:
    bpy.data.materials.remove(mat)

bpy.ops.wm.save_as_mainfile(filepath=OUT_BLEND)
print(f"COMBINE_DONE legs dropped {1000 * (new_ground - old_ground):.2f}mm, ground z={1000 * old_ground:.2f}mm")
