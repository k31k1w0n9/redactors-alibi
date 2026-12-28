"""The hall and Novak's closet as in Keiki's pictures 2, 3 and 11 of 26 December: a camera on the wall, a shelf with seven post boxes, a work table,
a shelf with tapes, a tape recorder with a small screen, a key board, a fuse box, a broom, and the things of clue P-07. Original models, CC0
(only the shape of the garden gloves is from Poly Haven, CC0, as before). No brand, no word and no number is on a model: the game writes the words on the
blank cards (nodes "Card0", "Card1", ...), see scenes/world/written_cards.gd.
Run: OUT=<folder> TEX=<folder> python novak_closet.py [names]. Units: metres, Z up, front faces -Y. On a wall: origin = the wall."""
import sys, os; H0=os.path.dirname(os.path.abspath(__file__)); only=sys.argv[1:]; sys.argv=sys.argv[:1]
sys.path.insert(0,os.path.join(H0,'..')); sys.path.insert(0,os.path.join(H0,'..','office90s'))
from lib import *
from lib import _finish
from office90s import off, bez, disc
OUT=os.environ.get('OUT','/home/user/work/glb'); pi=math.pi

def wood(): return mat('PostWood',tex=texset('postwood','#523526',.09,.50,.06,grain=(18,1),bump=.10,seed=223,mottle=1.4),nstr=.6)
def paper(): return mat('CardPaper',color='#C9CAC2',rough=.85,spec=.2)
def dark(): return mat('ClosetDark',color='#101418',rough=.6)
def steel(): return mat('ClosetSteel',color='#7F898F',rough=.40,metal=.7)
def brass(): return mat('ClosetBrass',color='#9A7F4C',rough=.38,metal=.55)
def at(o,x=0,y=0,z=0): o.location=(x,y,z); return o
def child(o,p): o.parent=p; return o

# ---------- in the hall ----------
def camera(d=None):
    """an office camera of the 1990s on a short arm. The head (node CameraHead) is turned in the game, its lens looks to -Y. Origin: on the wall, middle of the plate"""
    b=mat('CameraPaint',tex=texset('camerapaint_b','#C6C6BA',.04,.50,.05,bump=.06,seed=301,mottle=1.6),nstr=.3); k=dark(); s=steel(); g=mat('LensGlass',color='#07090B',rough=.08,spec=.7,coat=.6); P=[]
    P.append(box('plate',(.070,.010,.110),(0,-.005,0),b,.003,2)); P.append(tube('arm',bez([(0,-.008,-.012),(0,-.070,-.014),(0,-.125,-.010),(0,-.150,.012)],8),.0085,b,14)); P.append(sphere('joint',.0165,(0,-.152,.020),b,20,12))
    for x in(-1,1):
        for z in(-1,1): P.append(disc('screw',.0042,.0016,(x*.024,-.0098,z*.042),s,'y-',12))
    P.append(tube('cable',bez([(0,-.150,.052),(.004,-.085,.030),(.010,-.030,.046),(.012,-.0085,.090),(.012,-.0065,.30),(.012,-.0065,.575)],10),.0042,k,8))                       # up the wall into the ceiling
    for z in(.18,.42): P.append(box('clip',(.018,.010,.008),(.012,-.006,z),s,.001,1))
    arm=join('CameraBracket',P); P=[]; L=.225; W=.082; HH=.078
    P.append(prism('body',rrect(W,HH,.008,4),L,b,'y',.0020,2,uv=3,center=(0,-.020,0)))
    P.append(box('hoodtop',(W+.022,L+.070,.004),(0,-.040,HH/2+.010),b,.0015,2)); [P.append(box('hoodside',(.004,L+.070,.052),(x*(W/2+.010),-.040,HH/2-.016),b,.0015,2)) for x in(-1,1)]                                # the sun roof of a street camera, used inside
    f=-.020-L/2; P.append(box('face',(W-.012,.004,HH-.012),(0,f-.001,0),k,.001,1)); P.append(off(lathe('barrel',[(.0,0),(.026,0),(.026,.030),(.0235,.034),(.0205,.034),(.0200,.012),(0,.012)],k,40),0,f-.001,.002,rx=90)); P.append(disc('lens',.0198,.0030,(0,f-.0120,.002),g,'y-',36))
    P.append(off(lathe('ring',[(.0262,.010),(.0272,.011),(.0272,.017),(.0262,.018)],s,40),0,f-.001,.002,rx=90))
    r=-.020+L/2; P.append(box('rear',(W-.014,.004,HH-.014),(0,r+.001,0),k,.001,1)); P.append(disc('gland',.0085,.014,(0,r+.002,-.012),k,'y+',18)); P.append(box('foot',(.030,.050,.012),(0,.004,-HH/2-.005),b,.002,2))
    head=join('CameraHead',P); head.data.transform(Matrix.Translation((0,0,HH/2+.012))); at(head,0,-.152,.030); return [arm,head]

BOX=.178; BB=.205; BH=.345; FH=.232
def envelope(n,w,h,t,m,edge):
    """a letter that shows its back: only the flap, no address"""
    P=[box('e',(w,t,h),(0,0,0),m,min(t*.3,.0012),1)]; f=-t/2; k=h*.46 if h<w*1.2 else w*.42
    P.append(prism('flap',[(-w/2+.001,h/2-.0008),(w/2-.001,h/2-.0008),(.006,h/2-k),(-.006,h/2-k)],.0009,m,'y',0,center=(0,f-.0003,0)))
    for s in(-1,1):                                                                                                                                     # the edge of the flap
        a=Vector((s*(w/2-.001),h/2-.001)); b=Vector((s*.006,h/2-k)); e=b-a; o=box('fold',(e.length,.0004,.0011),(0,0,0),edge,0); P.append(off(o,(a.x+b.x)/2,f-.0010,(a.y+b.y)/2,ry=-math.degrees(math.atan2(e.y,e.x))))
    return join(n,P)
def postboxes(d=None):
    """seven boxes in a row on a wall. The first one is full of letters. Origin: on the wall, middle of the lower edge"""
    w=wood(); wi=mat('CaseInside',color='#3A2C22',rough=.8); br=brass(); P=[]; T=.012; W=7*BOX+T
    P.append(box('back',(W,.012,BH),(0,-.006,BH/2),w,.002,2,uv=2)); P.append(box('floor',(W,BB,.014),(0,-BB/2,.007),w,.002,2,uv=2)); P.append(box('front',(W,.014,FH),(0,-BB+.007,FH/2),w,.003,2,uv=2)); P.append(box('caprail',(W+.012,.022,.012),(0,-BB+.007,FH+.004),w,.003,2,uv=2))
    for i in range(8): P.append(prism('side',[(-.004,.002),(-BB+.004,.002),(-BB+.004,FH-.002),(-.060,BH-.002),(-.004,BH-.002)],T,w,'x',.0015,2,uv=2,center=(-W/2+T/2+BOX*i,0,0)))
    P.append(box('top',(W+.012,.070,.014),(0,-.033,BH+.005),w,.003,2,uv=2)); out=[]
    for i in range(7):
        x=-W/2+T/2+BOX*(i+.5); P.append(box('holder',(.148,.0035,.050),(x,-BB-.0012,.135),br,.0010,1)); out.append(at(box('Card%d'%i,(.138,.0016,.040),(0,0,0),paper(),0),x,-BB-.0034,.135))
        if i<6: P.append(box('groove',(.0035,.004,FH-.012),(x+BOX/2,-BB+.0008,FH/2),mat('CaseGap',color='#120C09',rough=.9),0))
    shelf=join('PostBoxShelf',P); out=[shelf]+out
    c={k:mat('Letter'+k,color=v,rough=.86,spec=.2) for k,v in dict(White='#B9BCB6',Cream='#ADA58C',Brown='#8F7450',Blue='#94A2AC').items()}; e=mat('LetterFold',color='#77756A',rough=.9)
    x0=-W/2+T/2+BOX*.5; n=0
    # width, height, thick, from the wall, how far it looks over the front, turn, lean, paper
    for q in [(.150,.215,.0045,.034,.150,1.0,-3,'Brown'),(.150,.215,.0040,.047,.120,-1.5,-2,'White'),(.112,.225,.0035,.062,.142,-4,-2,'Cream'),(.150,.215,.0060,.078,.096,.6,-1,'White'),(.112,.225,.0035,.093,.118,5,0,'Blue'),(.150,.215,.0050,.108,.074,-.8,0,'Brown'),
              (.112,.225,.0035,.124,.102,-6,2,'White'),(.150,.215,.0045,.140,.052,1.4,2,'Cream'),(.112,.225,.0035,.156,.086,7,4,'White'),(.150,.162,.0040,.171,.038,-2,5,'Blue')]:
        lw,lh,lt,y,over,turn,lean,k=q; o=envelope('Letter0_%d'%n,lw,lh,lt,c[k],e); o.data.transform(Matrix.Rotation(math.radians(-lean),4,'X')@Matrix.Rotation(math.radians(turn),4,'Y')); out.append(at(o,x0+.004*math.sin(n*2.3),-y,FH+over-lh/2)); n+=1
    o=envelope('Letter0_%d'%n,.225,.112,.0040,c['White'],e); o.data.transform(Matrix.Rotation(math.radians(9),4,'Z')@Matrix.Rotation(math.radians(64),4,'X')@Matrix.Rotation(math.radians(82),4,'Y')); out.append(at(o,x0+.018,-.150,FH+.060))   # one that did not fit any more
    for i,over,k,turn in((2,.030,'White',2),(3,.050,'Brown',-3),(5,.022,'Cream',3)):
        o=envelope('Letter%d_0'%i,.112,.225,.0035,c[k],e); o.data.transform(Matrix.Rotation(math.radians(turn),4,'Y')); out.append(at(o,-W/2+T/2+BOX*(i+.5),-.120,FH+over-.1125))
    return out

# ---------- in the closet ----------
def worktable(d=None,W=1.40,D=.58,HT=.75):
    """a painted steel table. Origin: middle, on the floor"""
    p=mat('TablePaint',tex=texset('tablepaint_b','#587489',.07,.46,.07,bump=.14,seed=311,mottle=1.3),nstr=.5); k=mat('TableLegs',tex=texset('tablelegs_b','#435C70',.05,.50,.05,bump=.10,seed=313),nstr=.4); P=[box('top',(W,D,.030),(0,0,HT-.015),p,.006,3,uv=1.6)]
    P.append(box('apf',(W-.12,.020,.062),(0,-D/2+.045,HT-.060),k,.002,2)); P.append(box('apb',(W-.12,.020,.062),(0,D/2-.045,HT-.060),k,.002,2))
    for x in(-1,1):
        P.append(box('aps',(.020,D-.11,.062),(x*(W/2-.055),0,HT-.060),k,.002,2)); P.append(box('bar',(.026,D-.12,.026),(x*(W/2-.055),0,.17),k,.002,2))
        for y in(-1,1): P.append(box('leg',(.044,.044,HT-.030),(x*(W/2-.055),y*(D/2-.055),(HT-.030)/2),k,.003,2)); P.append(box('foot',(.050,.050,.012),(x*(W/2-.055),y*(D/2-.055),.006),dark(),.002,1))
    P.append(box('long',(W-.13,.026,.026),(0,D/2-.055,.17),k,.002,2)); return [join('prop_work_table',P)]

TAPES=[0,1,2,None,3,4,5]                                                                                                                              # the place in the middle is free
def daytapes(d=None,W=1.02,D=.20):
    """a shelf with tapes in black cases. One place in the row is empty. Origin: on the wall, middle of the upper side of the board"""
    p=mat('TablePaint',tex=texset('tablepaint_b','#587489',.07,.46,.07,bump=.14,seed=311,mottle=1.3),nstr=.5); s=mat('TableLegs',tex=texset('tablelegs_b','#435C70',.05,.50,.05,bump=.10,seed=313),nstr=.4); P=[box('board',(W,D,.022),(0,-D/2,-.011),p,.003,2,uv=1.6)]
    for x in(-.40,.40): P.append(box('up',(.030,.006,.150),(x,-.003,-.097),s,.001,1)); P.append(box('out',(.030,.150,.006),(x,-.078,-.025),s,.001,1)); P.append(prism('web',[(-.006,-.028),(-.150,-.028),(-.150,-.034),(-.006,-.165)],.005,s,'x',.001,1,center=(x,0,0)))
    board=join('TapeShelfBoard',P); out=[board]; c=mat('TapeCase',tex=texset('tapecase','#14171A',.10,.48,.06,bump=.12,seed=321,mottle=1.0),nstr=.4); seam=mat('TapeSeam',color='#060708',rough=.8); q=.0375; w=.0345; h=.205; b=.122
    for slot,n in enumerate(TAPES):
        if n is None: continue
        x=-.395+q*slot; y=-.045-b/2-.002*((n*5)%3); o=[box('case',(w,b,h),(0,0,h/2),c,.0035,3,uv=4),box('seam',(.0012,b-.006,h-.012),(w/2-.0050,-.0012,h/2+.0008),seam,0)]; k=join('Tape%d'%n,o); out.append(at(k,x,y,0)); out.append(at(box('Card%d'%n,(.0265,.0012,.150),(0,0,0),paper(),0),x-.0012,y-b/2-.0004,.108))
    return out

def recorder(d=None):
    """a long-play tape recorder with a small tube screen on it. Both are off: nothing on them shines. Origin: middle, on the table"""
    a=mat('VcrPaint',tex=texset('vcrpaint','#30363B',.05,.50,.05,bump=.08,seed=331,mottle=1.5),nstr=.35); b=mat('VcrFace',color='#1C2125',rough=.42,spec=.45); g=mat('VcrGap',color='#06080A',rough=.9,spec=.2); k=mat('VcrKeys',color='#565E63',rough=.5); s=steel(); W,D,HH=.420,.330,.098; z=.010; P=[]
    for x in(-1,1):
        for y in(-1,1): P.append(off(lathe('f',[(0,0),(.012,0),(.012,z+.002),(0,z+.002)],g,16),x*(W/2-.04),y*(D/2-.04)))
    zc=z+HH/2; P.append(box('cover',(W,D-.012,HH),(0,.006,zc),a,.004,3,uv=3)); f=-D/2; P.append(box('face',(W+.002,.014,HH-.002),(0,f+.007,zc),b,.003,2))
    P.append(box('slot',(.186,.004,.030),(-.070,f-.0005,zc+.018),g,.001,1)); P.append(box('flap',(.180,.004,.026),(-.070,f-.0020,zc+.018),a,.001,1)); P.append(box('display',(.110,.003,.028),(.128,f-.0004,zc+.018),mat('VcrDisplay',color='#070B0D',rough=.14,spec=.6),.001,1))
    for i in range(6): P.append(box('key',(.024,.006,.011),(-.150+.030*i,f-.0020,zc-.018),k,.0014,2))
    for i in range(3): P.append(disc('knob',.0070,.007,(.096+.030*i,f-.0002,zc-.018),k,n=24))
    P.append(box('line',(W-.02,.002,.0016),(0,f-.0004,zc-.001),g,0))
    for r in range(8): P.append(box('vent',(.090,.003,.0008),(.11,.02+.014*r,z+HH+.0002),g,0))
    m=mat('MonPaint',tex=texset('monpaint','#6E7678',.04,.54,.05,bump=.06,seed=333,mottle=1.6),nstr=.3); m2=mat('MonDark',color='#24292D',rough=.5); scr=mat('DeadTube',color='#0B1013',rough=.16,spec=.6,coat=.3); MW,MH,MD=.272,.238,.262; Q=[]; mf=-MD/2; zm=MH/2+.008
    Q.append(prism('front',rrect(MW,MH,.012,5),.080,m,'y',.004,3,uv=3,center=(0,mf+.040,zm)))
    V=[(-MW/2+.006,-MH/2+.004),(MW/2-.006,-MH/2+.004),(MW/2-.006,MH/2-.006),(-MW/2+.006,MH/2-.006)]; U=[(-.082,-.086),(.082,-.086),(.082,.052),(-.082,.052)]
    Q.append(_finish(new('tail',[(x,mf+.078,zm+y) for x,y in V]+[(x,MD/2,zm+y) for x,y in U],[(0,1,2,3),(7,6,5,4)]+[(i,(i+1)%4,4+(i+1)%4,4+i) for i in range(4)]),m,.004,2,uv=3))
    for r in range(7): Q.append(box('slit',(.100,.0024,.0024),(0,-.030+.0145*r,zm+MH/2-.0095-.0036*r-.0010),g,0))
    sw,sh=.196,.150; cz=zm+.022; Q.append(prism('mask',rrect(sw+.020,sh+.020,.020,6),.006,m2,'y',.0015,2,center=(0,mf-.0005,cz)))
    Q.append(grid('tube',lambda u,v:((u-.5)*sw*(1-.03*(2*v-1)**4),mf-.0040-.0075*(1-(2*u-1)**2)*(1-(2*v-1)**2),cz+(v-.5)*sh*(1-.04*(2*u-1)**4)),20,16,scr))
    for i in range(4): Q.append(disc('kn',.0062,.008,(-.060+.026*i,mf-.0004,zm-MH/2+.021),m2,n=22))
    Q.append(box('pw',(.016,.005,.010),(.094,mf-.0015,zm-MH/2+.021),m2,.001,2)); [Q.append(box('ft',(.030,.030,.010),(x*.100,y*.085,.005),g,.002,1)) for x in(-1,1) for y in(-1,1)]
    mon=join('m',Q); off(mon,-.020,.018,z+HH,rz=7); P.append(mon)
    P.append(tube('wire',bez([(.060,.150,.250),(.085,.200,.150),(.110,.215,.040),(.130,.205,.006),(.215,.190,.0045),(.270,.215,.0045)],10),.0032,g,8)); return [join('prop_closet_recorder',P)]

def keyhead(m,w=.0118,h=.0140,hole=.0036,t=.0022):
    """the flat filled head of an American door key, with one small hole. The hook goes through the origin"""
    hz=-.0012; cz=hz+hole+.0036-h; k=40; O=[]; I=[]; f=lambda x,z:abs(x/w)**2.6+abs((z-cz)/h)**2.6
    for a in np.linspace(0,2*pi,k,endpoint=False):
        c,q=math.cos(a),math.sin(a); r=.001
        while f(r*c,hz+r*q)<1: r+=.00005
        O.append((r*c,hz+r*q)); I.append((hole*c,hz+hole*q))
    V=[(x,y,z) for y in(-t/2,t/2) for P_ in(O,I) for x,z in P_]; F=[]
    for i in range(k):
        j=(i+1)%k; F+=[(i,j,k+j,k+i),(2*k+j,2*k+i,3*k+i,3*k+j),(j,i,2*k+i,2*k+j),(k+i,k+j,3*k+j,3*k+i)]
    return _finish(new('head',V,F),m,.0004,1)
def key(n,m,kind=0,L=.074):
    """a flat door key for a round cylinder lock, hanging down. All keys of City Hall are like this since the 2005 check (look/whole-game-check.md, point 3). kind = another cut of the teeth"""
    e=[(-.0042,0),(-.0042,-.048),(-.0010,-.0525),(.0024,-.049),(.0040,-.045),(.0022,-.041),(.0042,-.037),(.0020,-.032),(.0042,-.027),(.0030,-.022),(.0042,-.017),(.0042,0)] if kind==0 else [(-.0042,0),(-.0042,-.044),(0,-.049),(.0038,-.045),(.0020,-.040),(.0040,-.034),(.0026,-.028),(.0040,-.023),(.0018,-.018),(.0042,-.013),(.0042,0)]
    return join(n,[keyhead(m,*((.0118,.0140) if kind==0 else (.0130,.0132))),prism('blade',e,.0022,m,'y',.0004,1,center=(0,0,-.0190))])
def keyboard(d=None,W=.62,HH=.40):
    """a wooden board with six hooks, two rows of three. The third hook has no key. Origin: on the wall, middle"""
    w=wood(); b=brass(); P=[box('board',(W,.014,HH),(0,-.007,0),w,.002,2,uv=2)]; out=[]; km=[mat('KeyBrass',color='#C09A4C',rough=.36,metal=.45),mat('KeySteel',color='#AEB6BA',rough=.34,metal=.45),mat('KeyOld',color='#8C7043',rough=.42,metal=.45)]
    for sx,sz,ww,hh in((0,1,W+.020,.024),(0,-1,W+.020,.024),(1,0,.024,HH),(-1,0,.024,HH)): P.append(box('frame',(ww,.026,hh),(sx*W/2,-.013,sz*HH/2),w,.004,3,uv=2))
    for i in range(6):
        x=(-.195,0,.195)[i%3]; z=(.092,-.088)[i//3]; P.append(box('holder',(.128,.0030,.042),(x,-.0155,z+.048),b,.0008,1)); out.append(at(box('Card%d'%i,(.118,.0014,.033),(0,0,0),paper(),0),x,-.0176,z+.048)); P.append(disc('rose',.0085,.0020,(x,-.0142,z),b,'y-',20)); P.append(tube('hook',bez([(x,-.014,z),(x,-.026,z-.001),(x,-.033,z-.008),(x,-.040,z-.004),(x,-.041,z+.006)],6),.0021,b,8))
        if i!=2: k=key('Key%d_0'%i,km[(0,1,None,2,0,1)[i] or 0],(0,2,0,0,2,0)[i]); k.data.transform(Matrix.Scale(1.18,4)@Matrix.Rotation(math.radians((8,-14,0,5,-9,12)[i]),4,'Z')@Matrix.Rotation(math.radians((2,-3,0,1,3,-2)[i]),4,'Y')); out.append(at(k,x,-.0335,z-.0100))
    return [join('KeyBoardWood',P)]+out

def breaker(d=None,W=.32,HH=.47,D=.105,up=.98):
    """a grey fuse box with a pipe up to the ceiling. Origin: on the wall, middle of the box"""
    p=mat('BreakerPaint',tex=texset('breakerpaint','#566A79',.06,.48,.06,bump=.12,seed=341,mottle=1.4),nstr=.45); s=steel(); g=dark(); P=[box('case',(W,D,HH),(0,-D/2,0),p,.005,3,uv=2),box('gap',(W-.026,.004,HH-.026),(0,-D+.0005,0),g,.002,1),box('door',(W-.034,.010,HH-.034),(0,-D-.003,0),p,.004,3,uv=2),box('inset',(W-.110,.003,HH-.130),(-.010,-D-.0085,.010),p,.0015,2,uv=2)]
    P.append(box('latch',(.018,.010,.050),(W/2-.040,-D-.011,0),s,.002,2)); P.append(disc('lock',.0075,.004,(W/2-.040,-D-.016,.010),g,n=20)); [P.append(off(lathe('hinge',[(0,-.028),(.0055,-.028),(.0055,.028),(0,.028)],p,14),-W/2+.012,-D-.004,z)) for z in(-.150,.150)]
    P.append(tube('pipe',[(-.060,-.034,HH/2-.004),(-.060,-.034,HH/2+up)],.0135,p,18)); P.append(off(lathe('nut',[(.0135,0),(.021,0),(.021,.014),(.0135,.014)],p,20),-.060,-.034,HH/2)); [P.append(box('clip',(.052,.020,.012),(-.060,-.026,HH/2+z),p,.002,1)) for z in(.26,.74)]; return [join('prop_breaker_box',P)]

def broom(d=None):
    """a broom. Origin: on the floor, middle of the brush. The stick goes up"""
    w=mat('BroomStick',tex=texset('broomstick_b','#94704B',.08,.55,.06,grain=(16,1),bump=.10,seed=351,mottle=1.4),nstr=.5); h=mat('BroomWood',tex=texset('broomwood_b','#7E6145',.08,.60,.06,grain=(1,14),bump=.12,seed=353),nstr=.5); b=mat('BroomHair',tex=texset('broomhair_b','#A88F62',.22,.90,.03,grain=(20,1),bump=.45,seed=355,mottle=.7),nstr=.9); rg=np.random.default_rng(5); P=[]
    P.append(box('head',(.300,.058,.030),(0,0,.098),h,.008,3,uv=3)); P.append(tube('stick',[(0,0,.100),(0,.004,.70),(0,.002,1.36)],[.0125,.0120,.0115],w,16)); P.append(off(lathe('neck',[(.0130,0),(.0190,0),(.0165,.040),(.0130,.044)],h,20),0,0,.110))
    for i in range(16):
        for j in range(3): x=-.138+.0184*i; y=-.019+.019*j; P.append(tube('tuft',[(x,y,.088),(x*1.02+rg.normal(0,.0012),y*1.12+rg.normal(0,.0012),.045),(x*1.05+rg.normal(0,.0025),y*1.35+rg.normal(0,.0025),.001+abs(rg.normal(0,.002)))],[.0082,.0092,.0098],b,7,uv=6))
    return [join('prop_broom',P)]

def oilclue(d=None):
    """clue P-07: a burst part of the hall lamp on two blocks, yellow oil that drips on key MK-3, and rough cloth gloves. Origin: on the table, under the middle"""
    import clues as cl
    k=mat('BallastBlack',tex=texset('ballastblack','#1A1E22',.10,.46,.07,bump=.16,seed=361,mottle=1.0),nstr=.5); s=steel(); wd=mat('BlockWood',tex=texset('blockwood_b','#5C4A38',.10,.70,.06,grain=(12,1),bump=.14,seed=363),nstr=.6); oil=mat('YellowOilThick',color='#C8930F',rough=.08,spec=.7,coat=.5); g=dark(); P=[]; zb=.058
    for x in(-.085,.060): P.append(off(box('block',(.045,.085,zb),(0,0,zb/2),wd,.002,2,uv=4),x-.060,.045,0,rz=3 if x<0 else -4))
    B=[box('case',(.235,.056,.044),(0,0,.022),k,.003,2,uv=4),box('lid',(.229,.050,.004),(0,0,.045),k,.001,1,uv=4)]
    for x in(-1,1): B.append(box('ear',(.026,.030,.002),(x*.128,0,.001),s,.0005,1)); B.append(disc('hole',.0036,.0006,(x*.130,0,.0021),g,'z',14))
    B.append(box('label',(.090,.0006,.024),(-.030,-.0283,.022),mat('BallastLabel',color='#8C9090',rough=.7),0))                                                       # an empty sticker
    for i,(c,y) in enumerate((('#A9ACA8',.012),('#5D1512',0),('#22384F',-.012))): B.append(tube('wire',bez([(-.116,y,.022),(-.150,y*1.4,.026),(-.178,y*2.2-.006*i,.004+.004*i),(-.200-.010*i,y*3-.012,-.030)],8),.0017,mat('Wire%d'%i,color=c,rough=.5),7))
    B.append(off(box('burst',(.052,.0040,.0050),(0,0,0),g,.0005,1),.086,-.0285,.034,ry=-14)); B.append(off(box('lip',(.050,.0036,.0040),(0,0,0),k,.0005,1),.087,-.0320,.0385,ry=-17,rx=26))                                                                           # the seam that broke open
    B.append(tube('run',[(.094,-.0290,.032),(.0965,-.0302,.018),(.0980,-.0300,.004),(.0985,-.0285,-.002)],[.0062,.0046,.0056,.0050],oil,12)); B.append(tube('run2',[(.079,-.0288,.030),(.078,-.0296,.014),(.0785,-.0290,.006)],[.0034,.0024,.0034],oil,10)); B.append(sphere('drop',.0058,(.0985,-.0285,-.0075),oil,16,12,(1,1,1.35)))
    b=join('b',B); off(b,-.060,.045,zb,rz=-5); P.append(b); ox,oy=.041,.004
    P.append(cl.blob('pool',(ox,oy-.004,.046,.032),.0026,oil,seed=6)); P.append(cl.blob('pool2',(ox-.062,oy-.030,.010,.007),.0014,oil,seed=9)); P.append(sphere('falling',.0036,(ox+.002,oy+.004,.028),oil,12,10,(1,1,1.5)))
    kb=key('k',mat('KeySteel',color='#AEB6BA',rough=.34,metal=.45),0,.074); kb.data.transform(Matrix.Translation((ox+.012,oy-.016,.0066))@Matrix.Rotation(math.radians(38),4,'Z')@Matrix.Rotation(math.radians(-90),4,'X')@Matrix.Scale(1.35,4)); P.append(kb)
    P.append(tube('string',bez([(ox+.006,oy-.012,.0085),(ox-.012,oy-.040,.0040),(ox-.010,oy-.062,.0030),(ox-.002,oy-.080,.0032)],8),.0009,mat('TagString',color='#9A978C',rough=.9),6))
    a=join('OilAndKey',P); tag=box('Card0',(.074,.0012,.030),(0,0,0),paper(),.0004,1); tag.rotation_euler=(math.radians(-86),0,math.radians(8)); at(tag,ox-.004,oy-.098,.0040)
    before=set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=os.path.join(H0,'..','..','..','..','assets','environment','props','prop_closet302_bench_p07.glb')); gl=None                                                     # the Poly Haven gloves of the first closet
    for o in [o for o in bpy.data.objects if o not in before]:
        if o.name.startswith('garden_gloves'): gl=o
    M=gl.matrix_world.copy(); gl.parent=None; gl.matrix_world=Matrix.Identity(4); gl.data.transform(M); v=[x.co for x in gl.data.vertices]; c=Vector(((min(p.x for p in v)+max(p.x for p in v))/2,(min(p.y for p in v)+max(p.y for p in v))/2,min(p.z for p in v))); gl.data.transform(Matrix.Rotation(math.radians(70),4,'Z')@Matrix.Translation(-c)); gl.name='ClothGloves'; at(gl,.235,-.010,.0005); gl.data.materials.clear(); gl.data.materials.append(mat('GloveCloth',tex=texset('glovecloth','#8C8676',.12,.95,.02,bump=.55,seed=371,mottle=.9),nstr=1.0,spec=.15)); boxuv(gl,7); [setattr(p,'material_index',0) for p in gl.data.polygons]  # plain grey cloth, as the clue says
    for o in [o for o in bpy.data.objects if o not in before and o is not gl]: bpy.data.objects.remove(o)
    return [a,tag,gl]

L={'camera':('prop_hall_camera',camera),'postboxes':('prop_post_boxes',postboxes),'worktable':('prop_work_table',worktable),'daytapes':('prop_day_tapes',daytapes),'recorder':('prop_closet_recorder',recorder),'keyboard':('prop_key_board',keyboard),'breaker':('prop_breaker_box',breaker),'broom':('prop_broom',broom),'oilclue':('prop_novak_table_p07',oilclue)}
if __name__=='__main__':
    for n,(fn,f) in L.items():
        if only and n not in only: continue
        reset(); r=f(); bpy.context.view_layer.update()
        bpy.ops.export_scene.gltf(filepath=f'{OUT}/{fn}.glb',export_format='GLB',export_yup=True,export_apply=True,export_tangents=False,export_image_format='AUTO',export_animations=False)
        print('OK',fn,dict(tris=sum(tris(o) for o in r),parts=len(r),kb=os.path.getsize(f'{OUT}/{fn}.glb')//1024),flush=True)
