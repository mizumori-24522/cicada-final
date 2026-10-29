from pathlib import Path
from PIL import Image,ImageFont,ImageDraw,ImageFilter
import numpy as np,json
ROOT=Path(__file__).resolve().parents[2];OUT=ROOT/'docs/development/checks/stage10_godot'
font=ImageFont.truetype('/System/Library/Fonts/Hiragino Sans GB.ttc',40)
metrics={}
for view in ['overview','detail_far']:
    a=Image.open(OUT/f'mask_{view}_near.png').convert('L').point(lambda x:255 if x>128 else 0)
    b=Image.open(OUT/f'mask_{view}_simple.png').convert('L').point(lambda x:255 if x>128 else 0)
    x,y=np.asarray(a)>0,np.asarray(b)>0
    dx,dy=np.asarray(a.filter(ImageFilter.MaxFilter(5)))>0,np.asarray(b.filter(ImageFilter.MaxFilter(5)))>0
    bbox_delta=max(abs(i-j) for i,j in zip(a.getbbox(),b.getbbox()))
    metrics[view]={'raw_iou':float((x&y).sum()/(x|y).sum()),'dilated_2px_iou':float((dx&dy).sum()/(dx|dy).sum()),
       'coverage_ratio':float(y.sum()/x.sum()),'bbox_max_delta_px':bbox_delta}
for view,label in [('overview','全景'),('detail_far','遠く'),('upward','下から'),('detail_near','近くの比較')]:
    board=Image.new('RGB',(5760,1890),'#18211e');draw=ImageDraw.Draw(board)
    for col,(mode,name) in enumerate([('near','従来の形'),('simple','簡略形')]):
        image=Image.open(OUT/f'{view}_{mode}.png').convert('RGB');assert image.size==(2880,1800)
        board.paste(image,(col*2880,90));draw.text((col*2880+32,20),f'{label} / {name}',fill='white',font=font)
    board.save(OUT/f'{view}_comparison.png')
(OUT/'silhouette_metrics.json').write_text(json.dumps(metrics,ensure_ascii=False,indent=2))
print(json.dumps(metrics))
