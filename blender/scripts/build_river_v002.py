"""川v002：非対称の岸、浅瀬と深み、石と岸草のまとまりを別版へ生成する。

Blender --background --python blender/scripts/build_river_v002.py -- --render
元環境と川v001は読み書きしない。v004を読み、新しいファイルだけを保存する。
"""
import argparse
import hashlib
import json
import math
from pathlib import Path
import random
import sys

import bpy
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

ROOT = Path(__file__).resolve().parents[2]
SOURCE = ROOT / 'blender/environment/Meadow_Observation_v004.blend'
OUT = ROOT / 'godot/models/environment/river'
CHECK = ROOT / 'docs/development/checks/stages31_35'
parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument('--render', action='store_true')
parser.add_argument('--version', default='v002')
args = parser.parse_args(sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else [])
if len(args.version) != 4 or not args.version.startswith('v') or not args.version[1:].isdigit() or int(args.version[1:]) < 2:
    raise ValueError('v002以降の新しい版名を指定してください')
BLEND = ROOT / f'blender/environment/River_Prototype_{args.version}.blend'
GLB = OUT / f'river_landscape_{args.version}.glb'
MANIFEST = OUT / f'river_manifest_{args.version}.json'
if any(p.exists() for p in [BLEND, GLB, MANIFEST]):
    raise RuntimeError('既存の版を上書きしません。新しい版名へ変更してください。')
OUT.mkdir(parents=True, exist_ok=True)
CHECK.mkdir(parents=True, exist_ok=True)
source_sha = hashlib.sha256(SOURCE.read_bytes()).hexdigest()
bpy.ops.wm.open_mainfile(filepath=str(SOURCE))
scene = bpy.context.scene
rng = random.Random(32035)


def smooth(a, b, value):
    t = max(0.0, min(1.0, (value - a) / (b - a)))
    return t * t * (3.0 - 2.0 * t)


def center(z):
    return 12.9 + math.sin(z * .17 + .5) + .22 * math.sin(z * .47)


def widths(z):
    return (.88 + .14 * math.sin(z * .22 + .2) + .06 * math.sin(z * .61),
            .94 + .19 * math.sin(z * .18 + 1.4))


def bank_widths(z):
    return (1.25 + .28 * math.sin(z * .13 + .4), 1.0 + .24 * math.cos(z * .20 + .3))


def water_height(z):
    return -.20 - .003 * (z + 20.0)


def original_height(x, z):
    return .10 * math.sin(.52 * x + .3) * math.cos(.44 * -z) + .055 * math.sin(.9 * -z + .3 * x)


def central_depth(z):
    return (.20 + .06 * (1.0 + math.sin(z * .28))
            + .11 * math.exp(-((z + 7.0) / 2.8) ** 2)
            - .09 * math.exp(-((z - 5.0) / 2.0) ** 2))


def excavation_mask(x, z):
    side = 0 if x < center(z) else 1
    extent = widths(z)[side] + bank_widths(z)[side]
    return float(abs(x - center(z)) < extent) * smooth(-22, -20, z) * (1 - smooth(16, 18, z))


def ground_height(x, z):
    old = original_height(x, z)
    dx = x - center(z)
    side = 0 if dx < 0 else 1
    width = widths(z)[side]
    bank = bank_widths(z)[side]
    d = abs(dx)
    if d >= width + bank:
        return old
    if d <= width:
        u = dx / width
        depth = central_depth(z) * max(0.0, 1.0 - u * u) ** .72 * (1 + .25 * u)
        height = water_height(z) - .015 - depth
    else:
        t = smooth(width, width + bank, d) ** (.9 if side == 0 else 1.1)
        height = water_height(z) - .015 + (old - water_height(z) + .015) * t
    longitudinal = smooth(-22, -20, z) * (1 - smooth(16, 18, z))
    return old + (height - old) * longitudinal


def masks(x, z):
    side = 0 if x < center(z) else 1
    width = widths(z)[side]
    bank = bank_widths(z)[side]
    d = abs(x - center(z))
    longitudinal = smooth(-22, -20, z) * (1 - smooth(16, 18, z))
    return ((1 - smooth(width + .05, width + bank, d)) * longitudinal,
            (1 - smooth(width - .10, width + .50, d)) * longitudinal)


def vec(x, z, height):
    return (x, -z, height)


def material(name, color, roughness=.9):
    result = bpy.data.materials.new(name)
    result.diffuse_color = (*color, 1)
    result.use_nodes = True
    shader = next(n for n in result.node_tree.nodes if n.type == 'BSDF_PRINCIPLED')
    shader.inputs['Base Color'].default_value = (*color, 1)
    shader.inputs['Roughness'].default_value = roughness
    return result


col = bpy.data.collections.new('River_Prototype_' + args.version)
scene.collection.children.link(col)


def mesh_object(name, vertices, faces, materials):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(vertices, [], faces)
    mesh.update()
    result = bpy.data.objects.new(name, mesh)
    col.objects.link(result)
    for item in materials:
        mesh.materials.append(item)
    return result


def colors_for_vertices(mesh, name, values):
    # 色の意味を一種類へ揃え、GLBのCOLOR_0として確実に書き出す。
    for old in list(mesh.color_attributes):
        mesh.color_attributes.remove(old)
    attribute = mesh.color_attributes.new(name=name, type='FLOAT_COLOR', domain='CORNER')
    mesh.color_attributes.active_color_index = 0
    mesh.color_attributes.render_color_index = 0
    for loop in mesh.loops:
        attribute.data[loop.index].color = values[loop.vertex_index]
    return attribute


# 既存のgrid・UVを複製し、川の範囲内だけを下げる。
original = bpy.data.objects['MeadowGround']
ground = original.copy()
ground.data = original.data.copy()
ground.name = 'RiverGround'
col.objects.link(ground)
changed = 0
outside_unchanged = True
world = ground.matrix_world.copy()
inverse = world.inverted()
for old, new in zip(original.data.vertices, ground.data.vertices):
    p = world @ old.co
    x, z = p.x, -p.y
    if excavation_mask(x, z) > 0:
        new.co = inverse @ Vector(vec(x, z, ground_height(x, z)))
        changed += 1
    else:
        outside_unchanged &= new.co == old.co
ground.data.update()
ground.data.calc_loop_triangles()
floor_bvh = BVHTree.FromPolygons([world @ vertex.co for vertex in ground.data.vertices],
                               [tuple(triangle.vertices) for triangle in ground.data.loop_triangles], all_triangles=True)


def sampled_height(x, z):
    hit = floor_bvh.ray_cast(Vector((x, -z, 20)), Vector((0, 0, -1)), 40)
    return hit[0].z if hit[0] is not None else ground_height(x, z)


bank_values = []
for vertex in ground.data.vertices:
    point = world @ vertex.co
    bank, wet = masks(point.x, -point.y)
    bank_values.append((bank, wet, .5, 1))
colors_for_vertices(ground.data, 'RiverBankMasks', bank_values)
ground.data.materials.clear()
preview = material('River v002 bank preview', (.27, .235, .16), .95)
nodes = preview.node_tree.nodes
links = preview.node_tree.links
shader = next(n for n in nodes if n.type == 'BSDF_PRINCIPLED')
texture = nodes.new('ShaderNodeTexImage')
texture.image = bpy.data.images.load(str(ROOT / 'godot/models/environment/meadow_ground_color_v004.png'), check_existing=True)
texture.image.pack()
attribute = nodes.new('ShaderNodeVertexColor')
attribute.layer_name = 'RiverBankMasks'
separate = nodes.new('ShaderNodeSeparateColor')
mix = nodes.new('ShaderNodeMixRGB')
mix.inputs[2].default_value = (.27, .235, .16, 1)
links.new(attribute.outputs['Color'], separate.inputs['Color'])
links.new(separate.outputs['Red'], mix.inputs[0])
links.new(texture.outputs['Color'], mix.inputs[1])
links.new(mix.outputs[0], shader.inputs['Base Color'])
ground.data.materials.append(preview)

# 水の深さは数式だけでなく、実際に書き出す地面の三角形から求める。
vertices, faces, uvs, depth_values = [], [], [], []
rows, cross = 145, 13
arc, previous = 0.0, None
for i in range(rows):
    z = -20 + 36 * i / (rows - 1)
    cx = center(z)
    left, right = widths(z)
    if previous:
        arc += math.hypot(cx - previous[0], z - previous[1])
    previous = (cx, z)
    for j in range(cross):
        u = j / (cross - 1)
        x = cx - left + (left + right) * u
        depth = max(0.0, water_height(z) - sampled_height(x, z))
        vertices.append(vec(x, z, water_height(z) + .004))
        uvs.append((u, arc))
        depth_values.append((min(1.0, depth / .5), 0, 0, 1))
    if i:
        for j in range(cross - 1):
            a = (i - 1) * cross + j
            faces.append((a, a + cross, a + cross + 1, a + 1))
wm = material('River v002 water preview', (.055, .17, .13), .34)
shader = next(n for n in wm.node_tree.nodes if n.type == 'BSDF_PRINCIPLED')
shader.inputs['Alpha'].default_value = .28
shader.inputs['Transmission Weight'].default_value = .18
surface = mesh_object('RiverWater', vertices, faces, [wm])
uv = surface.data.uv_layers.new(name='FlowUV')
for loop in surface.data.loops:
    uv.data[loop.index].uv = uvs[loop.vertex_index]
for polygon in surface.data.polygons:
    polygon.use_smooth = True
colors_for_vertices(surface.data, 'WaterDepth', depth_values)

# 石はばらまかず、左右で位置と個数の違う群にする。
stone_mats = [material('River v002 stone %d' % i, color, .88) for i, color in enumerate([
    (.23, .25, .215), (.32, .315, .26), (.18, .205, .19), (.40, .38, .30)])]
stones = []
underwater = 0


def stone(x, z, radius, submerged=False):
    h = sampled_height(x, z)
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1, radius=1, location=vec(x, z, h + radius * .16))
    ob = bpy.context.object
    ob.name = 'RiverClusterStone'
    ob.scale = (radius * rng.uniform(1.0, 1.6), radius * rng.uniform(.8, 1.35), radius * rng.uniform(.5, .8))
    ob.rotation_euler = (rng.uniform(-.10, .10), rng.uniform(-.10, .10), rng.uniform(0, math.tau))
    ob.data.materials.append(rng.choice(stone_mats))
    stones.append(ob)
    return submerged


clusters = [(-17.4, -1, 12), (-12.0, 1, 15), (-6.4, -1, 10), (-1.0, 1, 13),
            (4.9, -1, 18), (9.1, 1, 12), (13.1, -1, 10)]
for cluster_z, side, count in clusters:
    for _ in range(count):
        z = cluster_z + rng.uniform(-.8, .8)
        width = widths(z)[0 if side < 0 else 1]
        # 3割ほどは浅瀬・水中に入れ、透け方を見る手がかりにする。
        submerged = rng.random() < .34
        d = width * rng.uniform(.38, .9) if submerged else width + rng.uniform(.14, .78)
        x = center(z) + side * d
        underwater += int(stone(x, z, rng.uniform(.06, .18), submerged))
# 上流・下流の区画端に低い岩群を置き、主要視点から水面の切断を見せにくくする。
for z in [-19.75, 15.75]:
    for delta, radius in [(-.70, .43), (-.05, .57), (.65, .48)]:
        stone(center(z) + delta, z + rng.uniform(-.12, .12), radius)
bpy.ops.object.select_all(action='DESELECT')
for ob in stones:
    ob.select_set(True)
bpy.context.view_layer.objects.active = stones[0]
bpy.ops.object.join()
rocks = bpy.context.object
rocks.name = 'RiverPebbles'
for collection in list(rocks.users_collection):
    collection.objects.unlink(rocks)
col.objects.link(rocks)

# 草も群落単位。色R・根から先への重みG・個体位相Bを焼き込む。
gv, gf, grass_values = [], [], []
grass_count = 0
grass_preview = material('River v002 bank grass preview', (.17, .27, .055))


def grass_clump(x, z, height_factor=1.0):
    global grass_count
    h = sampled_height(x, z)
    if h < water_height(z) + .035:
        return
    palette, phase = rng.random(), rng.random()
    for _ in range(rng.randint(4, 7)):
        angle = rng.uniform(0, math.tau)
        height = rng.uniform(.16, .34) * height_factor
        width = rng.uniform(.015, .034) * height_factor ** .4
        n = len(gv)
        dx, dz = math.cos(angle) * width, math.sin(angle) * width
        gv.extend([vec(x - dx, z - dz, h), vec(x + dx, z + dz, h),
                   vec(x + math.sin(angle) * .065, z + math.cos(angle) * .065, h + height)])
        gf.append((n, n + 1, n + 2))
        grass_values.extend([(palette, 0, phase, 1), (palette, 0, phase, 1), (palette, 1, phase, 1)])
    grass_count += 1


for cluster_z, side in [(-18.7, 1), (-15.0, -1), (-10.0, 1), (-6.4, -1), (-3.0, 1),
                        (1.7, -1), (4.7, 1), (8.8, -1), (12.6, 1), (14.6, -1)]:
    for _ in range(rng.randint(15, 23)):
        z = cluster_z + rng.uniform(-.75, .75)
        index = 0 if side < 0 else 1
        d = widths(z)[index] + bank_widths(z)[index] * rng.uniform(.48, 1.13)
        grass_clump(center(z) + side * d, z)
for z in [-19.6, 15.4]:
    for side in [-1, 1]:
        for _ in range(14):
            zz = z + rng.uniform(-.38, .38)
            index = 0 if side < 0 else 1
            d = widths(zz)[index] + bank_widths(zz)[index] * rng.uniform(.65, 1.05)
            grass_clump(center(zz) + side * d, zz, rng.uniform(1.8, 2.6))
bank_grass = mesh_object('RiverBankGrass', gv, gf, [grass_preview])
colors_for_vertices(bank_grass.data, 'BankGrassWind', grass_values)

# GLBは新しい地面と川の4部品のみ。背景の木や蝉を二重に含めない。
bpy.ops.object.select_all(action='DESELECT')
for ob in col.objects:
    ob.select_set(True)
bpy.context.view_layer.objects.active = ground
bpy.ops.export_scene.gltf(filepath=str(GLB), export_format='GLB', use_selection=True, export_yup=True,
                          export_animations=False, export_vertex_color='ACTIVE')

# Blender側も同じ周囲の3本配置で形を確認できるようにする。
original.hide_render = True
original.hide_set(True)
reference = bpy.data.collections.get('Export_Tree_Reference')
if reference:
    reference.hide_render = True
    reference.hide_viewport = True
for name, position, scale, yaw in [('west', (-12, 12, original_height(-12, -12)), .62, -32),
                                    ('east', (9, 9, original_height(9, -9)), .78, 37)]:
    placement = (Matrix.Translation(Vector(position)) @ Matrix.Rotation(math.radians(yaw), 4, 'Z')
                 @ Matrix.Scale(scale, 4) @ Matrix.Translation(Vector((3, -4, -.0414125063))))
    for source in list(bpy.data.collections['Export_Tree_Game'].objects):
        ob = source.copy()
        ob.name = 'RiverContext_%s_%s' % (name, source.name)
        scene.collection.objects.link(ob)
        ob.matrix_world = placement @ source.matrix_world


def camera(name, eye, target, lens):
    data = bpy.data.cameras.new(name)
    data.lens = lens
    ob = bpy.data.objects.new(name, data)
    scene.collection.objects.link(ob)
    ob.location = vec(eye[0], eye[2], eye[1])
    point = Vector(vec(target[0], target[2], target[1]))
    ob.rotation_euler = (point - ob.location).to_track_quat('-Z', 'Y').to_euler()
    ob['godot_eye'] = eye
    ob['godot_target'] = target
    return ob


camera_specs = [('River_Overview', (3, 8, 13), (5, 2, -4), 40),
                ('River_Bank', (16.3, 1.7, 6), (12.8, -.1, 1), 45),
                ('River_Along', (13.7, 1.6, 13), (12.5, -.1, -7), 42),
                ('River_Plan', (12.8, 29, 2), (12.8, 0, 0), 36)]
cameras = [camera(*spec) for spec in camera_specs]
scene.camera = cameras[0]
scene.render.engine = 'CYCLES'
scene.cycles.samples = 12
scene.render.resolution_x = 1920
scene.render.resolution_y = 1200
scene.render.resolution_percentage = 100
for screen in bpy.data.screens:
    for area in screen.areas:
        if area.type == 'VIEW_3D':
            area.spaces.active.region_3d.view_perspective = 'CAMERA'
            area.spaces.active.shading.type = 'MATERIAL'
bpy.ops.file.pack_all()
bpy.ops.wm.save_as_mainfile(filepath=str(BLEND))

all_widths = [sum(widths(-20 + 36 * i / 144)) for i in range(145)]
depths = [water_height(z) - sampled_height(center(z), z) for z in [-18, -12, -7, 0, 5, 10, 14]]
report = {'version': 'river_' + args.version, 'source': str(SOURCE.relative_to(ROOT)),
          'source_sha256': source_sha, 'blend': str(BLEND.relative_to(ROOT)), 'glb': str(GLB.relative_to(ROOT)),
          'length_z_m': 36, 'water_width_m': [min(all_widths), max(all_widths)],
          'water_drop_m': .108, 'center_depth_m': [min(depths), max(depths)],
          'ground_vertices_changed': changed, 'ground_outside_unchanged': outside_unchanged,
          'east_tree_base_unchanged': excavation_mask(9, -9) == 0,
          'pebbles': len(stones), 'underwater_pebbles': underwater, 'end_boulders': 6,
          'bank_grass_clumps': grass_count, 'bank_grass_root_vertices': sum(v[1] == 0 for v in grass_values),
          'color_channels': {'RiverGround': 'R=bank,G=wet,B=unused,A=1',
                             'RiverWater': 'R=actual depth / 0.5m,G/B=unused,A=1',
                             'RiverBankGrass': 'R=palette,G=bend weight,B=phase,A=1'},
          'provenance': 'authored geometry, existing authored ground texture; no downloaded imagery',
          'mesh_stats': {}, 'samples': [], 'cameras': {}}
for ob in col.objects:
    ob.data.calc_loop_triangles()
    report['mesh_stats'][ob.name] = {'vertices': len(ob.data.vertices), 'triangles': len(ob.data.loop_triangles)}
for z in [-18, -12, -7, 0, 5, 10, 14]:
    left, right = widths(z)
    report['samples'].append({'z': z, 'center_x': center(z), 'left_width': left, 'right_width': right,
                              'water_y': water_height(z), 'bed_y': sampled_height(center(z), z),
                              'analytic_bed_y': ground_height(center(z), z)})
for name, eye, target, lens in camera_specs:
    report['cameras'][name] = {'eye': eye, 'target': target, 'blender_lens_mm': lens}
assert outside_unchanged
assert report['east_tree_base_unchanged']
assert hashlib.sha256(SOURCE.read_bytes()).hexdigest() == source_sha
MANIFEST.write_text(json.dumps(report, ensure_ascii=False, indent=2) + '\n')
print('RIVER_ASSET_REPORT ' + json.dumps(report, ensure_ascii=False), flush=True)
if args.render:
    for cam, label in zip(cameras, ['overview', 'bank', 'along', 'plan']):
        scene.camera = cam
        scene.render.filepath = str(CHECK / ('blender_' + label + '.png'))
        bpy.ops.render.render(write_still=True)
