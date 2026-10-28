"""Godotと同じ位置・縦画角で環境版の比較画像を描画。blendは保存し直さない。"""
import argparse,json,math,sys
from pathlib import Path
import bpy
from mathutils import Vector
p=argparse.ArgumentParser();p.add_argument('--blend',type=Path,required=True);a=p.parse_args(sys.argv[sys.argv.index('--')+1:])
repo=Path(__file__).resolve().parents[2];m=json.loads((repo/'godot/models/environment/observation_manifest_v001.json').read_text())
bpy.ops.wm.open_mainfile(filepath=str(a.blend))
s=bpy.context.scene;s.frame_set(0);s.render.resolution_x=1440;s.render.resolution_y=900;s.render.resolution_percentage=100;s.render.image_settings.file_format='PNG';s.cycles.samples=16;s.cycles.use_denoising=True
for name,info in m['cameras'].items():
 c=bpy.data.objects['Check_'+name];pos=info['position'];target=info['target'];c.location=(pos[0],-pos[2],pos[1]);t=Vector((target[0],-target[2],target[1]));c.rotation_euler=(t-c.location).to_track_quat('-Z','Y').to_euler()
 c.data.sensor_fit='VERTICAL';c.data.lens=c.data.sensor_height/(2*math.tan(math.radians(info['fov_deg'])/2))
 s.camera=c;s.render.filepath=str(repo/f'docs/development/checks/blender_{name}_v001.png');bpy.ops.render.render(write_still=True)
print('CHECK_RENDER_OK (source blend unchanged)')
