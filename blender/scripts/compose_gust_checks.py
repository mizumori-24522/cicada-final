"""実描画から風のGIFと同位相の一定風／ひと吹き比較を作る。"""
from pathlib import Path
from PIL import Image,ImageDraw,ImageFont
import numpy as np,json
ROOT=Path(__file__).resolve().parents[2];OUT=ROOT/'docs/development/checks/stage15_godot'
source=Path((OUT/'frames_path.txt').read_text().strip())
frames=[Image.open(source/f'frame_{i:02d}.png').convert('RGB').resize((1280,800),Image.Resampling.LANCZOS) for i in range(40)]
palette=frames[17].quantize(colors=240,method=Image.Quantize.MEDIANCUT)
images=[im.quantize(palette=palette,dither=Image.Dither.NONE) for im in frames]
images[0].save(OUT/'gust_preview.gif',save_all=True,append_images=images[1:],duration=200,loop=0,disposal=2,optimize=False)
font=ImageFont.truetype('/System/Library/Fonts/Hiragino Sans GB.ttc',40)
metrics={}
for view,label in [('grass','足元の草'),('leaves','枝葉')]:
 pictures=[Image.open(OUT/(view+'_'+mode+'.png')).convert('RGB') for mode in ['constant','peak']]
 assert all(im.size==(2880,1800) for im in pictures)
 board=Image.new('RGB',(5760,1890),'#18211e');draw=ImageDraw.Draw(board)
 for i,(im,text) in enumerate(zip(pictures,['一定の風 0.50','ひと吹きのピーク 0.95'])):
  board.paste(im,(i*2880,90));draw.text((i*2880+32,20),label+' ／ '+text+'（同じ時刻・カメラ）',font=font,fill='white')
 board.save(OUT/(view+'_comparison.png'))
 diff=np.abs(np.asarray(pictures[0],dtype=np.int16)-np.asarray(pictures[1],dtype=np.int16))
 metrics[view]={'mean_abs_rgb_255':float(diff.mean()),'pixels_max_diff_over_4':int((diff.max(axis=2)>4).sum()),'note':'同位相の描画の差。画質の点数ではない。'}
r=json.loads((OUT/'report.json').read_text())
checks={'40_rendered_frames':len(frames)==40,'raw_stills_2880x1800':all(Image.open(OUT/f'grass_{i:02d}.png').size==(2880,1800) for i in [0,17,35]),'native_no_errors':not r['errors'] and not r['warnings'],'native_all_checks':all(r['gust_checks'].values()) and all(x['passed'] for x in r['input_checks'].values()),'grass_difference_visible':metrics['grass']['pixels_max_diff_over_4']>1000,'leaves_difference_visible':metrics['leaves']['pixels_max_diff_over_4']>1000}
(OUT/'image_checks.json').write_text(json.dumps({'checks':checks,'metrics':metrics,'gif_size':[1280,800],'gif_frame_ms':200,'gif_time_seconds':8,'note':'手動のひと吹きを0.2秒ごとに実描画した40枚。画像の縮小・減色のみ。'},ensure_ascii=False,indent=2));print(json.dumps(checks));assert all(checks.values())
