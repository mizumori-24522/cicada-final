"""Godotの保存画像をそのまま並べる。接写比較は原寸、一覧だけ縮小。"""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / 'docs/development/checks/stage8_godot'
FONT = '/System/Library/Fonts/Hiragino Sans GB.ttc'
font = ImageFont.truetype(FONT, 40)
small = ImageFont.truetype(FONT, 28)

for subject in ['trunk', 'stump']:
    for light in ['noon', 'evening']:
        old = Image.open(OUT / f'{subject}_legacy_{light}.png').convert('RGB')
        new = Image.open(OUT / f'{subject}_new_{light}.png').convert('RGB')
        assert old.size == new.size == (2880, 1800)
        board = Image.new('RGB', (5760, 1890), '#18211e')
        board.paste(old, (0, 90)); board.paste(new, (2880, 90))
        draw = ImageDraw.Draw(board)
        label = {'trunk': '幹の接写', 'stump': '切り株の接写'}[subject]
        time = {'noon': '昼', 'evening': '夕方'}[light]
        draw.text((32, 20), f'{label}・{time} / 変更前 v007', fill='white', font=font)
        draw.text((2912, 20), f'{label}・{time} / 変更後 v008', fill='white', font=font)
        board.save(OUT / f'{subject}_before_after_{light}.png')

board = Image.new('RGB', (2880, 1960), '#18211e')
draw = ImageDraw.Draw(board)
for row, subject in enumerate(['trunk', 'stump']):
    for col, light in enumerate(['noon', 'evening']):
        x, y = col*1440, row*980
        label = ('幹' if subject == 'trunk' else '切り株') + ' / ' + ('昼' if light == 'noon' else '夕方')
        draw.text((x+24,y+18), label, fill='white',font=font)
        picture = Image.open(OUT / f'{subject}_new_{light}.png').convert('RGB')
        board.paste(picture.resize((1440,900), Image.Resampling.LANCZOS), (x,y+80))
board.save(OUT / 'new_lighting_comparison.png')

cases = [
    ('01_no_tree','木なし'), ('02_new_all','新版・全部'), ('03_new_without_trunk','新版・幹と太枝なし'),
    ('04_new_without_branches','新版・細枝なし'), ('05_new_without_leaves','新版・葉なし'), ('06_new_without_relief','新版・凹凸OFF'),
    ('07_reference_all','原型・全部'), ('08_reference_without_trunk','原型・幹と太枝なし'), ('09_reference_without_branches','原型・細枝なし'),
    ('10_reference_without_leaves','原型・葉なし'), ('11_reference_without_flakes','原型・樹皮片なし'), ('12_legacy_all','旧版・全部'),
]
board = Image.new('RGB',(2880,2640),'#18211e')
draw = ImageDraw.Draw(board)
for index,(name,label) in enumerate(cases):
    x,y = (index%3)*960,(index//3)*660
    draw.text((x+16,y+16),label,fill='white',font=small)
    picture = Image.open(OUT / (name+'.png')).convert('RGB')
    board.paste(picture.resize((960,600),Image.Resampling.LANCZOS),(x,y+60))
board.save(OUT / 'tree_parts_comparison.png')
print('STAGE8_COMPARISON_IMAGES_OK')
