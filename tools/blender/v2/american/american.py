"""Small things that make City Hall an American office house of 2005: wall sockets, a phone jack, a card reader, a key on a hook, Hale's bag on
the coat stand, Novak's boxes for a year of tapes, a rest of police tape, a small dark screen for Room 303. Original models (CC0), no brands.
Run: OUT=<folder> TEX=<folder> python american.py [names]. Units: metres, Z up, front faces -Y, the back on the wall at y=0."""
import sys, os; sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')); sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'lived304')); sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'novak_closet'))
from lib import *
from PIL import ImageDraw, ImageFont
OUT = os.environ.get('OUT', '/tmp/glb'); only = sys.argv[1:]; pi = math.pi
INCH = .0254

def off(o, x=0, y=0, z=0, rz=0, rx=0, ry=0): o.data.transform(Matrix.Translation((x, y, z)) @ Matrix.Rotation(math.radians(rz), 4, 'Z') @ Matrix.Rotation(math.radians(ry), 4, 'Y') @ Matrix.Rotation(math.radians(rx), 4, 'X')); return o
def ivory(): return mat('SwitchIvory', color='#C8D2D6', rough=.42, spec=.5)       # as the light switch
def gap(): return mat('DarkGap', color='#050609', rough=.9, spec=.2)
def screw(P, z, y=-.0052):
    m = mat('SwitchScrew', color='#8C979D', rough=.4, metal=.8); q = lathe('screw', [(0,0),(.0034,0),(.0032,.0009),(0,.0013)], m, 16); P.append(off(q, 0, y, z, rx=90)); P.append(box('cut', (.0052,.0004,.0008), (0, y-.0014, z), gap(), 0))

def plate(): return prism('plate', rrect(2.75*INCH, 4.5*INCH, .004, 4), .0055, ivory(), 'y', .0018, 3, center=(0, -.0027, 0))   # 2 3/4 x 4 1/2 inches

def outlet():
    """one plate, two sockets. Each has two flat holes, the left one a bit longer, and a round hole for the ground below"""
    P = [plate()]; screw(P, 0)
    for s in (-1, 1):
        z = s * .0194; r = .0172; pts = [(r*math.cos(a), r*math.sin(a)) for a in np.linspace(0, 2*pi, 41)[:-1]]; pts = [(x, max(-.0143, min(.0143, y))) for x, y in pts]
        P.append(prism('face', pts, .0030, ivory(), 'y', .0008, 2, center=(0, -.0060, z)))
        P.append(prism('ring', [(x*1.035, y*1.035) for x, y in pts], .0004, gap(), 'y', center=(0, -.0056, z)))
        P += [box('neutral', (.0022,.0006,.0089), (-.0064, -.0076, z+.0036), gap(), 0), box('hot', (.0018,.0006,.0071), (.0064, -.0076, z+.0036), gap(), 0)]
        g = [(.0025*math.cos(a), .0025*math.sin(a)) for a in np.linspace(pi, 2*pi, 13)] + [(.0025,.0020), (-.0025,.0020)]; P.append(prism('ground', g, .0006, gap(), 'y', center=(0, -.0076, z-.0072)))
    return join('prop_wall_outlet', P)

def jack():
    """a plate with one small phone plug hole"""
    P = [plate()]; screw(P, .030); screw(P, -.030); P.append(box('body', (.020,.0040,.022), (0, -.0066, 0), ivory(), .001, 2)); P.append(box('hole', (.0104,.0006,.0086), (0, -.0088, -.0006), gap(), 0)); P.append(box('notch', (.0040,.0006,.0030), (0, -.0088, -.0062), gap(), 0))
    return join('prop_phone_jack', P)

def reader():
    """a card reader: you hold your name card in front of it. A small box without a slot, one red light"""
    b = mat('ReaderBlack', color='#15181C', rough=.50, spec=.45); s = mat('ReaderSeam', color='#050608', rough=.8); led = mat('ReaderLight', color='#FF2A2A', rough=.3, emis='#FF1C1C', estr=2.0)
    P = [prism('back', rrect(.046, .082, .006, 5), .0060, s, 'y', .0008, 1, center=(0, -.0030, 0)), prism('front', rrect(.0445, .0805, .0085, 6), .0130, b, 'y', .0045, 4, center=(0, -.0120, 0)), prism('light', rrect(.0110, .0032, .0015, 4), .0010, led, 'y', center=(0, -.0186, .0270))]
    return join('prop_card_reader', P)

def key_on_hook():
    """Victor's own key: a door key on a plain ring with a short leather strap, no name and no number. It hangs inside, beside the door"""
    from novak_closet import key
    br = mat('HookBrass', color='#C2A56A', rough=.45, metal=.15); kb = mat('VictorKeyBrass', color='#F0DDA6', rough=.38, metal=.05, emis='#E2C98A', estr=.05); st = mat('VictorKeyRing', color='#D5DBDE', rough=.35, metal=.2); le = mat('VictorKeyStrap', color='#4A2E22', rough=.72)
    P = [off(lathe('rose', [(0,0),(.0130,0),(.0130,.0016),(.0110,.0032),(0,.0032)], br, 28), rx=90)]
    P.append(tube('hook', [(0,-.002,0),(0,-.014,0),(0,-.022,-.0015),(0,-.0275,-.0070),(0,-.0330,-.0095),(0,-.0390,-.0075),(0,-.0415,-.0010),(0,-.0418,.0045)], [.0026]*7+[.0032], br, 10))
    r = .0125; P.append(off(tube('ring', [(r*math.cos(a), 0, r*math.sin(a)) for a in np.linspace(0, 2*pi, 33)[:-1]], .0011, st, 8, closed=True), 0, -.0330, -.0205, rz=18))
    k = key('k', kb, 0); k.data.transform(Matrix.Scale(1.05, 4)); P.append(off(k, .0035, -.0335, -.0295, rz=16, ry=-7))
    q = [(-.0055,0),(.0055,0),(.0068,-.012),(.0070,-.058),(.0040,-.064),(-.0040,-.064),(-.0070,-.058),(-.0068,-.012)]; P.append(off(prism('strap', q, .0024, le, 'y', .0008, 2), -.0045, -.0310, -.0285, rz=10, ry=6))
    P.append(off(lathe('rivet', [(0,0),(.0030,0),(.0026,.0010),(0,.0013)], st, 16), -.0040, -.0334, -.0390, rx=90))
    return join('prop_key_on_hook', P)

def bag_stand():
    """Hale's coat stand: the same stand as Victor's, but only a plain dark shoulder bag hangs on it"""
    import lived304 as L; d = L.M(); w = d['stand']; H = 1.74; soft = L.soft
    P = [lathe('pole', [(0,.05),(.020,.05),(.021,.10),(.0165,.30),(.0155,1.30),(.0180,1.46),(.0175,H-.03),(.026,H),(.024,H+.020),(.010,H+.034),(0,H+.036)], w, 28)]
    for k in range(4):
        a = math.radians(45+90*k); c, s = math.cos(a), math.sin(a); R = lambda r, z: (r*c, r*s, z)
        P.append(soft('foot', [R(.014,.34),R(.040,.30),R(.075,.21),R(.130,.105),R(.200,.040),R(.255,.014),R(.285,.012)], [.009,.0110,.0125,.0125,.0120,.0115,.0110], w, 12)); P.append(soft('hook', [R(.012,1.470),R(.050,1.475),R(.100,1.512),R(.128,1.575),R(.120,1.640),R(.136,1.680),R(.160,1.688)], [.0100,.0105,.0105,.0100,.0095,.0095,.0110], w, 12))
        a2 = a+math.radians(45); c2, s2 = math.cos(a2), math.sin(a2); R2 = lambda r, z: (r*c2, r*s2, z); P.append(soft('low', [R2(.012,1.330),R2(.050,1.318),R2(.086,1.328),R2(.098,1.362),R2(.096,1.384)], [.0090,.0090,.0090,.0085,.0100], w, 10))
    lea = mat('BagLeather', tex=texset('bagleather', '#23262B', .10, .52, .08, bump=.22, seed=411, mottle=1.7), nstr=.6); edge = mat('BagEdge', color='#121417', rough=.6); st = mat('BagSteel', color='#9AA4AA', rough=.32, metal=.7)
    y0 = -.112; W, Hh, D = .385, .285, .094; zb = .700                                                                        # the bag hangs on the low hook that looks into the room
    def body(u, v):
        a = 2*pi*u; z = v; c, s = math.cos(a), math.sin(a); e = .28; x = math.copysign(abs(c)**e, c)*W/2; y = math.copysign(abs(s)**.42, s)*D/2*(1.10-.42*z**1.5+.05*math.sin(3*a)*(1-z)); x *= 1-.035*z+.012*math.sin(5*z+1); return (x, y0+y, zb+Hh*z)
    b = grid('bagbody', body, 72, 18, lea, closedu=True, keepuv=False); P.append(b); P.append(prism('bottom', rrect(W*.985, D*1.05, .03, 6), .010, lea, 'z', .003, 2, center=(0, y0, zb+.004)))
    def flap(u, v):
        x = (u-.5)*W*1.01; t = v*1.62
        if t < .30: q = t/.30; y = y0+D*.30-(D*.66)*q; z = zb+Hh+.006*math.sin(pi*q)
        else: q = (t-.30)/1.32; y = y0-D*.36-(D*.22)*math.sin(min(1, q*1.5)*pi/2)-.004*q; z = zb+Hh-.004-q*Hh*.80*(1-.05*(2*u-1)**4)
        return (x*(1-.02*v), y-.003, z)
    f = grid('flap', flap, 36, 30, lea, keepuv=False); m = f.modifiers.new('s', 'SOLIDIFY'); m.thickness = .0032; m.offset = 0; apply(f); P.append(f)
    P.append(box('clasp', (.034,.0050,.022), (0, y0-D*.60-.0050, zb+Hh*.20), st, .002, 2)); P.append(box('clasp2', (.020,.0030,.010), (0, y0-D*.60-.0080, zb+Hh*.20), edge, .001, 1))
    hook = Vector((0, -.092, 1.332)); n = 26                                                                                     # the strap: from one side of the bag over the hook to the other
    for s in (-1, 1):
        a = Vector((s*W*.485, y0, zb+Hh*.90)); pts = []
        for i in range(n+1): t = i/n; q = a.lerp(hook+Vector((0,0,.012)), t); q.x *= 1-.10*math.sin(pi*t); pts.append(q)
        V = []; F = []
        for i, q in enumerate(pts):
            wv = Vector((0, 1, 0)).lerp(Vector((0, 1, 0)), i/n)*.0185; V += [tuple(q-wv), tuple(q+wv)]
        F = [(2*i, 2*i+2, 2*i+3, 2*i+1) for i in range(n)]; o = new('strap', V, F); md = o.modifiers.new('s', 'SOLIDIFY'); md.thickness = .0030; md.offset = 0; from lib import _finish; _finish(o, lea, 0, uv=2.0); P.append(o)
        P.append(box('loop', (.010,.030,.030), (s*W*.488, y0, zb+Hh*.90), st, .003, 2))
    return join('prop_coat_stand_bag', P)

def tape_boxes():
    """three brown paper boxes with a hundred tapes each, one year of the hall. The numbers are written in the game"""
    c = mat('BoxBoard', tex=texset('boxboard', '#8A6E4C', .07, .86, .04, bump=.10, seed=421, mottle=1.4), nstr=.4); lid = mat('BoxLid', tex=texset('boxlid', '#7C6243', .07, .86, .04, bump=.10, seed=423, mottle=1.4), nstr=.4); g = gap(); pa = mat('CardPaper', color='#C9CAC2', rough=.85, spec=.2); P = []; out = []; W, D, H = .380, .370, .330
    for i, (x, turn) in enumerate(((-.402, 1.2), (0, -.8), (.402, 1.6))):
        Q = [box('box', (W, D, H-.05), (0, 0, (H-.05)/2), c, .004, 2, uv=2), box('lid', (W+.012, D+.012, .070), (0, 0, H-.035), lid, .004, 2, uv=2), box('hand', (.085,.002,.026), (0, -D/2-.0006, H*.52), g, .008, 2), box('seam', (W+.008,.0012,.0014), (0, -D/2-.0004, H-.071), g, 0)]
        o = join('b', Q); P.append(off(o, x, 0, 0, rz=turn)); k = box('Card%d' % i, (.190,.0012,.078), (0,0,0), pa, 0); k.rotation_euler.z = math.radians(turn); k.location = (x+math.sin(math.radians(turn))*(D/2+.001), -D/2-.0012, H*.33); out.append(k)
    return [join('TapeBoxes', P)] + out

def police_tape():
    """what stayed on the door frame when somebody tore the yellow tape away: 3 inches wide, one end still stuck, the other end hangs"""
    W, Hh = 700, 300; im = Image.new('RGB', (W, Hh), '#E3B50A'); d = ImageDraw.Draw(im); d.text((34, 62), 'POLICE L', font=ImageFont.truetype('/usr/share/fonts/truetype/liberation/LiberationSans-Bold.ttf', 176), fill='#15161A'); p = '/tmp/police_tape.png'; im.save(p); img = bpy.data.images.load(p); img.pack()
    m = mat('PoliceTape', color='#FFFFFF', rough=.38, double=True); nt = m.node_tree; b = next(x for x in nt.nodes if x.type == 'BSDF_PRINCIPLED'); t = nt.nodes.new('ShaderNodeTexImage'); t.image = img; nt.links.new(t.outputs[0], b.inputs['Base Color']); L, w = .185, .064
    rg = np.random.default_rng(4); tear = [rg.uniform(-.010, .010) for _ in range(9)]
    def f(u, v):                                                                                                                # its upper end is still stuck on the frame, the rest hangs down and turns out a little
        k = min(7.999, v*8); i = int(k); e = tear[i]*(1-k+i)+tear[i+1]*(k-i); q = u*(L+e); h = max(0, q-.030)
        return ((v-.5)*w+.10*h**1.3, -.0014-.55*h**1.75-.0022*math.sin(h*62+v*2.2)*min(1, h*30)-.5*h*(v-.5)**2, -q)
    o = grid('t', f, 44, 16, m); 
    return join('prop_police_tape_rest', [o])

def small_screen():
    """a flat screen of about 2004 on a round foot, switched off. For the side of the desk in Room 303"""
    c = mat('ScreenCase', color='#2B3036', rough=.50, spec=.45); s = mat('ScreenDark', color='#07090C', rough=.20, spec=.6); g = gap(); W, H, D = .345, .292, .040; z = .100
    P = [prism('panel', rrect(W, H, .008, 5), D*.6, c, 'y', .004, 3, center=(0, 0, z+H/2)), prism('back', rrect(W*.62, H*.60, .02, 5), .034, c, 'y', .010, 3, center=(0, .024, z+H*.48)), box('screen', (.305,.0010,.229), (0, -D*.3-.0004, z+H/2+.012), s, 0), box('neck', (.070,.024,.150), (0, .030, .085), c, .006, 3), off(lathe('foot', [(0,0),(.098,0),(.101,.005),(.096,.012),(.040,.018),(0,.018)], c, 48, scale=(1.05,.86)), 0, .020, 0)]
    for i in range(4): P.append(box('b', (.012,.003,.0045), (.070+.018*i, -D*.3-.0010, z+.016), g, .001, 1))
    return join('prop_small_screen', P)

L = dict(outlet=outlet, jack=jack, reader=reader, key=key_on_hook, bag=bag_stand, boxes=tape_boxes, tape=police_tape, screen=small_screen)
if __name__ == '__main__':
    for n, f in L.items():
        if only and n not in only: continue
        reset(); r = f(); r = r if isinstance(r, list) else [r]; fn = {'outlet':'prop_wall_outlet','jack':'prop_phone_jack','reader':'prop_card_reader','key':'prop_key_on_hook','bag':'prop_coat_stand_bag','boxes':'prop_tape_boxes','tape':'prop_police_tape_rest','screen':'prop_small_screen'}[n]
        keep = set(r); [bpy.data.objects.remove(o) for o in list(bpy.data.objects) if o not in keep]
        for o in r: bm = bmesh.new(); bm.from_mesh(o.data); bmesh.ops.triangulate(bm, faces=[q for q in bm.faces if len(q.verts) > 4]); bm.to_mesh(o.data); bm.free()
        bpy.ops.export_scene.gltf(filepath=f'{OUT}/{fn}.glb', export_format='GLB', export_yup=True, export_apply=True, export_tangents=False, export_image_format='AUTO', export_animations=False)
        print('OK', fn, sum(tris(o) for o in r), [round(x, 3) for x in r[0].dimensions], os.path.getsize(f'{OUT}/{fn}.glb')//1024, 'KB', flush=True)
