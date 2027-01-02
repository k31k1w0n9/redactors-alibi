"""The still photos on the clue cards that are no pictures of the game: papers, keys, a scale, a window.
Made with Blender's Python module (bpy 5.3) and Cycles, then made grey-blue like all clue photos.
Every photo lies on the same dark blue desk, under the same lamp from the left, with a little red light from the right.
All sizes are in decimetres, or the small things get lost in the shadows. Original work."""
import bpy, math, os, sys, random
import numpy as np
from mathutils import Matrix, Vector, Euler
from PIL import Image
R = math.radians
INK, RED, PAPER = '#2B3440', '#B4202E', '#E6EAEF'

def lin(c):
    if isinstance(c, str): c = tuple(int(c[i:i + 2], 16) / 255 for i in (1, 3, 5))
    return tuple(x / 12.92 if x <= .04045 else ((x + .055) / 1.055) ** 2.4 for x in c) + (1,)

def mat(name, color, rough=.7, metal=0., glow=0., trans=0., bump=0., scale=60., spec=.5, alpha=1.):
    if name in bpy.data.materials: return bpy.data.materials[name]
    m = bpy.data.materials.new(name); m.use_nodes = True; n = m.node_tree; b = next(x for x in n.nodes if x.type == 'BSDF_PRINCIPLED'); i = b.inputs
    i['Base Color'].default_value = lin(color); i['Roughness'].default_value = rough; i['Metallic'].default_value = metal; i['Specular IOR Level'].default_value = spec
    if glow: i['Emission Color'].default_value = lin(color); i['Emission Strength'].default_value = glow
    if trans: i['Transmission Weight'].default_value = trans
    if alpha < 1: i['Alpha'].default_value = alpha
    if bump:
        t = n.nodes.new('ShaderNodeTexNoise'); t.inputs['Scale'].default_value = scale; t.inputs['Detail'].default_value = 6
        u = n.nodes.new('ShaderNodeBump'); u.inputs['Strength'].default_value = bump; u.inputs['Distance'].default_value = .01
        n.links.new(t.outputs[0], u.inputs['Height']); n.links.new(u.outputs[0], i['Normal'])
    return m

def add(name, v, f, m=None, smooth=False):
    me = bpy.data.meshes.new(name); me.from_pydata([tuple(map(float, p)) for p in v], [], f); me.update(); me.validate()
    o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o)
    if m: me.materials.append(m)
    if smooth: me.polygons.foreach_set('use_smooth', [True] * len(me.polygons))
    return o

def soft(o, width=.02, seg=3, angle=30):
    b = o.modifiers.new('b', 'BEVEL'); b.width = width; b.segments = seg; b.limit_method = 'ANGLE'; b.angle_limit = R(angle)
    o.data.polygons.foreach_set('use_smooth', [True] * len(o.data.polygons)); w = o.modifiers.new('w', 'WEIGHTED_NORMAL'); w.keep_sharp = True
    return o

def box(name, size, at, m, bevel=.02, rot=(0, 0, 0)):
    x, y, z = (s / 2 for s in size); v = [(a * x, b * y, c * z) for a in (-1, 1) for b in (-1, 1) for c in (-1, 1)]
    o = add(name, v, [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)], m); o.location = at; o.rotation_euler = Euler([R(a) for a in rot])
    return soft(o, bevel) if bevel else o

def lathe(name, prof, m, n=64, at=(0, 0, 0), rot=(0, 0, 0), smooth=True):
    v, f = [], []
    for r, z in prof: v += [(r * math.cos(2 * math.pi * k / n), r * math.sin(2 * math.pi * k / n), z) for k in range(n)]
    for j in range(len(prof) - 1): f += [(j * n + k, j * n + (k + 1) % n, (j + 1) * n + (k + 1) % n, (j + 1) * n + k) for k in range(n)]
    o = add(name, v, f, m, smooth); o.location = at; o.rotation_euler = Euler([R(a) for a in rot]); return o

def tube(name, pts, r, m, n=12):
    c = bpy.data.curves.new(name, 'CURVE'); c.dimensions = '3D'; s = c.splines.new('NURBS'); s.points.add(len(pts) - 1); s.use_endpoint_u = True; s.order_u = 3
    for p, q in zip(s.points, pts): p.co = (*q, 1)
    c.bevel_depth = r; c.bevel_resolution = n // 4; c.use_fill_caps = True; o = bpy.data.objects.new(name, c); bpy.context.scene.collection.objects.link(o); c.materials.append(m); return o

def flat(name, pts, m, thick=.004, at=(0, 0, 0), holes=(), bevel=0.):
    """a flat plate with any outline, in the xy plane"""
    c = bpy.data.curves.new(name, 'CURVE'); c.dimensions = '2D'; c.fill_mode = 'BOTH'
    for loop in (pts, *holes):
        s = c.splines.new('POLY'); s.points.add(len(loop) - 1); s.use_cyclic_u = True
        for p, q in zip(s.points, loop): p.co = (q[0], q[1], 0, 1)
    c.extrude = thick / 2; c.bevel_depth = bevel; c.bevel_resolution = 2; o = bpy.data.objects.new(name, c); bpy.context.scene.collection.objects.link(o); c.materials.append(m); o.location = at; return o

def circle(x, y, r, n=32): return [(x + r * math.cos(2 * math.pi * k / n), y + r * math.sin(2 * math.pi * k / n)) for k in range(n)]

def words(text, size, at, m, parent=None, align='LEFT', rot=0, wide=1., bold=.004, thick=.0006, spacing=1.):
    c = bpy.data.curves.new('t', 'FONT'); c.body = text; c.size = size; c.align_x = align; c.offset = bold; c.extrude = thick; c.space_character = spacing
    o = bpy.data.objects.new('t', c); bpy.context.scene.collection.objects.link(o); c.materials.append(m); o.location = at; o.rotation_euler.z = R(rot); o.scale.x = wide
    if parent: o.parent = parent
    return o

def sheet(name, w, h, m, curl=.0, holes=False, thick=.004, seg=40):
    """a sheet of paper, w x h, its middle at 0. curl lifts the lower right corner a little"""
    v, f = [], []; nx, ny = seg, seg
    for j in range(ny + 1):
        for i in range(nx + 1):
            x, y = (i / nx - .5) * w, (j / ny - .5) * h; k = max(0, (i / nx) + (1 - j / ny) - 1.45); v.append((x, y, curl * k * k))
    f = [(j * (nx + 1) + i, j * (nx + 1) + i + 1, (j + 1) * (nx + 1) + i + 1, (j + 1) * (nx + 1) + i) for j in range(ny) for i in range(nx)]
    o = add(name, v, f, m, True); s = o.modifiers.new('s', 'SOLIDIFY'); s.thickness = thick; s.offset = -1; return o

def empty(at=(0, 0, 0), rot=(0, 0, 0)):
    o = bpy.data.objects.new('e', None); bpy.context.scene.collection.objects.link(o); o.location = at; o.rotation_euler = Euler([R(a) for a in rot]); return o

def under(parent, *things):
    for t in things: t.parent = parent
    return parent

def light(name, kind, at, to, power, size, color):
    l = bpy.data.lights.new(name, kind); l.energy = power; l.color = lin(color)[:3]
    if kind == 'AREA': l.size = size
    else: l.shadow_soft_size = size
    o = bpy.data.objects.new(name, l); bpy.context.scene.collection.objects.link(o); o.location = at; o.rotation_euler = (Vector(to) - Vector(at)).to_track_quat('-Z', 'Y').to_euler(); return o

def studio(cam, look, lens=50., wall=None, key=1., red=1., fill=1., desk='#38587C'):
    """the dark blue desk, the lamp and the camera"""
    bpy.ops.wm.read_factory_settings(use_empty=True); s = bpy.context.scene
    s.render.engine = 'CYCLES'; s.cycles.device = 'CPU'; s.cycles.samples = int(os.environ.get('SAMPLES', 96)); s.cycles.use_denoising = True; s.cycles.max_bounces = 8
    s.view_settings.view_transform = 'Standard'; s.view_settings.look = 'None'
    w = bpy.data.worlds.new('w'); s.world = w; w.use_nodes = True; b = next(n for n in w.node_tree.nodes if n.type == 'BACKGROUND'); b.inputs[0].default_value = lin('#5C7CA0'); b.inputs[1].default_value = .30 * fill
    d = mat('desk', desk, .62, bump=.10, scale=90); add('desk', [(-40, -40, 0), (40, -40, 0), (40, wall if wall else 40, 0), (-40, wall if wall else 40, 0)], [(0, 1, 2, 3)], d)
    if wall: add('wall', [(-40, wall, 0), (40, wall, 0), (40, wall, 40), (-40, wall, 40)], [(0, 1, 2, 3)], mat('wall', '#22303F', .9))
    light('key', 'AREA', (-3.2, 2.6, 6.0), (0, 0, 0), 380 * key, 2.6, '#EAF3FB')
    light('red', 'AREA', (5.4, -2.6, .55), (0, 0, .1), 20 * red, 1.6, '#FF2030')
    c = bpy.data.cameras.new('c'); c.lens = lens; o = bpy.data.objects.new('c', c); s.collection.objects.link(o); o.location = cam; o.rotation_euler = (Vector(look) - Vector(cam)).to_track_quat('-Z', 'Y').to_euler(); s.camera = o
    return s

def grade(im, sat=.82, gain=1., vig=.42, seed=4):
    """the same as in tools/pictures/mkphotos.py"""
    rng = np.random.default_rng(seed); a = np.asarray(im.convert('RGB'), float) / 255; g = a.mean(2, keepdims=True); a = (g + (a - g) * sat) * gain; h, w = a.shape[:2]
    y, x = np.mgrid[-1:1:h * 1j, -1:1:w * 1j]; v = 1 - vig * np.clip((x * x + y * y) - .35, 0, None)[..., None] * .7
    a = np.clip(a * v, 0, 1) ** .92; a += rng.normal(0, .012, a.shape[:2])[..., None]; return Image.fromarray((np.clip(a, 0, 1) * 255).astype('uint8'))

def shoot(name, out, size=(448, 336), gain=1., big=3):
    s = bpy.context.scene; s.render.resolution_x, s.render.resolution_y = size[0] * big, size[1] * big; s.render.filepath = '/tmp/paper_%s.png' % name; bpy.ops.render.render(write_still=True)
    im = Image.open(s.render.filepath).convert('RGB'); os.makedirs(out, exist_ok=True)
    grade(im.resize(size, Image.LANCZOS), gain=gain).save('%s/%s.png' % (out, name)); grade(im, gain=gain).save('%s/%s_big.png' % (out, name)); print('photo', name)
