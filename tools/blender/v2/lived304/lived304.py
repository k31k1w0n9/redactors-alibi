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

def armchair(d,leather=None):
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
    P.append(board(.785,.900,.011,'top')); P.append(board(.560,.615,.009,'low'))
    if leather is None: P+=jacket(d); return join('prop_arm_chair_jacket',P)
    pad=board(.640,.880,.026,'backpad'); pad.data.materials[0]=leather; P.append(pad); P[1].data.materials[0]=leather; return join('prop_arm_chair_leather',P)   # the same chair for a better paid room: leather on seat and back, no jacket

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
    def collar(u,v):                                               # a folded band round the neck: it stands up a little, turns over and lies on the shoulders
        a=math.pi*u; c,s_=math.cos(a),math.sin(a); m=v*4; i=min(int(m),3); w=m-i
        ry=.050; nx,ny=.062*c,.262+.036-.012+ry*(s_**1.0)-.030; zt=.928+.006*s_                                                              # the neck, seen from above: open to the front
        out=Vector((c*1.0,.55*s_+.0001,0)).normalized(); drop=.030+.006*s_
        k=[(.000,.000),(.003,.026),(.010,.032),(.024,.022),(.046,-.004)]; o_,h=[k[i][q]*(1-w)+k[i+1][q]*w for q in range(2)]
        front=max(0,1-2.2*s_); y=ny+out.y*o_-front*.020; z=zt+h*(1-.25*front)-front*.012
        lowx=abs(nx)+abs(out.x)*o_; q_=(y-rail(lowx)[0]); zmin=lie(lowx,max(-.09,min(.12,(q_ if abs(q_)<R else math.copysign(R*1.57+(abs(q_)-R)*2,q_)))),.013)[1]
        return (-(nx+out.x*o_),y,max(z,zmin) if v<.99 else max(z,zmin))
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

def computer(d):
    """a small, dull office computer of the 1980s on a steel typing table. It is switched off. The screen looks to -Y. No brand."""
    b=mat('OldPlastic',tex=texset('oldplastic','#7F837A',.03,.62,.05,bump=.05,seed=71,mottle=1.8),nstr=.3); dk=mat('DarkPlastic',color='#2C2F31',rough=.55); gap=mat('GapBlack',color='#07090B',rough=.9); glass=mat('DeadScreen',color='#0B1012',rough=.42,spec=.35); st=mat('TableSteel',color='#39434C',rough=.5,metal=.2); top=mat('TableTop',color='#4A555E',rough=.55); key=mat('KeyCap',color='#9A9D95',rough=.65); lamp=mat('DeadLamp',color='#2A1210',rough=.4)
    P=[]; T=.660
    P.append(prism('top',rrect(.62,.50,.022,6),.026,top,'z',.004,2,center=(0,0,T-.013)))                                                          # the table
    for x in(-.278,.278):
        for y in(-.215,.215): P.append(box('leg',(.024,.024,T-.026),(x,y,(T-.026)/2),st,.003,1))
        P.append(box('rail',(.018,.43,.028),(x,0,T-.045),st,.002,1)); P.append(box('foot',(.018,.43,.018),(x,0,.10),st,.002,1))
    P.append(box('back',(.55,.012,.16),(0,.215,T-.11),st,.002,1))
    z=T; W,D,H=.400,.330,.105; y0=.055                                                                                                          # the flat case with two slots
    P.append(box('case',(W,D,H),(0,y0,z+.008+H/2),b,.008,3,uv=3)); f=y0-D/2
    for x in(-.15,.15): P.append(box('shoe',(.05,.25,.010),(x,y0,z+.005),dk,0,1))
    P.append(box('face',(W-.030,.004,H-.028),(0,f-.001,z+.008+H/2),dk,.002,1))
    for k in(0,1):
        c=z+.008+H/2+(.021 if k else -.021); P.append(box('drive',(.150,.008,.036),(.095,f-.004,c),b,.002,1)); P.append(box('slot',(.132,.004,.005),(.095,f-.0085,c+.005),gap,0,1)); P.append(box('lever',(.030,.010,.010),(.095,f-.010,c+.001),dk,.002,1))
    P.append(box('switch',(.022,.010,.030),(-.160,f-.006,z+.008+H/2),b,.003,1)); P.append(box('led',(.006,.004,.006),(-.125,f-.004,z+.030),lamp,.001,1))
    for k in range(6): P.append(box('vent',(.003,.004,.052),(-.090+.012*k,f-.0035,z+.008+H/2),gap,0,1))
    zb=z+.008+H; P.append(lathe('swivel',[(0,0),(.085,0),(.085,.012),(.060,.022),(.060,.030),(0,.030)],dk,48)); place(P[-1],(0,y0+.01,zb)); z1=zb+.028          # the screen
    fw,fh=.330,.275; ym=f+.020
    def ring(w,h,y,r,zc): return [(px,y,pz+zc) for px,pz in rrect(w,h,r,6)]
    zc=z1+fh/2; secs=[ring(fw,fh,ym,.018,zc),ring(fw,fh,ym+.055,.018,zc),ring(fw-.030,fh-.030,ym+.095,.026,zc-.004),ring(fw-.120,fh-.110,ym+.265,.040,zc-.020),ring(fw-.150,fh-.140,ym+.275,.036,zc-.020)]
    n=len(secs[0]); V=[v for r_ in secs for v in r_]; F=[(i*n+j,i*n+(j+1)%n,(i+1)*n+(j+1)%n,(i+1)*n+j) for i in range(len(secs)-1) for j in range(n)]+[tuple(range((len(secs)-1)*n,len(secs)*n))]
    o=new('tube',V,F); bm=bmesh.new(); bm.from_mesh(o.data); bmesh.ops.recalc_face_normals(bm,faces=bm.faces); bm.to_mesh(o.data); bm.free(); P.append(_finish2(o,b))
    sw,sh=.240,.185; zs=zc+.014; A=ring(fw,fh,ym,.018,zc); B=ring(sw+.022,sh+.022,ym-.003,.022,zs); C=ring(sw,sh,ym+.016,.020,zs); V=A+B+C; F=[(i*n+j,(i+1)*n+j,(i+1)*n+(j+1)%n,i*n+(j+1)%n) for i in range(2) for j in range(n)]
    o=new('bezel',V,F); bm=bmesh.new(); bm.from_mesh(o.data); bmesh.ops.recalc_face_normals(bm,faces=bm.faces); bm.to_mesh(o.data); bm.free(); P.append(_finish2(o,b))
    def tube_(u,v): x,zz=(u-.5)*2,(v-.5)*2; return (x*(sw/2+.002),ym+.020-.013*(1-.5*x*x-.5*zz*zz),zs+zz*(sh/2+.002))
    P.append(grid('screen',tube_,24,20,glass,keepuv=False))
    for k in(0,1): q=lathe('knob',[(0,0),(.007,0),(.0065,.008),(0,.008)],dk,20); q.data.transform(Matrix.Translation((.110-.026*k,ym-.0005,z1+.017))@Matrix.Rotation(math.pi/2,4,'X')); P.append(q)
    kb=[prism('kb',[(-.082,0),(.082,0),(.082,.034),(-.082,.016)],.395,b,'x',.004,2,center=(0,-.176,T))]                                          # the keyboard: low in front
    for r_ in range(5):
        for c_ in range(15):
            if r_==0 and 3<c_<10: continue
            y=-.232+.0235*r_; zt=T+.018+(y+.258)*.1098+.004; kb.append(box('k',(.0195,.0190,.009),(-.158+.0226*c_,y,zt),key if (c_ not in(0,14)) else dk,.0015,1))
    kb.append(box('space',(.130,.0190,.009),(-.158+.0226*6.5,-.232,T+.018+.026*.1098+.004),key,.0015,1)); P+=kb
    P.append(prism('modem',rrect(.105,.150,.008,5),.030,dk,'z',.003,2,center=(-.246,.105,T+.016)))                                               # the small box that calls through the phone
    for k in range(4): P.append(box('ml',(.004,.003,.003),(-.264+.012*k,.0295,T+.018),lamp,0,1))
    return join('prop_old_computer',P)

def fax(d):
    """a fax machine of the 1980s, silent. The keys look to -Y. No brand"""
    b=mat('FaxPlastic',color='#757B79',rough=.62); dk=mat('FaxDark',color='#23282C',rough=.5); key=mat('FaxKey',color='#A2A7A3',rough=.6); gap=mat('GapBlack',color='#07090B',rough=.9); pap=mat('FaxPaper',color='#B9BFBF',rough=.9,double=True)
    side=[(-.150,0),(.150,0),(.150,.105),(.030,.112),(-.110,.062),(-.150,.050)]; P=[prism('body',side,.360,b,'x',.007,3,center=(0,0,0))]
    ang=math.atan2(.050,.140)
    def on(x,t,h=0): return (x,-.110+.140*t-math.sin(ang)*h,.062+.050*t+math.cos(ang)*h)                                                         # a place on the slope
    def put(n,size,x,t,m,h=0,bev=.0012): o=box(n,size,(0,0,0),m,bev,1); o.data.transform(Matrix.Translation(on(x,t,h))@Matrix.Rotation(ang,4,'X')); P.append(o)
    put('panel',(.215,.112,.003),.058,.48,dk,.001)
    for r_ in range(4):
        for c_ in range(3): put('key',(.017,.013,.006),.015+.024*c_,.18+.165*r_,key,.005)
    for r_ in range(3): put('fn',(.030,.012,.006),.112,.20+.17*r_,key if r_ else mat('FaxStart',color='#7A1A18',rough=.6),.005)
    put('win',(.070,.018,.003),.112,.80,gap,.003)
    P.append(box('cradle',(.074,.215,.030),(-.135,.012,.112),dk,.006,2)); q=[(-.135,-.090,.140),(-.135,-.070,.158),(-.135,.012,.166),(-.135,.094,.158),(-.135,.114,.140)]                      # the handset on its left side
    P.append(tube('hand',[tuple(v) for v in cr(q,6)],.0165,b,16)); 
    for y in(-.092,.116): o=lathe('cup',[(0,0),(.027,0),(.029,.012),(.024,.030),(0,.032)],b,28); place(o,(-.135,y,.124)); P.append(o)
    P.append(tube('cord',[tuple(v) for v in cr([(-.150,-.108,.130),(-.186,-.120,.060),(-.196,-.060,.010),(-.190,.060,.006),(-.180,.110,.030)],8)],.0040,dk,8))
    P.append(box('slot',(.225,.006,.004),(.050,.034,.1135),gap,0,1)); P.append(box('lid',(.235,.090,.012),(.050,.098,.114),b,.003,2))
    def sheet(u,v): return (.050+(u-.5)*.200,.118+.050*v+.030*v*v,.120+.150*v)                                                                  # an empty sheet waits at the back
    P.append(grid('sheet',sheet,6,14,pap,keepuv=False)); P.append(box('rest',(.180,.004,.120),(.050,.158,.165),dk,.001,1)); P[-1].data.transform(Matrix.Translation((.050,.158,.165))@Matrix.Rotation(-.42,4,'X')@Matrix.Translation((-.050,-.158,-.165)))
    return join('prop_fax_machine',P)

def tray(d):
    """a letter tray of dark steel, two shelves, some papers in the lower one"""
    m=mat('TraySteel',color='#1B2229',rough=.45,metal=.2,double=True); pap=mat('TrayPaper',color='#C2C8C8',rough=.92); man=mat('TrayManila',color='#8D7350',rough=.85); P=[]; W,D=.265,.345
    for z in(.006,.086):
        P.append(prism('shelf',rrect(W,D,.012,5),.003,m,'z',0,1,center=(0,0,z)))
        for s_ in(-1,1): P.append(box('side',(.003,D-.02,.034),(s_*(W/2-.0015),0,z+.017),m,0,1))
        P.append(box('rear',(W-.02,.003,.034),(0,D/2-.0015,z+.017),m,0,1))
    for sx in(-1,1):
        for sy in(-1,1): P.append(tube('post',[(sx*(W/2-.004),sy*(D/2-.030),0),(sx*(W/2-.004),sy*(D/2-.030),.092)],.0040,m,10))
    rg=np.random.default_rng(4)
    for k in range(7): o=box('page',(.212,.297,.0022),(0,0,0),pap if k not in(4,8) else man,0,1); o.data.transform(Matrix.Translation((rg.uniform(-.006,.006)+(.004 if k==8 else 0),rg.uniform(-.008,.004)-.004,(.010+.0026*k) if k<7 else (.090+.0026*(k-7))))@Matrix.Rotation(rg.uniform(-.03,.03),4,'Z')); P.append(o)
    return join('prop_letter_tray',P)

def hole(name,W,H,t,holes,m,bevel):
    """a flat board with rectangular openings (x0,x1,z0,z1), made of strips that touch (as for door 303)"""
    from lib import _finish
    xs=sorted({0,W,*[v for h in holes for v in h[:2]]}); zs=sorted({0,H,*[v for h in holes for v in h[2:]]}); v={}; V=[]; F=[]
    def vi(x,y,z):
        k=(round(x,5),y,round(z,5))
        if k not in v: v[k]=len(V); V.append(k)
        return v[k]
    solid=lambda i,j: 0<=i<len(xs)-1 and 0<=j<len(zs)-1 and not any(h[0]<=(xs[i]+xs[i+1])/2<=h[1] and h[2]<=(zs[j]+zs[j+1])/2<=h[3] for h in holes)
    a,b=-t/2,t/2
    for i in range(len(xs)-1):
        for j in range(len(zs)-1):
            if not solid(i,j): continue
            x0,x1,z0,z1=xs[i],xs[i+1],zs[j],zs[j+1]
            F.append((vi(x0,a,z0),vi(x1,a,z0),vi(x1,a,z1),vi(x0,a,z1))); F.append((vi(x0,b,z0),vi(x0,b,z1),vi(x1,b,z1),vi(x1,b,z0)))
            if not solid(i-1,j): F.append((vi(x0,a,z0),vi(x0,a,z1),vi(x0,b,z1),vi(x0,b,z0)))
            if not solid(i+1,j): F.append((vi(x1,a,z0),vi(x1,b,z0),vi(x1,b,z1),vi(x1,a,z1)))
            if not solid(i,j-1): F.append((vi(x0,a,z0),vi(x0,b,z0),vi(x1,b,z0),vi(x1,a,z0)))
            if not solid(i,j+1): F.append((vi(x0,a,z1),vi(x1,a,z1),vi(x1,b,z1),vi(x0,b,z1)))
    o=new(name,V,F); bm=bmesh.new(); bm.from_mesh(o.data); bmesh.ops.dissolve_limit(bm,angle_limit=.01,verts=bm.verts,edges=bm.edges); bmesh.ops.triangulate(bm,faces=[f for f in bm.faces if len(f.verts)>4]); bm.to_mesh(o.data); bm.free(); return _finish(o,m,bevel,2,uv=1.0)

def door304(d,marks=True):
    """the door of Office 304: the same kind of City Hall door as 303, older. Ribbed glass goes into its top half (made in the game). The hall is at -Y.
    The lock plate at the hall side has a fresh key scratch and a drop of yellow oil (clue: Door lock). Leaf: origin at the hinge, it opens to +Y.
    marks=False: the same door without the scratch and the oil, for the other rooms of the house (prop_door_hall)."""
    paint=mat('Door304Paint',tex=texset('door304_paint','#3E4F5D',.07,.46,.07,bump=.12,seed=15,mottle=1.5),nstr=.5); frame=mat('Door304Frame',tex=texset('door304_frame','#2F3D49',.05,.48,.05,bump=.10,seed=19),nstr=.5)
    brass=mat('Door304Brass',tex=texset('door304_brass','#7F7050',.07,.42,.08,metal=1,grain=(1,12),bump=.10,seed=22,mottle=1.6),nstr=.35); steel=mat('Door304Kick',tex=texset('door304_kick','#59636A',.07,.44,.08,metal=1,grain=(1,14),bump=.12,seed=23,mottle=1.8),nstr=.35)
    dark=mat('Door304Dark',color='#0A0E12',rough=.6); fresh=mat('FreshScratch',color='#F2E6BE',rough=.55,metal=.15); oil=mat('YellowOil',color='#B8860F',rough=.10,spec=.7)
    W,H,T=.92,2.09,.046; G=(.13,.79,.98,1.92); Q=(.13,.79,.33,.84); P=[]
    for s_ in(-1,1): P.append(box('p',(.075,.17,H+.09),(s_*(W/2+.0405),.03,(H+.09)/2),frame,.004,2)); P.append(box('s',(.016,.028,H),(s_*(W/2-.004),.034,H/2),frame,.002,1))
    P+=[box('p',(W+.004,.17,.085),(0,.03,H+.046),frame,.004,2),box('s',(W,.028,.016),(0,.034,H-.005),frame,.002,1),box('t',(W,.16,.012),(0,.03,.006),steel,.003,1)]
    fr=join('DoorFrame304',P)
    P=[hole('l',W-.008,H-.018,T,[G,Q],paint,.0025)]
    for (x0,x1,z0,z1),dp in((G,.012),(Q,.010)):
        for s_ in(-1,1):
            y=s_*(T/2-.002); P+=[box('m',(x1-x0+.03,dp,.022),((x0+x1)/2,y,z0),paint,.004,2),box('m',(x1-x0+.03,dp,.022),((x0+x1)/2,y,z1),paint,.004,2),box('m',(.022,dp,z1-z0),(x0,y,(z0+z1)/2),paint,.004,2),box('m',(.022,dp,z1-z0),(x1,y,(z0+z1)/2),paint,.004,2)]
    lx=W-.070; P+=[box('m',(Q[1]-Q[0]+.01,.016,Q[3]-Q[2]+.01),((Q[0]+Q[1])/2,0,(Q[2]+Q[3])/2),paint,.001,1),box('k',(W-.09,.0025,.20),(W/2-.004,-T/2-.001,.125),steel,.001,1),box('e',(.052,.007,.235),(lx,-T/2-.0035,1.045),brass,.003,2),box('e',(.052,.007,.235),(lx,T/2+.0035,1.045),brass,.003,2)]
    f=-T/2-.0072
    for sd,ff in((-1,f),(1,-f)):
        P.append(box('kh',(.007,.001,.020),(lx,ff,.973),dark,0,1)); q=lathe('kc',[(0,0),(.0058,0),(.0058,.0010),(0,.0010)],dark,20); q.data.transform(Matrix.Translation((lx,ff+(.0005 if sd<0 else -.0005),.987))@Matrix.Rotation(math.pi/2,4,'X')); P.append(q)
    if marks:
      for pts,r in(([(.004,.984),(.013,.991),(.021,1.004)],.0012),([(.005,.979),(.012,.983),(.017,.990)],.0008)): P.append(tube('scr',[(lx+a,f-.0002,b) for a,b in pts],r,fresh,6))                 # the fresh scratch
      P.append(sphere('oil',.0062,(lx-.002,f+.0004,.955),oil,18,12,(1.15,.34,1.0))); P.append(tube('run',[(lx-.002,f,.955),(lx-.0024,f,.944),(lx-.0020,f,.935)],[.0034,.0019,.0026],oil,10)); P.append(sphere('oil2',.0030,(lx-.002,f+.0002,.9335),oil,14,10,(1,.5,1.2)))
    for z in(.25,1.05,1.85): q=lathe('h',[(0,-.05),(.008,-.05),(.008,.05),(0,.05)],brass,20); place(q,(-.004,T/2+.004,z)); P.append(q)
    leaf=join('DoorLeaf304',P); leaf.data.transform(Matrix.Translation((.004,-T/2,.010))); leaf.location=(-W/2,.098,0); hs=[]
    for s_ in(-1,1):
        r=lathe('r',[(0,0),(.0165,0),(.0165,.004),(.0115,.007),(.0095,.020),(.0095,.044),(0,.044)],brass,28); r.data.transform(Matrix.Translation((0,s_*(T/2+.006),0))@Matrix.Rotation(-s_*math.pi/2,4,'X')); hs.append(r); y=s_*(T/2+.044)
        hs.append(tube('g',[(.004,y,0),(-.012,y,0),(-.04,y,-.001),(-.085,y,-.004),(-.112,y,-.003),(-.122,y,0)],[.0092,.0095,.0088,.0082,.0076,.0060],brass,14))
    h=join('DoorHandle304',hs); h.parent=leaf; h.location=(W-.066,-T/2,1.095); return (fr,leaf,h)

def ribbon(name,pts,wide,m,w=.0095):
    """a flat tape along points. wide(i) = the direction across it"""
    V=[]; F=[]
    for i,p in enumerate(pts): a=Vector(wide(i)).normalized()*w/2; V+=[tuple(Vector(p)-a),tuple(Vector(p)+a)]
    F=[(2*i,2*i+2,2*i+3,2*i+1) for i in range(len(pts)-1)]; return _finish2(new(name,V,F),m)

def tied(P,w,l,h,at,turn,seed,cover,paper,tape):
    """papers between two thin covers, tied both ways with flat red tape"""
    rg=np.random.default_rng(seed); Q=[]; n=max(5,int(h/.0052)); t=(h-.004)/n; ox=oy=0
    def leafs(z,th,m,ex,ang): o=box('s',(w+ex,l+ex,th),(0,0,0),m,0,1); o.data.transform(Matrix.Translation((ox,oy,z))@Matrix.Rotation(ang,4,'Z')); Q.append(o)
    leafs(.001,.002,cover,.006,0)
    for i in range(n): ox=.6*ox+rg.normal(0,.0016); oy=.6*oy+rg.normal(0,.0016); leafs(.002+t*(i+.5),t*(.82 if i%3 else .97),paper,float(rg.normal(0,.0010)),float(rg.normal(0,.008)))
    ox=oy=0; leafs(h-.001,.002,cover,.006,.006); e=.0012; a,b=w/2+.0052,l/2+.0052
    def loop(r,c,axis):
        q=[(-r+.02,-.0004),(-r,.001),(-r,h*.5),(-r+.0006,h-.0006),(-r+.010,h+e),(-r*.4,h+e*.7),(0,h+e*.6),(r*.4,h+e*.7),(r-.010,h+e),(r-.0006,h-.0006),(r,h*.5),(r,.001),(r-.02,-.0004)]
        return [((x,c,z) if axis=='x' else (c,x,z)) for x,z in q]
    Q.append(ribbon('tx',loop(a,.014,'x'),lambda i:(0,1,0),tape)); Q.append(ribbon('ty',loop(b,-.008,'y'),lambda i:(1,0,0),tape)); kx,ky,kz=-.008,.014,h+e
    Q.append(box('knot',(.013,.011,.004),(kx,ky,kz+.0016),tape,.0014,2))
    for s_,k in((1,1),(-1,.72)):                                                                                   # no bow: a plain knot with two ends
        q=cr([(kx,ky,kz+.0015),(kx+s_*.020*k,ky-.016*k,kz+.0034),(kx+s_*.034*k,ky-.040*k,kz+.0010),(kx+s_*.040*k,ky-.064*k,kz+.0012)],6); q=[Vector(v) for v in q]; Q.append(ribbon('end',q,lambda i,q=q:((q[min(i+1,len(q)-1)]-q[max(i-1,0)]).cross(Vector((0,0,1)))),tape,.0088))
    o=join('tied',Q); o.data.transform(Matrix.Translation(at)@Matrix.Rotation(math.radians(turn),4,'Z')); P.append(o)

def tapemats(): return mat('BundleCover',tex=texset('bundlecover','#7C7462',.06,.93,.03,bump=.12,seed=91,mottle=1.4),nstr=.4),mat('BundlePaper',color='#A39C89',rough=.93),mat('RedTape',color='#7B2422',rough=.85,double=True)
def tapedbundles(d):
    """two bundles of old papers, one on the other"""
    c,p,t=tapemats(); P=[]; tied(P,.235,.325,.050,(0,0,0),2,31,c,p,t); tied(P,.220,.315,.034,(.012,-.008,.0535),-9,32,c,p,t); return join('prop_taped_bundles',P)
def traybundle(d):
    """one thin bundle, for the letter tray"""
    c,p,t=tapemats(); P=[]; tied(P,.205,.292,.026,(0,0,0),1.5,33,c,p,t); return join('prop_taped_bundle_thin',P)

def books(d):
    """a short row of old office books, all one kind, dark and worn. Nothing is written on them. The spines look to -Y"""
    lea=[mat('BookLeather%d'%k,tex=texset('bookleather%d'%k,c,.10,.62,.08,bump=.22,seed=95+k,mottle=2.2),nstr=.6) for k,c in enumerate(('#33221D','#3B2A21','#2A2424'))]; lab=mat('BookLabel',color='#4A1A18',rough=.6); lab2=mat('BookLabelDark',color='#17181B',rough=.55); pg=mat('BookPages',color='#8E8671',rough=.95); P=[]; rg=np.random.default_rng(8); x=0
    for k in range(6):
        t=.046+rg.uniform(-.003,.005); h=.236+rg.uniform(-.001,.001); dp=.158; Q=[]; m=lea[(0,1,0,2,1,0)[k]]
        for s_ in(-1,1): Q.append(box('c',(.0032,dp,h),(s_*(t/2-.0016),0,h/2),m,.0012,2,uv=3))
        def spine(u,v): a=math.pi*u; return (-math.cos(a)*t/2,-dp/2-.0075*math.sin(a),v*h)
        g=grid('sp',spine,14,10,m,uv=3,keepuv=False); Q.append(g); Q.append(box('pg',(t-.0070,dp-.010,h-.008),(0,.001,h/2),pg,0,1))
        for z in(.16,.33,.50,.67,.84): Q.append(tube('band',[(-math.cos(a)*(t/2+.0004),-dp/2-.0085*math.sin(a),z*h) for a in np.linspace(.12,math.pi-.12,12)],.0017,m,6))
        for z,mm in((.755,lab),(.585,lab2)):
            def patch(u,v,z=z): a=.22+(math.pi-.44)*u; return (-math.cos(a)*(t/2+.0003),-dp/2-.0081*math.sin(a),(z-.062+.124*v)*h)
            Q.append(grid('lb',patch,10,4,mm,keepuv=False))
        o=join('book',Q); tilt=0
        if k==5: tilt=math.radians(-9.5)
        o.data.transform(Matrix.Translation((x+t/2+(.036 if k==5 else 0),rg.uniform(-.004,.004),.003 if k==5 else 0))@Matrix.Rotation(tilt,4,'Y')); P.append(o); x+=t+.0012
    o=join('prop_office_books',P); o.data.transform(Matrix.Translation((-x/2,0,0))); return o

def phonecable(d):
    """the cable from the small box beside the computer to the phone. Origin: the rear edge of the desk top"""
    c=mat('CableBlack',color='#15181C',rough=.6); g=lambda x,y,z:(x+.95,-(z+.25),y-.745)
    return soft('prop_phone_cable',[g(-.945,.690,-.288),g(-.950,.718,-.266),g(-.965,.7525,-.236),g(-1.045,.7485,-.165),g(-1.105,.7485,-.030),g(-1.085,.7485,.120),g(-1.030,.760,.222)],.0030,c,8,n=8)

def board(d,W=.90,H=.60):
    """a small notice board with three sheets. Their lines are only strokes: nothing on them can be read. It hangs on a wall and looks to -Y. Origin: the middle of the back"""
    fr=mat('BoardFrame',color='#1D242B',rough=.5); felt=mat('BoardFelt',tex=texset('boardfelt','#39434A',.06,.95,.02,bump=.2,seed=81,mottle=1.0),nstr=.5); pap=mat('NoticePaper',color='#B4BABA',rough=.92,double=True); yel=mat('NoticeOld',color='#9C9276',rough=.92,double=True); ink=mat('NoticeInk',color='#5E666B',rough=.9); pin=mat('NoticePin',color='#7C1417',rough=.4)
    P=[box('felt',(W-.03,.012,H-.03),(0,-.008,0),felt,0,1,uv=3)]
    for s_ in(-1,1): P.append(box('fv',(.022,.024,H),(s_*(W/2-.011),-.012,0),fr,.003,1)); P.append(box('fh',(W,.024,.022),(0,-.012,s_*(H/2-.011)),fr,.003,1))
    def notice(x,z,w,h,tilt,m,lines,seed):
        q=[]; g=grid('n',lambda u,v:((u-.5)*w,-.0165-.010*(1-v)**3*(.5+.5*math.sin(5*u+seed)),(v-.5)*h),10,14,m,keepuv=False); q.append(g); rg=np.random.default_rng(seed)
        for k in range(lines): l=w*rg.uniform(.45,.74); q.append(box('l',(l,.0006,.0026),(-w*.38+l/2,-.0178,h*.30-k*h*.075),ink,0,1))
        q.append(box('hd',(w*.42,.0006,.0070),(-w*.17,-.0178,h*.40),ink,0,1)); c=lathe('pin',[(0,0),(.0055,.001),(.0050,.006),(0,.008)],pin,14); c.data.transform(Matrix.Translation((0,-.0165,h*.455))@Matrix.Rotation(math.pi/2,4,'X')); q.append(c); o=join('notice',q); o.data.transform(Matrix.Translation((x,0,z))@Matrix.Rotation(tilt,4,'Y')); P.append(o)
    notice(-.245,.045,.210,.297,.03,pap,7,1); notice(.030,.020,.210,.297,-.02,yel,5,2); notice(.270,.100,.148,.105,.05,pap,0,3); return join('prop_notice_board',P)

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

L={'deepshade':deepshade,'armchair':armchair,'coatstand':coatstand,'glasses':glasses,'pencil':pencil,'wallclock':wallclock,'paperballs':paperballs,'computer':computer,'fax':fax,'tray':tray,'board':board,'door304':door304,'doorhall':lambda d: door304(d,False),'tapedbundles':tapedbundles,'traybundle':traybundle,'books':books,'phonecable':phonecable}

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
        reset(); r=f(M()); r=r[0] if isinstance(r,list) else r; fn={'door304':'prop_door_304.glb','doorhall':'prop_door_hall.glb'}.get(n) or r.name+'.glb'; r=r[1] if isinstance(r,tuple) else r
        bpy.ops.export_scene.gltf(filepath=f'{OUT}/{fn}',export_format='GLB',export_yup=True,export_apply=True,export_tangents=False,export_image_format='AUTO',export_animations=False)
        print('OK',fn,dict(tris=tris(r),size=[round(x,3) for x in r.dimensions],kb=os.path.getsize(f'{OUT}/{fn}')//1024),flush=True)
    if not only or 'letters' in only: letters(f'{OUT}/glass_letters_304.png')
