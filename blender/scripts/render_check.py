# 蝉Final: リグ入りの .blend を開き、確認用の画像を renders/vN/ に出す
#
# 使い方:
#   Blender -b <リグ入り.blend> --python render_check.py -- <出力フォルダ> [アクション名 ...]
#   $BPY_PYTHON render_check.py <リグ入り.blend> <出力フォルダ> [アクション名 ...]   （bpy モジュールで動かす場合）
#
# 描画方式: --engine=auto|eevee|cycles|workbench（既定 auto。環境変数 CHECK_ENGINE でも指定できる）
#   auto は macOS / Windows と、GPU のある Linux では EEVEE。GPU の無い Linux（クラウド環境など）では
#   Cycles を CPU で使う。EEVEE がソフトウェア描画だと1枚目に40秒以上かかるため。
#   描画に失敗したら EEVEE → Cycles → Workbench の順に切り替える
#
# 出力: top/side/three_quarter/bottom.png（静止ポーズ）と、
#       actions_three_quarter.png / actions_side.png（行=アクション、列=時間）

import bpy
import glob
import math
import os
import sys
import numpy as np
from mathutils import Vector

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
ENGINE = os.environ.get("CHECK_ENGINE", "auto").lower()
for a in [a for a in argv if a.startswith("--engine=")]:
    ENGINE = a.split("=", 1)[1].lower()
    argv.remove(a)
if argv and argv[0].endswith(".blend"):            # bpy モジュールのときは .blend を自分で開く
    bpy.ops.wm.open_mainfile(filepath=os.path.abspath(argv.pop(0)))
OUT = argv[0]
ONLY = argv[1:]
os.makedirs(OUT, exist_ok=True)
COLS = 6
SIZE = 420

scene = bpy.context.scene
arm = bpy.data.objects.get("Aburazemi_Rig")       # 骨組みがまだ無い版は静止4方向だけ出す
ad = arm.animation_data if arm else None
ground_z = min((o.matrix_world @ v.co).z for o in bpy.data.objects
               if o.type == 'MESH' and o.name.startswith("Leg_") for v in o.data.vertices)


def has_gpu():
    if sys.platform != "linux":
        return True
    return glob.glob("/dev/dri/renderD*") != [] or os.path.exists("/dev/nvidia0")


def use_engine(name):
    if name == "eevee":
        scene.render.engine = 'BLENDER_EEVEE'
    elif name == "cycles":
        scene.render.engine = 'CYCLES'
        scene.cycles.device = 'CPU'
        scene.cycles.samples = 32
        scene.cycles.use_denoising = True
        scene.cycles.max_bounces = 4
    else:
        scene.render.engine = 'BLENDER_WORKBENCH'
        scene.display.shading.light = 'STUDIO'
        scene.display.shading.color_type = 'MATERIAL'
    print("CHECK_ENGINE", scene.render.engine)


ENGINES = ["eevee", "cycles", "workbench"]
if ENGINE == "auto":
    ENGINE = "eevee" if has_gpu() else "cycles"
if ENGINE not in ENGINES:
    sys.exit(f"--engine は auto / eevee / cycles / workbench のどれか: {ENGINE}")
FALLBACK = ENGINES[ENGINES.index(ENGINE) + 1:]
use_engine(ENGINE)
scene.render.resolution_x = scene.render.resolution_y = SIZE
scene.render.resolution_percentage = 100
scene.render.image_settings.file_format = 'PNG'
scene.render.film_transparent = False

# 地面（確認用。保存はしない）
mesh = bpy.data.meshes.new("Check_Ground")
s = 0.5
mesh.from_pydata([(-s, -s, ground_z), (s, -s, ground_z), (s, s, ground_z), (-s, s, ground_z)], [], [(0, 1, 2, 3)])
ground = bpy.data.objects.new("Check_Ground", mesh)
scene.collection.objects.link(ground)
mat = bpy.data.materials.new("Check_Ground")
mat.diffuse_color = (0.45, 0.47, 0.5, 1)
mat.use_nodes = True
for node in mat.node_tree.nodes:           # 日本語UIだとノード名が変わるので種類で探す
    if node.type == 'BSDF_PRINCIPLED':
        node.inputs["Base Color"].default_value = (0.45, 0.47, 0.5, 1)
mesh.materials.append(mat)

cam_data = bpy.data.cameras.new("Check_Cam")
cam_data.type = 'ORTHO'
cam = bpy.data.objects.new("Check_Cam", cam_data)
scene.collection.objects.link(cam)
scene.camera = cam
sun = bpy.data.objects.new("Check_Sun", bpy.data.lights.new("Check_Sun", 'SUN'))
sun.data.energy = 3.0
sun.rotation_euler = (math.radians(40), 0, math.radians(30))
scene.collection.objects.link(sun)


def aim(direction, scale, target=(0, -0.012, -0.002)):
    d = Vector(direction).normalized()
    cam.location = Vector(target) + d * 0.5
    cam.rotation_euler = (-d).to_track_quat('-Z', 'Y').to_euler()
    if abs(d.z) > 0.999:                            # 真上・真下からは頭（+Y）を画面の上にする
        cam.rotation_euler = (0, 0, 0) if d.z > 0 else (0, math.pi, 0)
    cam_data.ortho_scale = scale


VIEWS = {
    "top": dict(direction=(0, 0, 1), scale=0.1),
    "side": dict(direction=(1, 0, 0.02), scale=0.1),
    "three_quarter": dict(direction=(0.62, 0.55, 0.56), scale=0.1),
    "bottom": dict(direction=(0, 0, -1), scale=0.1),
}


def render(path):
    scene.render.filepath = path
    while True:
        if os.path.exists(path):
            os.remove(path)
        try:
            bpy.ops.render.render(write_still=True)
            if os.path.exists(path):
                return
            err = "画像が書き出されなかった"
        except RuntimeError as e:
            err = e
        if not FALLBACK:
            raise RuntimeError(f"どの描画方式でも描けなかった: {err}")
        print("CHECK_FALLBACK", scene.render.engine, err)
        use_engine(FALLBACK.pop(0))


def load(path):
    img = bpy.data.images.load(path)
    w, h = img.size
    px = np.empty(w * h * 4, dtype=np.float32)
    img.pixels.foreach_get(px)
    bpy.data.images.remove(img)
    return px.reshape(h, w, 4)


def save(array, path):
    h, w, _ = array.shape
    img = bpy.data.images.new("sheet", w, h, alpha=True)
    img.pixels.foreach_set(array.ravel())
    img.filepath_raw = path
    img.file_format = 'PNG'
    img.save()
    bpy.data.images.remove(img)


# 静止ポーズの4方向
if not ONLY:
    if ad:
        ad.action = None
    scene.frame_set(0)
    for name, v in VIEWS.items():
        ground.hide_render = (name == "bottom")
        aim(**v)
        render(os.path.join(OUT, f"{name}.png"))
    ground.hide_render = False

# アクションの一覧
actions = [t.strips[0].action for t in ad.nla_tracks] if ad else []
SHEETS_ENABLED = bool(actions)
if ONLY:
    actions = [a for a in actions if a.name in ONLY]
tmp = os.path.join(OUT, "_tmp.png")
SHEETS = {
    "three_quarter": dict(direction=(0.62, 0.55, 0.56), scale=0.15, target=(0, -0.012, 0)),
    "side": dict(direction=(1, 0, 0.12), scale=0.15, target=(0, -0.012, 0)),
    "front": dict(direction=(0, 1, 0.25), scale=0.15, target=(0, -0.012, 0)),
}
for sheet, view in (SHEETS.items() if SHEETS_ENABLED else ()):
    aim(**view)
    rows = []
    for action in actions:
        ad.action = action
        if ad.action_slot is None:
            ad.action_slot = action.slots[0]
        f0, f1 = action.frame_range
        cells = []
        for c in range(COLS):
            scene.frame_set(round(f0 + (f1 - f0) * c / COLS) + c)   # +c: 速い羽ばたきと周期が重ならないようにずらす
            render(tmp)
            cells.append(load(tmp))
        rows.append(np.concatenate(cells, axis=1))
    suffix = "" if not ONLY else "_" + "_".join(ONLY)
    save(np.concatenate(rows[::-1], axis=0), os.path.join(OUT, f"actions_{sheet}{suffix}.png"))
if os.path.exists(tmp):
    os.remove(tmp)
print("CHECK_DONE", [a.name for a in actions])
