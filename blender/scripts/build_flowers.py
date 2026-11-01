# 蝉Final: 夏の花を作る道具（案126・第38段階）
#
# 使い方:
#   Blender -b --factory-startup --python build_flowers.py -- <出力.blend> <出力.glb> [確認画像.png]
#
# 1本のスクリプトで「花の種類 × 時期（つぼみ・満開・しおれ）」を数値から作る。
# 種類や時期を足すときは、下の SPECS / STATES に1行足すだけでよい（1つずつ手で作らない）。
# 色は頂点カラー（マテリアル1つ）。Godot では flower_field.gd が並べて、草と同じ風で揺らす。
# 単位はメートル。根元が原点、上が +Z（glTF では +Y）。

import bpy
import bmesh
import math
import random
import sys
from mathutils import Vector, Matrix

argv = sys.argv[sys.argv.index("--") + 1:]
OUT_BLEND, OUT_GLB = argv[0], argv[1]
OUT_PNG = argv[2] if len(argv) > 2 else ""

# ---------------------------------------------------------------- 色（蝉Final の明るい夏の色に寄せる）
C = {
    "stem": (0.30, 0.52, 0.20), "leaf": (0.26, 0.48, 0.17), "leaf_dark": (0.20, 0.38, 0.14),
    "dry": (0.55, 0.42, 0.22), "dry_dark": (0.38, 0.27, 0.14),
    "sun_petal": (0.98, 0.78, 0.10), "sun_disk": (0.33, 0.20, 0.08), "sun_back": (0.30, 0.45, 0.16),
    "white": (0.96, 0.95, 0.90), "yellow": (0.98, 0.84, 0.25),
    "blue": (0.20, 0.38, 0.92), "bud": (0.40, 0.58, 0.22),
}

# ---------------------------------------------------------------- 種類（数値だけで決める）
SPECS = {
    "sunflower": dict(height=1.55, stem_r=0.013, leaves=7, leaf_len=0.20, leaf_w=0.17, heads=1,
                      head_r=0.085, petals=16, petal_len=0.075, petal_w=0.038, branch=0.0),
    # ヒメジョオン：実物の花は約2cm。ゲームの距離で見えるよう、花を1.5倍・数を多めにしている
    "himejoon": dict(height=0.55, stem_r=0.0030, leaves=6, leaf_len=0.075, leaf_w=0.018, heads=10,
                     head_r=0.0060, petals=9, petal_len=0.0130, petal_w=0.0045, branch=0.075),
    "tsuyukusa": dict(height=0.20, stem_r=0.0028, leaves=4, leaf_len=0.06, leaf_w=0.016, heads=1,
                      head_r=0.003, petals=2, petal_len=0.017, petal_w=0.014, branch=0.0),
}
# 時期：頭の大きさ・開き・うなだれ・色の枯れ具合
STATES = {
    "bud":   dict(open=0.0, scale=0.55, droop=5.0, dry=0.0),
    "bloom": dict(open=1.0, scale=1.0, droop=12.0, dry=0.0),
    "wilt":  dict(open=0.55, scale=0.95, droop=70.0, dry=0.85),
}


def mix(a, b, t):
    return tuple(a[i] * (1 - t) + b[i] * t for i in range(3))


class Builder:
    def __init__(self):
        self.bm = bmesh.new()
        self.col = self.bm.loops.layers.color.new("Col")

    def face(self, pts, color):
        verts = [self.bm.verts.new(p) for p in pts]
        f = self.bm.faces.new(verts)
        for loop in f.loops:
            loop[self.col] = (*color, 1.0)
        return f

    def tube(self, path, radius, color, sides=6):
        """path に沿った細い筒（茎）"""
        rings = []
        for k, p in enumerate(path):
            d = (path[min(k + 1, len(path) - 1)] - path[max(k - 1, 0)]).normalized()
            side = d.cross(Vector((0, 0, 1)) if abs(d.z) < 0.95 else Vector((1, 0, 0))).normalized()
            up = side.cross(d).normalized()
            r = radius * (1.0 - 0.35 * k / max(1, len(path) - 1))
            rings.append([p + (side * math.cos(a) + up * math.sin(a)) * r
                          for a in [math.tau * i / sides for i in range(sides)]])
        for k in range(len(rings) - 1):
            for i in range(sides):
                j = (i + 1) % sides
                self.face([rings[k][i], rings[k][j], rings[k + 1][j], rings[k + 1][i]], color)

    def leaf(self, base, direction, length, width, color, curl=0.25):
        """菱形を折った葉（4枚の三角）。direction は葉先の向き"""
        d = direction.normalized()
        side = d.cross(Vector((0, 0, 1))).normalized() if abs(d.z) < 0.98 else Vector((1, 0, 0))
        tip = base + d * length + Vector((0, 0, -curl * length))
        mid = base + d * length * 0.45
        lift = Vector((0, 0, width * 0.25))
        left, right = mid + side * width * 0.5 + lift, mid - side * width * 0.5 + lift
        self.face([base, right, mid], color)
        self.face([base, mid, left], color)
        self.face([mid, right, tip], color)
        self.face([mid, tip, left], color)

    def disc(self, center, normal, radius, color, sides=10, depth=0.0, back=None):
        n = normal.normalized()
        side = n.cross(Vector((0, 0, 1)) if abs(n.z) < 0.95 else Vector((1, 0, 0))).normalized()
        up = side.cross(n).normalized()
        ring = [center + (side * math.cos(a) + up * math.sin(a)) * radius
                for a in [math.tau * i / sides for i in range(sides)]]
        front = center + n * depth
        for i in range(sides):
            self.face([front, ring[i], ring[(i + 1) % sides]], color)
        if back:
            rear = center - n * max(depth, radius * 0.25)
            for i in range(sides):
                self.face([rear, ring[(i + 1) % sides], ring[i]], back)
        return side, up

    def petals(self, center, normal, inner, length, width, count, color, open_amount, cup=0.0):
        """頭のまわりの花びら。open_amount=0 で上へ閉じ、1 で横へ開く"""
        n = normal.normalized()
        side = n.cross(Vector((0, 0, 1)) if abs(n.z) < 0.95 else Vector((1, 0, 0))).normalized()
        up = side.cross(n).normalized()
        tilt = math.radians(80) * (1.0 - open_amount) + math.radians(cup)
        for i in range(count):
            a = math.tau * (i + 0.5 * (i % 2)) / count
            radial = side * math.cos(a) + up * math.sin(a)
            out = (radial * math.cos(tilt) + n * math.sin(tilt)).normalized()
            tangent = radial.cross(n).normalized()
            base = center + radial * inner
            tip = base + out * length
            w = tangent * width * 0.5
            self.face([base, base + out * length * 0.45 + w, tip, base + out * length * 0.45 - w], color)

    def to_object(self, name, collection):
        mesh = bpy.data.meshes.new(name)
        self.bm.normal_update()
        self.bm.to_mesh(mesh)
        self.bm.free()
        if mesh.color_attributes.get("Col"):
            mesh.color_attributes.active_color = mesh.color_attributes["Col"]
            mesh.color_attributes.render_color_index = mesh.color_attributes.active_color_index
        o = bpy.data.objects.new(name, mesh)
        collection.objects.link(o)
        return o


def stem_path(height, lean, steps, rnd):
    pts, p = [], Vector((0, 0, 0))
    for k in range(steps + 1):
        t = k / steps
        pts.append(Vector((lean.x * t * t, lean.y * t * t, height * t)))
    return pts


def build(kind, state, seed=1):
    s, st = SPECS[kind], STATES[state]
    rnd = random.Random(seed)
    b = Builder()
    dry = st["dry"]
    stem_c = mix(C["stem"], C["dry"], dry)
    leaf_c = mix(C["leaf"], C["dry"], dry)
    leaf_d = mix(C["leaf_dark"], C["dry_dark"], dry)
    h = s["height"] * (0.8 if state == "bud" else 1.0)
    lean = Vector((0.04 * h, 0.0, 0.0))
    path = stem_path(h, lean, 7 if kind == "sunflower" else 4, rnd)
    b.tube(path, s["stem_r"], stem_c, sides=6 if kind == "sunflower" else 4)
    # 葉：茎の下から互い違いに
    for i in range(s["leaves"]):
        t = 0.12 + 0.62 * i / max(1, s["leaves"] - 1)
        k = t * (len(path) - 1)
        p = path[int(k)].lerp(path[min(int(k) + 1, len(path) - 1)], k - int(k))
        a = math.radians(137.5 * i)
        d = Vector((math.cos(a), math.sin(a), 0.35 - 0.5 * dry))
        scale = 1.0 - 0.45 * t
        b.leaf(p, d, s["leaf_len"] * scale, s["leaf_w"] * scale, leaf_c if i % 2 else leaf_d, curl=0.3 + 0.5 * dry)
    top = path[-1]
    # 頭：時期ごとの大きさ・開き・うなだれ
    heads = []
    if s["heads"] == 1:
        heads.append((top, Vector((1, 0, 0))))
    else:
        for i in range(s["heads"]):
            a = math.tau * i / s["heads"] + rnd.uniform(-0.3, 0.3)
            off = Vector((math.cos(a), math.sin(a), 0)) * s["branch"] * rnd.uniform(0.4, 1.0)
            tip = top + off + Vector((0, 0, rnd.uniform(-0.01, 0.04)))
            b.tube([top - Vector((0, 0, 0.06)), tip], s["stem_r"] * 0.6, stem_c, sides=3)
            heads.append((tip, off.normalized() if off.length > 0 else Vector((1, 0, 0))))
    for hp, out in heads:
        droop = math.radians(st["droop"] + rnd.uniform(-4, 4))
        face_dir = (Vector((out.x, out.y, 0)).normalized() * math.sin(math.radians(90) - droop * 0.0) * 0.0
                    + Vector((0, 0, 1)) * math.cos(droop) + Vector((out.x, out.y, 0)).normalized() * math.sin(droop)).normalized()
        if kind == "sunflower":                      # ひまわりは横（+X）を向いて咲き、しおれると下を向く
            base_dir = Vector((1, 0, 0.35)).normalized()
            if state == "bud":
                base_dir = Vector((0.3, 0, 1)).normalized()
            face_dir = (base_dir * math.cos(droop * 0.9) + Vector((0, 0, -1)) * math.sin(droop * 0.9)).normalized()
        r = s["head_r"] * st["scale"]
        if state == "bud":
            b.disc(hp, face_dir, r * 0.9, C["bud"], sides=8, depth=r * 0.9, back=C["bud"])
            b.petals(hp, face_dir, r * 0.6, s["petal_len"] * 0.5, s["petal_w"], max(5, s["petals"] // 2),
                     C["bud"], 0.0)
            continue
        if kind == "sunflower":
            disk_c = mix(C["sun_disk"], C["dry_dark"], dry * 0.5)
            b.disc(hp, face_dir, r, disk_c, sides=12, depth=r * 0.15, back=mix(C["sun_back"], C["dry"], dry))
            petal_c = mix(C["sun_petal"], C["dry"], dry)
            count = s["petals"] if dry < 0.5 else s["petals"] // 2
            b.petals(hp, face_dir, r * 0.95, s["petal_len"] * (1 - 0.35 * dry), s["petal_w"], count,
                     petal_c, st["open"], cup=-15 * dry)
        elif kind == "himejoon":
            b.disc(hp, face_dir, r, mix(C["yellow"], C["dry"], dry), sides=6, depth=r * 0.4)
            b.petals(hp, face_dir, r * 0.9, s["petal_len"], s["petal_w"], s["petals"],
                     mix(C["white"], C["dry"], dry), st["open"])
        else:                                        # ツユクサ：青い2枚の丸い花びらと小さな白い1枚
            side = face_dir.cross(Vector((0, 0, 1))).normalized()
            blue = mix(C["blue"], C["dry_dark"], dry)
            for sg in (-1, 1):
                c = hp + side * sg * s["petal_len"] * 0.45 + Vector((0, 0, s["petal_len"] * 0.25))
                b.disc(c, face_dir, s["petal_len"] * 0.5 * (1 - 0.5 * dry), blue, sides=7)
            b.disc(hp - Vector((0, 0, s["petal_len"] * 0.25)), face_dir, s["petal_len"] * 0.22,
                   mix(C["white"], C["dry"], dry), sides=5)
            b.leaf(hp - Vector((0, 0, 0.004)), face_dir * -0.3 + Vector((0, 0, -0.2)), 0.012, 0.010,
                   leaf_c, curl=0.1)                  # 花を包む苞（ほう）
    return b


# ---------------------------------------------------------------- 組み立てて書き出す
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
col = bpy.data.collections.new("Flowers")
scene.collection.children.link(col)
mat = bpy.data.materials.new("FlowerVertexColor")
mat.use_nodes = True
nodes, links = mat.node_tree.nodes, mat.node_tree.links
bsdf = next(n for n in nodes if n.type == "BSDF_PRINCIPLED")
attr = nodes.new("ShaderNodeVertexColor")
attr.layer_name = "Col"
links.new(attr.outputs["Color"], bsdf.inputs["Base Color"])
bsdf.inputs["Roughness"].default_value = 0.9

objects, stats = [], {}
for kind in SPECS:
    for state in STATES:
        o = build(kind, state).to_object(f"Flower_{kind}_{state}", col)
        o.data.materials.append(mat)
        objects.append(o)
        stats[o.name] = len(o.data.polygons)
# 並べて置く（確認画像用。glb では各部品の原点は根元のまま）
for i, o in enumerate(objects):
    o["kind"], o["state"] = o.name.split("_")[1], o.name.split("_")[2]

bpy.ops.wm.save_as_mainfile(filepath=OUT_BLEND)
for o in objects:
    o.select_set(True)
kwargs = dict(filepath=OUT_GLB, export_format="GLB", use_selection=True, export_yup=True, export_apply=True)
try:
    bpy.ops.export_scene.gltf(**kwargs, export_vertex_color="ACTIVE")
except TypeError:
    bpy.ops.export_scene.gltf(**kwargs)

# ---------------------------------------------------------------- 確認画像（種類ごとに1行、時期ごとに1列）
if OUT_PNG:
    for i, kind in enumerate(SPECS):
        for j, state in enumerate(STATES):
            o = bpy.data.objects[f"Flower_{kind}_{state}"]
            size = SPECS[kind]["height"]
            o.scale = (1.0 / size,) * 3                       # 種類ごとに高さをそろえて見せる
            o.location = (j * 1.0, 0, -i * 1.25)
            o.rotation_euler = (0, 0, math.radians(-70))      # 花の正面（+X）をカメラへ
    world = bpy.data.worlds.new("bg")
    world.color = (0.80, 0.86, 0.92)
    scene.world = world
    scene.render.engine = "BLENDER_WORKBENCH"
    scene.display.shading.light = "STUDIO"
    scene.display.shading.color_type = "VERTEX"
    scene.render.resolution_x, scene.render.resolution_y = 1200, 1400
    cam_data = bpy.data.cameras.new("cam")
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = 3.9
    cam = bpy.data.objects.new("cam", cam_data)
    scene.collection.objects.link(cam)
    cam.location = (1.0, -6.0, 1.45)
    cam.rotation_euler = (math.radians(70), 0, 0)
    scene.camera = cam
    scene.render.filepath = OUT_PNG
    bpy.ops.render.render(write_still=True)

print("FLOWERS_DONE " + " ".join(f"{k}={v}" for k, v in stats.items()))
