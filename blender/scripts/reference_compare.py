# 蝉Final: モデルと参照写真を同じ縮尺・向きにそろえて並べ、部品ごとの輪郭を写真に重ねる
#
# 使い方:
#   Blender -b <.blend> --python reference_compare.py -- <出力フォルダ>
#   $BPY_PYTHON reference_compare.py <.blend> <出力フォルダ>        （bpy モジュールで動かす場合）
#
# 出力:
#   reference_comparison.png   行=上・横・腹・斜め、列=写真｜モデル｜写真にモデルの輪郭を重ねたもの
#   overlay_top.png / overlay_side.png / overlay_bottom.png   重ね合わせの拡大版
#   measurements.txt           上から見た幅・長さを写真とモデルで比べた表（全長をモデルに合わせた mm）
#
# 描画は Workbench（GPU が無くても速い）。骨組みがあれば静止ポーズ（アクションなし）で描く。
# 写真の目印（頭の先・翅の先など）は目で読み取った画素の位置。写真を差し替えたら REFS を直すこと。
# 写真は形の確認専用。ネット由来のものがあるので、この出力もゲームの素材にはしない。

import bpy
import math
import os
import sys
import tempfile
import numpy as np
from mathutils import Vector
from bpy_extras.object_utils import world_to_camera_view

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
if argv and argv[0].endswith(".blend"):
    bpy.ops.wm.open_mainfile(filepath=os.path.abspath(argv.pop(0)))
OUT = os.path.abspath(argv[0])
os.makedirs(OUT, exist_ok=True)
HERE = os.path.dirname(os.path.abspath(__file__))
REF_DIR = os.path.join(HERE, "..", "reference")
VERSION = os.path.basename(OUT.rstrip("/")).upper()      # renders/v7 → "V7"
TMP = tempfile.mkdtemp()
RES = 900                                                 # 1コマの大きさ（画素）

# 部品のまとまり。輪郭の色は (R, G, B)
GROUPS = [
    ("頭", ("Head", "Pronotum"), (0.2, 0.9, 1.0)),
    ("胸", ("Thorax",), (1.0, 0.3, 0.9)),
    ("腹", ("Abdomen",), (1.0, 0.85, 0.1)),
    ("翅", ("Wing_",), (1.0, 0.5, 0.1)),
    ("脚", ("Leg_",), (0.4, 1.0, 0.3)),
    ("腹弁", ("Operculum_",), (1.0, 1.0, 1.0)),
]
# マスク用の色（sRGB にしても 0 と 1 は変わらないので、描いた後に確実に見分けられる）
MASK_COLORS = [(1, 0, 0), (0, 1, 0), (0, 0, 1), (1, 1, 0), (1, 0, 1), (0, 1, 1)]


def group_of(name):
    for i, (_, prefixes, _) in enumerate(GROUPS):
        if any(name == p or name.startswith(p) for p in prefixes):
            return i
    return None


# 写真ごとの目印。photo は写真の画素（左上が原点）、model はモデル側の目印の名前
REFS = {
    "top": dict(image="ref_top.jpg", label="上から",
                points=[((530, 94), "head_front"), ((530, 869), "wing_tip")]),
    "side": dict(image="ref_side.jpg", label="横から（写真は枝の下にさかさまにとまっているので回転）",
                 points=[((310, 400), "head_front"), ((1467, 955), "wing_tip")]),
    "bottom": dict(image="ref_underside_male.jpg", label="腹側（オス）",
                   points=[((1035, 60), "head_front"), ((1100, 1478), "abdomen_tip")]),
}
# 上からの写真（ref_top.jpg）で目で測った長さ（画素）。全長（頭の先〜翅の先）775画素をモデルの全長にそろえて比べる
TOP_PHOTO_PX = {
    "頭の幅（複眼を含む）": 167,
    "前胸の幅": 210,
    "中胸の幅": 182,
    "翅の左右の幅": 342,
    "頭の先〜翅の付け根": 150,
    "翅の付け根〜翅の先": 624,
}

scene = bpy.context.scene
arm = bpy.data.objects.get("Aburazemi_Rig")
if arm:
    if arm.animation_data:
        arm.animation_data.action = None
    for b in arm.pose.bones:
        b.matrix_basis.identity()
scene.frame_set(0)

parts = [o for o in bpy.data.objects if o.type == 'MESH' and group_of(o.name) is not None]
for o in bpy.data.objects:                    # 蝉の部品以外（地面など）は描かない
    if o.type == 'MESH' and o not in parts:
        o.hide_render = True

dg = bpy.context.evaluated_depsgraph_get()


def world_verts(o):
    e = o.evaluated_get(dg)
    m = e.to_mesh()
    v = [e.matrix_world @ x.co for x in m.vertices]
    e.to_mesh_clear()
    return v


VERTS = {o.name: world_verts(o) for o in parts}


def extreme(prefix, key):
    vs = [v for n, vv in VERTS.items() if n.startswith(prefix) for v in vv]
    return key(vs)


wing_tips = [min(VERTS[n], key=lambda v: v.y) for n in VERTS if n.startswith("Wing_F")]
LANDMARKS = {
    "head_front": max((v for n in VERTS if group_of(n) == 0 for v in VERTS[n]), key=lambda v: v.y),
    "wing_tip": sum(wing_tips, Vector()) / len(wing_tips),
    "abdomen_tip": extreme("Abdomen", lambda vs: min(vs, key=lambda v: v.y)),
}

cam_data = bpy.data.cameras.new("Compare_Cam")
cam_data.type = 'ORTHO'
cam = bpy.data.objects.new("Compare_Cam", cam_data)
scene.collection.objects.link(cam)
scene.camera = cam
scene.render.resolution_x = scene.render.resolution_y = RES
scene.render.resolution_percentage = 100
scene.render.image_settings.file_format = 'PNG'
scene.render.image_settings.color_mode = 'RGBA'
scene.render.film_transparent = True
scene.render.engine = 'BLENDER_WORKBENCH'
scene.view_settings.view_transform = 'Standard'
scene.view_settings.look = 'None'
scene.view_settings.exposure = 0
scene.view_settings.gamma = 1
sh = scene.display.shading


def aim(direction, scale=0.1, target=(0, -0.016, -0.003)):
    d = Vector(direction).normalized()
    cam.location = Vector(target) + d * 0.5
    cam.rotation_euler = (-d).to_track_quat('-Z', 'Y').to_euler()
    if abs(d.z) > 0.999:                       # 真上・真下からは頭（+Y）を画面の上にする
        cam.rotation_euler = (0, 0, 0) if d.z > 0 else (0, math.pi, 0)
    cam_data.ortho_scale = scale
    bpy.context.view_layer.update()


VIEWS = {
    "top": dict(direction=(0, 0, 1)),
    "side": dict(direction=(1, 0, 0)),
    "bottom": dict(direction=(0, 0, -1)),
    "three_quarter": dict(direction=(0.45, 0.35, 0.82)),
}


def to_pixel(co):
    p = world_to_camera_view(scene, cam, co)
    return np.array([p.x * RES, (1 - p.y) * RES])


def load(path):
    img = bpy.data.images.load(path)
    w, h = img.size
    px = np.empty(w * h * 4, dtype=np.float32)
    img.pixels.foreach_get(px)
    bpy.data.images.remove(img)
    return px.reshape(h, w, 4)[::-1].copy()   # 上を 0 行目にする


def save(array, path):
    h, w, _ = array.shape
    img = bpy.data.images.new("out", w, h, alpha=True)
    img.pixels.foreach_set(np.ascontiguousarray(array[::-1]).ravel())
    img.filepath_raw = path
    img.file_format = 'PNG'
    img.save()
    bpy.data.images.remove(img)


def render(path):
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)
    return load(path)


def render_shaded():
    sh.light = 'STUDIO'
    sh.color_type = 'MATERIAL'
    sh.show_shadows = False
    sh.show_cavity = True
    sh.show_object_outline = False
    scene.display.render_aa = '8'
    return render(os.path.join(TMP, "shaded.png"))


def render_masks():
    sh.light = 'FLAT'
    sh.color_type = 'OBJECT'
    sh.show_shadows = False
    sh.show_cavity = False
    sh.show_object_outline = False
    sh.show_specular_highlight = False
    scene.display.render_aa = 'OFF'
    saved = {o.name: tuple(o.color) for o in parts}
    for o in parts:
        o.color = (*MASK_COLORS[group_of(o.name)], 1)
    img = render(os.path.join(TMP, "mask.png"))
    for o in parts:
        o.color = saved[o.name]
    rgb = img[..., :3] > 0.5
    alpha = img[..., 3] > 0.5
    return [alpha & np.all(rgb == np.array(c, bool), axis=-1) for c in MASK_COLORS]


def sample(photo, xs, ys):
    """写真をバイリニアで読む。範囲外は透明"""
    h, w, _ = photo.shape
    x0 = np.floor(xs).astype(int)
    y0 = np.floor(ys).astype(int)
    fx = (xs - x0)[..., None]
    fy = (ys - y0)[..., None]
    inside = (x0 >= 0) & (y0 >= 0) & (x0 < w - 1) & (y0 < h - 1)
    x0 = np.clip(x0, 0, w - 2)
    y0 = np.clip(y0, 0, h - 2)
    c = (photo[y0, x0] * (1 - fx) * (1 - fy) + photo[y0, x0 + 1] * fx * (1 - fy)
         + photo[y0 + 1, x0] * (1 - fx) * fy + photo[y0 + 1, x0 + 1] * fx * fy)
    c[~inside] = 0
    return c


def align(photo, src, dst):
    """写真の2点 src を、描いた画像の2点 dst に重ねる（拡大・回転・移動）"""
    p1, p2 = complex(*src[0]), complex(*src[1])
    q1, q2 = complex(*dst[0]), complex(*dst[1])
    s = (q2 - q1) / (p2 - p1)
    ys, xs = np.mgrid[0:RES, 0:RES].astype(np.float64)
    p = p1 + ((xs + 1j * ys) - q1) / s
    return sample(photo, p.real, p.imag), abs(s)


def fit(photo):
    """写真を縦横比を保って正方形に収める"""
    h, w, _ = photo.shape
    k = max(w, h) / RES
    ys, xs = np.mgrid[0:RES, 0:RES].astype(np.float64)
    return sample(photo, (xs - RES / 2) * k + w / 2, (ys - RES / 2) * k + h / 2)


def shift(m, dy, dx):
    out = np.zeros_like(m)
    h, w = m.shape
    out[max(dy, 0):h + min(dy, 0), max(dx, 0):w + min(dx, 0)] = \
        m[max(-dy, 0):h + min(-dy, 0), max(-dx, 0):w + min(-dx, 0)]
    return out


def edges(m, width=2):
    inner = m.copy()
    for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        inner &= shift(m, dy, dx)
    e = m & ~inner
    for _ in range(width - 1):
        e = e | shift(e, 1, 0) | shift(e, 0, 1)
    return e


def on_bg(img, bg=(0.16, 0.19, 0.23)):
    a = img[..., 3:4]
    out = np.empty_like(img)
    out[..., :3] = img[..., :3] * a + np.array(bg) * (1 - a)
    out[..., 3] = 1
    return out


def cross(img, xy, color=(1, 1, 1), r=10):
    x, y = int(round(xy[0])), int(round(xy[1]))
    for d in range(-r, r + 1):
        for t in (-1, 0, 1):
            for yy, xx in ((y + t, x + d), (y + d, x + t)):
                if 0 <= yy < img.shape[0] and 0 <= xx < img.shape[1]:
                    img[yy, xx, :3] = color


# ---- 文字（blf で画像に描く。GPU は使わない）----
import blf
import imbuf

FONT = 0
for path in ("/System/Library/Fonts/ヒラギノ角ゴシック W4.ttc",
             "/usr/share/fonts/opentype/ipafont-gothic/ipag.ttf",
             "/usr/share/fonts/truetype/fonts-japanese-gothic.ttf"):
    if os.path.exists(path):
        f = blf.load(path)
        if f != -1:
            FONT = f
            break


def text_image(lines, w, h, size=24, color=(0.92, 0.94, 0.96)):
    ib = imbuf.new((w, h))
    with blf.bind_imbuf(FONT, ib):
        blf.size(FONT, size)
        blf.color(FONT, *color, 1)
        for i, line in enumerate(lines):
            blf.position(FONT, 12, h - (i + 1) * (size + 8), 0)
            blf.draw_buffer(FONT, line)
    path = os.path.join(TMP, "text.png")
    imbuf.write(ib, filepath=path)
    return load(path)


def labeled(img, lines, size=24):
    h = len(lines) * (size + 8) + 12
    bar = on_bg(text_image(lines, img.shape[1], h, size))
    return np.concatenate([bar, img], axis=0)


# ---- 描く ----
panels = {}
overlays = {}
measure = {}
for view, v in VIEWS.items():
    aim(**v)
    shaded = on_bg(render_shaded())
    masks = render_masks()
    if view in REFS:
        ref = REFS[view]
        photo = load(os.path.join(REF_DIR, ref["image"]))
        src = [p for p, _ in ref["points"]]
        dst = [to_pixel(LANDMARKS[name]) for _, name in ref["points"]]
        photo_al, scale = align(photo, src, dst)
        photo_al = on_bg(photo_al)
        over = photo_al.copy()
        over[..., :3] *= 0.8
        for m, (_, _, color) in zip(masks, GROUPS):
            over[edges(m)] = (*color, 1)
        for q in dst:
            cross(over, q)
        overlays[view] = over
        if view == "top":
            mm_per_px = 100.0 / RES                       # ortho_scale 0.1 m = RES 画素
            photo_mm = scale * mm_per_px                   # 写真1画素がモデルの何 mm にあたるか
            measure["photo_mm_per_px"] = photo_mm
            measure["masks"] = masks
            measure["mm_per_px"] = mm_per_px
    else:
        photo_al = on_bg(fit(load(os.path.join(REF_DIR, "ref_top_angle.jpg"))))
        over = np.zeros_like(shaded)
        over[..., :3] = (0.16, 0.19, 0.23)
        over[..., 3] = 1
    panels[view] = (photo_al, shaded, over)

# 重ね合わせの拡大版
legend = "　".join(f"{name}" for name, _, _ in GROUPS)
for view, over in overlays.items():
    lines = [f"{VERSION} の輪郭を写真に重ねたもの：{REFS[view]['label']}",
             "線の色　頭=水色　胸=桃色　腹=黄色　翅=橙色　脚=黄緑　腹弁=白　／　十字=合わせた目印"]
    save(labeled(over, lines, 22), os.path.join(OUT, f"overlay_{view}.png"))

# 一覧
rows = []
titles = {"top": "上", "side": "横", "bottom": "腹側", "three_quarter": "斜め（写真とは角度が違う。参考）"}
for view in ("top", "side", "bottom", "three_quarter"):
    a, b, c = panels[view]
    head = [f"写真 / {titles[view]}", f"{VERSION} / {titles[view]}", "重ね合わせ" if view in REFS else ""]
    cells = [labeled(img, [t], 26) for img, t in zip((a, b, c), head)]
    gap = np.full((cells[0].shape[0], 12, 4), (0.12, 0.14, 0.17, 1), dtype=np.float32)
    rows.append(np.concatenate([cells[0], gap, cells[1], gap, cells[2]], axis=1))
sheet = np.concatenate(rows, axis=0)
save(sheet, os.path.join(OUT, "reference_comparison.png"))

# 上から見た寸法の比較（全長をモデルにそろえた mm）
masks, mm = measure["masks"], measure["mm_per_px"]


def width_mm(m):
    cols = np.where(m.any(axis=0))[0]
    return (cols.max() - cols.min() + 1) * mm if len(cols) else 0.0


model_mm = {
    "頭の幅（複眼を含む）": width_mm(masks[0]),
    "前胸の幅": float("nan"),          # 部品が分かれていないので下で胸と頭の最大幅から推定
    "中胸の幅": width_mm(masks[1]),
    "翅の左右の幅": width_mm(masks[3]),
    "頭の先〜翅の付け根": (LANDMARKS["head_front"].y - max(v.y for n in VERTS if n.startswith("Wing_F") for v in VERTS[n])) * 1000,
    "翅の付け根〜翅の先": (max(v.y for n in VERTS if n.startswith("Wing_F") for v in VERTS[n]) - LANDMARKS["wing_tip"].y) * 1000,
}
model_mm["前胸の幅"] = max(model_mm["頭の幅（複眼を含む）"], model_mm["中胸の幅"])
total = (LANDMARKS["head_front"].y - LANDMARKS["wing_tip"].y) * 1000
lines = [f"# {VERSION} と ref_top.jpg の寸法（全長＝頭の先〜翅の先 {total:.1f} mm にそろえた値）",
         "# 写真の値は目で読み取った画素から換算。前胸はモデルでは頭・胸と一体なので、頭と胸の広い方の幅",
         f"{'項目':<16}\t写真 mm\tモデル mm\tモデル÷写真"]
for k, px in TOP_PHOTO_PX.items():
    p = px * measure["photo_mm_per_px"]
    m = model_mm[k]
    lines.append(f"{k:<16}\t{p:6.1f}\t{m:6.1f}\t{m / p:5.2f}")
with open(os.path.join(OUT, "measurements.txt"), "w", encoding="utf-8") as f:
    f.write("\n".join(lines) + "\n")
print("\n".join(lines))
print("COMPARE_DONE", OUT)
