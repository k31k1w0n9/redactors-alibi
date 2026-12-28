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


PINS = {'DockPin': (601, 607), 'ClubPin': (872, 607)}      # where the two red pins stick, in pixels of the map


def city_hall_map():
    """Two floors on one sheet, because Office 304 is on the 3rd floor and an alley is on the ground.
    The 3rd floor has the sizes of the hall in the game: 14.2 m of hall and 2.5 m of closet, 29.5 px for a metre. North is up, odd numbers are on
    the west side (left), even numbers on the east side. Nobody wrote a number or a name on the big room between 301 and 305."""
    w, h = 1024, 768
    im = Image.new('RGB', (w, h), (24, 38, 56)); d = ImageDraw.Draw(im)
    for x in range(0, w, 32): d.line((x, 0, x, h), fill=(44, 72, 102) if x % 128 == 0 else (32, 52, 74))
    for y in range(0, h, 32): d.line((0, y, w, y), fill=(44, 72, 102) if y % 128 == 0 else (32, 52, 74))
    pale, soft, room, low = (222, 233, 243), (150, 180, 208), (31, 51, 73), (37, 58, 82)
    d.rectangle((22, 22, 1002, 745), outline=(190, 208, 226), width=3); d.rectangle((32, 32, 992, 736), outline=(100, 138, 172), width=1)
    say = lambda x, y, t, s, c=pale, anchor='la', font=MONO: d.text((x, y), t, font=ImageFont.truetype(font, s), fill=c, anchor=anchor)
    say(54, 44, 'CITY HALL', 56); d.line((54, 112, 380, 112), fill=soft, width=3)
    # who works here
    d.rectangle((600, 54, 962, 240), fill=(20, 31, 46), outline=pale, width=3)
    say(622, 66, 'IN THIS BUILDING', 28, soft)
    for i, t in enumerate(('POLICE', 'INVESTIGATION', 'CITY RECORDS')): say(622, 106 + i * 41, t, 34)

    # the 3rd floor. z = metres along the hall in the game, north is -9.0
    top, k = 236, 29.0; z = lambda m: int(top + (m + 9.0) * k)
    x0, h0, h1, x1 = 56, 202, 296, 446                                  # west rooms, hall, east rooms
    say(56, 132, '3RD FLOOR', 34, soft)
    def block(a, from_, b, to, t='', size=26, fill=low, line=soft, thick=3):
        d.rectangle((a, z(from_), b, z(to)), fill=fill, outline=line, width=thick)
        for i, part in enumerate(t.split('|') if t else ()): n = len(t.split('|')); say((a + b) // 2, (z(from_) + z(to)) // 2 + (i * 2 - n + 1) * 21, part, size if i == 0 else 42, anchor='mm')
    block(h0, -10.7, h1, -9.0, 'STAIRS', 23)
    block(h0, -9.0, h1, 5.3, '', 0, room, pale, 4); say((h0 + h1) // 2, z(-2.6), 'HALL', 28, anchor='mm')
    block(h0, 5.3, h1, 7.7, 'CLOSET', 23)
    block(x0, -9.0, h0, -6.2, '301', 42, room, pale, 4); block(x0, -6.2, h0, 2.4, '', 0, room, pale, 4); block(x0, 2.4, h0, 7.7, 'OFFICE|305', 32, room, pale, 4)
    block(h1, -9.0, x1, -6.7, 'ELEVATOR', 25); block(h1, -6.7, x1, -2.4, '302', 42, room, pale, 4); block(h1, -2.4, x1, 2.4, 'OFFICE|304', 32, room, pale, 4); block(h1, 2.4, x1, 4.9, 'STAIRS', 26)

    # the 1st floor, the alley of white stone and the club
    say(500, 268, '1ST FLOOR', 34, soft)
    d.rectangle((500, 314, 716, 604), fill=room, outline=pale, width=5)
    for box in ((556, 314, 660, 362), (612, 446, 716, 498)):              # the same two stairs, one floor over the other. The second one ends near the back door
        d.rectangle(box, fill=low, outline=soft, width=3); say((box[0] + box[2]) // 2, (box[1] + box[3]) // 2, 'STAIRS', 24, anchor='mm')
    g = np.random.default_rng(4); stone = np.zeros((66, 462, 3)); stone[:] = (176, 190, 203)
    stone += g.normal(0, 9, (66, 462, 1)); a = Image.fromarray(np.clip(stone, 0, 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(.7)); q = ImageDraw.Draw(a)
    for r in range(3):
        q.line((0, r * 22, 462, r * 22), fill=(128, 146, 163), width=2)
        for x in range(-30 + (r % 2) * 24, 462, 48): q.line((x, r * 22, x, r * 22 + 22), fill=(128, 146, 163), width=2)
    im.paste(a, (500, 606)); d.rectangle((500, 606, 962, 672), outline=pale, width=2)
    d.rectangle((577, 618, 885, 661), fill=(176, 190, 203)); say(731, 640, 'WHITE STONE ALLEY', 28, (18, 30, 44), 'mm')
    d.rectangle((516, 540, 686, 604), fill=low, outline=pale, width=4); say(601, 572, 'BACK DOOR', 28, anchor='mm')
    d.rectangle((782, 314, 962, 604), fill=room, outline=pale, width=5)
    say(872, 436, 'CIVIC', 46, anchor='mm'); say(872, 490, 'CLUB', 46, anchor='mm')
    return im


def move_pins(path):
    raw = open(path, 'rb').read(); n = struct.unpack('<I', raw[12:16])[0]; js = json.loads(raw[20:20 + n]); rest = raw[20 + n:]
    for node in js['nodes']:
        if node.get('name') in PINS:
            x, y = PINS[node['name']]; t = node['translation']; t[0] = x / 1024 * .98 - .49; t[1] = .35 - y / 768 * .70
    text = json.dumps(js, separators=(',', ':')).encode(); text += b' ' * (-len(text) % 4)
    open(path, 'wb').write(struct.pack('<4sII', b'glTF', 2, 20 + len(text) + len(rest)) + struct.pack('<I4s', len(text), b'JSON') + text + rest)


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


def letter_paper(old):
    """American paper is 8 1/2 x 11 inches, a bit wider than the A4 paper of Europe. Both edges get a strip of the same paper, the print stays."""
    w, h = old.size; new = round(h * 8.5 / 11)
    if w >= new: return old.convert('RGB')
    a = np.asarray(old.convert('RGB')); left = (new - w) // 2; right = new - w - left
    return Image.fromarray(np.concatenate([a[:, 1:left + 1][:, ::-1], a, a[:, -right - 1:-1][:, ::-1]], 1))


def scale_part(path, name, scale):
    raw = open(path, 'rb').read(); n = struct.unpack('<I', raw[12:16])[0]; js = json.loads(raw[20:20 + n]); rest = raw[20 + n:]
    [part] = [x for x in js['nodes'] if x.get('name') == name]; part['scale'] = scale
    text = json.dumps(js, separators=(',', ':')).encode(); text += b' ' * (-len(text) % 4)
    open(path, 'wb').write(struct.pack('<4sII', b'glTF', 2, 20 + len(text) + len(rest)) + struct.pack('<I4s', len(text), b'JSON') + text + rest)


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
    # usage: python tools/pictures/city_hall.py map     or     report
    if 'map' in sys.argv: save(city_hall_map(), MAP, 'p08_grounds_plan_blueprint'); move_pins(MAP + '.glb')
    if 'report' in sys.argv:                                     # from the picture of the first build: 1448 x 2048 with "AUDIT REPORT"
        old = Image.open(f'{REPORT}_rd_report.png'); new = letter_paper(old if 'keep-head' in sys.argv else report_head(old))
        save(new, REPORT, 'rd_report'); scale_part(REPORT + '.glb', 'RdPaper', [new.width / 1448, 1, 1])
