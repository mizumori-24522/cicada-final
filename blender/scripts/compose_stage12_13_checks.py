"""実際のGodot保存画像を原寸で並べる。生成画像・再描画はしない。"""
from pathlib import Path
import json
import numpy as np
from PIL import Image,ImageDraw,ImageFont
ROOT=Path(__file__).resolve().parents[2];IN=ROOT/'docs/development/checks/stage13_godot';OUT12=ROOT/'docs/development/checks/stage12_godot'
font=ImageFont.truetype('/System/Library/Fonts/Hiragino Sans GB.ttc',40)
def pair(a,b,out,labels):
    images=[Image.open(IN/(x+'.png')).convert('RGB') for x in [a,b]]
    assert all(im.size==(2880,1800) for im in images)
    board=Image.new('RGB',(5760,1890),'#18211e');d=ImageDraw.Draw(board)
    for i,im in enumerate(images):board.paste(im,(i*2880,90));d.text((i*2880+32,20),labels[i],font=font,fill='white')
    board.save(out)
for subject,label in [('trunk','幹と蝉'),('root','根元'),('branch','太枝')]:
    pair(f'bark_{subject}_noon_previous',f'bark_{subject}_noon_new',OUT12/(subject+'_comparison.png'),[label+' / 従来の貼り方',label+' / 実寸の三方向投影・接写の細片'])
for subject,light,label in [('trunk','noon','幹・昼'),('stump','evening','切り株・夕方')]:
    pair(f'{subject}_{light}_previous',f'{subject}_{light}_tuned',IN/(subject+'_shadow_comparison.png'),[label+' / 従来の影',label+' / 接写へ影を配分'])
metrics={}
for view in ['trunk','root','branch','ground','stump','overview']:
    for light in ['noon','evening']:
        a=np.asarray(Image.open(IN/f'{view}_{light}_previous.png').convert('RGB'),dtype=np.int16)
        b=np.asarray(Image.open(IN/f'{view}_{light}_tuned.png').convert('RGB'),dtype=np.int16)
        diff=np.abs(a-b);metrics[f'{view}_{light}']={'mean_abs_rgb_255':float(diff.mean()),'pixels_max_diff_over_4':int((diff.max(axis=2)>4).sum()),'note':'描画の差の量。画質の点数ではない。'}
checks={'all_38_photos_saved':sum((IN/(key+'.png')).exists() for key in json.loads((IN/'report.json').read_text())['shadow_photos'])==38,'all_raw_2880x1800':all(Image.open(p).size==(2880,1800) for p in IN.glob('*.png') if 'comparison' not in p.stem),'overview_noon_unchanged':metrics['overview_noon']['pixels_max_diff_over_4']==0,'overview_evening_unchanged':metrics['overview_evening']['pixels_max_diff_over_4']==0,'closeup_shadow_difference_visible':metrics['trunk_noon']['pixels_max_diff_over_4']>100}
(IN/'image_checks.json').write_text(json.dumps({'checks':checks,'metrics':metrics},ensure_ascii=False,indent=2))
print(json.dumps({'checks':checks,'overview':metrics['overview_noon']},ensure_ascii=False));assert all(checks.values())
