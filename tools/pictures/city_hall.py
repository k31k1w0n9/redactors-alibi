"""Draws the two pictures that name the building, and puts them into their models:
- the map on the glass wall (clue P-08)
- the head of the report on the desk in Case 2
Original drawings. usage: python city_hall.py   (needs Pillow and numpy, run it from the project folder, then import in Godot)"""
import json, struct, sys
from io import BytesIO
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter

MONO = '/usr/share/fonts/truetype/dejavu/DejaVuSansMono-Bold.ttf'
HEAD = '/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf'
MAP = 'assets/environment/props/prop_grounds_plan_p08'
REPORT = 'assets/environment/case2/prop_redaction_desk_case2'


def city_hall_map():
    w, h = 1024, 768
    im = Image.new('RGB', (w, h), (24, 38, 56)); d = ImageDraw.Draw(im)
    for x in range(0, w, 32): d.line((x, 0, x, h), fill=(44, 72, 102) if x % 128 == 0 else (32, 52, 74))
    for y in range(0, h, 32): d.line((0, y, w, y), fill=(44, 72, 102) if y % 128 == 0 else (32, 52, 74))
    pale, soft, room = (222, 233, 243), (150, 180, 208), (31, 51, 73)
    d.rectangle((22, 22, 1002, 745), outline=(190, 208, 226), width=3); d.rectangle((32, 32, 992, 736), outline=(100, 138, 172), width=1)
    say = lambda x, y, t, s, c=pale, anchor='la', font=MONO: d.text((x, y), t, font=ImageFont.truetype(font, s), fill=c, anchor=anchor)
    say(54, 48, 'CITY HALL', 58); d.line((54, 118, 392, 118), fill=soft, width=3)
    # who works here
    d.rectangle((600, 58, 962, 250), fill=(20, 31, 46), outline=pale, width=3)
    say(622, 72, 'IN THIS BUILDING', 28, soft)
    for i, t in enumerate(('POLICE', 'INVESTIGATION', 'CITY PAPERS')): say(622, 114 + i * 42, t, 34)
    # the building
    d.rectangle((68, 150, 430, 580), fill=room, outline=pale, width=5)
    d.rectangle((210, 150, 430, 386), outline=pale, width=4); d.rectangle((210, 386, 430, 580), outline=pale, width=4)
    d.rectangle((68, 456, 210, 580), fill=(37, 58, 82), outline=soft, width=3)
    say(139, 290, 'HALL', 34, anchor='mm'); say(139, 518, 'CLOSET', 30, anchor='mm')
    say(320, 236, 'OFFICE', 38, anchor='mm'); say(320, 280, '304', 46, anchor='mm')
    say(320, 456, 'OFFICE', 38, anchor='mm'); say(320, 500, '305', 46, anchor='mm')
    # the alley of white stone, from the back door to the club
    g = np.random.default_rng(4); stone = np.zeros((66, 428, 3)); stone[:] = (176, 190, 203)
    stone += g.normal(0, 9, (66, 428, 1)); a = Image.fromarray(np.clip(stone, 0, 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(.7)); q = ImageDraw.Draw(a)
    for r in range(3):
        q.line((0, r * 22, 428, r * 22), fill=(128, 146, 163), width=2)
        for x in range(-30 + (r % 2) * 24, 428, 48): q.line((x, r * 22, x, r * 22 + 22), fill=(128, 146, 163), width=2)
    im.paste(a, (262, 582))
    d.rectangle((262, 582, 690, 648), outline=pale, width=2)
    d.rectangle((96, 582, 262, 648), fill=(37, 58, 82), outline=pale, width=4)
    say(176, 615, 'BACK DOOR', 26, anchor='mm')
    d.rectangle((330, 594, 636, 637), fill=(176, 190, 203)); say(483, 616, 'WHITE STONE ALLEY', 28, (18, 30, 44), 'mm')
    d.rectangle((690, 290, 956, 648), fill=room, outline=pale, width=5)
    say(823, 430, 'CIVIC', 50, anchor='mm'); say(823, 488, 'CLUB', 50, anchor='mm')
    return im


def report_head(old):
    """New words over the old heading, on paper from the same sheet."""
    im = old.convert('RGB'); w, h = im.size
    box = (300, 60, 1150, 320)
    clean = im.crop((60, 60, 60 + 190, 320)).resize((1, 1), Image.BOX).getpixel((0, 0))
    grain = np.asarray(im.crop((300, 700, 1150, 960)).convert('L'), float); grain = np.random.default_rng(2).normal(0, 1.6, (260, 850, 1))
    patch = np.clip(np.ones((260, 850, 3)) * clean + grain, 0, 255).astype(np.uint8)
    mask = Image.new('L', (850, 260), 0); ImageDraw.Draw(mask).rectangle((14, 14, 836, 246), fill=255); mask = mask.filter(ImageFilter.GaussianBlur(7))
    im.paste(Image.fromarray(patch).filter(ImageFilter.GaussianBlur(.6)), box[:2], mask)
    for text, y in (('CITY HALL', 100), ('INVESTIGATION REPORT', 214)):
        f = ImageFont.truetype(HEAD, 100); t = Image.new('L', (2200, 150), 0); q = ImageDraw.Draw(t); x = 4
        for c in text: q.text((x, 0), c, font=f, fill=255); x += int(f.getlength(c)) + 5
        t = t.crop(t.getbbox()); k = min(1.0, 826 / (t.width * .72)); t = t.resize((int(t.width * .72 * k), int(76 * (.35 + .65 * k))), Image.LANCZOS)
        im.paste(Image.new('RGB', t.size, (20, 29, 38)), ((w - t.width) // 2, y), t)
    return im


def put_into_glb(path, part_of_name, png):
    raw = open(path, 'rb').read(); n = struct.unpack('<I', raw[12:16])[0]
    js = json.loads(raw[20:20 + n]); data = raw[20 + n + 8:]
    images = [i for i in js['images'] if part_of_name in i.get('name', '')]
    assert len(images) == 1, [i.get('name') for i in js['images']]
    view = images[0]['bufferView']; images[0]['mimeType'] = 'image/png'; out = b''
    order = sorted(range(len(js['bufferViews'])), key=lambda i: js['bufferViews'][i].get('byteOffset', 0))
    for i in order:
        v = js['bufferViews'][i]; at = v.get('byteOffset', 0); part = png if i == view else data[at:at + v['byteLength']]
        out += b'\0' * (-len(out) % 4); v['byteOffset'] = len(out); v['byteLength'] = len(part); out += part
    out += b'\0' * (-len(out) % 4); js['buffers'][0]['byteLength'] = len(out)
    text = json.dumps(js, separators=(',', ':')).encode(); text += b' ' * (-len(text) % 4)
    open(path, 'wb').write(struct.pack('<4sII', b'glTF', 2, 20 + len(text) + 8 + len(out)) + struct.pack('<I4s', len(text), b'JSON') + text + struct.pack('<I4s', len(out), b'BIN\0') + out)


def save(im, model, name):
    b = BytesIO(); im.save(b, 'PNG', optimize=True)
    open(f'{model}_{name}.png', 'wb').write(b.getvalue()); put_into_glb(f'{model}.glb', name, b.getvalue())


if __name__ == '__main__':
    save(city_hall_map(), MAP, 'p08_grounds_plan_blueprint')
    save(report_head(Image.open(f'{REPORT}_rd_report.png')), REPORT, 'rd_report')
