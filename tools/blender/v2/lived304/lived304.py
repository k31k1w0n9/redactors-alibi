"""Office 304, the room that Victor left a minute ago. Original models, CC0.
Run: OUT=<folder> TEX=<folder> python lived304.py [names]. Units: metres, Z up, front faces -Y."""
import sys, os; sys.path.insert(0,os.path.join(os.path.dirname(os.path.abspath(__file__)),'..'))
from lib import *
from PIL import ImageDraw, ImageFilter
OUT=os.environ.get('OUT','/home/user/work/glb'); only=sys.argv[1:]

def M():
    d={}
    d['enamel']=mat('ShadeEnamel',color='#141C24',rough=.42,spec=.4); d['inside']=mat('ShadeInside',color='#C9D6DE',rough=.6,emis='#99BACF',estr=.5); d['bulb']=mat('PendantBulb',color='#FFFFFF',rough=.3,emis='#F2F8FF',estr=3); d['fit']=mat('LampFitting',color='#0E141A',rough=.4,metal=.6)
    d['wood']=mat('ChairWood',tex=texset('chairwood','#3E2E25',.05,.50,.05,grain=(14,1),bump=.05,seed=41,mottle=1.4),nstr=.5); d['pad']=mat('ChairPad',color='#232D37',rough=.6)
    d['wool']=mat('JacketWool',tex=texset('wool','#4A372B',.05,.93,.03,bump=.22,seed=52,mottle=1.2),nstr=.6,double=True,spec=.25); d['lining']=mat('JacketLining',color='#2B2A2E',rough=.55,double=True); d['button']=mat('Horn',color='#1C1512',rough=.35)
    d['stand']=mat('StandWood',color='#1B2027',rough=.42); d['felt']=mat('HatFelt',color='#3B3D42',rough=.95,double=True,spec=.2); d['band']=mat('HatBand',color='#15171B',rough=.6); d['cloth']=mat('UmbrellaCloth',color='#12161B',rough=.72); d['tip']=mat('SatinNickel',color='#A9B4BC',rough=.34,metal=1); d['cane']=mat('Cane',color='#6B4A30',rough=.4)
    d['wire']=mat('GlassesWire',color='#17191D',rough=.35,metal=.7); d['lens']=mat('Lens',color='#8FA6B2',rough=.08,alpha=.42)
    d['pwood']=mat('PencilWood',color='#B99B76',rough=.8); d['ppaint']=mat('PencilPaint',color='#8C1216',rough=.45); d['lead']=mat('Lead',color='#22262B',rough=.5)
    return d

def cr(P,n=8):
    """a soft curve through all points (Catmull-Rom)"""
    A=np.array(P,float); A=A.reshape(len(A),-1); A=np.vstack([2*A[0]-A[1],A,2*A[-1]-A[-2]]); o=[]
    for i in range(1,len(A)-2):
        for t in np.arange(n)/n: o.append(.5*(2*A[i]+(A[i+1]-A[i-1])*t+(2*A[i-1]-5*A[i]+4*A[i+1]-A[i+2])*t*t+(3*A[i]-A[i-1]-3*A[i+1]+A[i+2])*t**3))
    return o+[A[-2]]
def soft(name,pts,r,m,segs=12,n=7,**k):
    """a tube along a soft curve"""
    return tube(name,[tuple(q) for q in cr(pts,n)],[float(q[0]) for q in cr([[x] for x in (r if hasattr(r,'__len__') else [r]*len(pts))],n)],m,segs,**k)

def deepshade(d,drop=.86):
    """a narrow, deep enamel shade: the bulb sits high in it, so the light is a cone with an edge. Origin: the bulb."""
    prof=[(.139,-.150),(.137,-.120),(.133,-.060),(.128,.0),(.119,.055),(.101,.105),(.073,.143),(.047,.160),(.041,.168)]; prof=[tuple(q) for q in cr(prof,5)]
    o=lathe('out',prof,d['enamel'],96,angle=60); i=lathe('in',[(r-.0035,z-(.0 if k else .0)) for k,(r,z) in enumerate(prof[:-1])],d['inside'],96,angle=60)
    bm=bmesh.new(); bm.from_mesh(i.data); bmesh.ops.reverse_faces(bm,faces=bm.faces); bm.to_mesh(i.data); bm.free()
    P=[o,i,tube('rim',[(.1375*math.cos(a),.1375*math.sin(a),-.150) for a in np.linspace(0,2*math.pi,97)[:-1]],.0034,d['enamel'],8,closed=True)]
    P.append(lathe('cap',[(.043,.160),(.045,.172),(.040,.186),(.024,.196),(.016,.212),(.016,.232),(.008,.240),(0,.240)],d['fit'],40)); P.append(tube('rod',[(0,0,.236),(0,0,drop)],.0052,d['fit'],12))
    P.append(lathe('rose',[(0,drop-.026),(.012,drop-.026),(.034,drop-.016),(.052,drop-.003),(.053,drop+.004),(0,drop+.004)],d['fit'],36)); P.append(sphere('bulb',.034,(0,0,-.085),d['bulb'],24,14,(1,1,1.2))); P.append(tube('sock',[(0,0,-.055),(0,0,.165)],.017,d['fit'],16)); return join('prop_deep_shade_lamp',P)

def armchair(d):
    """Victor's chair: wood, with arms and one wide curved board for the back, no slats. His brown jacket hangs over it. The sitter faces -Y."""
    w=d['wood']; P=[prism('seat',rrect(.480,.460,.060,8),.034,w,'z',.010,3,uv=2.0,center=(0,.0,.440)),prism('pad',rrect(.420,.400,.060,8),.026,d['pad'],'z',.012,3,center=(0,-.005,.466))]
    for s in(-1,1):
        P.append(soft('fl',[(s*.225,-.215,0),(s*.208,-.198,.43),(s*.232,-.180,.655)],[.0135,.0180,.0135],w,14,uv=2)); P.append(soft('bl',[(s*.218,.268,0),(s*.200,.205,.43),(s*.206,.232,.66),(s*.200,.262,.90)],[.0130,.0185,.0165,.0145],w,14,uv=2))
        P.append(prism('arm',[(-.030,-.245),(.028,-.245),(.036,-.215),(.026,-.06),(.020,.12),(.014,.245),(-.018,.245),(-.024,.12),(-.032,-.06),(-.040,-.215)],.024,w,'z',.008,3,uv=2,center=(s*.232,.0,.668)))
        P.append(tube('sr',[(s*.214,-.205,.185),(s*.208,.232,.185)],.0100,w,10,uv=2))
    P.append(tube('cr',[(-.211,.015,.185),(.211,.015,.185)],.0100,w,10,uv=2))
    def board(z0,z1,t,name):
        def f(u,v):
            a=v*4; x=(u-.5)*2; bend=.036*(1-x*x); y=lambda z:.232+(z-.66)*.125+bend; k=.012*(1-abs(x)**6); lo,hi=z0-k*.5,z1+k*1.6
            seq=[(lo,-t),(hi,-t),(hi,t),(lo,t),(lo,-t)]; i=min(int(a),3); q=a-i; z=seq[i][0]*(1-q)+seq[i+1][0]*q; o=seq[i][1]*(1-q)+seq[i+1][1]*q; return (x*.205,y(z)+o,z)
        g=grid(name,f,28,8,w,uv=2,keepuv=False); return g
    P.append(board(.785,.900,.011,'top')); P.append(board(.560,.615,.009,'low')); P+=jacket(d); return join('prop_arm_chair_jacket',P)

def jacket(d):
    """an old wool jacket that hangs open on the back of the chair: collar on the board, lapels, flat empty front, one sleeve over the armrest"""
    W=d['wool']; P=[]; R=.022
    def rail(x): k=min(1,abs(x)/.205); return .262+.036*(1-k*k),.902+.016*(1-k**6)-.9*max(0,abs(x)-.200)
    def lie(x,q,off):                                              # q = how far down from the top of the board: minus = in front, plus = behind
        yr,zt=rail(x); r=R+off; k=max(-math.pi/2,min(math.pi/2,q/R)); y=yr+r*math.sin(k); z=zt-.006+r*math.cos(k); left=max(0,abs(q)-R*math.pi/2); return y-left*.125,z-left
    ss=lambda a,b,x:(lambda t:t*t*(3-2*t))(max(0,min(1,(x-a)/(b-a))))
    def inner(q): return .058*ss(.03,-.02,q)+.050*ss(-.05,-.40,q)     # the front stands open, the two halves meet behind
    def half(sg,seed,lf,lb,t=.0045):
        def f(u,v):
            c,s_=math.cos(2*math.pi*u),math.sin(2*math.pi*u); g=.5-.5*math.copysign(abs(c)**.45,c); q=-lf+(lf+lb)*v; e=min(1,min(v,1-v)/.02); th=t*math.copysign(abs(s_)**.6,s_)*math.sqrt(max(.03,e*(2-e)))
            x=inner(q)+(.228+.016*ss(.05,.5,abs(q))-inner(q))*g; far=ss(.05,.34,abs(q)); fold=far*(.0065*(1+math.sin(9*g+seed+3*far))+.004*(1+math.sin(21*g+2*seed)))+.004*ss(.75,1,g)
            y,z=lie(x,q,t+.001+th+fold); return (sg*x,y,z)
        return grid('half',f,72,90,W,closedu=True,uv=2.2,keepuv=False)
    P+=[half(-1,1.0,.40,.60),half(1,2.3,.385,.62)]
    def back(u,v):                                                 # the lining inside, seen between the two halves
        x=-.20+.40*u; y,z=lie(x,.012+.55*v,.0005); return (x,y,z)
    P.append(grid('lining',back,24,24,d['lining'],keepuv=False))
    def collar(u,v):
        a=math.pi*u; c,s_=math.cos(a),math.sin(a); k=[(.056,-.050,.030,.010,0.),(.060,-.052,.036,.021,.012),(.074,-.056,.050,.026,.013),(.092,-.062,.072,.021,.004),(.108,-.070,.092,.0165,0.)]; m=v*4; i=min(int(m),3); w=m-i
        rx,qa,qb,off,up=[k[i][j]*(1-w)+k[i+1][j]*w for j in range(5)]; q=qa+(qb-qa)*s_**.8; y,z=lie(rx*c,q*(1-.45*s_*s_),off); return (-rx*c,y,z+up*(1+.6*s_)+.012*s_*s_*(1 if i<3 else 1-w))
    P.append(grid('collar',collar,60,16,W,uv=2.2,keepuv=False))
    for sg in(-1,1):
        def lap(u,v,sg=sg):                                        # a lapel: wide at the notch, nothing left at the button
            q=-.072-.235*v; w=(.070*(1-v)**.75)*(.86+.14*ss(0,.10,v)); x=inner(q)-.003+w*u; y,z=lie(x,q-.018*u*(1-v),.0185+.006*math.sin(math.pi*u)*(1-v)); return (sg*x,y,z)
        P.append(grid('lapel',lap,14,30,W,uv=2.2,keepuv=False))
    def sleeve(path,rad,flat,cuff):
        Q=[Vector(p) for p in cr(path,8)]; rr=[float(q[0]) for q in cr([[r] for r in rad],8)]; ff=[Vector(p).normalized() for p in cr(flat,8)]      # flat = where the flat side looks
        def f(u,v):
            k=v*(len(Q)-1); i=min(int(k),len(Q)-2); w=k-i; p=Q[i].lerp(Q[i+1],w); r=rr[i]*(1-w)+rr[i+1]*w; T=(Q[i+1]-Q[i]).normalized(); N=ff[i].lerp(ff[i+1],w); N=(N-T*N.dot(T)).normalized(); B=T.cross(N); a=2*math.pi*u; c,s_=math.cos(a),math.sin(a)
            wr=.30+.07*math.sin(3*a+11*v)+.06*math.sin(27*v+1.5*c); return tuple(p+B*(r*c*(1+.04*math.sin(19*v)))+N*(r*s_*wr))
        P.append(grid('sleeve',f,32,90,W,closedu=True,uv=2.2,keepuv=False))
        if cuff:
            c0,n0=Q[-1],ff[-1]
            for k in range(3): b=lathe('btn',[(0,0),(.0062,0),(.0062,.0025),(0,.003)],d['button'],14); M_=n0.to_track_quat('Z','Y').to_matrix().to_4x4(); b.data.transform(Matrix.Translation(c0+n0*.0125+Vector((0,-.012,.020+.019*k)))@M_); P.append(b)
    sleeve([(-.196,.272,.905),(-.234,.268,.888),(-.262,.246,.840),(-.268,.205,.775),(-.262,.150,.728),(-.252,.070,.706),(-.254,-.010,.703),(-.278,-.052,.690),(-.300,-.066,.640),(-.304,-.068,.585)],[.020,.046,.054,.053,.051,.049,.047,.046,.045,.044],
           [(-.7,0,.7),(-.8,-.1,.6),(-.9,-.3,.3),(-.5,-.6,.6),(-.2,-.4,.9),(-.05,-.05,1),(-.2,-.1,1),(-.8,-.3,.6),(-1,-.2,.15),(-1,-.2,0)],True)
    sleeve([(.196,.272,.905),(.234,.280,.888),(.262,.292,.835),(.270,.294,.740),(.264,.284,.620),(.262,.272,.500),(.266,.266,.400)],[.020,.046,.054,.052,.050,.048,.046],[(.7,0,.7),(.8,-.1,.6),(1,-.2,.2),(1,-.3,0),(1,-.3,0),(1,-.25,0),(1,-.2,0)],False)
    return P
def _f(o,m): return _finish2(o,m)
def _finish2(o,m):
    from lib import _finish
    return _finish(o,m,0,uv=2.2)

def coatstand(d,H=1.74):
    """a dark wooden stand: his hat on the top hook, his umbrella on a low one. Origin: on the floor, under the pole."""
    w=d['stand']; P=[lathe('pole',[(0,.05),(.020,.05),(.021,.10),(.0165,.30),(.0155,1.30),(.0180,1.46),(.0175,H-.03),(.026,H),(.024,H+.020),(.010,H+.034),(0,H+.036)],w,28)]
    for k in range(4):
        a=math.radians(45+90*k); c,s=math.cos(a),math.sin(a); R=lambda r,z:(r*c,r*s,z)
        P.append(soft('foot',[R(.014,.34),R(.040,.30),R(.075,.21),R(.130,.105),R(.200,.040),R(.255,.014),R(.285,.012)],[.009,.0110,.0125,.0125,.0120,.0115,.0110],w,12)); P.append(soft('hook',[R(.012,1.470),R(.050,1.475),R(.100,1.512),R(.128,1.575),R(.120,1.640),R(.136,1.680),R(.160,1.688)],[.0100,.0105,.0105,.0100,.0095,.0095,.0110],w,12))
        a2=a+math.radians(45); c2,s2=math.cos(a2),math.sin(a2); R2=lambda r,z:(r*c2,r*s2,z); P.append(soft('low',[R2(.012,1.330),R2(.050,1.318),R2(.086,1.328),R2(.098,1.362),R2(.096,1.384)],[.0090,.0090,.0090,.0085,.0100],w,10))
    a=math.radians(-90); hx,hy=.0,-.092                            # the umbrella hangs on the low hook that points to the room
    P.append(soft('crook',[(hx+.040,hy-.004,1.290),(hx+.046,hy-.004,1.325),(hx+.034,hy-.004,1.356),(hx+.0,hy-.004,1.366),(hx-.030,hy-.004,1.350),(hx-.036,hy-.004,1.310),(hx-.034,hy-.004,1.235)],[.0085]*7,d['cane'],12)); x0=hx-.034
    P.append(lathe('ferr',[(0,1.222),(.0105,1.222),(.0105,1.246),(0,1.246)],d['tip'],20)); place(P[-1],(x0,hy-.004,0))
    def um(u,v): z=1.225-.66*v; r=.012+.030*math.sin(min(1,v*1.7)*math.pi/2)*(1-v)**.62; a=2*math.pi*u; r*=1+.20*math.cos(8*(a+2.4*v))*(.3+.7*(1-v)); return (x0+r*math.cos(a),hy-.004+r*math.sin(a),z)
    P.append(grid('cloth',um,64,36,d['cloth'],closedu=True,keepuv=False)); P.append(tube('point',[(x0,hy-.004,.585),(x0,hy-.004,.500)],[.0060,.0035],d['tip'],12))
    HAT=[tuple(q) for q in cr([(0,.104),(.030,.106),(.056,.105),(.074,.098),(.083,.078),(.088,.040),(.090,.006),(.095,.000),(.112,-.003),(.128,.004),(.134,.013),(.131,.016)],5)]
    # the hat: a small brim that turns up, a dent along the top
    def hat(u,v):
        a=2*math.pi*u; c,s=math.cos(a),math.sin(a)
        prof=[(0,.104),(.052,.106),(.074,.098),(.083,.078),(.088,.040),(.090,.004),(.092,.000),(.112,-.004),(.128,.004),(.133,.013),(.131,.015)]; prof=HAT; k=v*(len(prof)-1); i=min(int(k),len(prof)-2); q=k-i; r=prof[i][0]*(1-q)+prof[i+1][0]*q; z=prof[i][1]*(1-q)+prof[i+1][1]*q
        x,y=r*.90*c,r*1.12*s; top=max(0,(z-.045)/.06); z-=.030*top*math.exp(-(x/.026)**2)*(1-.5*max(0,y/.10)); x*=1-.16*top*max(0,-s)*(abs(y)/.10); return (x,y,z)
    h=grid('hat',hat,72,60,d['felt'],closedu=True,keepuv=False); b=lathe('band',[(.0895,.004),(.0890,.030)],d['band'],64,scale=(.905,1.125)); a=math.radians(-45); T=Matrix.Translation((.108*math.cos(a),.108*math.sin(a),1.690))@Matrix.Rotation(math.radians(-52),4,'Z')@Matrix.Rotation(math.radians(24),4,'X')
    for o in(h,b): o.data.transform(T)
    P+=[h,b]; return join('prop_coat_stand',P)

def glasses(d):
    """his round wire glasses, folded, lying on their arms"""
    w=d['wire']; z=.0085; P=[]
    for s in(-1,1):
        c=(s*.0335,0); P.append(tube('ring',[(c[0]+.0235*math.cos(a),.0225*math.sin(a),z) for a in np.linspace(0,2*math.pi,49)[:-1]],.0013,w,8,closed=True)); P.append(prism('lens',[(c[0]+.0228*math.cos(a),.0218*math.sin(a)) for a in np.linspace(0,2*math.pi,41)[:-1]],.0008,d['lens'],'z',center=(0,0,z)))
        P.append(tube('hinge',[(s*.0570,.004,z),(s*.0645,.005,z),(s*.0660,.005,z-.004)],.0012,w,8)); y=.012 if s>0 else .004
        P.append(soft('arm',[(s*.0660,.005,z-.004),(s*.040,y,.0032 if s>0 else .0018),(-s*.030,y+.002,.0032 if s>0 else .0018),(-s*.052,y-.004,.0030 if s>0 else .0018),(-s*.062,y-.018,.0030 if s>0 else .0018),(-s*.063,y-.028,.0030 if s>0 else .0018)],.0011,w,8))
    P.append(soft('bridge',[(-.0105,.006,z),(-.005,.0105,z+.001),(.005,.0105,z+.001),(.0105,.006,z)],.0013,w,8)); return join('prop_round_glasses',P)

def wallclock(d,r=.150):
    """a plain round office clock. The hands are parts of their own, so the game can turn them. They point to 12. Origin: the middle of the back."""
    m=mat('ClockCase',color='#12161B',rough=.45); f=mat('ClockFace',color='#B9C1C4',rough=.75,spec=.2); k=mat('ClockInk',color='#11151A',rough=.7,spec=.2); red=mat('ClockSecond',color='#8C1216',rough=.6)
    turn=lambda o:(o.data.transform(Matrix.Rotation(math.pi/2,4,'X')),o)[1]                         # from lying on a table to hanging on a wall that looks to -Y
    P=[turn(lathe('case',[(0,0),(r-.004,0),(r,.004),(r,.036),(r-.004,.040),(r-.010,.040),(r-.013,.034),(r-.013,.027)],m,96)),turn(lathe('face',[(r-.012,.028),(0,.028)],f,96))]
    for h in range(12):
        big=h%3==0; o=box('mark',(.0075 if big else .0045,.0008,.026 if big else .016),(0,-.0288,r-.030 if big else r-.025),k,0,1); o.data.transform(Matrix.Rotation(-math.pi/6*h,4,'Y')); P.append(o)
    case=join('prop_office_clock',P); H=[]
    for n,l,w,b,y,mm in(('HourHand',.070,.0085,.016,-.0305,k),('MinuteHand',.108,.0060,.020,-.0325,k),('SecondHand',.112,.0022,.030,-.0345,red)):
        q=[box('h',(w,.0014,l+b),(0,y,(l-b)/2),mm,.0004,1),turn(lathe('hub',[(0,0),(w*.95+.002,0),(w*.95+.002,.0016),(0,.0018)],mm,20))]; q[1].data.transform(Matrix.Translation((0,y+.0008,0))); H.append(join(n,q))
    return [case]+H

def paperballs(d):
    """four crumpled sheets, as they lie on top of a full waste paper bin. Origin: the middle, at the height of the rim"""
    m=mat('BallPaper',color='#C9CDCB',rough=.92,spec=.2); P=[]; rg=np.random.default_rng(12)
    for i,(x,y,z,r) in enumerate([(-.052,-.028,-.022,.047),(.046,-.044,-.028,.043),(.012,.052,-.024,.046),(.004,-.004,.026,.041)]):
        bm=bmesh.new(); bmesh.ops.create_icosphere(bm,subdivisions=3,radius=1); me=bpy.data.meshes.new('ball'); bm.to_mesh(me); bm.free(); o=bpy.data.objects.new('ball',me); bpy.context.scene.collection.objects.link(o); me.materials.append(m); D=[(Vector(v).normalized(),h) for v,h in zip(rg.normal(size=(26,3)),rg.uniform(.80,1.0,26))]
        for v in o.data.vertices:
            n=v.co.normalized(); c=min(h/max(.05,n.dot(q)) for q,h in D if n.dot(q)>.05); v.co=n*min(1.12,c)*r*(1+.05*math.sin(9*n.x+i)*math.sin(11*n.y))     # flat faces and sharp folds, as in crumpled paper
        for f_ in o.data.polygons: f_.use_smooth=False
        o.data.transform(Matrix.Translation((x,y,z))@Matrix.Rotation(1.3*i,4,(.4,.7,.6))); P.append(o)
    return join('prop_paper_balls',P)

def pencil(d,L=.150):
    r=.0037; hexa=[(r*math.cos(a),r*math.sin(a)) for a in np.linspace(0,2*math.pi,7)[:-1]]; o=prism('body',hexa,L-.022,d['ppaint'],'x',.0004,1,center=(0,0,r)); P=[o]
    for name,prof,m in(('wood',[(.0036,0),(.0013,.014)],'pwood'),('lead',[(.0013,.014),(.0002,.021)],'lead'),('end',[(0,-(L-.022)),(.0034,-(L-.022))],'pwood')): c=lathe(name,prof,d[m],12); c.data.transform(Matrix.Translation(((L-.022)/2,0,r))@Matrix.Rotation(math.pi/2,4,'Y')); P.append(c)
    return join('prop_pencil_red',P)

L={'deepshade':deepshade,'armchair':armchair,'coatstand':coatstand,'glasses':glasses,'pencil':pencil,'wallclock':wallclock,'paperballs':paperballs}

# ---------- the letters on the glass ----------
# Every letter is drawn here with a few strokes on a box of 6 x 10. No font is used.
def arc(cx,cy,rx,ry,a0,a1,n=18): return [(cx+rx*math.cos(math.radians(a)),cy+ry*math.sin(math.radians(a))) for a in np.linspace(a0,a1,n)]
G={ # y up. (width, strokes)
 '3':(5.2,[arc(2.5,7.6,2.1,1.9,150,-90)+arc(2.5,2.9,2.4,2.6,90,-150)]),'0':(5.4,[arc(2.7,7.0,2.2,2.6,0,180)+arc(2.7,3.0,2.2,2.6,180,360)+[(4.9,7.0)]]),'4':(5.6,[[(4.0,.3),(4.0,9.6),(.5,3.1),(5.4,3.1)]]),
 'C':(5.4,[arc(2.8,7.0,2.3,2.6,20,180)+arc(2.8,3.0,2.3,2.6,180,340)]),'I':(1.6,[[(.8,.3),(.8,9.7)]]),'T':(5.0,[[(.3,9.4),(4.7,9.4)],[(2.5,9.4),(2.5,.3)]]),'Y':(5.2,[[(.3,9.7),(2.6,5.0),(4.9,9.7)],[(2.6,5.0),(2.6,.3)]]),
 'P':(5.0,[[(.7,.3),(.7,9.4),(2.4,9.4)]+arc(2.4,6.9,2.2,2.5,90,-90)+[(.7,4.4)]]),'A':(5.6,[[(.4,.3),(2.8,9.7),(5.2,.3)],[(1.3,3.3),(4.3,3.3)]]),'E':(4.6,[[(4.3,9.4),(.7,9.4),(.7,.6),(4.3,.6)],[(.7,5.1),(3.8,5.1)]]),'R':(5.3,[[(.7,.3),(.7,9.4),(2.4,9.4)]+arc(2.4,7.1,2.2,2.3,90,-90)+[(.7,4.8)],[(2.6,4.8),(4.9,.3)]]),
 'S':(5.0,[arc(2.5,7.4,2.0,2.1,25,250)+arc(2.5,2.7,2.1,2.3,80,-155)]),'V':(5.4,[[(.3,9.7),(2.7,.4),(5.1,9.7)]]),'.':(1.8,[[(.9,.55),(.9,.75)]]),'L':(4.5,[[(.7,9.7),(.7,.6),(4.3,.6)]]),'N':(5.6,[[(.7,.3),(.7,9.5),(4.9,.5),(4.9,9.7)]]),'D':(5.4,[[(.7,.6),(.7,9.4),(2.3,9.4)]+arc(2.3,7.0,2.6,2.4,90,0)+arc(2.3,3.0,2.6,2.4,0,-90)+[(.7,.6)]]),
 'H':(5.6,[[(.7,.3),(.7,9.7)],[(4.9,.3),(4.9,9.7)],[(.7,5.1),(4.9,5.1)]]),'O':(5.6,[arc(2.8,7.0,2.3,2.6,0,180)+arc(2.8,3.0,2.3,2.6,180,360)+[(5.1,7.0)]]),'M':(6.8,[[(.7,.3),(.7,9.6),(3.4,3.0),(6.1,9.6),(6.1,.3)]]),' ':(3.0,[])}
def letters(path,W=1024,H=900,SS=2):
    """gold leaf with a dark edge. The last line is blacked out. Reads the right way round from the corridor."""
    A=Image.new('L',(W*SS,H*SS),0); D=ImageDraw.Draw(A)
    def line(txt,cy,h,wt,sp):
        k=h/10; tot=sum(G[c][0] for c in txt)*k+sp*(len(txt)-1); x=(W-tot)/2; y0=cy+h/2
        for c in txt:
            w,st=G[c]
            for s in st:
                p=[((x+a*k)*SS,(y0-b*k)*SS) for a,b in s]; D.line(p,fill=255,width=int(wt*SS),joint='curve')
                for q in p: r=wt*SS/2; D.ellipse((q[0]-r,q[1]-r,q[0]+r,q[1]+r),fill=255)
            x+=w*k+sp
        return tot
    line('304',150,216,33,34); D.rectangle((W*.37*SS,296*SS,W*.63*SS,302*SS),fill=255); line('CITY PAPERS',388,96,15,15); w=line('V. LINDHOLM',548,96,15,15)
    a=np.asarray(A.resize((W,H),Image.LANCZOS),float)/255; r=np.random.default_rng(7)
    big=np.asarray(Image.fromarray((r.random((60,68))*255).astype(np.uint8)).resize((W,H),Image.BICUBIC),float)/255; fine=np.asarray(Image.fromarray((r.random((450,512))*255).astype(np.uint8)).resize((W,H),Image.BICUBIC),float)/255
    worn=np.clip((big*.6+fine*.4-.13)/.10,0,1)                       # old leaf: a few small bare places
    edge=np.asarray(Image.fromarray((a*255).astype(np.uint8)).filter(ImageFilter.MaxFilter(9)).filter(ImageFilter.GaussianBlur(.8)),float)/255
    gold=np.array([196,152,74])/255*(.78+.34*big[...,None]); dark=np.array([10,13,17])/255; al=np.maximum(a*worn,edge*.80); rgb=dark*(1-(a*worn)[...,None])+gold*(a*worn)[...,None]
    B=Image.new('L',(W*SS,H*SS),0); b=ImageDraw.Draw(B); x0,x1=(W-w)/2-22,(W+w)/2+10; top=[(x0+(x1-x0)*t,652+4*math.sin(7*t)+3*math.sin(17*t+1)) for t in np.linspace(0,1,60)]; low=[(x0+6+(x1-x0)*t,768+4*math.sin(6*t+2)+3*math.sin(15*t)) for t in np.linspace(0,1,60)]
    b.polygon([(p[0]*SS,p[1]*SS) for p in top+low[::-1]],fill=255); bk=np.asarray(B.resize((W,H),Image.LANCZOS),float)/255
    rgb=rgb*(1-bk[...,None])+np.array([3,4,5])/255*bk[...,None]; al=np.maximum(al,bk); Image.fromarray((np.dstack([rgb,al])*255+.5).astype(np.uint8),'RGBA').save(path); print('OK',path)

if __name__=='__main__':
    for n,f in L.items():
        if only and n not in only: continue
        reset(); r=f(M()); r=r[0] if isinstance(r,list) else r; fn=r.name+'.glb'
        bpy.ops.export_scene.gltf(filepath=f'{OUT}/{fn}',export_format='GLB',export_yup=True,export_apply=True,export_tangents=False,export_image_format='AUTO',export_animations=False)
        print('OK',fn,dict(tris=tris(r),size=[round(x,3) for x in r.dimensions],kb=os.path.getsize(f'{OUT}/{fn}')//1024),flush=True)
    if not only or 'letters' in only: letters(f'{OUT}/glass_letters_304.png')
