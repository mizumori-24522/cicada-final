from pathlib import Path
from PIL import Image,ImageDraw,ImageFont
import numpy as np,json
ROOT=Path(__file__).resolve().parents[2];OUT=ROOT/'docs/development/checks/stage11_godot'
frames=Path((OUT/'frames_path.txt').read_text().strip())
images=[Image.open(p).convert('RGB') for p in sorted(frames.glob('frame_*.png'))]
assert len(images)==16 and all(im.size==(2880,1800) for im in images)
small=[im.resize((1280,800),Image.Resampling.LANCZOS) for im in images]
palette=small[0].convert('P',palette=Image.Palette.ADAPTIVE,colors=256)
animation=[im.quantize(palette=palette,dither=Image.Dither.NONE) for im in small]
animation[0].save(OUT/'wind_preview.gif',save_all=True,append_images=animation[1:],duration=200,loop=0,disposal=2,optimize=False)
baseline=np.asarray(Image.open(OUT/'baseline.png').convert('RGB'),dtype=np.int16)
zero=np.asarray(Image.open(OUT/'wind_zero.png').convert('RGB'),dtype=np.int16)
difference=np.abs(baseline-zero)
a=np.asarray(images[0],dtype=np.int16);b=np.asarray(images[5],dtype=np.int16)
motion=np.max(np.abs(a-b),axis=2)
metrics={'zero_wind_mean_absolute_rgb_255':float(difference.mean()),'zero_wind_pixels_delta_over_4':int((difference.max(axis=2)>4).sum()),
    'animated_pixels_delta_over_4':int((motion>4).sum()),'frames':len(images),'frame_seconds':.2,'preview_size':[1280,800]}
metrics['zero_wind_appearance_agrees']=metrics['zero_wind_mean_absolute_rgb_255']<.2
metrics['motion_visible']=metrics['animated_pixels_delta_over_4']>1000
assert metrics['zero_wind_appearance_agrees'] and metrics['motion_visible'],metrics
(OUT/'image_checks.json').write_text(json.dumps(metrics,ensure_ascii=False,indent=2))
font=ImageFont.truetype('/System/Library/Fonts/Hiragino Sans GB.ttc',40)
board=Image.new('RGB',(5760,1890),'#18211e');draw=ImageDraw.Draw(board)
for col,(name,label) in enumerate([('wind_00.png','風の時刻 0秒'),('wind_05.png','風の時刻 1秒')]):
    board.paste(Image.open(OUT/name).convert('RGB'),(col*2880,90));draw.text((col*2880+32,20),label,fill='white',font=font)
board.save(OUT/'wind_time_comparison.png')
print(json.dumps(metrics))
