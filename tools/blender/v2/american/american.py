"""Small things that make City Hall an American office house of 2005: wall sockets, a phone jack, a card reader, a key on a hook, Hale's bag on
the coat stand, Novak's boxes for a year of tapes, a rest of police tape, a small dark screen for Room 303. And the hall of an American office floor: a stair door, an EXIT sign, an elevator, a fire
extinguisher, a fire alarm box, and an old battery lamp for Novak's closet. Every size has its rule in look/whole-game-check.md. Original models (CC0), no brands.
Run: OUT=<folder> TEX=<folder> python american.py [names]. Units: metres, Z up, front faces -Y, the back on the wall at y=0."""
import sys, os; sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')); sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'lived304')); sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'novak_closet'))
from lib import *
from PIL import ImageDraw, ImageFont, ImageFilter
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

# ---------- the hall of an office floor ----------
SANS = '/usr/share/fonts/truetype/liberation/LiberationSans-Bold.ttf'
def picture(name, im): p = '/tmp/am_%s.png' % name; im.save(p); i = bpy.data.images.load(p); i.pack(); return i
def picmat(name, im, rough=.5, shine=0.0, spec=.4):
    """a material that is one picture. shine > 0: the picture gives light too"""
    m = mat(name, color='#FFFFFF', rough=rough, spec=spec); nt = m.node_tree; b = next(x for x in nt.nodes if x.type == 'BSDF_PRINCIPLED'); t = nt.nodes.new('ShaderNodeTexImage'); t.image = picture(name, im); nt.links.new(t.outputs[0], b.inputs['Base Color'])
    if shine: nt.links.new(t.outputs[0], b.inputs['Emission Color']); b.inputs['Emission Strength'].default_value = shine
    return m
def sheet(name, w, h, at, m, turn=0):
    """a flat picture that looks to -Y, or to +Y with turn=180"""
    o = new(name, [(-w/2, 0, -h/2), (w/2, 0, -h/2), (w/2, 0, h/2), (-w/2, 0, h/2)], [(0, 1, 2, 3)]); uv = o.data.uv_layers.new(name='UVMap').data
    for l, q in zip(uv, ((0, 0), (1, 0), (1, 1), (0, 1))): l.uv = q
    o.data.materials.append(m); return off(o, *at, rz=turn)

def frame_mat(): return mat('Door304Frame', tex=texset('door304_frame', '#2F3D49', .05, .48, .05, bump=.10, seed=19), nstr=.5)
def leaf_mat(): return mat('Door304Paint', tex=texset('door304_paint', '#3E4F5D', .07, .46, .07, bump=.12, seed=15, mottle=1.5), nstr=.5)

def stair_door():
    """the door to the stairs: the same frame as every door of the house, a flat steel leaf, one small pane of wired glass (10 x 10 inches, more is not
    allowed in a stair door), a round knob and NO lock: nobody may lock a way out. It opens to the stairs and shuts by itself"""
    import door_parts
    fr, pa = frame_mat(), leaf_mat(); br = mat('Door304Brass', tex=texset('door304_brass', '#7F7050', .07, .42, .08, metal=1, grain=(1,12), bump=.10, seed=22, mottle=1.6), nstr=.35); st = mat('Door304Kick', tex=texset('door304_kick', '#59636A', .07, .44, .08, metal=1, grain=(1,14), bump=.12, seed=23, mottle=1.8), nstr=.35); dk = mat('Door304Dark', color='#0A0E12', rough=.6)
    W, H, T = .92, 2.09, .046; y = .075; P = []
    for s in (-1, 1): P += [box('p', (.075,.17,H+.09), (s*(W/2+.0405),.03,(H+.09)/2), fr, .004, 2), box('s', (.016,.028,H), (s*(W/2-.004),.034,H/2), fr, .002, 1)]
    P += [box('p', (W+.004,.17,.085), (0,.03,H+.046), fr, .004, 2), box('s', (W,.028,.016), (0,.034,H-.005), fr, .002, 1), box('t', (W,.16,.012), (0,.03,.006), st, .003, 1)]
    g = 10*INCH; zc = 1.52; x0, x1 = -W/2+.004, W/2-.004; a = g/2                                                                # the leaf: four plates around the pane
    P += [box('l', (x1-x0, T, zc-a-.010), (0, y, (zc-a+.010)/2), pa, .0015, 1), box('l', (x1-x0, T, H-.008-zc-a), (0, y, (H-.008+zc+a)/2), pa, .0015, 1)]
    for s in (-1, 1): P.append(box('l', (x1-a, T, g), (s*(x1+a)/2, y, zc), pa, 0))
    f = y-T/2
    for s in (-1, 1): P += [box('m', (.024,.010,g+.042), (s*(a+.009), f-.003, zc), st, .003, 2), box('m', (g+.042,.010,.024), (0, f-.003, zc+s*(a+.009)), st, .003, 2)]
    n = 512; im = Image.new('RGB', (n, n), '#8FA9B8'); d = ImageDraw.Draw(im)                                                       # wired glass: thin wire, 1/2 inch from line to line, and behind it the light of the stairs
    for yy in range(n):
        k = yy/n; c = [int(v*(1.0-.46*k)) for v in (176, 202, 216)]; d.line((0, yy, n, yy), fill=tuple(c))
    d.polygon([(0, 330), (n, 190), (n, 236), (0, 376)], fill=(74, 92, 106)); d.polygon([(0, 372), (n, 232), (n, n), (0, n)], fill=(96, 117, 131))                        # the hand rail and the next flight, out of focus
    im = im.filter(ImageFilter.GaussianBlur(13)); d = ImageDraw.Draw(im); q = n/20
    for i in range(21): d.line((i*q, 0, i*q, n), fill=(38, 48, 57), width=4); d.line((0, i*q, n, i*q), fill=(38, 48, 57), width=4)
    P.append(sheet('WiredGlass', g, g, (0, f+.010, zc), picmat('StairGlass', im, .25, .30)))
    P.append(box('k', (W-.09,.0025,.24), (0, f-.001, .145), mat('StairKick', color='#4C5962', rough=.42, metal=.15), .001, 1)); lx = W/2-.066; dz = door_parts.KNOB
    P.append(box('plate', (.070,.007,.200), (lx, f-.003, dz), br, .003, 3)); kn = door_parts.knob(T, br)
    for h in kn: off(h, lx, y, dz)
    return join('prop_door_stairs', P+kn)

def exit_sign():
    """a lit EXIT sign with its own battery: red letters 6 inches high in a thin dark metal box. Both sides are the same. Origin: the middle of the back edge
    for a sign that stands out from the wall (its long side goes to -Y); node "ExitFlat" is the same sign flat on a wall"""
    ho = mat('ExitHousing', color='#1B1F24', rough=.45, metal=.35); W, H, D = 12.6*INCH, 8.3*INCH, 1.9*INCH; X, Y = 1008, 664
    im = Image.new('RGB', (X, Y), (16, 5, 6)); d = ImageDraw.Draw(im); k = X/W; hh = 6*INCH*k; sw = .75*INCH*k; top = (Y-hh)/2; red = (255, 44, 34)          # 6 inches high, lines 3/4 inch wide: 29 CFR 1910.37
    x = 92; w = 176
    d.rectangle((x, top, x+sw, top+hh), fill=red); [d.rectangle((x, t, x+w*.92, t+sw), fill=red) for t in (top, top+hh/2-sw/2, top+hh-sw)]                    # E
    x += 218
    for s in (0, 1): a, b = (x+sw*.62, x+w+14-sw*.62) if s == 0 else (x+w+14-sw*.62, x+sw*.62); d.polygon([(a-sw*.62, top), (a+sw*.62, top), (b+sw*.62, top+hh), (b-sw*.62, top+hh)], fill=red)      # X
    x += 256; d.rectangle((x, top, x+sw, top+hh), fill=red); x += 108; d.rectangle((x, top, x+w+20, top+sw), fill=red); d.rectangle((x+(w+20)/2-sw/2, top, x+(w+20)/2+sw/2, top+hh), fill=red)      # I, T
    im = im.filter(ImageFilter.GaussianBlur(1.6)); face = picmat('ExitFace', im, .35, 2.2); out = []
    def body(): return [prism('b', rrect(W, H, .010, 5), D, ho, 'y', .004, 3), prism('rim', rrect(W-.010, H-.010, .008, 5), D+.002, mat('ExitRim', color='#2A3037', rough=.4, metal=.3), 'y', .001, 1)]
    P = body()+[sheet('f', W-.020, H-.018, (0, -D/2-.0016, 0), face), sheet('g', W-.020, H-.018, (0, D/2+.0016, 0), face, 180)]
    P += [box('arm', (.030, .034, .060), (W/2+.012, 0, 0), ho, .003, 2), prism('rose', rrect(.105, .105, .008, 4), .010, ho, 'x', .003, 2, center=(W/2+.029, 0, 0))]
    a = join('ExitFlag', P); a.data.transform(Matrix.Rotation(math.radians(90), 4, 'Z') @ Matrix.Translation((-W/2-.034, 0, 0))); out.append(a)        # now it stands out from the wall at y=0
    b = join('ExitFlat', body()+[sheet('f', W-.020, H-.018, (0, -D/2-.0016, 0), face)]); b.data.transform(Matrix.Translation((0, -D/2, 0))); out.append(b); return out

def elevator():
    """a shut elevator door of an old city hall: two plain metal panels that meet in the middle (as in the Racine County Courthouse, 1932), changed for the law
    of 1990: door 36 inches wide, a raised 3 on both sides 60 inches high, call buttons 42 inches high, two arrows over the door, and the fire sign over the buttons"""
    fr = frame_mat(); st = mat('ElevatorSteel', color='#5D6C77', rough=.36, metal=.20, spec=.6); pl = mat('ElevatorPlate', color='#8B969C', rough=.38, metal=.25); g = gap(); W, H = 36*INCH, 84*INCH; J = .085; P = []; dk = mat('ElevatorDark', color='#14191E', rough=.5)
    for s in (-1, 1): P.append(box('j', (J,.165,H+J), (s*(W/2+J/2), .0675, (H+J)/2), fr, .004, 2))
    P.append(box('h', (W, .165, J), (0, .0675, H+J/2), fr, .004, 2)); y = .095
    for s in (-1, 1):
        w = W/2-.0012; cx = s*(W/4+.0006); P.append(box('panel', (w, .028, H), (cx, y, H/2), st, .002, 1)); a, b = w-.13, H-.30                                         # one flat field with a thin line around it
        for sx in (-1, 1): P.append(box('line', (.007,.004,b), (cx+sx*a/2, y-.0150, H/2), st, .0018, 2))
        for sz in (-1, 1): P.append(box('line', (a+.007,.004,.007), (cx, y-.0150, H/2+sz*b/2), st, .0018, 2))
    P.append(box('seam', (.0036,.004,H), (0, y-.0128, H/2), g, 0)); P.append(box('sill', (W, .130, .012), (0, .050, .006), pl, .002, 1)); P += [box('groove', (W, .005, .001), (0, yy, .0122), g, 0) for yy in (.018, .040, .062)]
    im = Image.new('RGB', (220, 400), '#1A2026'); d = ImageDraw.Draw(im); f = ImageFont.truetype(SANS, 268); d.text((110, 170), '3', font=f, fill='#A9B6BE', anchor='mm')
    for dx, dy in ((-14, 0), (14, 0)): d.ellipse((110+dx-6, 346+dy-6, 110+dx+6, 346+dy+6), fill='#A9B6BE')                                                                                        # c = 3 in raised dots
    num = picmat('FloorNumber', im, .45)
    for s in (-1, 1): q = sheet('n', .055, .100, (0, 0, 0), num); P.append(off(q, s*(W/2-.0008), .034, 60*INCH, rz=-s*90))
    z = H+J+.150; P.append(prism('lantern', rrect(.235, .100, .008, 4), .016, dk, 'y', .003, 2, center=(0, -.008, z)))                                                    # two arrows, both off
    off_ = mat('ArrowOff', color='#6B757B', rough=.35)
    for s in (-1, 1): P.append(prism('arrow', [(-.034, -s*.030), (.034, -s*.030), (0, s*.034)][::s], .004, off_, 'y', .001, 1, center=(s*.056, -.0172, z)))
    cx = W/2+J+.150; z = 42*INCH; P.append(prism('station', rrect(.085, .200, .006, 4), .008, pl, 'y', .002, 2, center=(cx, -.004, z)))
    for s in (-1, 1):
        q = lathe('b', [(0,.0095),(.0120,.0090),(.0135,.0070),(.0135,0)], mat('CallButton', color='#C9C6B8', rough=.4), 28); P.append(off(q, cx, -.0075, z+s*.036, rx=90)); q = lathe('br', [(.0138,0),(.0165,0),(.0160,.0030),(.0138,.0030)], dk, 28); P.append(off(q, cx, -.0078, z+s*.036, rx=90))
        P.append(prism('a', [(-.0050, -s*.0042), (.0050, -s*.0042), (0, s*.0050)][::s], .0006, dk, 'y', center=(cx, -.0174, z+s*.036)))
    w, h = 11.0*INCH, 3.4*INCH; k = 4000; im = Image.new('RGB', (int(w*k), int(h*k)), '#B9C1C4'); f = ImageFont.truetype(SANS, 72)              # letters 1/2 inch high: New York rule 27-01, since 1985
    for i, t in enumerate(('IN CASE OF FIRE, USE STAIRS', 'UNLESS OTHERWISE INSTRUCTED')):
        line = Image.new('L', (int(f.getlength(t))+8, 90), 0); ImageDraw.Draw(line).text((4, 45), t, font=f, fill=255, anchor='lm'); line = line.resize((int(line.width*.80), 90), Image.LANCZOS); im.paste('#7A1518', ((im.width-line.width)//2, int(im.height*(.31+.38*i))-45), line)
    P.append(box('firesign', (w, .003, h), (cx+.010, -.0015, 1.500), pl, .001, 1)); P.append(sheet('fs', w-.004, h-.004, (cx+.010, -.0034, 1.500), picmat('FireSign', im, .45)))
    return join('prop_elevator_door', P)

def extinguisher():
    """a red 10 pound fire extinguisher on a hook. Handle about 46 inches high, its foot 26 inches over the floor, so a blind person's cane finds it.
    Origin: on the wall, on the FLOOR under it"""
    r = mat('ExtRed', tex=texset('extred', '#8F1A1C', .05, .36, .05, bump=.03, seed=441, mottle=1.4), nstr=.2); k = mat('ExtBlack', color='#121416', rough=.5); s = mat('ExtSteel', color='#9AA5AB', rough=.32, metal=.45); R = .0645; z0 = 26*INCH; y = -.012-R; P = []
    P.append(off(lathe('body', [(0,0),(R-.010,0),(R-.002,.006),(R,.016),(R,.372),(R-.004,.392),(R-.016,.412),(R-.034,.426),(.020,.434),(.020,.450),(0,.450)], r, 56), 0, y, z0)); P.append(off(lathe('foot', [(R+.0006,0),(R+.0014,.002),(R+.0014,.022),(R+.0004,.024)], k, 56), 0, y, z0))
    n = 384; im = Image.new('RGB', (n*2, n), '#C9CBC6'); d = ImageDraw.Draw(im); d.rectangle((0, 0, n*2, 84), fill='#8F1A1C'); f = ImageFont.truetype(SANS, 62); d.text((n, 44), 'FIRE EXTINGUISHER', font=f, fill='#E9E7DF', anchor='mm')
    for i, c in enumerate('ABC'): x = 150+i*234; d.rectangle((x-62, 120, x+62, 244), fill=('#3D6B45', '#8F1A1C', '#31517A')[i]); d.text((x, 184), c, font=ImageFont.truetype(SANS, 92), fill='#F1EFE8', anchor='mm')
    for i in range(4): d.line((70, 284+i*24, n*2-70-(i % 2)*160, 284+i*24), fill='#8E9290', width=7)                                                               # the small print is only lines
    lab = picmat('ExtLabel', im, .45); a0 = math.radians(62)
    def wrap(u, v): a = -pi/2+(u-.5)*2*a0; return ((R+.0006)*math.cos(a), y+(R+.0006)*math.sin(a), z0+.130+.140*v)
    P.append(grid('label', wrap, 24, 1, lab))
    zt = z0+.450; P.append(off(lathe('valve', [(.0165,0),(.0165,.022),(.0130,.026),(.0130,.040),(0,.040)], s, 28), 0, y, zt-.004)); P.append(off(lathe('gauge', [(0,.012),(.0145,.012),(.0160,.010),(.0160,0),(0,0)], s, 32), 0, y-.013, zt+.014, rx=90)); P.append(off(lathe('dial', [(0,.0004),(.0132,.0004),(.0132,0)], mat('ExtDial', color='#D8D9D2', rough=.4), 32), 0, y-.0252, zt+.014, rx=90)); P.append(box('needle', (.0012,.0006,.0100), (.001, y-.0262, zt+.018), k, 0))
    for dz, up, m_ in ((.026, -.010, s), (.052, .014, k)):                                                                            # the carry handle, and over it the lever that you press
        q = [(.016, y, zt+dz), (-.004, y, zt+dz+.003), (-.040, y, zt+dz+.006+up*.4), (-.078, y, zt+dz+.004+up), (-.096, y, zt+dz-.004+up)]
        for e in (-.0062, 0, .0062): P.append(tube('lever', [(a, c+e, d) for a, c, d in q], .0042, m_, 10))
    P.append(box('pivot', (.020, .024, .046), (.012, y, zt+.040), s, .003, 2))
    P.append(tube('ring', [(.017+.010*math.cos(a), y-.012, zt+.046+.010*math.sin(a)) for a in np.linspace(0, 2*pi, 25)[:-1]], .0011, s, 6, closed=True)); P.append(box('tag', (.040,.0010,.066), (.034, y-.024, zt-.010), mat('ExtTag', color='#B9A24A', rough=.8), .0004, 1, rot=(0, math.radians(-8), 0)))
    hose = [(.012, y, zt+.014), (.046, y, zt+.020), (.076, y, zt-.010), (.080, y, zt-.080), (.079, y, zt-.190), (.076, y, zt-.262)]; from_ = [Vector(p) for p in hose]; pts = []
    for i in range(len(from_)-1):
        a = from_[max(i-1, 0)]; b, c = from_[i], from_[i+1]; e = from_[min(i+2, len(from_)-1)]
        for t in np.linspace(0, 1, 7)[:-1]: pts.append(tuple(.5*((2*b)+(c-a)*t+(2*a-5*b+4*c-e)*t*t+(3*b-a-3*c+e)*t**3)))
    P.append(tube('hose', pts+[hose[-1]], .0088, k, 12)); P.append(off(lathe('nozzle', [(0,0),(.0105,0),(.0125,-.004),(.0100,-.050),(0,-.050)][::-1], k, 20), .0757, y, zt-.262)); P.append(box('clip', (.030,.022,.010), (.068, y, z0+.215), k, .002, 1))
    P.append(box('hook', (.050,.012,.120), (0, -.006, zt-.030), s, .002, 2)); P.append(box('arm', (.022,.075,.008), (0, -.036, zt+.012), s, .002, 1))
    return join('prop_fire_extinguisher', P)

def alarm_box():
    """a red fire alarm box, 5 feet or less from every way out. Origin: on the wall, its middle"""
    r = mat('AlarmRed', color='#96191C', rough=.42, spec=.45); W, H, D = .092, .128, .040; P = [prism('b', rrect(W, H, .006, 4), D, r, 'y', .004, 3, center=(0, -D/2, 0))]; k = 5200
    im = Image.new('RGB', (int(.080*k), int(.036*k)), '#96191C'); d = ImageDraw.Draw(im); d.text((im.width/2, im.height/2), 'FIRE', font=ImageFont.truetype(SANS, 140), fill='#EDEAE2', anchor='mm'); P.append(sheet('w', .080, .036, (0, -D-.0006, .038), picmat('AlarmWord', im, .42)))
    w = mat('AlarmHandle', color='#D9D6CC', rough=.42); P.append(box('slot', (.070,.002,.066), (0, -D-.0002, -.020), mat('AlarmSlot', color='#4E0D10', rough=.6), 0)); P.append(box('bar', (.066,.012,.018), (0, -D-.006, .002), w, .003, 2)); P.append(box('stem', (.026,.010,.034), (0, -D-.005, -.022), w, .003, 2))
    return join('prop_alarm_box', P)

def battery_lamp():
    """an old lamp with its own battery, taken down from the hall: two round heads on a metal box. They point in different ways. Origin: middle of its foot"""
    b = mat('LampBox', tex=texset('lampbox', '#8E8C7C', .07, .52, .07, bump=.10, seed=451, mottle=1.7), nstr=.4); k = mat('LampBlack', color='#17191B', rough=.55); gl = mat('LampGlass', color='#434A4E', rough=.18, spec=.6); rf = mat('LampRing', color='#8F989C', rough=.35, metal=.35); W, H, D = .285, .175, .100
    P = [box('box', (W, D, H), (0, 0, H/2), b, .006, 3, uv=2.5), box('lid', (W+.003, .004, .012), (0, -D/2-.001, H-.024), b, .001, 1)]; P += [box('v', (.060,.001,.003), (.070, -D/2-.0006, .040+.010*i), gap(), 0) for i in range(4)]
    P.append(off(lathe('pilot', [(0,.003),(.0045,.0025),(.0055,0)], mat('PilotOff', color='#3A1012', rough=.3), 16), -.100, -D/2, .052, rx=90)); P.append(off(lathe('test', [(0,.004),(.0050,.004),(.0055,0)], k, 16), -.078, -D/2, .052, rx=90))
    for s, rz, rx in ((-1, 24, 68), (1, -34, 78)):
        q = [lathe('h', [(0,0),(.020,0),(.036,.012),(.050,.036),(.054,.052),(.054,.060)], b, 36), lathe('r', [(.0545,.052),(.0570,.053),(.0570,.062),(.0520,.064)], rf, 36), lathe('g', [(0,.0600),(.030,.0590),(.0525,.0560)], gl, 36)]
        h = join('head', q); P.append(off(h, s*.082, 0, H+.066, rz=rz, rx=rx)); P.append(tube('neck', [(s*.082, 0, H-.002), (s*.082, 0, H+.030)], .0085, k, 12)); P.append(sphere('ball', .0135, (s*.082, 0, H+.030), k, 16, 10))
    c = [(W/2-.004, .010, .030), (W/2+.030, .012, .028), (W/2+.050, .004, .010), (W/2+.036, -.030, .0045), (W/2-.010, -.066, .0045), (W/2-.060, -.074, .0045)]; P.append(tube('cable', c, .0040, k, 8)); lamp = join('BatteryLamp', P)
    tag = box('Card0', (.156,.0010,.044), (0,0,0), mat('CardPaper', color='#C9CAC2', rough=.85, spec=.2), 0); tag.location = (-.018, -D/2-.0050, .104); st = tube('TagString', [(-.066, -D/2-.004, .124), (-.074, -D/2-.004, .150), (-.080, -.030, H+.004), (-.082, 0, H+.012)], .0009, mat('TagStringMat', color='#A89B7C', rough=.9), 5); st.parent = None
    return [join('BatteryLamp', [lamp, st]), tag]

L = dict(outlet=outlet, jack=jack, reader=reader, key=key_on_hook, bag=bag_stand, boxes=tape_boxes, tape=police_tape, screen=small_screen,
         stairs=stair_door, exit=exit_sign, elevator=elevator, extinguisher=extinguisher, alarm=alarm_box, battery=battery_lamp)
if __name__ == '__main__':
    for n, f in L.items():
        if only and n not in only: continue
        reset(); r = f(); r = r if isinstance(r, list) else [r]; fn = {'outlet':'prop_wall_outlet','jack':'prop_phone_jack','reader':'prop_card_reader','key':'prop_key_on_hook','bag':'prop_coat_stand_bag','boxes':'prop_tape_boxes','tape':'prop_police_tape_rest','screen':'prop_small_screen','stairs':'prop_door_stairs','exit':'prop_exit_sign','elevator':'prop_elevator_door','extinguisher':'prop_fire_extinguisher','alarm':'prop_alarm_box','battery':'prop_battery_lamp'}[n]
        keep = set(r); [bpy.data.objects.remove(o) for o in list(bpy.data.objects) if o not in keep]
        for o in r: bm = bmesh.new(); bm.from_mesh(o.data); bmesh.ops.triangulate(bm, faces=[q for q in bm.faces if len(q.verts) > 4]); bm.to_mesh(o.data); bm.free()
        bpy.ops.export_scene.gltf(filepath=f'{OUT}/{fn}.glb', export_format='GLB', export_yup=True, export_apply=True, export_tangents=False, export_image_format='AUTO', export_animations=False)
        print('OK', fn, sum(tris(o) for o in r), [round(x, 3) for x in r[0].dimensions], os.path.getsize(f'{OUT}/{fn}.glb')//1024, 'KB', flush=True)
