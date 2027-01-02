"""python3 tools/blender/pill_bottle.py <out.glb>   (needs bpy and Pillow)
The pill bottle of clue P-01, like the ones from an American drugstore: an orange tube you can see through, a white cap that children
can't open (push and turn, ribs around it), a white label with the name, how to take it and how many. 30 on the label, 18 pills left:
14 in the tube and 4 on the desk. Yellow oil on the cap, from a smooth glove. All sizes in metres, original work."""
import bpy, math, sys, random, os
from PIL import Image, ImageDraw, ImageFont
OUT = sys.argv[1]; bpy.ops.wm.read_factory_settings(use_empty=True)
R, H, CAP = .0185, .0680, .0212

def lin(c): return tuple(((int(c[i:i + 2], 16) / 255 + .055) / 1.055) ** 2.4 for i in (1, 3, 5)) + (1,)
def mat(name, color, rough, alpha=1., img=None, metal=0.):
    m = bpy.data.materials.new(name); m.use_nodes = True; b = next(n for n in m.node_tree.nodes if n.type == 'BSDF_PRINCIPLED'); b.inputs['Base Color'].default_value = lin(color); b.inputs['Roughness'].default_value = rough; b.inputs['Metallic'].default_value = metal
    if alpha < 1: b.inputs['Alpha'].default_value = alpha; m.surface_render_method = 'BLENDED'
    if img: t = m.node_tree.nodes.new('ShaderNodeTexImage'); t.image = img; m.node_tree.links.new(t.outputs[0], b.inputs['Base Color'])
    return m
def mesh(name, v, f, m, uv=None, sharp=35):
    me = bpy.data.meshes.new(name); me.from_pydata(v, [], f); me.materials.append(m); me.update()
    if uv:
        l = me.uv_layers.new(name='UVMap')
        for p in me.polygons:
            for i in p.loop_indices: l.data[i].uv = uv[me.loops[i].vertex_index]
    me.polygons.foreach_set('use_smooth', [True] * len(me.polygons)); me.set_sharp_from_angle(angle=math.radians(sharp))
    o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o); return o
def lathe(name, prof, m, n=48, wave=None, at=(0, 0, 0)):
    v, f = [], []
    for r, z in prof:
        for k in range(n): a = 2 * math.pi * k / n; q = r + (wave(k, r, z) if wave else 0); v.append((at[0] + q * math.cos(a), at[1] + q * math.sin(a), at[2] + z))
    for j in range(len(prof) - 1): f += [(j * n + k, j * n + (k + 1) % n, (j + 1) * n + (k + 1) % n, (j + 1) * n + k) for k in range(n)]
    return mesh(name, v, f, m)

amber = mat('mat_orange_tube', '#E8750F', .12, .55); white = mat('mat_cap_white', '#E9ECEF', .45); oil = mat('mat_amber_oil', '#B4850F', .14); pill = mat('mat_pill', '#F2F2EE', .8)
lathe('OrangeTube', [(.0005, .0004), (R - .002, .0004), (R, .0022), (R, H)], amber)                                             # the outside
lathe('OrangeTubeInside', [(R - .0014, H), (R - .0014, .0026), (.0005, .0026)], amber)
lathe('OrangeFlange', [(R, H - .0085), (CAP + .0004, H - .0080), (CAP + .0004, H - .0062), (R, H - .0056)], amber)
rib = lambda k, r, z: (.00055 if k % 4 < 2 else 0) if r > CAP - .0002 and H - .001 < z < H + .0085 else 0
lathe('Cap', [(R + .0006, H - .0050), (CAP, H - .0050), (CAP, H - .0016), (CAP + .0002, H - .0008), (CAP + .0002, H + .0082), (CAP - .0010, H + .0096), (CAP - .0042, H + .0098), (CAP - .0048, H + .0090), (.0004, H + .0090)], white, 192, rib)
# the oil: a thumb on the side of the cap and a wipe over the rim
rnd = random.Random(3)
def smear(name, a0, wide, z0, z1, rr):
    n, mr, v, f = 28, 10, [], []
    for j in range(mr + 1):
        t = j / mr; half = wide * math.sqrt(max(0, 1 - (2 * t - 1) ** 2)) * (.86 + .14 * math.sin(7 * t + a0)) + .02
        for i in range(n + 1): a = a0 + (2 * i / n - 1) * half; v.append((rr * math.cos(a), rr * math.sin(a), z0 + (z1 - z0) * t + .0006 * math.sin(9 * a)))
    f = [(j * (n + 1) + i, j * (n + 1) + i + 1, (j + 1) * (n + 1) + i + 1, (j + 1) * (n + 1) + i) for j in range(mr) for i in range(n)]; return mesh(name, v, f, oil)
def over_the_rim(name, a0, wide, seed):
    """one smear of a greasy thumb: from the top of the cap, over the rim, down its side"""
    path = [(.0070, H + .0092), (.0110, H + .0092), (.0160, H + .0093), (.0166, H + .0100), (.0200, H + .0101), (.0221, H + .0092), (.0225, H + .0078), (.0225, H + .0045), (.0225, H + .0006)]; n, mr, v, f = 26, 32, [], []; w = random.Random(seed); wob = [w.uniform(-1, 1) for _ in range(12)]
    for j in range(mr + 1):
        t = j / mr * (len(path) - 1); i = min(int(t), len(path) - 2); q = t - i; r = path[i][0] * (1 - q) + path[i + 1][0] * q; z = path[i][1] * (1 - q) + path[i + 1][1] * q; u = j / mr; half = wide * (max(0, 1 - (2 * u - 1) ** 2) ** .5) * (.0180 / max(r, .010)) ** .4
        for k in range(n + 1): e = 2 * k / n - 1; a = a0 + e * half + .16 * u + .035 * math.sin(7 * u + (3 if e > 0 else 0)) * abs(e); v.append((r * math.cos(a), r * math.sin(a), z + .00016 * (1 - e * e)))
    f = [(j * (n + 1) + i, (j + 1) * (n + 1) + i, (j + 1) * (n + 1) + i + 1, j * (n + 1) + i + 1) for j in range(mr) for i in range(n)]; return mesh(name, v, f, oil)
over_the_rim('OilThumb', math.radians(-70), .36, 4)
smear('OilRunner', math.radians(-61), .045, H - .0118, H - .0050, R + .0006); smear('OilDrop', math.radians(-61), .085, H - .0066, H + .0030, CAP + .0011)

# the label
W, Hh = 1152, 512; im = Image.new('RGB', (W, Hh), '#F3F5F6'); d = ImageDraw.Draw(im); F = lambda s, b=True: ImageFont.truetype('/usr/share/fonts/truetype/liberation/LiberationSans%s.ttf' % ('-Bold' if b else '-Regular'), s); ink = '#18202A'; x = 576
d.rectangle((0, 0, W, 46), fill='#B3142A')
d.text((x, 60), 'V. LINDHOLM', font=F(70), fill=ink, anchor='ma'); d.text((x, 146), 'Take 1 at night', font=F(64, False), fill=ink, anchor='ma'); d.text((x, 232), 'Qty 30', font=F(150), fill=ink, anchor='ma')
for y, w in ((414, 440), (444, 380), (474, 250)): d.rectangle((x - 220, y, x - 220 + w, y + 13), fill='#6E7884')                         # the drugstore, the number and the doctor, too small to read
for y in range(84, 470, 26): d.rectangle((60, y, 60 + rnd.randint(110, 190), y + 9), fill='#8C95A0'); d.rectangle((930, y, 930 + rnd.randint(90, 170), y + 9), fill='#8C95A0')
png = '/tmp/pill_label.png'; im.save(png); img = bpy.data.images.load(png); img.pack(); lab = mat('mat_pill_label', '#FFFFFF', .6, img=img)
n, v, f, uv = 48, [], [], []; z0, z1, span = .0190, .0545, (.0545 - .0190) * W / Hh / R                                      # so wide that the letters keep their shape
for k in range(n + 1):
    a = -math.pi / 2 + span * (k / n - .5)
    for z, q in ((z0, 0), (z1, 1)): v.append(((R + .00035) * math.cos(a), (R + .00035) * math.sin(a), z)); uv.append((k / n, q))
f = [(2 * k, 2 * k + 2, 2 * k + 3, 2 * k + 1) for k in range(n)]; mesh('PillLabel', v, f, lab, uv)

def tablet(name, at, rot=(0, 0, 0)):
    o = lathe(name, [(.0002, -.0020), (.0036, -.0019), (.0045, -.0011), (.0045, .0011), (.0036, .0019), (.0002, .0020)], pill, 24); o.location = at; o.rotation_euler = rot; return o
k = 0                                                                                                                      # a flat heap: nine on the bottom, five on top of them
for i in range(8): a = 2 * math.pi * i / 8 + .2; r = .0121 + rnd.uniform(-.0003, .0002); tablet('PillIn_%02d' % k, (r * math.cos(a), r * math.sin(a), .0047), (0, 0, 0)); k += 1
tablet('PillIn_08', (.0004, -.0006, .0047)); k += 1
for x, y, z, tx, ty in ((.0068, -.0062, .0089, .04, -.05), (-.0048, -.0072, .0089, -.03, .03), (-.0078, .0050, .0089, .05, .02), (.0042, .0078, .0090, -.05, .05), (.0010, -.0010, .0128, .16, -.12)): tablet('PillIn_%02d' % k, (x, y, z), (tx, ty, 0)); k += 1
for i, (x, y) in enumerate(((.034, -.018), (.046, -.006), (.031, .002), (.047, -.024))): tablet('PillOut_%d' % i, (x, y, .0020)); k += 1
assert k == 18
bpy.ops.export_scene.gltf(filepath=OUT, export_format='GLB', export_apply=True, export_yup=True); print('saved', OUT, os.path.getsize(OUT))
