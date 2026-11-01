# 蝉Final: アブラゼミに骨組み（リグ）とアクションを入れて .blend / .glb を出力する
#
# 使い方:
#   Blender -b <入力.blend> --python rig_and_animate.py -- <出力.blend> <出力.glb>
#
# 形（メッシュ）には手を加えない。部品名（Head, Thorax, Wing_FL ...）だけを頼りに
# 骨・ウェイト・アクションを作り直すので、形を直した新しい版にもそのまま再実行できる。
#
# 座標: 頭が +Y、背中が +Z、蝉の左が -X。単位はメートル。

import bpy
import bmesh
import math
import sys
from mathutils import Vector, Matrix, Quaternion

argv = sys.argv[sys.argv.index("--") + 1:]
OUT_BLEND, OUT_GLB = argv[0], argv[1]

FPS = 60
SIDES = ("L", "R")
WINGS = ("Wing_FL", "Wing_FR", "Wing_HL", "Wing_HR")
LEGS = tuple(f"Leg_{s}{i}" for s in SIDES for i in (1, 2, 3))
ABDOMEN_JOINTS_MM = (-6.0, -14.0, -22.0, -30.0, -36.0)
TAU = math.tau


def obj(name):
    return bpy.data.objects[name]


def side_sign(name):
    """左(-X)なら -1、右(+X)なら +1"""
    return -1.0 if ("_L" in name or name.endswith("L")) else 1.0


def islands(o):
    bm = bmesh.new()
    bm.from_mesh(o.data)
    bm.verts.ensure_lookup_table()
    seen, out = set(), []
    for v in bm.verts:
        if v.index in seen:
            continue
        stack, comp = [v], []
        seen.add(v.index)
        while stack:
            a = stack.pop()
            comp.append(a.index)
            for e in a.link_edges:
                b = e.other_vert(a)
                if b.index not in seen:
                    seen.add(b.index)
                    stack.append(b)
        out.append(sorted(comp))
    bm.free()
    return out


def mean(points):
    c = Vector((0, 0, 0))
    for p in points:
        c += p
    return c / len(points)


# ---------------------------------------------------------------- 掃除
if "Cube" in bpy.data.objects:
    cube = bpy.data.objects["Cube"]
    mesh = cube.data
    bpy.data.objects.remove(cube, do_unlink=True)
    if mesh.users == 0:
        bpy.data.meshes.remove(mesh)

scene = bpy.context.scene
scene.render.fps = FPS

# ---------------------------------------------------------------- 形の計測
ground_z = min((obj(n).matrix_world @ v.co).z for n in LEGS for v in obj(n).data.vertices)
BODY_PARTS = tuple(n for n in ("Thorax", "Pronotum") if n in bpy.data.objects)   # 前胸が別部品でない版もある
dorsal_z = max((obj(n).matrix_world @ v.co).z
               for n in BODY_PARTS + ("Head",) + WINGS for v in obj(n).data.vertices)

# 頭: いちばん大きい島（頭の本体）の後ろの端を首の位置にする
o = obj("Head")
skull = max(islands(o), key=len)
neck_y = min(o.data.vertices[i].co.y for i in skull)
face_y = max(o.data.vertices[i].co.y for i in skull)
abd_z = mean([v.co for v in obj("Abdomen").data.vertices]).z

# 脚: 太い筒の島が 6 頂点ずつの輪になっている。輪の中心が関節。
leg_info = {}
for name in LEGS:
    o = obj(name)
    tube = max(islands(o), key=len)
    assert len(tube) % 6 == 0, f"{name}: 脚の筒が6頂点の輪になっていない"
    rings = [tube[i:i + 6] for i in range(0, len(tube), 6)]
    centers = [mean([o.data.vertices[i].co for i in r]) for r in rings]
    for r, c in zip(rings, centers):
        assert max((o.data.vertices[i].co - c).length for i in r) < 0.004, f"{name}: 輪が崩れている"
    seg_names = ("coxa", "femur", "tibia", "tarsus")[-(len(rings) - 1):]
    leg_info[name] = dict(rings=rings, centers=centers, bones=[f"{name}_{s}" for s in seg_names])

# 翅: 膜（マテリアル0）の付け根・先端・面の向き
wing_info = {}
for name in WINGS:
    o = obj(name)
    idx = sorted({i for p in o.data.polygons if p.material_index != 1 for i in p.vertices})
    pts = [o.data.vertices[i].co.copy() for i in idx]
    ymax = max(p.y for p in pts)
    ymin = min(p.y for p in pts)
    root = mean([p for p in pts if p.y > ymax - 0.002])
    tip = mean([p for p in pts if p.y < ymin + 0.002])
    a = (tip - root).normalized()
    n = Vector((0, 0, 0))
    for p in o.data.polygons:
        if p.material_index != 1:
            n += p.normal * p.area * (1.0 if p.normal.z >= 0 else -1.0)
    n = (n - a * n.dot(a)).normalized()
    wing_info[name] = dict(root=root, tip=tip, a=a, n=n)

# ---------------------------------------------------------------- 骨組み
arm_data = bpy.data.armatures.new("Aburazemi_Rig")
arm = bpy.data.objects.new("Aburazemi_Rig", arm_data)
obj("Abdomen").users_collection[0].objects.link(arm)
arm.parent = obj("Aburazemi")
arm_data.display_type = 'STICK'
arm.show_in_front = True

bpy.context.view_layer.objects.active = arm
bpy.ops.object.mode_set(mode='EDIT')
eb = arm_data.edit_bones


def add_bone(name, head, tail, parent=None, connect=False, roll_to=None):
    b = eb.new(name)
    b.head, b.tail = Vector(head), Vector(tail)
    if parent:
        b.parent = eb[parent]
        b.use_connect = connect
    if roll_to is not None:
        b.align_roll(Vector(roll_to))
    return b


UP = (0, 0, 1)
add_bone("Root", (0, 0, ground_z), (0, 0.01, ground_z), roll_to=UP).use_deform = False
add_bone("Body", (0, 0, 0), (0, 0.01, 0), "Root", roll_to=UP)
add_bone("Head", (0, neck_y, 0), (0, face_y, 0), "Body", roll_to=UP)

mm = 0.001
prev = "Body"
for i in range(len(ABDOMEN_JOINTS_MM) - 1):
    name = f"Abdomen_{i + 1}"
    add_bone(name, (0, ABDOMEN_JOINTS_MM[i] * mm, abd_z), (0, ABDOMEN_JOINTS_MM[i + 1] * mm, abd_z),
             prev, connect=(i > 0), roll_to=UP)
    prev = name

for s in SIDES:
    o = obj(f"Operculum_{s}")
    co = [v.co for v in o.data.vertices]
    ymax, ymin = max(p.y for p in co), min(p.y for p in co)
    front = mean([p for p in co if p.y > ymax - 0.001])
    back = mean([p for p in co if p.y < ymin + 0.001])
    add_bone(f"Operculum_{s}", front, back, "Body", roll_to=UP)

for name in WINGS:
    w = wing_info[name]
    add_bone(name, w["root"], w["tip"], "Body", roll_to=w["n"])

for name in LEGS:
    info = leg_info[name]
    prev = "Body"
    for i, bname in enumerate(info["bones"]):
        add_bone(bname, info["centers"][i], info["centers"][i + 1], prev, connect=(i > 0), roll_to=UP)
        prev = bname

bpy.ops.object.mode_set(mode='OBJECT')

# ---------------------------------------------------------------- ウェイト
def bind(o, weights):
    """weights: {骨名: {頂点番号: 重み}}"""
    o.vertex_groups.clear()
    for bone, table in weights.items():
        g = o.vertex_groups.new(name=bone)
        for i, w in table.items():
            if w > 0:
                g.add([i], w, 'REPLACE')
    for m in [m for m in o.modifiers if m.type == 'ARMATURE']:
        o.modifiers.remove(m)
    o.modifiers.new("Armature", 'ARMATURE').object = arm
    o.parent = arm                       # Empty「Aburazemi」→ 骨組み → 各部品


def rigid(name, bone):
    o = obj(name)
    bind(o, {bone: {v.index: 1.0 for v in o.data.vertices}})


for name in BODY_PARTS:
    rigid(name, "Body")
rigid("Head", "Head")
for s in SIDES:
    rigid(f"Operculum_{s}", f"Operculum_{s}")
for name in WINGS:
    rigid(name, name)

# 腹: 節の境目で半分ずつ混ぜる。胸との付け根の輪は胸に固定して隙間を作らない。
o = obj("Abdomen")
weights = {"Body": {}, **{f"Abdomen_{i + 1}": {} for i in range(4)}}
J = ABDOMEN_JOINTS_MM
for v in o.data.vertices:
    y = v.co.y / mm
    if y > J[0] - 1.0:
        weights["Body"][v.index] = 1.0
        continue
    seg = 3
    for i in range(1, 4):
        if abs(y - J[i]) < 1.0:          # 節の境目
            weights[f"Abdomen_{i}"][v.index] = 0.5
            weights[f"Abdomen_{i + 1}"][v.index] = 0.5
            seg = None
            break
        if y > J[i]:
            seg = i - 1
            break
    if seg is not None:
        weights[f"Abdomen_{seg + 1}"][v.index] = 1.0
bind(o, weights)

for name in LEGS:
    o, info = obj(name), leg_info[name]
    bones, rings = info["bones"], info["rings"]
    weights = {b: {} for b in bones}
    in_tube = set()
    for k, ring in enumerate(rings):
        for i in ring:
            in_tube.add(i)
            if k == 0:
                weights[bones[0]][i] = 1.0
            elif k >= len(bones):
                weights[bones[-1]][i] = 1.0
            else:
                weights[bones[k - 1]][i] = 0.5
                weights[bones[k]][i] = 0.5
    for v in o.data.vertices:            # 爪は先端の骨へ
        if v.index not in in_tube:
            weights[bones[-1]][v.index] = 1.0
    bind(o, weights)

# ---------------------------------------------------------------- ポーズの道具
REST = {b.name: b.matrix_local.to_3x3() for b in arm_data.bones}
for pb in arm.pose.bones:
    pb.rotation_mode = 'QUATERNION'


def rot(axis, deg):
    return Matrix.Rotation(math.radians(deg), 3, Vector(axis))


X, Y, Z = (1, 0, 0), (0, 1, 0), (0, 0, 1)
IDENT = Matrix.Identity(3)


def wing_rot(name, stroke=0.0, sweep=0.0, pitch=0.0, spread=1.0):
    """翅をたたんだ状態(spread=0)から、横に広げた状態(spread=1)までを作る。
    stroke: 打ち上げ角(+で背中側)、sweep: 前への振り、pitch: 前縁を下げるひねり（度）"""
    w = wing_info[name]
    sg = side_sign(name)
    a, n = w["a"], w["n"]
    ph, sw, pt = math.radians(stroke), math.radians(sweep), math.radians(pitch)
    s = Vector((sg * math.cos(ph) * math.cos(sw), math.cos(ph) * math.sin(sw), math.sin(ph))).normalized()
    up = Vector((0, math.sin(pt), math.cos(pt)))
    n2 = (up - s * up.dot(s)).normalized()

    def frame(axis, normal):
        m = Matrix((axis, normal.cross(axis), normal))
        m.transpose()
        return m

    full = frame(s, n2) @ frame(a, n).transposed()
    return Quaternion().slerp(full.to_quaternion(), spread).to_matrix()


def leg_pose(name, lift=0.0, swing=0.0, curl=()):
    """lift: 外へ開く(+)/体の下へ寄せる(-)、swing: 前へ(+)、curl: 各関節を曲げる(+)/伸ばす(-)"""
    info = leg_info[name]
    sg = side_sign(name)
    c = info["centers"]
    out = {info["bones"][0]: rot(Z, sg * swing) @ rot(Y, -sg * lift)}
    for i in range(1, len(info["bones"])):
        hinge = (c[i] - c[i - 1]).cross(c[i + 1] - c[i]).normalized()
        k = i - 1 + (len(curl) - (len(info["bones"]) - 1)) if len(curl) else 0
        ang = curl[k] if 0 <= k < len(curl) else 0.0
        out[info["bones"][i]] = rot(hinge, ang)
    return out


def bump(t, center, width):
    """t が center の前後 width の間だけ 0→1→0 と盛り上がる"""
    d = abs(((t - center + 0.5) % 1.0) - 0.5) / width
    return 0.5 * (1 + math.cos(math.pi * d)) if d < 1 else 0.0


def wave(t, cycles, phase=0.0):
    return math.sin(TAU * (cycles * t + phase))


BACK_DROP = Vector((0, 0, ground_z + dorsal_z))   # 仰向けで背中が地面に付く高さ


def on_back(roll=0.0, yaw=0.0, pitch=0.0, lift=0.0):
    return dict(rot=rot(Z, yaw) @ rot(Y, 180 + roll) @ rot(X, pitch),
                loc=BACK_DROP + Vector((0, 0, lift)))


# ---------------------------------------------------------------- 各アクション（t は 0〜1 でひと回り）
def act_idle(t):
    p = {"Abdomen_1": rot(X, 0.8 * wave(t, 1)), "Abdomen_2": rot(X, 0.6 * wave(t, 1, 0.1)),
         "Head": rot(X, 0.8 * wave(t, 1, 0.3))}
    p.update(leg_pose("Leg_L1", lift=9 * bump(t, 0.62, 0.07), curl=(0, -8 * bump(t, 0.62, 0.07))))
    p.update(leg_pose("Leg_R2", lift=5 * bump(t, 0.2, 0.06)))
    return p


def act_sing(t):
    """鳴く: 翅ではなくお腹（発音膜のある付け根）を下げて震わせる。翅は少し浮いて共振する"""
    env = 0.6 + 0.4 * wave(t, 1, -0.25)          # 鳴き声のうねり
    hf, hf2 = wave(t, 45), wave(t, 45, 0.3)      # 発音膜の細かい震え（15Hz相当）
    p = {
        "Body": dict(loc=Vector((0, 0, 0.0001 * hf * env))),
        "Abdomen_1": dict(rot=rot(X, 5.5 * env + 1.6 * hf * env), scale=(1 + 0.06 * hf * env, 1, 1 + 0.06 * hf * env)),
        "Abdomen_2": dict(rot=rot(X, 3.0 * env + 1.0 * hf2 * env), scale=(1 + 0.035 * hf2 * env, 1, 1 + 0.035 * hf2 * env)),
        "Abdomen_3": rot(X, 2.0 * env + 0.6 * hf * env),
        "Abdomen_4": rot(X, 1.5 * env),
        "Head": rot(X, -1.5 * env),
    }
    for s in SIDES:
        p[f"Operculum_{s}"] = rot(X, 4.0 * env + 3.0 * hf2 * env)
        p[f"Wing_F{s}"] = wing_rot(f"Wing_F{s}", stroke=5, sweep=-60, spread=0.06 * env + 0.014 * hf * env)
        p[f"Wing_H{s}"] = wing_rot(f"Wing_H{s}", stroke=5, sweep=-60, spread=0.035 * env + 0.008 * hf2 * env)
    return p


def tucked_legs(amount=1.0, wiggle=0.0, t=0.0):
    p = {}
    for k, name in enumerate(LEGS):
        w = wiggle * wave(t, 2 + k % 3, k * 0.17)
        p.update(leg_pose(name, lift=(-12 + w) * amount, curl=((22 + w) * amount, (30 + w) * amount, (25 + w) * amount)))
    return p


def act_fly(t):
    beats = 6
    st, tw = wave(t, beats), wave(t, beats, 0.25)   # tw は cos
    p = {"Body": dict(rot=rot(X, 14 + 1.5 * wave(t, 1)), loc=Vector((0, 0, 0.0006 * wave(t, beats, 0.5)))),
         "Abdomen_1": rot(X, 2 + 1.0 * st), "Abdomen_2": rot(X, 2), "Head": rot(X, -4)}
    for s in SIDES:
        p[f"Wing_F{s}"] = wing_rot(f"Wing_F{s}", stroke=12 + 52 * st, sweep=8, pitch=-22 * tw)
        p[f"Wing_H{s}"] = wing_rot(f"Wing_H{s}", stroke=10 + 46 * st, sweep=-22, pitch=-18 * tw)
    p.update(tucked_legs())
    return p


def act_fall(t):
    p = {"Body": dict(rot=rot(Y, 360 * t) @ rot(X, 22 * wave(t, 1) - 10) @ rot(Z, 14 * wave(t, 2, 0.1))),
         "Abdomen_1": rot(X, 5 * wave(t, 3)), "Abdomen_2": rot(X, 4 * wave(t, 3, 0.2)),
         "Head": rot(X, 3 * wave(t, 2))}
    for s in SIDES:
        ph = 0.0 if s == "L" else 0.37              # 左右をずらして、もがく感じに
        sp = 0.55 + 0.3 * wave(t, 2, ph)
        st = 15 + 40 * wave(t, 10, ph)
        p[f"Wing_F{s}"] = wing_rot(f"Wing_F{s}", stroke=st, sweep=-5, pitch=-15 * wave(t, 10, ph + 0.25), spread=sp)
        p[f"Wing_H{s}"] = wing_rot(f"Wing_H{s}", stroke=st * 0.8, sweep=-25, spread=sp * 0.9)
    for k, name in enumerate(LEGS):
        p.update(leg_pose(name, lift=18 + 14 * wave(t, 3, k * 0.19), swing=8 * wave(t, 2, k * 0.31),
                          curl=(-8 + 12 * wave(t, 4, k * 0.23),) * 3))
    return p


def act_on_back(t):
    """生きている仰向け: 脚は開いたまま、ゆっくり動く"""
    p = {"Body": on_back(roll=1.5 * wave(t, 1)),
         "Abdomen_1": rot(X, 1.2 * wave(t, 2)), "Abdomen_2": rot(X, 1.0 * wave(t, 2, 0.1)),
         "Head": rot(X, 1.0 * wave(t, 1, 0.4))}
    for k, name in enumerate(LEGS):
        tw = bump(t, 0.15 + 0.13 * k, 0.05)
        p.update(leg_pose(name, lift=24 + 4 * wave(t, 1, k * 0.21) + 10 * tw, swing=3 * wave(t, 1, k * 0.37),
                          curl=(-14 + 3 * wave(t, 2, k * 0.29) - 10 * tw,) * 3))
    return p


def act_final(t):
    """セミファイナル: 仰向けのまま翅を地面に打ちつけ、回りながら暴れて鳴く"""
    yaw = 360 * (t + 0.07 * wave(t, 2))
    hf = wave(t, 30)
    p = {"Body": on_back(roll=13 * wave(t, 5) + 6 * wave(t, 11, 0.2), yaw=yaw, pitch=5 * wave(t, 7),
                         lift=0.0013 + 0.0012 * abs(wave(t, 8))),
         "Abdomen_1": dict(rot=rot(X, 7 * wave(t, 4) + 1.0 * hf), scale=(1 + 0.04 * hf, 1, 1 + 0.04 * hf)),
         "Abdomen_2": rot(X, 6 * wave(t, 4, 0.1)), "Abdomen_3": rot(X, 5 * wave(t, 4, 0.2)),
         "Abdomen_4": rot(X, 4 * wave(t, 4, 0.3)),
         "Head": rot(X, 4 * wave(t, 6))}
    for s in SIDES:
        ph = 0.0 if s == "L" else 0.41
        sp = 0.42 + 0.2 * wave(t, 3, ph)
        st = -16 + 22 * wave(t, 30, ph)              # 背中側は地面なので腹側へ寄せる
        p[f"Operculum_{s}"] = rot(X, 3 + 2.5 * hf)
        p[f"Wing_F{s}"] = wing_rot(f"Wing_F{s}", stroke=st, sweep=-8, pitch=-10 * wave(t, 30, ph + 0.25), spread=sp)
        p[f"Wing_H{s}"] = wing_rot(f"Wing_H{s}", stroke=st * 0.8, sweep=-28, spread=sp * 0.85)
    for k, name in enumerate(LEGS):
        p.update(leg_pose(name, lift=16 + 24 * wave(t, 6 + k % 3, k * 0.17), swing=12 * wave(t, 5, k * 0.29),
                          curl=(6 + 24 * wave(t, 7 + k % 2, k * 0.23),) * 3))
    return p


def act_dead(t):
    """死んでいる仰向け: 脚を体の上に縮めて閉じ、動かない"""
    p = {"Body": on_back(roll=5),
         "Abdomen_1": rot(X, 3), "Abdomen_2": rot(X, 3), "Abdomen_3": rot(X, 2), "Head": rot(X, -3),
         "Wing_FL": wing_rot("Wing_FL", stroke=-10, sweep=-60, spread=0.05)}
    for name in LEGS:
        p.update(leg_pose(name, lift=-16, swing=0, curl=(30, 38, 30)))
    return p


# ---------------------------------------------------------------- 歩く・登る・向きを変える（v8 で追加）
# 昆虫の基本の歩き方（三脚歩行）: 左前・右中・左後 と 右前・左中・右後 の3本ずつが交互に動く。
# その場で足踏みするだけで、体の移動はゲーム側で付ける。歩く速さに合わせて再生速度を変える
# （1周で進む距離は書き出し時に STRIDE として表示し、骨組みの "stride_m" にも保存する）。
TRIPOD_A = ("Leg_L1", "Leg_R2", "Leg_L3")
# 振る角度は、接地中の爪先が前後に同じ距離（約3mm）動くようにそろえた値（v8 で測って決めた）。
# 後脚は体の後ろへ向いているので、同じ距離を動かすには大きく振る必要がある。
SWING_DEG = {"1": 10.0, "2": 15.0, "3": 19.0}
LIFT_GAIN = {"1": 1.0, "2": 1.1, "3": 2.0}       # 後脚は持ち上げが小さく見えるので強める


def smooth(x):
    return 0.5 - 0.5 * math.cos(math.pi * x)


def step_cycle(u):
    """u: 0〜1。前半は接地して後ろへ押す（+1→-1）、後半は持ち上げて前へ戻す。
    戻り値: (振り -1〜1, 持ち上げ 0〜1)"""
    u %= 1.0
    if u < 0.5:
        return 1.0 - 4.0 * u, 0.0
    v = (u - 0.5) / 0.5
    return -1.0 + 2.0 * smooth(v), math.sin(math.pi * v)


def gait_legs(t, swing_scale=1.0, lift_deg=7.0, raise_curl=(8.0, 12.0, 7.0), base_lift=0.0,
              base_curl=(0.0, 0.0, 0.0), turn=0.0):
    """turn: 0=まっすぐ、+1=その場で左回り（右の脚が後ろへ押し、左の脚が前へ押す）"""
    p = {}
    for name in LEGS:
        phase = 0.0 if name in TRIPOD_A else 0.5
        sw, h = step_cycle(t + phase)
        side = -1.0 if name[4] == "L" else 1.0          # 左=-1, 右=+1
        direction = 1.0 if turn == 0.0 else turn * side
        amp = SWING_DEG[name[-1]] * swing_scale
        g = LIFT_GAIN[name[-1]]
        curl = tuple(b + r * h * g for b, r in zip(base_curl, raise_curl))
        p.update(leg_pose(name, lift=base_lift + lift_deg * h * g, swing=amp * sw * direction, curl=curl))
    return p


def act_walk(t):
    """歩く: 三脚歩行の1周（左右の組が1歩ずつ）。体は小さく上下し、交互の踏み出しに合わせて少し揺れる"""
    p = {"Body": dict(rot=rot(Z, 1.6 * wave(t, 1)) @ rot(X, 1.0),
                      loc=Vector((0, 0, 0.00025 * abs(wave(t, 2))))),
         "Abdomen_1": rot(Z, -1.2 * wave(t, 1, 0.08)), "Abdomen_2": rot(Z, -0.8 * wave(t, 1, 0.16)),
         "Head": rot(Z, -0.8 * wave(t, 1))}
    p.update(gait_legs(t))
    return p


def act_climb(t):
    """登る: 幹を上へ。脚を外へ開いて爪で幹をつかみ、体を幹に寄せて、ゆっくり大きく踏み出す。
    ゲームでは体を幹の面に沿わせて（頭を上へ）再生する"""
    p = {"Body": dict(rot=rot(Z, 1.0 * wave(t, 1)) @ rot(X, -2.0),
                      loc=Vector((0, 0, -0.0006 + 0.0002 * abs(wave(t, 2))))),
         "Abdomen_1": rot(X, -1.5 + 0.8 * wave(t, 2)), "Abdomen_2": rot(X, -1.0),
         "Head": rot(X, -2.0)}
    p.update(gait_legs(t, swing_scale=1.15, lift_deg=10.0, raise_curl=(12.0, 16.0, 10.0),
                       base_lift=8.0, base_curl=(-4.0, -6.0, 6.0)))
    return p


def act_turn(sign):
    def f(t):
        p = {"Body": dict(rot=rot(Z, sign * 1.2 * wave(t, 2)), loc=Vector((0, 0, 0.0002 * abs(wave(t, 2))))),
             "Head": rot(Z, sign * 2.5)}
        p.update(gait_legs(t, swing_scale=0.75, lift_deg=6.0, turn=sign))
        return p
    return f


# ---------------------------------------------------------------- 飛び方の動き（v9 で追加）
# 飛行の型（docs/development/FLIGHT_PATTERNS_PLAN.md）で使い分ける。移動・曲がるときの傾きはゲーム側で付ける。
def fly_wings(p, t, beats, amp=1.0, base=12.0, phase=0.0, spread=1.0, irregular=0.0):
    st, tw = wave(t, beats, phase), wave(t, beats, phase + 0.25)
    a = amp * (1.0 + irregular * wave(t, 1, 0.13))
    for s in SIDES:
        lag = irregular * 0.04 * (1 if s == "L" else -1)       # 疲れると左右がそろわない
        st_s = wave(t, beats, phase + lag)
        p[f"Wing_F{s}"] = wing_rot(f"Wing_F{s}", stroke=base + 52 * a * st_s, sweep=8, pitch=-22 * tw, spread=spread)
        p[f"Wing_H{s}"] = wing_rot(f"Wing_H{s}", stroke=base - 2 + 46 * a * st_s, sweep=-22, pitch=-18 * tw, spread=spread)
    return p


def act_fly_fast(t):
    """驚いて飛ぶ: 速く大きく羽ばたき、頭を下げて前へ突っ込む。体が細かくぶれる"""
    beats = 6
    p = {"Body": dict(rot=rot(X, 6 + 2.0 * wave(t, 2)) @ rot(Y, 4 * wave(t, 3, 0.2)),
                      loc=Vector((0, 0, 0.0008 * wave(t, beats, 0.5)))),
         "Abdomen_1": rot(X, 1 + 1.5 * wave(t, beats)), "Abdomen_2": rot(X, 1), "Head": rot(X, -6)}
    fly_wings(p, t, beats, amp=1.15, base=10)
    p.update(tucked_legs(1.0))
    return p


def act_fly_tired(t):
    """疲れて飛ぶ: 羽ばたきが小さく不ぞろいで、頭が上がり、お腹と脚が垂れる"""
    beats = 5
    p = {"Body": dict(rot=rot(X, 24 + 4 * wave(t, 1)) @ rot(Y, 6 * wave(t, 1, 0.3)),
                      loc=Vector((0, 0, 0.0010 * wave(t, beats, 0.5)))),
         "Abdomen_1": rot(X, -6 + 1.5 * wave(t, 2)), "Abdomen_2": rot(X, -5), "Abdomen_3": rot(X, -3),
         "Head": rot(X, 2)}
    fly_wings(p, t, beats, amp=0.75, base=8, irregular=0.35)
    p.update(tucked_legs(0.45, wiggle=6.0, t=t))
    return p


def act_takeoff(t):
    """飛び立つ（1回だけ）: 脚で体を押し上げ、たたんだ翅を開いて羽ばたき始める"""
    push = smooth(min(1.0, t / 0.3))                 # 0〜0.3 で脚を伸ばす
    opening = smooth(min(1.0, max(0.0, (t - 0.15) / 0.35)))
    flap = smooth(min(1.0, max(0.0, (t - 0.3) / 0.4)))
    p = {"Body": dict(rot=rot(X, 14 * opening), loc=Vector((0, 0, 0.003 * push))),
         "Head": rot(X, -3 * opening)}
    fly_wings(p, t, 4, amp=flap, base=12 * opening, spread=opening)
    if opening < 0.5:                                # 押す間は脚を伸ばして踏ん張る
        for name in LEGS:
            p.update(leg_pose(name, lift=-4 * push, curl=(-10 * push,) * 3))
    else:                                            # 浮いたら脚をたたむ
        p.update(tucked_legs((opening - 0.5) * 2.0))
    return p


def act_land(t):
    """着地（1回だけ）: 脚を前へ伸ばして構え、羽ばたきで減速し、止まったら翅をたたむ"""
    reach = smooth(min(1.0, t / 0.45))               # 0〜0.45 で脚を前へ
    touch = smooth(min(1.0, max(0.0, (t - 0.55) / 0.3)))   # 着いたら脚を元へ
    fold = smooth(min(1.0, max(0.0, (t - 0.5) / 0.4)))     # 翅をたたむ
    p = {"Body": dict(rot=rot(X, 18 * (1 - fold) - 3 * touch * (1 - touch) * 4)),
         "Head": rot(X, -2 * (1 - fold))}
    fly_wings(p, t, 4, amp=1.0 - fold, base=14 * (1 - fold), spread=1.0 - fold)
    for k, name in enumerate(LEGS):
        fwd = 14 if name.endswith("1") else 6
        p.update(leg_pose(name, lift=8 * reach * (1 - touch), swing=fwd * reach * (1 - touch),
                          curl=(-14 * reach * (1 - touch),) * 3))
    return p


ACTIONS = [   # 名前, 関数, 秒数
    ("Idle", act_idle, 4.0),
    ("Sing", act_sing, 3.0),
    ("Fly", act_fly, 0.4),
    ("Fall", act_fall, 1.0),
    ("OnBack", act_on_back, 4.0),
    ("Final", act_final, 2.0),
    ("Dead", act_dead, 1.0),
    ("Walk", act_walk, 0.8),        # v8
    ("Climb", act_climb, 1.4),      # v8
    ("TurnL", act_turn(1.0), 0.8),  # v8
    ("TurnR", act_turn(-1.0), 0.8), # v8
    ("FlyFast", act_fly_fast, 0.3),    # v9
    ("FlyTired", act_fly_tired, 0.6),  # v9
    ("TakeOff", act_takeoff, 0.5),     # v9（1回だけ）
    ("Land", act_land, 0.6),           # v9（1回だけ）
]

# ---------------------------------------------------------------- キーを打つ
arm.animation_data_create()
ad = arm.animation_data
bone_names = [b.name for b in arm_data.bones if b.name != "Root"]
ONE_SHOT = ("Dead", "TakeOff", "Land")     # 最後のコマで止まる（最初へ戻さない）
MOVES = ("Body",)                              # 位置を動かす骨
SCALES = ("Abdomen_1", "Abdomen_2")            # 伸縮させる骨

for name, func, seconds in ACTIONS:
    for pb in arm.pose.bones:
        pb.rotation_quaternion = (1, 0, 0, 0)
        pb.location = (0, 0, 0)
        pb.scale = (1, 1, 1)
    action = bpy.data.actions.new(name)
    action.use_fake_user = True
    ad.action = action
    frames = round(seconds * FPS)
    last_q = {}
    for f in range(frames + 1):
        pose = func(f / frames if name in ONE_SHOT else (f % frames) / frames)
        for b in bone_names:
            v = pose.get(b, IDENT)
            if not isinstance(v, dict):
                v = dict(rot=v)
            pb = arm.pose.bones[b]
            R = REST[b]
            q = (R.transposed() @ v.get("rot", IDENT) @ R).to_quaternion()
            if b in last_q and last_q[b].dot(q) < 0:
                q.negate()                      # 補間が遠回りしないように符号をそろえる
            last_q[b] = q.copy()
            pb.rotation_quaternion = q
            pb.keyframe_insert("rotation_quaternion", frame=f)
            if b in MOVES:
                pb.location = R.transposed() @ v.get("loc", Vector((0, 0, 0)))
                pb.keyframe_insert("location", frame=f)
            if b in SCALES:
                pb.scale = v.get("scale", (1, 1, 1))
                pb.keyframe_insert("scale", frame=f)
    slot = ad.action_slot
    ad.action = None
    track = ad.nla_tracks.new()
    track.name = name
    strip = track.strips.new(name, 0, action)
    strip.name = name
    if slot is not None and strip.action_slot is None:
        strip.action_slot = slot
    track.mute = True

for pb in arm.pose.bones:
    pb.rotation_quaternion = (1, 0, 0, 0)
    pb.location = (0, 0, 0)
    pb.scale = (1, 1, 1)
scene.frame_start, scene.frame_end = 0, 240
scene.frame_set(0)

# 歩幅: 歩くの1周で、接地している脚の爪先が体に対して後ろへ動く距離（= 1周で進む距離）
def tip_world(leg):
    pb = arm.pose.bones[leg_info[leg]["bones"][-1]]
    return (arm.matrix_world @ pb.tail).copy()


strides = {}
for act_name in ("Walk", "Climb"):
    ad.action = bpy.data.actions[act_name]
    if ad.action_slot is None and ad.action.slots:
        ad.action_slot = ad.action.slots[0]
    n = round(dict((a[0], a[2]) for a in ACTIONS)[act_name] * FPS)
    vals = []
    for leg in TRIPOD_A:                 # この組は 0〜半周が接地
        scene.frame_set(0)
        a = tip_world(leg)
        scene.frame_set(n // 2)
        b = tip_world(leg)
        vals.append(a.y - b.y)
    strides[act_name] = sum(vals) / len(vals) * 2.0   # 半周で1歩、1周で左右の組が1歩ずつ
    ad.action = None
for pb in arm.pose.bones:
    pb.rotation_quaternion = (1, 0, 0, 0)
    pb.location = (0, 0, 0)
    pb.scale = (1, 1, 1)
scene.frame_set(0)
arm["stride_walk_m"] = strides["Walk"]
arm["stride_climb_m"] = strides["Climb"]
print(f"STRIDE walk={strides['Walk']:.5f} climb={strides['Climb']:.5f} (Blender units per cycle)")

arm["ground_z"] = ground_z
arm["note"] = "Root bone sits on the ground. Actions are stored as muted NLA tracks."

bpy.ops.wm.save_as_mainfile(filepath=OUT_BLEND)

# ---------------------------------------------------------------- glb 書き出し
bpy.ops.object.select_all(action='DESELECT')
export_objs = [arm, obj("Aburazemi")] + [o for o in bpy.data.objects if o.type == 'MESH' and o.parent == arm]
for o in export_objs:
    o.hide_set(False)
    o.select_set(True)
for tr in ad.nla_tracks:
    tr.mute = False
bpy.ops.export_scene.gltf(
    filepath=OUT_GLB, export_format='GLB', use_selection=True,
    export_animations=True, export_animation_mode='NLA_TRACKS',
    export_frame_range=False, export_anim_slide_to_zero=True,
    export_skins=True, export_yup=True, export_apply=False,
    export_optimize_animation_size=False,
)
print(f"RIG_DONE bones={len(arm_data.bones)} ground_z={ground_z:.5f} dorsal_z={dorsal_z:.5f} "
      f"actions={[a.name for a in bpy.data.actions]}")
