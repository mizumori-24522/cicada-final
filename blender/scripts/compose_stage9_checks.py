"""Godotの新旧画像を原寸で並べる。描画部分の色や形は変更しない。"""
from pathlib import Path
from PIL import Image, ImageFont, ImageDraw
ROOT=Path(__file__).resolve().parents[2]
OUT=ROOT/'docs/development/checks/stage9_godot'
font=ImageFont.truetype('/System/Library/Fonts/Hiragino Sans GB.ttc',40)
subjects={'overview':'全景','grass':'小道と草の足元','closeup':'地面の蝉'}
for view,label in subjects.items():
    for light,time in [('noon','昼'),('evening','夕方')]:
        board=Image.new('RGB',(5760,1890),'#18211e');draw=ImageDraw.Draw(board)
        for col,(mode,caption) in enumerate([('previous','変更前 v008'),('new','変更後 v009')]):
            image=Image.open(OUT/f'{view}_{mode}_{light}.png').convert('RGB')
            assert image.size==(2880,1800)
            board.paste(image,(col*2880,90))
            draw.text((col*2880+32,20),f'{label}・{time} / {caption}',fill='white',font=font)
        board.save(OUT/f'{view}_before_after_{light}.png')
board=Image.new('RGB',(2880,2940),'#18211e');draw=ImageDraw.Draw(board)
for row,(view,label) in enumerate(subjects.items()):
    for col,(light,time) in enumerate([('noon','昼'),('evening','夕方')]):
        x,y=col*1440,row*980
        draw.text((x+24,y+18),f'{label} / {time}',fill='white',font=font)
        image=Image.open(OUT/f'{view}_new_{light}.png').convert('RGB')
        board.paste(image.resize((1440,900),Image.Resampling.LANCZOS),(x,y+80))
board.save(OUT/'new_ground_comparison.png')
print('STAGE9_COMPARISONS_OK')
