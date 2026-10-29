"""生成方法とは独立にPNGの色・道の連続性・草地の色変動を確認する。"""
from pathlib import Path
import json
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / 'docs/development/checks'
def load(name):
    image=Image.open(ROOT/'godot/models/environment'/name).convert('RGB')
    values=np.asarray(image,dtype=np.float32)/255
    return image, np.where(values<=.04045,values/12.92,((values+.055)/1.055)**2.4)
image,new=load('meadow_ground_color_v004.png')
_,old=load('meadow_ground_color_v002.png')
checks={'2048_square':image.size==(2048,2048),'finite_linear_rgb':bool(np.isfinite(new).all()),'no_black_or_white_pixels':bool(new.min()>.03 and new.max()<.4)}
def pixel(x,y):
    col=int((x+18)/36*2048);row=int((20-y)/36*2048)
    return new[row,col]
samples=[]
for y in [8,11,14]:
    center=.55*np.sin(.4*y)+.13*y
    for side in [-1,1]:
        road=pixel(center,y);grass=pixel(center+side*1.25,y)
        label=f'{y}/{side}'
        checks[label+'/brown_path']=bool(road[0]>road[1]>road[2])
        checks[label+'/green_grass']=bool(grass[1]>grass[0]>grass[2])
        ramp=np.array([pixel(center+side*distance,y) for distance in np.linspace(.42,1.02,13)])
        warmth=ramp[:,0]-ramp[:,1]
        checks[label+'/gradual_transition']=bool(np.max(np.abs(np.diff(ramp,axis=0)))<.025)
        checks[label+'/soil_to_grass_order']=bool(np.max(np.diff(warmth))<.003)
        samples.append({'y':y,'side':side,'road_rgb':road.tolist(),'grass_rgb':grass.tolist(),'warmth_steps':warmth.tolist()})
# 道・木・切株のない同じ6×10mの草地。見える大きな濃淡を抑えたことを確認。
x=np.linspace(-18,18,2048);y=np.linspace(20,-16,2048)
mask=(x[None,:]>8)&(x[None,:]<14)&(y[:,None]>5)&(y[:,None]<15)
std_new=float(new[:,:,1][mask].std());std_old=float(old[:,:,1][mask].std())
checks['grass_color_variation_reduced']=std_new<std_old
checks['no_large_grass_contrast']=std_new<.02
report={'checks':checks,'count':len(checks),'failed':[k for k,v in checks.items() if not v],'grass_green_std':{'v008':std_old,'v009':std_new},'samples':samples}
(OUT/'stage9_texture_checks.json').write_text(json.dumps(report,ensure_ascii=False,indent=2))
print(json.dumps({k:report[k] for k in ['count','failed','grass_green_std']},ensure_ascii=False))
assert not report['failed']
