"""python3 tools/pictures/papers/photos.py [out folder] [names]   (needs bpy)
What each photo follows in real life stands beside it. The list with the pages: look/whole-game-check.md."""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lib import *
OUT = sys.argv[1] if len(sys.argv) > 1 else '/tmp/papers'; ONLY = sys.argv[2:]
P = {}
def photo(f): P[f.__name__] = f; return f

def base(cam=(0, -2.75, 3.55), look=(0, .16, 0), **k):
    studio(cam, look, **k)
    return mat('paper', '#F1F4F8', .75, bump=.02, scale=220), mat('ink', INK, .8), mat('red', '#C21227', .6)

def bar(parent, x0, x1, y, m, z=.004, h=.045): b = box('bar', (x1 - x0, h, .0015), ((x0 + x1) / 2, y, z), m, 0); b.parent = parent; return b

@photo
def door_log():
    """D-02. The print of a card reader system: one endless paper, folded like a zigzag, with a strip of holes at both sides
    (9 1/2 inches wide, a hole every 1/2 inch, a cut line every 11 inches). A reader knows doors, no lamps: the hall lamp is seen on the hall tape."""
    p, ink, red = base((0, -2.55, 3.3), (0, .10, 0)); e = empty((-.22, .13, 0), (0, 0, -2)); pale = mat('pale', '#CFDAE6', .8); W, U = 2.02, 2.02 / 9.5
    def page(y, z, tilt, first=False):
        holes = [circle(s * (W / 2 - U * .25), -U * 5.5 + U * (.25 + .5 * k), U * .078, 14) for s in (-1, 1) for k in range(22)]
        o = flat('page', [(-W / 2, -U * 5.5), (W / 2, -U * 5.5), (W / 2, U * 5.5), (-W / 2, U * 5.5)], p, .004, holes=holes); o.parent = e; o.location = (0, y, z); o.rotation_euler = (R(tilt), 0, 0); return o
    for k in range(5): q = page(.10, .008 + k * .007, 0); q.location.x = .004 * (-1) ** k; q.rotation_euler.z = R(.25 * (-1) ** k)   # the folded pages below
    top = page(.10, .050, 0); y0 = .10; T = lambda t, s, x, y, m, **k: words(t, s, (x, y0 + y, .053), m, e, **k)
    for s in (-1, 1):                                                                                     # the fine cut lines beside the holes
        for k in range(44): b = box('cut', (.004, U * .13, .001), (s * (W / 2 - U * .5), y0 - U * 5.4 + U * .25 * k, .053), ink, 0); b.parent = e
    for k in range(3): b = box('band', (W - U * 1.12, .255, .0008), (0, y0 + .505 - k * .51, .0525), pale, 0); b.parent = e
    T('DOOR LOG', .235, 0, .80, ink, align='CENTER', wide=1.12, bold=.006); bar(e, -.72, .72, y0 + .725, ink, .053, .016)
    for i, (t, w) in enumerate((('7:30 PM', .62), ('7:40', .74), ('8:18', .52), ('8:52', .70), ('9:04', .60))):
        y = .43 - i * .255; T(t, .20, -.72, y, ink, wide=1.06, bold=.007); bar(e, .14, .14 + w * .85, y0 + y + .068, ink, .054)
    # the hall tape with the piece that is cut out
    black = mat('plastic', '#1B222B', .42, bump=.03, scale=300); film = mat('film', '#2A1D1A', .22, spec=.7); clear = mat('clear', '#0D131A', .12); c = empty((.80, -1.00, .066), (0, 0, 7)); X, Y = 1.57, .86
    body = box('cassette', (X, Y, .21), (0, 0, .105), black, .022); c1 = box('label', (.82, .33, .004), (0, .225, .212), p, .001); under(c, body, c1)
    under(c, words('HALL', .155, (0, .245, .2155), ink, align='CENTER', wide=1.10, bold=.005), words('8:48-9:08', .125, (0, .105, .2155), red, align='CENTER', wide=1.06, bold=.005))
    for x in (-1, 1):
        under(c, box('window', (.40, .33, .004), (x * .50, -.15, .212), clear, .001), lathe('reel', [(.0, 0), (.150, 0), (.150, .004)], film, 40, (x * .50, -.15, .2115)), lathe('hub', [(.030, .008), (.062, .008), (.066, .004)], mat('hub', '#DDE3EA', .5), 30, (x * .50, -.15, .2125)))
    under(c, box('ridge', (X * .96, .030, .012), (0, -Y / 2 + .07, .210), black, .004))
    shoot('D-02', OUT)

@photo
def work_order():
    """D-05. Beside the paper lies a long lamp tube with two pins at each end, the lamp of offices and halls. Its other part burst in the closet."""
    p, ink, red = base(); e = empty((-.30, .10, .006), (0, 0, -8)); s = sheet('s', 2.0, 2.0 * 11 / 8.5, p); s.parent = e; s.location = (0, -.12, 0)
    words('WORK ORDER', .222, (0, .86, .004), ink, e, align='CENTER', wide=1.02, bold=.006); bar(e, -.74, .78, .79, ink, h=.014)
    for y, x in ((.62, .60), (.48, .72), (.34, .14)): bar(e, -.74, x, y, ink)
    words('after 8:45 PM', .245, (0, -.04, .004), red, e, align='CENTER', wide=1.06, bold=.006)
    for y, x in ((-.26, .62), (-.40, .72), (-.54, .06)): bar(e, -.74, x, y, ink)
    glass = mat('tube', '#EEF3F8', .16, glow=.10, spec=.6); metal = mat('metal', '#C4CBD4', .34, .55); pin = mat('pin', '#D9B45E', .35, .5); t = empty((1.12, .15, .115), (0, 0, -8)); L = 3.6; r = .108
    under(t, lathe('glass', [(r * .96, -L / 2), (r, -L / 2 + .02), (r, L / 2 - .02), (r * .96, L / 2)], glass, 48, rot=(90, 0, 0)))
    for q in (-1, 1):
        under(t, lathe('cap', [(0, 0), (r * .86, 0), (r * 1.015, .03), (r * 1.015, .20), (r * .98, .215)][::1], metal, 48, (0, q * (L / 2 + .06), 0), (90 * q, 0, 0)))
        for d in (-1, 1): under(t, lathe('pin', [(0, .100), (.012, .095), (.015, .085), (.015, -.02)], pin, 16, (d * .046, q * (L / 2 + .06), 0), (-90 * q, 0, 0)))
    t.location = (1.09, -1.06, .112); t.rotation_euler.z = R(4); shoot('D-05', OUT)

SIGN = {  # Sterling's hand: fast, leaning to the right, one long line under the name. x, y in letter heights
    'S': [(1.35, 2.15), (1.05, 2.42), (.62, 2.30), (.52, 1.80), (.95, 1.35), (1.18, .80), (.80, .18), (.25, .10), (.02, .40), (.35, .62), (1.0, .35), (1.55, .30)],
    'terl': [(1.55, .30), (1.95, 1.2), (2.22, 2.05), (2.05, 1.0), (2.02, .15), (2.30, .06), (2.62, .42), (2.92, .92), (2.78, 1.08), (2.60, .70), (2.66, .16), (2.96, .08), (3.25, .55), (3.42, 1.02), (3.55, .88), (3.74, .92), (3.66, .30), (3.86, .08), (4.15, .50),
             (4.62, 1.85), (4.60, 2.35), (4.38, 2.10), (4.26, .90), (4.40, .10), (4.66, .22)],
    'ing': [(4.66, .22), (4.98, .92), (4.94, .30), (5.12, .08), (5.40, .55), (5.52, .95), (5.50, .10), (5.66, .72), (5.92, .98), (6.02, .62), (5.98, .14), (6.22, .12), (6.70, .80), (6.98, .98), (6.62, .90), (6.46, .40), (6.74, .12), (7.04, .72), (7.10, .90),
            (6.98, -.30), (6.62, -1.02), (6.30, -.72), (6.75, -.22), (7.7, .30), (8.6, .62)],
    'cross': [(1.78, 1.52), (2.2, 1.62), (2.75, 1.74)], 'dot': [(5.22, 1.50), (5.28, 1.56)]}
def signature(at, h, m, parent, width=.0095):
    for k, pts in SIGN.items():
        c = bpy.data.curves.new(k, 'CURVE'); c.dimensions = '3D'; s = c.splines.new('NURBS'); n = len(pts); s.points.add(n - 1); s.use_endpoint_u = True; s.order_u = 3; s.resolution_u = 14
        for i, (q, (x, y)) in enumerate(zip(s.points, pts)):
            down = pts[min(i + 1, n - 1)][1] - pts[max(i - 1, 0)][1]; q.co = (at[0] + (x + y * .22) * h, at[1] + y * h, at[2], 1); q.radius = 1.25 if down < -.3 else (.72 if down > .3 else .95)
        c.bevel_depth = width; c.bevel_resolution = 3; c.use_fill_caps = True; o = bpy.data.objects.new(k, c); bpy.context.scene.collection.objects.link(o); c.materials.append(m); o.parent = parent; o.scale.z = .2

def drop(x, y, r, m, z=0.):
    n, rings, v, f = 28, 7, [], []; rnd = random.Random(int(x * 999 + y * 77)); a0 = rnd.random() * 6; sq = 1 + rnd.random() * .22
    for j in range(rings):
        t = j / (rings - 1) * math.pi / 2
        for k in range(n): a = k / n * 2 * math.pi; w = 1 + .05 * math.sin(2 * a + a0); v.append((x + r * math.cos(t) * math.cos(a) * w * sq, y + r * math.cos(t) * math.sin(a) * w, z + r * .42 * math.sin(t)))
    for j in range(rings - 1): f += [(j * n + k, j * n + (k + 1) % n, (j + 1) * n + (k + 1) % n, (j + 1) * n + k) for k in range(n)]
    return add('drop', v, f, m, True)

@photo
def club_bill():
    """D-06. Members of a private club don't pay at the table: they sign, and the bill comes once a month."""
    p, ink, red = base((0, -2.15, 2.85), (0, .13, 0)); e = empty((-.10, -.02, .006), (0, 0, 2)); s = sheet('s', 1.42, 2.9, p); s.parent = e; s.location = (0, -.24, 0)
    words('CIVIC CLUB', .190, (0, .92, .004), ink, e, align='CENTER', wide=1.10, bold=.006); bar(e, -.56, .56, .85, ink, h=.014)
    for i, (t, w) in enumerate((('8:24 PM', .25), ('9:14', .32), ('10:20', .28))):
        y = .60 - i * .29; words(t, .185, (-.57, y, .004), ink, e, wide=1.06, bold=.006); bar(e, .56 - w, .56, y + .06, ink)
    bar(e, -.56, .56, -.56, ink, h=.010); signature((-.545, -.48, .006), .122, mat('pen', '#16305E', .5), e)
    water = mat('water', '#DDEBF8', .04, trans=.25, spec=.8, alpha=.80); rnd = random.Random(8)
    for x, y, r in ((-.95, 1.0, .05), (-1.02, .97, .035), (.72, .90, .036), (1.15, .98, .024), (-1.22, .40, .062), (-1.0, .22, .036), (1.05, -.02, .062), (1.16, .05, .044), (1.04, -.10, .026), (.80, -.32, .055), (.86, -.60, .054), (-.98, -.30, .062), (-.92, -.86, .044), (-1.45, .62, .05), (1.42, .72, .05), (1.40, -.38, .055), (-1.4, -.62, .04), (.98, -.98, .05), (-.86, .70, .020), (.70, .40, .022)): drop(x, y, r, water)
    for x, y, r in ((.66, .98, .040), (-.62, .80, .046), (-.02, .80, .030), (.06, .52, .040), (.30, .36, .034), (.12, .14, .036), (.58, -.02, .036), (-.40, -.24, .034), (.20, -.30, .030), (.40, -.90, .044), (-.52, -.84, .036), (.14, .26, .016), (-.62, .30, .018), (.50, -.26, .015)): drop(x - .12, y, r, water, .010)
    shoot('D-06', OUT)

def envelope(e, W, H, ink):
    k = mat('kraft', '#B98A4E', .82, bump=.05, scale=160); k2 = mat('kraft2', '#AD7F45', .82, bump=.05, scale=160)
    b = box('body', (W, H, .085), (0, 0, .05), k, .035); b.parent = e
    f = flat('flap', [(-W / 2 + .01, H / 2), (W / 2 - .01, H / 2), (W / 2 - .16, H / 2 - .34), (-W / 2 + .16, H / 2 - .34)], k2, .010, (0, 0, .099), bevel=.003); f.parent = e
    paperb = mat('button', '#B22A2C', .6); eyelet = mat('eye', '#C9CED6', .3, 1.); thread = mat('thread', '#8E1F22', .7)
    A, B = (0, H / 2 - .235, .106), (0, H / 2 - .47, .096)
    for c in (A, B): under(e, lathe('button', [(0, .018), (.080, .018), (.086, .012), (.086, 0)], paperb, 40, c), lathe('eye', [(.012, .026), (.022, .028), (.030, .020)], eyelet, 24, c))
    r = .050
    for q, z in ((0, .004), (1, .009)):
        pts = [(A[0] - r, A[1], A[2] + z), (A[0] - r * .7, A[1] + r * .9, A[2] + z), (A[0] + r * .7, A[1] + r * .9, A[2] + z), (A[0] + r, A[1], A[2] + z), (B[0] + r * .9, B[1], B[2] + z + .006), (B[0] + r * .6, B[1] - r, B[2] + z), (B[0] - r * .6, B[1] - r, B[2] + z), (B[0] - r, B[1], B[2] + z), (A[0] - r, A[1], A[2] + z)]
        under(e, tube('string', pts, .0085, thread))
    for y in range(4): bar(e, -.80, .12 if y < 3 else -.30, -.02 - y * .155, ink, .0935, .014)
    for x in (-.50, -.16): b = box('line', (.012, .62, .0015), (x, -.25, .0935), ink, 0); b.parent = e
    return paperb

@photo
def papers_envelope():
    """C2-02. Papers inside a building go in a big brown envelope that closes with a string around two paper buttons, and has lines for the names."""
    p, ink, red = base((0, -3.0, 3.3), (0, .05, 0)); e = empty((.24, .16, 0), (0, 0, 5)); W, H = 1.86, 1.86 * 10 / 13
    envelope(e, W, H, ink)
    tag = empty((.98, -.54, .098), (0, 0, -7)); T = flat('tag', [(-.40, -.21), (.40, -.21), (.40, .21), (-.32, .21), (-.40, .13)], p, .012, holes=[circle(-.33, .02, .022, 18)], bevel=.002); under(tag, T, words('B-14', .27, (.045, -.095, .009), red, align='CENTER', wide=1.10, bold=.010))
    tag.rotation_euler.y = R(3.5); tube('tagstring', [(.255, .365, .118), (.36, .30, .104), (.62, .27, .102), (.76, .02, .102), (.62, -.24, .104), (.60, -.42, .112), (.652, -.478, .118), (.665, -.47, .095)], .0085, mat('thread', '#8E1F22', .7))
    n = empty((-1.12, -.62, .005), (0, 0, 7)); under(n, sheet('note', .92, 1.19, p))                                     # the delivery list
    for i in range(6): bar(n, -.34, .34 if i < 5 else .02, .40 - i * .13, ink)
    shoot('C2-02', OUT)

def key_shape(s=1., grow=0.):
    """a small flat locker key: a round head with a hole, a flat blade with cuts at one side"""
    L = .86; pts = [(.215, -.082 - grow), (.215 + L * .10, -.082 - grow), (.215 + L * .115, -.070 - grow)]; cuts = [(.20, .036), (.33, .010), (.46, .046), (.59, .022), (.72, .052), (.85, .014)]
    for x, d in cuts: pts += [(.215 + L * (x - .045), -.070 - grow), (.215 + L * (x - .012), -.070 + d - grow), (.215 + L * (x + .012), -.070 + d - grow), (.215 + L * (x + .045), -.070 - grow)]
    pts += [(.215 + L * .95, -.070 - grow), (.215 + L + grow, -.018), (.215 + L + grow, .030), (.215 + L * .955, .068 + grow), (.215 + L * .115, .068 + grow), (.215 + L * .10, .082 + grow), (.215, .082 + grow)]
    a0 = math.atan2(.082, .215); n = 44; r = .235 + grow
    head = [(-.02 + r * 1.08 * math.cos(a0 + (2 * math.pi - 2 * a0) * k / n), r * math.sin(a0 + (2 * math.pi - 2 * a0) * k / n)) for k in range(n + 1)]
    return [(x * s, y * s) for x, y in pts + head], [circle(-.13 * s, 0, .052 * s, 24)]

@photo
def wax_key():
    """C2-04. Steel lockers have small round locks with a flat key. The shape is pressed deep into the wax."""
    p, ink, red = base((0, -2.75, 3.0), (0, .10, 0)); wax = mat('wax', '#B02A38', .38, bump=.03, scale=30, spec=.6); steel = mat('steel', '#B9C1CB', .27, 1.); low = mat('low', '#5E1420', .5)
    import bmesh; b = box('wax', (1.92, .98, .34), (-.05, .50, .17), wax, 0); out, hole = key_shape(1.12, .010); k = add('cut', [], [], low); bm = bmesh.new()
    face = bm.faces.new([bm.verts.new((x - .52, y + .50, .265)) for x, y in out]); up = bmesh.ops.extrude_face_region(bm, geom=[face]); bmesh.ops.translate(bm, vec=(0, 0, .2), verts=[q for q in up['geom'] if isinstance(q, bmesh.types.BMVert)])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(k.data); k.hide_render = True
    lathe('stud', [(0, .335), (.050, .335), (.056, .25)], wax, 28, (-.52 - .13 * 1.12, .50, 0))                          # the wax that stood in the hole of the head
    v = b.modifiers.new('v', 'BEVEL'); v.width = .07; v.segments = 5; m = b.modifiers.new('b', 'BOOLEAN'); m.object = k; m.operation = 'DIFFERENCE'; m.solver = 'MANIFOLD'; m.material_mode = 'TRANSFER'; w = b.modifiers.new('w', 'BEVEL'); w.width = .008; w.segments = 2; w.limit_method = 'ANGLE'; w.angle_limit = R(40)
    b.data.polygons.foreach_set('use_smooth', [True] * len(b.data.polygons)); b.modifiers.new('n', 'WEIGHTED_NORMAL').keep_sharp = True
    out, hole = key_shape(1.12); q = empty((.02, -.42, .036), (0, 0, -13)); under(q, flat('key', out, steel, .042, holes=hole, bevel=.007), box('groove', (.90, .026, .003), (.70, .022, .0285), mat('dark', '#4A525C', .4, 1.), 0))
    shoot('C2-04', OUT)

@photo
def bakery():
    """report_window. An American window has two halves that slide up and down. The lower half is pushed up, so somebody could climb in."""
    studio((-.45, -9.3, 3.35), (0, 0, 2.72), lens=43, wall=None, key=0, red=0, fill=.75, desk='#22415F'); bpy.data.objects.remove(bpy.data.objects['desk'])
    wall = mat('plaster', '#7FA6C4', .9, bump=.18, scale=40); wood = mat('white', '#E9F0F6', .5); glass = mat('night', '#0A1422', .05, spec=.9); W, H, zb = 2.05, 2.75, 1.95     # the hole in the wall: W wide, H high, from zb
    for s, x, z in (((8, .3, 12), -W / 2 - 4, 3), ((8, .3, 12), W / 2 + 4, 3), ((W, .3, 6), 0, zb - 3), ((W, .3, 6), 0, zb + H + 3)): box('wall', s, (x, .15, z), wall, 0)
    for s, x, z in (((.17, .10, H + .34), -W / 2 - .075, zb + H / 2), ((.17, .10, H + .34), W / 2 + .075, zb + H / 2), ((W + .50, .13, .20), 0, zb + H + .10)): box('frame', s, (x, -.04, z), wood, .015)
    for x in (-1, 1): box('side', (.06, .30, H), (x * (W / 2 - .03), .15, zb + H / 2), wood, .008)
    box('sill', (W + .62, .50, .085), (0, -.19, zb - .03), mat('sill', '#7E4A24', .65, bump=.05, scale=14), .02); box('apron', (W + .30, .07, .17), (0, -.03, zb - .155), wood, .012)
    def sash(y, z, h, name):
        w = W - .12; t = .10
        for s, x, q in (((t, .07, h), -w / 2 + t / 2, 0), ((t, .07, h), w / 2 - t / 2, 0), ((w - 2 * t + .004, .066, t), 0, h / 2 - t / 2), ((w - 2 * t + .004, .066, t * 1.25), 0, -h / 2 + t * .62)): box(name, s, (x, y, z + q), wood, .010)
        g = box('glass', (w - .1, .012, h - .1), (0, y, z), mat('pane', '#3D5A78', .03, spec=1., alpha=.30), 0)
    h = H / 2 + .05; sash(.22, zb + H - h / 2, h, 'upper'); sash(.13, zb + H - h / 2 - .17, h, 'lower')                       # the lower half is up, in front of the upper half
    for x in (-.45, .45): box('lift', (.20, .05, .045), (x, .075, zb + H - h - .17 + .065), mat('brass', '#8C7A55', .35, 1.), .012)
    night = mat('sky', '#4B6C92', 1, glow=.55); add('sky', [(-20, 14, -10), (20, 14, -10), (20, 14, 20), (-20, 14, 20)], [(0, 1, 2, 3)], night)
    dark = mat('house', '#13233A', 1, glow=.22); box('house', (5.4, .5, 9.0), (1.0, 9.5, .2), dark, 0); box('house2', (3, .5, 7.0), (-4.2, 10.5, .2), dark, 0); box('lit', (.50, .1, .66), (.52, 9.2, 2.45), mat('lit', '#FFD98A', 1, glow=1.05), 0)
    cloth = mat('cloth', '#EFF5FA', .85); box('rod', (4.5, .06, .06), (0, -.26, zb + H + .46), mat('rod', '#2C3642', .5), .01)
    def curtain(x0, w, blow, side, seed):
        """white cotton in folds. blow: how far the wind pushes the lower end into the room"""
        n, mrow, v, f = 120, 60, [], []; top = zb + H + .44; L = 2.85
        for j in range(mrow + 1):
            t = j / mrow
            for i in range(n + 1):
                a = i / n; q = blow * t ** 1.7; fold = (.045 + .07 * t) * math.sin((a + .10 * math.sin(a * 6.3 + seed)) * 4.6 * 2 * math.pi + seed + 1.1 * t * math.sin(5 * a + seed)) * (.75 + .35 * math.sin(a * 9 + seed * 3)); lift = q * .42 + .10 * q * math.sin(a * 5 + seed)
                x = x0 + (a - .5) * w * (1 + .30 * t * blow) + side * q * (.55 + .25 * a); v.append((x, -.30 - q * .75 + fold - .10 * q * math.sin(a * 7), top - L * t + lift * t))
        f = [(j * (n + 1) + i, j * (n + 1) + i + 1, (j + 1) * (n + 1) + i + 1, (j + 1) * (n + 1) + i) for j in range(mrow) for i in range(n)]; add('curtain', v, f, cloth, True)
    curtain(-1.42, .62, .55, -1, .4); curtain(1.36, .62, 1.05, -.55, 1.9)
    flour = mat('flour', '#FBFDFF', .95); rnd = random.Random(5)                                                         # flour on the sill, with the print of a hand that slid
    def spill(cx, cy, sx, sy, z, n):
        for k in range(n):
            x, y = rnd.gauss(cx, sx), rnd.gauss(cy, sy)
            if abs(x) < W / 2 + .28 and -.43 < y < .02: r = rnd.uniform(.006, .021); add('fl', [(x + r * math.cos(a) * rnd.uniform(.7, 1.3), y + r * math.sin(a) * rnd.uniform(.7, 1.3), z) for a in (0, 1, 2, 3.1, 4.2, 5.2)] + [(x, y, z + r * .35)], [(i, (i + 1) % 6, 6) for i in range(6)], flour)
    spill(.12, -.24, .34, .075, zb + .014, 1500); spill(.55, -.30, .10, .05, zb + .015, 260)
    table = mat('table', '#74431F', .7, bump=.05, scale=14); box('table', (9, 1.7, .22), (0, -1.75, .83), table, .02); tray = mat('tray', '#2E4256', .5, .4); bread = mat('bread', '#C8691F', .75, bump=.10, scale=12)
    for s, spots in ((-1, ((-.62, .28), (.05, .34), (.66, .30), (-.40, -.26), (.36, -.30))), (1, ((-.66, .30), (.72, .30), (.10, .22), (-.22, -.28), (.44, -.24)))):
        box('tray', (2.0, 1.15, .05), (s * 1.92, -1.72, .965), tray, .01)
        for x, y in spots:
            o = lathe('loaf', [(.0, -1), (.35, -.93), (.70, -.70), (.94, -.30), (1, 0), (.94, .30), (.70, .70), (.35, .93), (0, 1)], bread, 32, (s * 1.92 + x, -1.72 + y, 1.11), (0, 90, rnd.uniform(-14, 14))); o.scale = (.145, .205, .36)
    light('moon', 'AREA', (4.4, -7.0, 6.6), (-.4, 0, 2.2), 960, .55, '#DCEBFF')
    s = bpy.context.scene; shoot('report_window', OUT, (672, 504))

@photo
def computer():
    """D-03. The computer of 304: a deep screen of the late 1990s on a round foot, and a keyboard with a space bar and a block of numbers."""
    p, ink, red = base((-.30, -6.5, 2.9), (.04, .0, 1.16), lens=52, wall=4.2, key=1.0, red=1.6, fill=1.5); light('front', 'AREA', (-3.6, -4.6, 4.8), (0, 0, 1.0), 300, 2.4, '#EAF3FB'); bpy.data.materials['wall'].node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value = lin('#4A6A8C')
    case = mat('case', '#8E979F', .55, bump=.02, scale=200); case2 = mat('case2', '#7D868F', .6); dark = mat('dark', '#1A2028', .6); e = empty((.05, 0, 0), (0, 0, 21)); W, H = 2.62, 2.12; zc = 1.52; t = -6
    m = empty((0, 0, zc), (t, 0, 0)); m.parent = e
    def frame(name, w, h, y0, y1, w2, h2, mm, bevel):
        v = [(-w / 2, y0, -h / 2), (w / 2, y0, -h / 2), (w / 2, y0, h / 2), (-w / 2, y0, h / 2), (-w2 / 2, y1, -h2 / 2), (w2 / 2, y1, -h2 / 2), (w2 / 2, y1, h2 / 2), (-w2 / 2, y1, h2 / 2)]
        o = add(name, v, [(0, 1, 2, 3), (5, 4, 7, 6), (4, 0, 3, 7), (1, 5, 6, 2), (3, 2, 6, 7), (4, 5, 1, 0)], mm); soft(o, bevel, 4); o.parent = m; return o
    frame('back', W - .06, H - .06, .30, 2.3, W * .86, H * .80, case2, .08); frame('front', W, H, -.04, .34, W, H, case, .09)
    SW, SH = 2.10, 1.58; lip = box('lip', (SW + .10, .10, SH + .10), (0, -.030, .09), dark, .05); lip.parent = m
    n = 24; R0 = 30.0; v = []; f = []                                                                                    # the glass is a little round, like every tube screen
    for j in range(n + 1):
        for i in range(n + 1): x, z = (i / n - .5) * SW, (j / n - .5) * SH; v.append((x, -.114 + (x * x + z * z) / (2 * R0), z + .09))
    f = [(j * (n + 1) + i, j * (n + 1) + i + 1, (j + 1) * (n + 1) + i + 1, (j + 1) * (n + 1) + i) for j in range(n) for i in range(n)]; g = add('glass', v, f, mat('screen', '#0C1A28', .30, glow=.55, spec=.08), True); g.parent = m
    lit = mat('lit', '#F2F8FF', 1, glow=1.7); rlit = mat('rlit', '#FF6070', 1, glow=1.25)
    for i, (q, w) in enumerate((('8:54 PM', .54), ('8:56', .70), ('9:01', .40))):
        z = .49 - i * .43; c = rlit if i == 1 else lit; o = words(q, .30, (0, 0, 0), c, m, bold=.010, wide=.98); o.location = (-.90, -.122, z); o.rotation_euler = (R(90), 0, 0)
        b = box('bar', (w, .004, .085), (.28 + w / 2, -.122, z + .10), lit, 0); b.parent = m
    b = box('button', (.16, .03, .07), (.98, -.055, -.93), case2, .012); b.parent = m; b = box('led', (.05, .03, .03), (.78, -.055, -.93), mat('led', '#7BE07F', 1, glow=1.5), 0); b.parent = m
    under(e, lathe('foot', [(0, .0), (.86, 0), (.90, .04), (.86, .09), (.50, .15), (.40, .30), (.40, .52)], case, 64, (0, .55, 0)))
    kb = empty((-.10, -1.42, .03), (3, 0, 1)); kb.parent = e; KW = 3.05; under(kb, box('board', (KW, 1.02, .13), (0, 0, .045), case, .035))
    key = mat('key', '#A9B1B9', .6); key2 = mat('key2', '#828C97', .6); u = .142
    def keys(x0, y, row, mm=key):
        for w in row:
            if w > 0: k = box('key', (w * u - .016, u - .020, .07), (x0 + w * u / 2, y, .135), mm, .012); k.parent = kb
            x0 += abs(w) * u
    L = -KW / 2 + .09
    for r, row in enumerate(([1, -1, 1, 1, 1, 1, -.5, 1, 1, 1, 1, -.5, 1, 1, 1, 1], [1] * 13 + [2], [1.5] + [1] * 12 + [1.5], [1.75] + [1] * 11 + [2.25], [2.25] + [1] * 10 + [2.75], [1.5, 1.25, 1.25, 6.0, 1.25, 1.25, 1.25, 1.25])): keys(L, .40 - (r + (.35 if r else 0)) * u, row, key2 if r == 0 else key)
    for r in range(5): keys(L + 15.6 * u, .40 - (r + 1.35) * u, [1, 1, 1, 1] if r < 4 else [2, 1, 1])
    shoot('D-03', OUT)

@photo
def scale():
    """C2-08. A small scale for mail. America weighs mail and paper in ounces: 5.0 oz are 142 grams, about 31 pages."""
    p, ink, red = base((0, -3.75, 2.35), (0, .10, .34), lens=50, key=1.05); body = mat('body', '#8793A1', .42, spec=.6); plate = mat('plate', '#AAB4BF', .26, .85); dark = mat('dark', '#151A20', .5)
    under(empty(), box('scale', (2.05, 1.62, .40), (0, .10, .22), body, .09)); box('neck', (.60, .60, .10), (0, .16, .46), dark, .02); box('plate', (1.86, 1.36, .045), (0, .16, .53), plate, .02)
    for x in (-1, 1):
        for y in (-1, 1): lathe('foot', [(0, 0), (.09, 0), (.09, .04)], dark, 24, (x * .85, .10 + y * .62, 0))
    e = empty((0, .20, .5525), (0, 0, 3)); envelope(e, 1.86, 1.86 * 10 / 13, ink); e.scale = (.77, .77, .77)
    box('display', (.92, .05, .235), (.0, -.705, .205), dark, .018); rlit = mat('rlit', '#FF4A55', 1, glow=1.9)
    o = words('5.0 oz', .205, (0, -.735, .135), rlit, align='CENTER', wide=1.05, bold=.004); o.rotation_euler = (R(90), 0, 0)
    for x in (-.72, .72): b = lathe('button', [(0, .02), (.055, .02), (.06, 0)], dark, 24, (x, -.71, .205), (90, 0, 0))
    light('show', 'AREA', (0, -.86, .42), (0, -1.5, 0), 2.2, .9, '#FF2030'); shoot('C2-08', OUT)

if __name__ == '__main__':
    for n, f in P.items():
        if not ONLY or n in ONLY: f()
