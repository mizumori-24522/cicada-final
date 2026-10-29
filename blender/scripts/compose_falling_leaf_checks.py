"""Godotの実描画フレームから落ち葉のGIFと原寸比較を作る。"""
from pathlib import Path
from PIL import Image,ImageDraw,ImageFont
import json
ROOT=Path(__file__).resolve().parents[2];OUT=ROOT/'docs/development/checks/stage14_godot'
frames=Path((OUT/'frames_path.txt').read_text().strip())
images=[Image.open(frames/f'frame_{i:02d}.png').convert('RGB').resize((1280,800),Image.Resampling.LANCZOS) for i in range(40)]
strip=Image.new('RGB',(1280,2400))
for i,k in enumerate([0,15,39]):strip.paste(images[k],(0,i*800))
palette=strip.quantize(colors=240,method=Image.Quantize.MEDIANCUT)
quantized=[im.quantize(palette=palette,dither=Image.Dither.NONE) for im in images]
quantized[0].save(OUT/'falling_leaf_preview.gif',save_all=True,append_images=quantized[1:],duration=400,loop=0,optimize=False,disposal=2)
board=Image.new('RGB',(5760,1890),'#18211e');draw=ImageDraw.Draw(board)
font=ImageFont.truetype('/System/Library/Fonts/Hiragino Sans GB.ttc',40)
for i,(name,label) in enumerate([('leaf_10','4秒：風に流されて落下'),('leaf_39','15.6秒：地面へ着地')]):
 im=Image.open(OUT/(name+'.png')).convert('RGB');assert im.size==(2880,1800)
 board.paste(im,(i*2880,90));draw.text((i*2880+32,20),label+'（カメラは葉へ追従）',font=font,fill='white')
board.save(OUT/'falling_leaf_comparison.png')
r=json.loads((OUT/'report.json').read_text())
checks={'40_rendered_frames':len(images)==40,'raw_stills_2880x1800':all(Image.open(OUT/(f'leaf_{i:02d}.png')).size==(2880,1800) for i in [0,10,20,30,39]),'native_no_errors':not r['errors'] and not r['warnings'],'native_falling_checks':all(r['falling_checks'].values()),'native_input_checks':all(x['passed'] for x in r['input_checks'].values())}
(OUT/'image_checks.json').write_text(json.dumps({'checks':checks,'gif_size':[1280,800],'gif_frame_ms':400,'gif_time_seconds':16.0,'note':'0.4秒ごとの実描画40枚。GIFは縮小と減色のみ。途中でループする抜粋。元の代表5枚は2880×1800。'},ensure_ascii=False,indent=2));assert all(checks.values())
print(json.dumps(checks))
