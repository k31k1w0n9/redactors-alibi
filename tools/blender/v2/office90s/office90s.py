"""Office 304 as in Keiki's picture of 26 December: an L-shaped desk with a grey office computer of the late 1990s, a black reel recorder,
a small bookcase, a framed certificate and a wire bin. Original models, CC0. Nothing on them can be read, and there is no brand.
Run: OUT=<folder> TEX=<folder> python office90s.py [names]. Units: metres, Z up, front faces -Y."""
import sys, os; sys.path.insert(0,os.path.join(os.path.dirname(os.path.abspath(__file__)),'..'))
from lib import *
from lib import _finish
import models as mo
from PIL import ImageDraw, ImageFilter
OUT=os.environ.get('OUT','/home/user/work/glb'); only=sys.argv[1:]
pi=math.pi

def M():
    d={}
    d['pc']=mat('PcPlastic',tex=texset('pcplastic_c','#7F8582',.035,.58,.05,bump=.05,seed=171,mottle=1.7,tintvar='#7A7A72'),nstr=.3)
    d['pc2']=mat('PcPlasticDark',tex=texset('pcplastic2_b','#636764',.03,.60,.05,bump=.05,seed=174,mottle=1.7),nstr=.3)
    d['key']=mat('PcKey',color='#8E918C',rough=.62,spec=.35); d['key2']=mat('PcKeyDark',color='#666A69',rough=.62,spec=.35)
    d['gap']=mat('PcGap',color='#0A0C0E',rough=.9,spec=.2); d['dark']=mat('PcDark',color='#1E2124',rough=.55)
    d['screen']=mat('DeadScreen',color='#0A0E11',rough=.20,spec=.5); d['rear']=mat('PcRearSteel',color='#80837F',rough=.42,metal=.55)
    d['label']=mat('PcSticker',color='#969A98',rough=.7); d['ink']=mat('PcStickerInk',color='#3A3D3E',rough=.8)
    d['plugb']=mat('PlugBlue',color='#26385C',rough=.5); d['plugv']=mat('PlugViolet',color='#4B3A5A',rough=.5); d['plugg']=mat('PlugGreen',color='#35523E',rough=.5); d['cable']=mat('CableBlack',color='#0E1012',rough=.5); d['cablegrey']=mat('CableGrey',color='#5E5D55',rough=.6)
    d['mat']=mat('MouseMat',tex=texset('mousemat','#1A222B',.06,.95,.02,bump=.25,seed=181,mottle=.8),nstr=.5,spec=.2)
    return d

# ---------- small helpers ----------
def off(o,x=0,y=0,z=0,rz=0,rx=0,ry=0):
    o.data.transform(Matrix.Translation((x,y,z))@Matrix.Rotation(math.radians(rz),4,'Z')@Matrix.Rotation(math.radians(ry),4,'Y')@Matrix.Rotation(math.radians(rx),4,'X')); return o
def bez(P,n=10):
    """a soft curve through all points"""
    A=np.array(P,float); A=np.vstack([2*A[0]-A[1],A,2*A[-1]-A[-2]]); o=[]
    for i in range(1,len(A)-2):
        for t in np.arange(n)/n: o.append(tuple(.5*(2*A[i]+(A[i+1]-A[i-1])*t+(2*A[i-1]-5*A[i]+4*A[i+1]-A[i+2])*t*t+(3*A[i]-A[i-1]-3*A[i+1]+A[i+2])*t**3)))
    return o+[tuple(A[-2])]
def loft(name,secs,m,angle=30,front=True,uv=3.0):
    """a skin over rings of points that all have the same number of points"""
    n=len(secs[0]); V=[p for s in secs for p in s]; F=[(i*n+j,i*n+(j+1)%n,(i+1)*n+(j+1)%n,(i+1)*n+j) for i in range(len(secs)-1) for j in range(n)]
    F+=([tuple(range(n))[::-1]] if front else [])+[tuple(range((len(secs)-1)*n,len(secs)*n))]
    return _finish(new(name,V,F),m,0,angle=angle,uv=uv)
def disc(name,r,h,at,m,face='y-',n=24):
    """a flat round thing on a wall that looks to -Y (y-), +Y (y+) or up (z)"""
    o=lathe(name,[(0,0),(r,0),(r,h*.7),(r-h*.3,h),(0,h)],m,n); rx={'y-':90,'y+':-90,'z':0}[face]; return off(o,*at,rx=rx)

# ---------- the computer ----------
def case(d,W=.430,D=.405,H=.126):
    """the flat case under the screen. Front at -Y. Origin: middle, on the desk"""
    P=[]; z0=.009; zc=z0+H/2; f=-D/2; b=D/2
    for x in(-1,1):
        for y in(-1,1): P.append(lathe('foot',[(0,0),(.013,0),(.013,z0+.002),(0,z0+.002)],d['dark'],20)); off(P[-1],x*(W/2-.045),y*(D/2-.05))
    P.append(box('cover',(W-.004,D-.030,H-.004),(0,.004,zc),d['pc'],.0035,3,uv=3)); P.append(box('seam',(W-.010,.006,H-.010),(0,f+.021,zc),d['gap'],0))
    P.append(box('bezel',(W,.024,H),(0,f+.008,zc),d['pc'],.0065,4,uv=3)); fy=f-.004
    # the front: a CD drive, a small disk drive, a button, two dead lamps, long grooves
    def slotbox(x,z,w,h,btn):
        P.append(box('hole',(w+.004,.003,h+.004),(x,fy+.0002,z),d['gap'],.0008,1)); P.append(box('drive',(w,.006,h),(x,fy-.0015,z),d['pc2'] if btn=='cd' else d['pc'],.0016,2,uv=3))
    slotbox(.115,zc+.026,.150,.043,'cd'); P.append(box('tray',(.132,.002,.0014),(.115,fy-.0050,zc+.036),d['gap'],0)); P.append(box('traylow',(.132,.002,.0014),(.115,fy-.0050,zc+.020),d['gap'],0)); P.append(box('eject',(.013,.004,.006),(.172,fy-.0055,zc+.012),d['pc'],.001,2)); P.append(box('cdl',(.005,.002,.002),(.150,fy-.0050,zc+.012),d['dark'],0)); P.append(disc('jack',.0032,.001,(.056,fy-.0046,zc+.012),d['gap']))
    slotbox(.115,zc-.027,.104,.026,'fd'); P.append(box('fslot',(.092,.003,.0040),(.115,fy-.0040,zc-.022),d['gap'],0)); P.append(box('fdip',(.026,.004,.013),(.115,fy-.0036,zc-.023),d['dark'],.001,1)); P.append(box('febtn',(.012,.005,.006),(.151,fy-.0055,zc-.035),d['pc2'],.001,2))
    P.append(disc('pwr',.0125,.0045,(-.168,fy+.0005,zc+.012),d['pc2'],n=32)); P.append(disc('pwrring',.0148,.0012,(-.168,fy+.0004,zc+.012),d['gap'],n=32)); P.append(disc('rst',.0042,.003,(-.168,fy+.0005,zc-.016),d['pc2']))
    for k in(0,1): P.append(box('led',(.008,.002,.0028),(-.140,fy-.0002,zc+.017-.010*k),d['dark'],.0004,1))
    for k in range(7): P.append(box('groove',(.155,.0025,.0026),(-.045-.0,fy+.0002,zc-.040+.0082*k),d['gap'],0))
    P.append(box('badge',(.026,.0014,.012),(-.155,fy-.0002,zc+.042),d['rear'],.0005,1))
    # the sides: slits for air
    for s in(-1,1):
        for r in(0,1):
            for k in range(16): P.append(box('slit',(.0012,.0034,.026),(s*(W/2-.0018),.020+.0092*k,zc-.019+.038*r),d['gap'],0))
        P.append(box('lip',(.0012,D-.06,.0016),(s*(W/2-.0018),.004,z0+.010),d['gap'],0))
    # the back
    by=b-.011; P.append(box('rear',(W-.016,.003,H-.014),(0,by+.0012,zc),d['rear'],.0006,1)); ry=by+.0028
    P.append(box('psu',(.150,.0016,.092),(.122,ry,zc+.002),d['rear'],.0006,1))
    for r in(.031,.025,.019,.013,.0065): P.append(tube('fan',[(.150+r*math.cos(a),ry+.0018,zc+.002+r*math.sin(a)) for a in np.linspace(0,2*pi,33)[:-1]],.0009,d['rear'],6,closed=True))
    P.append(disc('fanhole',.0335,.0009,(.150,ry+.0006,zc+.002),d['gap'],'y+',36)); P.append(disc('hub',.0085,.0012,(.150,ry+.0014,zc+.002),d['dark'],'y+'))
    for a in(0,60,120): P.append(box('spoke',(.064,.0012,.0014),(0,0,0),d['rear'],0)); off(P[-1],.150,ry+.0016,zc+.002,ry=a)
    for k in(0,1):
        z=zc+.024-.040*k; P.append(box('iec',(.028,.004,.021),(.087,ry+.001,z),d['dark'],.0015,2)); P.append(box('iech',(.022,.0044,.015),(.087,ry+.0012,z),d['gap'],.001,1))
    P.append(box('volt',(.012,.003,.007),(.087,ry+.001,zc+.004),mat('VoltRed',color='#6A1A18',rough=.5),.0005,1))
    P.append(box('slotfield',(.112,.0012,.104),(-.140,ry-.0004,zc),d['gap'],0))
    for k in range(5): P.append(box('slotcover',(.0185,.0018,.102),(-.183+.0215*k,ry+.0004,zc),d['rear'],.0005,1)); P.append(disc('screw',.0032,.0014,(-.183+.0215*k,ry+.0012,zc+.046),d['rear'],'y+',12))
    def port(x,z,w,h,m): P.append(box('shell',(w+.012,.003,h+.004),(x,ry+.0014,z),d['rear'],.0008,1)); P.append(box('port',(w,.0046,h),(x,ry+.0022,z),m,.0012,1))
    port(-.140,zc-.010,.010,.028,d['plugb']); port(.012,zc+.028,.040,.009,d['plugv']); port(-.022,zc+.006,.018,.009,d['dark']); port(.016,zc+.006,.018,.009,d['dark'])
    for k,mm in((0,d['plugv']),(1,d['plugg'])): P.append(disc('din',.0066,.0022,(-.020+.020*k,ry+.0012,zc-.022),mm,'y+')); P.append(disc('dinh',.0044,.0026,(-.020+.020*k,ry+.0012,zc-.022),d['gap'],'y+'))
    for k in(0,1): P.append(box('jack',(.011,.0024,.009),(-.0970,ry+.0016,zc-.014+.018*k),d['gap'],0))     # the two phone sockets: this computer can call
    return P,z0+H,dict(psu1=(.087,ry,zc+.024),psu2=(.087,ry,zc-.016),vga=(-.140,ry,zc-.010),din1=(-.020,ry,zc-.022),din2=(0,ry,zc-.022),tel=(-.097,ry,zc-.014))

def monitor(d,zb,y0=-.012):
    """a deep grey tube screen on a foot that turns. zb = the height that it stands on"""
    P=[lathe('foot',[(0,0),(.112,0),(.116,.004),(.114,.011),(.080,.018),(.062,.024),(.060,.032),(0,.032)],d['pc2'],56)]; off(P[0],0,y0+.035,zb)
    W,H=.366,.338; z1=zb+.030; zc=z1+H/2; yf=y0-.158                                      # yf = the front of its frame
    ring=lambda w,h,r,y,dz=0: [(x,y,z+zc+dz) for x,z in rrect(w,h,r,7)]
    S=[(0.000,W-.010,H-.010,.018,0),(.004,W-.002,H-.002,.020,0),(.010,W,H,.021,0),(.046,W,H,.021,0),(.049,W-.004,H-.004,.021,0),(.050,W-.010,H-.010,.020,0),(.053,W-.010,H-.010,.020,0),(.055,W-.003,H-.003,.021,0),(.125,W-.008,H-.010,.024,-.002),
       (.150,W-.020,H-.026,.030,-.006),(.300,W-.098,H-.108,.036,-.030),(.318,W-.106,H-.118,.036,-.033),(.322,W-.110,H-.122,.034,-.034),(.372,W-.122,H-.140,.034,-.040),(.380,W-.130,H-.148,.030,-.041)]
    P.append(loft('shell',[ring(w,h,r,yf+y,dz) for y,w,h,r,dz in S],d['pc'],angle=28,front=False))
    # the frame of the screen: a slope inward, then the glass
    sw,sh=.284,.214; zs=.022; A=ring(W-.012,H-.012,.017,yf-.0002); B=ring(sw+.026,sh+.026,.020,yf-.0012,zs); C=ring(sw,sh,.014,yf+.014,zs); n=len(A)
    P.append(_finish(new('frame',A+B+C,[(i*n+j,(i+1)*n+j,(i+1)*n+(j+1)%n,i*n+(j+1)%n) for i in range(2) for j in range(n)]),d['pc'],0,angle=20,uv=3)); bm=bmesh.new(); bm.from_mesh(P[-1].data)
    if sum(f.normal.y*f.calc_area() for f in bm.faces)>0: bmesh.ops.reverse_faces(bm,faces=bm.faces)
    bm.to_mesh(P[-1].data); bm.free()
    def glass(u,v): x,z=(u-.5)*2,(v-.5)*2; return (x*(sw/2+.003),yf+.018-.012*(1-.5*x*x-.5*z*z),zc+zs+z*(sh/2+.003))
    P.append(grid('glass',glass,28,22,d['screen'],keepuv=False))
    P.append(box('chin',(.150,.002,.0016),(.02,yf-.0006,zc-H/2+.045),d['gap'],0)); zk=zc-H/2+.024
    P.append(disc('pw',.0090,.0036,(.148,yf-.0002,zk),d['pc2'],n=28)); P.append(disc('pwr',.0106,.0010,(.148,yf+.0002,zk),d['gap'],n=28)); P.append(box('led',(.006,.002,.0028),(.126,yf-.0008,zk),d['dark'],.0004,1))
    for k in range(4): P.append(box('btn',(.015,.003,.0052),(-.020+.024*k,yf-.0012,zk),d['pc2'],.0010,2))
    P.append(box('badge',(.034,.0012,.0095),(-.138,yf-.0006,zk),d['rear'],.0004,1))
    # slits for air: they follow the slope of the back
    def at(y):
        for q in range(len(S)-1):
            a,b=S[q],S[q+1]
            if a[0]<=y<=b[0]: k=(y-a[0])/(b[0]-a[0]); return [a[i]+(b[i]-a[i])*k for i in range(1,5)]
    def slit(y0_,y1,place_):                                                              # a dark line from y0 to y1 on the skin
        q=[place_(y0_),place_(y1)]; v=[Vector(p) for p in q]; t=(v[1]-v[0]).normalized(); return v,t
    for k in range(17):                                                                    # on the top
        x=-.108+.0135*k; a,b=.165,.292; pa,pb=[Vector((x*(at(y)[0]/W),yf+y,zc+at(y)[3]+at(y)[1]/2+.0002)) for y in(a,b)]; P.append(_strip(pa,pb,Vector((1,0,0)),.0042,d['gap']))
    for s in(-1,1):                                                                        # on the sides
        for k in range(9):
            z=-.052+.0135*k; pa,pb=[Vector((s*(at(y)[0]/2+.0002),yf+y,zc+at(y)[3]+z*(at(y)[1]/H))) for y in(.175,.290)]; P.append(_strip(pa,pb,Vector((0,0,1)),.0042,d['gap']))
        for k in range(3): P.append(_strip(Vector((s*(W/2-.0028),yf+.070,zc-.080-.012*k)),Vector((s*(W/2-.0032),yf+.115,zc-.080-.012*k)),Vector((0,0,1)),.0030,d['gap']))
    yr=yf+.380; zr=zc-.041                                                                 # the back
    P.append(box('plate',(.150,.0030,.098),(.018,yr+.0008,zr+.022),d['pc2'],.0012,2,uv=3)); P.append(box('sticker',(.090,.0010,.058),(.034,yr+.0026,zr+.032),d['label'],.0003,1))
    rg=np.random.default_rng(5)
    for k in range(7): w=float(rg.uniform(.030,.074)); P.append(box('ln',(w,.0004,.0020),(.074-w/2,yr+.0033,zr+.053-.0065*k),d['ink'],0))
    P.append(box('iec',(.030,.006,.022),(-.080,yr+.001,zr-.030),d['dark'],.0015,2)); P.append(box('exit',(.022,.010,.018),(.070,yr+.004,zr-.050),d['pc2'],.003,2))
    for k in range(9): P.append(box('rs',(.0040,.0010,.040),(-.092+.0090*k,yr+.0002,zr+.062-.002),d['gap'],0)) if k<5 else None
    return P,dict(power=(-.080,yr+.004,zr-.030),video=(.070,yr+.008,zr-.050))
def _strip(a,b,side,w,m):
    s=side.normalized()*w/2; o=new('slit',[a-s,a+s,b+s,b-s],[(0,1,2,3)]); n=(b-a).cross(side).normalized(); mid=(a+b)/2; out=Vector((mid.x,0,0)) if abs(side.z)>.5 else Vector((0,0,1))
    if n.dot(out)<0: n=-n
    bm=bmesh.new(); bm.from_mesh(o.data)
    for v in bm.verts: v.co+=n*.0006
    bm.faces.ensure_lookup_table()
    if bm.faces[0].normal.dot(out)<0: bmesh.ops.reverse_faces(bm,faces=bm.faces)
    bm.to_mesh(o.data); bm.free(); return _finish(o,m,0)

def keyboard(d,L=.452,B=.158):
    """origin: middle, on the desk. The user sits at -Y"""
    P=[]; hf,hb=.013,.030; tilt=math.degrees(math.atan2(hb-hf,B)); prof=[(-B/2,0),(-B/2,hf-.003),(-B/2+.004,hf),(B/2-.012,hb),(B/2-.002,hb-.004),(B/2,hb-.012),(B/2,0)]
    P.append(prism('body',prof,L,d['pc'],'x',.0022,2,uv=3)); zt=lambda y: hf+(hb-hf)*(y+B/2-.004)/(B-.016)
    u=.01905
    def cap(x,y,w,m,h=.0078,dp=1.0):
        a,b=(w*u-.0016)/2,(dp*u-.0016)/2; a2,b2=a-.0024,b-.0026; v=[(-a,-b,0),(a,-b,0),(a,b,0),(-a,b,0),(-a2,-b2+.0004,h),(a2,-b2+.0004,h),(a2,b2+.0010,h),(-a2,b2+.0010,h)]
        o=new('key',v,[(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7),(4,5,6,7)]); bm=bmesh.new(); bm.from_mesh(o.data); bmesh.ops.bevel(bm,geom=[e for e in bm.edges if all(q.co.z>h*.5 for q in e.verts)],offset=.0012,segments=1,affect='EDGES'); bm.to_mesh(o.data); bm.free()
        _finish(o,m,0,angle=30); off(o,x,y,zt(y)-.0012,rx=tilt); P.append(o)
    x0=-L/2+.013; y0=-B/2+.021
    def bed(xa,xb,ya,yb): o=box('bed',(xb-xa+.004,(yb-ya)+.004,.0016),(0,0,0),d['gap'],0); off(o,(xa+xb)/2,(ya+yb)/2,zt((ya+yb)/2)-.0002,rx=tilt); P.append(o)
    rows=[[(1.25,2),(1.25,2),(1.25,2),(6.25,1),(1.25,2),(1.25,2),(1.25,2),(1.25,2)],[(2.25,2)]+[(1,1)]*10+[(2.75,2)],[(1.75,2)]+[(1,1)]*11+[(2.25,2)],[(1.5,2)]+[(1,1)]*12+[(1.5,1)],[(1,1)]*13+[(2,2)]]
    for r,row in enumerate(rows):
        x=x0; y=y0+r*u
        for w,k in row: cap(x+w*u/2,y,w,d['key'] if k==1 else d['key2']); x+=w*u
    yf=y0+5*u+.0065; f=[0]+[2+i for i in range(4)]+[6.5+i for i in range(4)]+[11+i for i in range(4)]
    for k,q in enumerate(f): cap(x0+(q+.5)*u,yf,1,d['key2'] if k in(0,5,6,7,8) else d['key'])
    x1=x0+15*u+.0075
    for r in(3,4):
        for c in range(3): cap(x1+(c+.5)*u,y0+r*u,1,d['key2'])
    for c in range(3): cap(x1+(c+.5)*u,y0,1,d['key2']); cap(x1+(c+.5)*u,yf,1,d['key2'])
    cap(x1+1.5*u,y0+u,1,d['key2']); x2=x1+3*u+.0075
    for r in range(5):
        for c in range(4):
            if r==0 and c==1: continue
            if (c==3 and r in(1,3)): continue
            if r==0 and c==0: cap(x2+u,y0,2,d['key']); continue
            if c==3 and r in(0,2): cap(x2+3.5*u,y0+(r+.5)*u,1,d['key2'],dp=2); continue
            cap(x2+(c+.5)*u,y0+r*u,1,d['key2'] if (r==4 or c==3) else d['key'])
    x3=x2+4*u; bed(x0,x0+15*u,y0-u/2,y0+4.5*u); bed(x1,x1+3*u,y0+2.5*u,y0+4.5*u); bed(x1,x1+3*u,y0-u/2,y0+1.5*u); bed(x2,x3,y0-u/2,y0+4.5*u); bed(x0,x0+15*u,yf-u/2,yf+u/2)
    for k in range(3): P.append(box('l',(.006,.003,.0012),(0,0,0),d['dark'],0)); off(P[-1],x2+.012+.022*k,yf,zt(yf)+.0004,rx=tilt)
    return P
def mouse(d):
    """origin: middle, on the desk. The tail goes to +Y"""
    def f(u,v):
        a=2*pi*u; c,s=math.cos(a),math.sin(a); k=v; r=math.sin(min(1,k*1.0)*pi/2)                    # v 0 = top middle, 1 = rim on the table
        x=.0305*math.copysign(abs(c)**.80,c)*r; y=.0520*math.copysign(abs(s)**.80,s)*r; h=.0345*(1-.30*((y+.012)/.052)**2-.10*(x/.03)**2)
        edge=max(0,(k-.62)/.38); z=.0035+(h-.0035)*(1-edge**2.6); return (x*(1+.03*edge),y,z)
    P=[grid('m',lambda u,v:f(u,v),48,22,d['pc'],closedu=True,keepuv=False)]; P.append(prism('sole',[(.0310*math.copysign(abs(math.cos(a))**.8,math.cos(a)),.0525*math.copysign(abs(math.sin(a))**.8,math.sin(a))) for a in np.linspace(0,2*pi,41)[:-1]],.004,d['pc2'],'z',center=(0,0,.0022)))
    top=lambda x,y: .0345*(1-.30*((y+.012)/.052)**2-.10*(x/.03)**2)
    P.append(tube('split',[(0,y,top(0,y)+.0001) for y in np.linspace(.006,.036,8)],.0007,d['gap'],6)); P.append(tube('across',[(x,.006,top(x,.006)+.0001) for x in np.linspace(-.021,.021,9)],.0007,d['gap'],6)); return P
def pc(d):
    """the whole place to type: case, screen, keyboard, mouse on a mat, cables. Origin: middle of the case, on the desk. The user sits at -Y.
    It is off (clue D-03: somebody turned it off at 21:01)."""
    P,z,c=case(d); Q,s=monitor(d,z); P+=Q; ky=-.202-.052-.079; kx=-.028; mx,my=.298,-.300
    for o in keyboard(d): off(o,kx,ky,0,rz=1.5); P.append(o)
    P.append(prism('mat',rrect(.215,.185,.014,6),.0045,d['mat'],'z',.0010,1,uv=4,center=(mx,my,.00225)))
    for o in mouse(d): off(o,mx-.004,my+.002,.0045,rz=7); P.append(o)
    V=lambda t:Vector(t)
    # the tail of the mouse and the cable of the keyboard go round the case to the back
    P.append(tube('mc',bez([(mx-.011,my+.054,.012),(mx-.016,my+.085,.0060),(mx-.030,-.165,.0024),(.246,-.100,.0022),(.250,.040,.0022),(.244,.190,.0024),(.150,.262,.0030),(.040,.262,.018),(.004,.246,.040),(c['din2'][0],c['din2'][1]+.006,c['din2'][2])]),.0019,d['cablegrey'],8))
    P.append(tube('kc',bez([(kx-.10,ky+.076,.014),(kx-.105,ky+.100,.0040),(-.170,-.222,.0026),(-.238,-.190,.0026),(-.246,.0,.0026),(-.240,.190,.0028),(-.150,.268,.0034),(-.060,.268,.016),(-.026,.250,.036),(c['din1'][0],c['din1'][1]+.006,c['din1'][2])]),.0024,d['cable'],8))
    for q in('din1','din2'): P.append(box('pl',(.010,.022,.010),(c[q][0],c[q][1]+.010,c[q][2]),d['dark'],.0025,2))
    # screen to case: power and picture. Power to the wall, and the phone line that the call of 4 seconds went out on
    a,b=s['power'],c['psu2']; P.append(tube('p1',bez([a,(a[0]+.004,a[1]+.045,a[2]-.006),(a[0]+.030,a[1]+.062,a[2]-.070),(.040,b[1]+.075,b[2]+.030),(b[0]-.012,b[1]+.052,b[2]+.002),(b[0],b[1]+.008,b[2])]),.0036,d['cable'],10)); P.append(box('q1',(.026,.030,.018),(a[0],a[1]+.014,a[2]),d['cable'],.004,3)); P.append(box('q2',(.026,.030,.018),(b[0],b[1]+.016,b[2]),d['cable'],.004,3))
    a,b=s['video'],c['vga']; P.append(tube('v1',bez([a,(a[0],a[1]+.030,a[2]-.010),(a[0]-.030,a[1]+.050,a[2]-.080),(-.080,b[1]+.090,b[2]+.030),(b[0]+.004,b[1]+.066,b[2]+.004),(b[0],b[1]+.020,b[2])]),.0044,d['cablegrey'],10)); P.append(box('vq',(.016,.034,.040),(b[0],b[1]+.020,b[2]),d['cablegrey'],.004,3))
    b=c['psu1']; P.append(tube('w1',bez([(b[0],b[1]+.010,b[2]),(b[0]+.004,b[1]+.050,b[2]-.004),(b[0]+.030,b[1]+.072,.030),(b[0]+.044,b[1]+.090,.0044),(b[0]+.056,b[1]+.112,.0038)]),.0036,d['cable'],10)); P.append(box('wq',(.026,.030,.018),(b[0],b[1]+.016,b[2]),d['cable'],.004,3))
    b=c['tel']; P.append(tube('t1',bez([(b[0],b[1]+.004,b[2]),(b[0],b[1]+.030,b[2]-.010),(b[0]+.006,b[1]+.055,.012),(b[0]+.010,b[1]+.085,.0024),(b[0]+.030,b[1]+.112,.0022)]),.0019,d['cablegrey'],8))
    return join('prop_office_pc_90s',P)

# ---------- the desk ----------
def ldesk(d,W=2.60,D=.96,HT=.745,SW=.67,SL=.53,R=.085,RI=.24):
    """Victor's desk: a long part before the visitor and a side part for the computer, one steel top. Origin: on the floor, middle of the long part.
    -Y is the visitor, +Y is Victor. The side part goes back along +Y at the right end (+X)."""
    m=mo.M(); m['desk']=mat('DeskBluePaint',tex=texset('desk90b','#3F5672',.08,.50,.06,bump=.10,seed=3,mottle=1.9),nstr=.35); T,B,G,H=m['desk'],m['deskbody'],m['gasket'],m['handle']; P=[]; x0,x1,y0,y1=-W/2,W/2,-D/2,D/2; xs=x1-SW; y2=y1+SL
    arc=lambda cx,cy,r,a0,a1,n=9: [(cx+r*math.cos(math.radians(a0+(a1-a0)*i/n)),cy+r*math.sin(math.radians(a0+(a1-a0)*i/n))) for i in range(n+1)]
    def outline(g=0): return arc(x1-R,y0+R,R-g,-90,0)+arc(x1-R,y2-R,R-g,0,90)+arc(xs+R*.7,y2-R*.7,R*.7-g,90,180)+arc(xs-RI,y1+RI,RI+g,0,-90,16)+arc(x0+R,y1-R,R-g,90,180)+arc(x0+R,y0+R,R-g,180,270)
    P.append(prism('top',outline(),.032,T,'z',.0045,4,uv=1.1,center=(0,0,HT-.016)))
    P.append(prism('under',outline(.034),.012,B,'z',0,1,uv=1.1,center=(0,0,HT-.037)))
    zt=HT-.043
    def drawers(x,y,w,dp,turn,hs):                                             # a block of drawers. Its front looks to -Y before the turn
        Q=[]; ph=zt-.045; zc=.045+ph/2; fy=-dp/2
        Q.append(box('ped',(w,dp,ph),(0,0,zc),B,.003,2,uv=1.1)); Q.append(box('kick',(w-.05,dp-.06,.05),(0,0,.025),B,.002,1)); z=zt-.026
        for h in hs:
            cz=z-h/2; Q.append(box('gap',(w-.052,.006,h+.008),(0,fy-.0012,cz),G,0)); Q.append(box('dr',(w-.062,.020,h-.004),(0,fy-.004,cz),B,.0028,3,uv=1.1)); Q.append(box('pull',(.098,.010,.013),(0,fy-.036,cz),H,.0028,3))
            for q in(-1,1): Q.append(box('post',(.010,.024,.010),(q*.036,fy-.024,cz),H,.0015,2))
            z-=h+.022
        for o in Q: off(o,x,y,0,rz=turn)
        P.extend(Q)
    drawers(x0+.055+.23,0,.46,D-.10,180,[.150,.150,.262])                       # left end, looks to Victor
    drawers(x1-SW/2,y2-.055-.18,.36,SW-.10,-90,[.150,.150,.262])                # end of the side part, looks to Victor in his chair
    # what the visitor sees: a plain steel front with one long fold, and a closed side on the right
    fx0,fx1=x0+.055+.46-.01,x1-.055; P.append(box('front',(fx1-fx0,.020,zt-.16),((fx0+fx1)/2,y0+.075,.16+(zt-.16)/2),B,.002,2,uv=1.1)); P.append(box('fold',(fx1-fx0-.02,.006,.010),((fx0+fx1)/2,y0+.064,.46),B,.002,2))
    P.append(box('side',(.020,y2-y0-.13,zt-.16),(x1-.075,(y0+y2)/2,.16+(zt-.16)/2),B,.002,2,uv=1.1))
    for x,y in((x1-.085,y0+.085),(x1-.085,y0+.75)): P.append(box('leg',(.040,.040,zt),(x,y,zt/2),B,.004,2))
    return join('prop_desk_l_shape',P)

# ---------- small things on the desk ----------
def recorder(d,W=.330,B=.262,H=.078):
    """a black tape recorder that lies flat, two open steel reels. Its keys look to -Y. Origin: middle, on the desk"""
    k=mat('RecBlack',tex=texset('recblack','#171B1F',.10,.52,.06,bump=.16,seed=191,mottle=1.0),nstr=.5); p=mat('RecDeck',color='#2A3138',rough=.42,metal=.2); s=mat('ReelSteel90',color='#9AA3A8',rough=.36,metal=.65); t=mat('TapeBrown',color='#1E1512',rough=.35); tr=mat('RecTrim',color='#59636A',rough=.38,metal=.6); w=mat('RecMeter',color='#A9A690',rough=.7); g=d['gap']; z=.006; P=[]
    for x in(-1,1):
        for y in(-1,1): P.append(off(lathe('f',[(0,0),(.012,0),(.012,z+.002),(0,z+.002)],g,16),x*(W/2-.03),y*(B/2-.03)))
    P.append(prism('case',rrect(W,B,.016,6),H,k,'z',.0050,3,uv=3,center=(0,0,z+H/2))); zt=z+H; P.append(prism('trim',rrect(W+.0012,B+.0012,.0165,6),.0030,tr,'z',0,center=(0,0,z+H*.60)))
    P.append(prism('deck',rrect(W-.026,B-.026,.008,5),.0040,p,'z',.0010,2,center=(0,0,zt+.0004))); zd=zt+.0024
    for q,full in((-1,.052),(1,.034)):
        x,y=q*.076,.036; P.append(off(lathe('well',[(0,0),(.0725,0),(.0725,.0008),(0,.0008)],g,48),x,y,zd-.0004)); P.append(off(lathe('tape',[(0,.004),(full,.004),(full,.0095),(0,.0095)],t,48),x,y,zd))
        o=[]; R=.0690                                                           # a steel reel: a rim, a middle and three wide arms
        o.append(lathe('rim',[(R-.0125,.0102),(R,.0102),(R,.0116),(R-.0125,.0116),(R-.0125,.0102)],s,64)); o.append(lathe('mid',[(0,.0102),(.0215,.0102),(.0215,.0118),(.0120,.0120),(.0105,.0160),(0,.0165)],s,40))
        for i in range(3): o.append(prism('arm',[(.018,-.0105),(R-.010,-.0230),(R-.010,.0230),(.018,.0105)],.0014,s,'z',.0003,1,center=(0,0,.0109),rot=(0,0,120*i+25*q)))
        for a in o: P.append(off(a,x,y,zd))
        for i in range(3): a=math.radians(120*i+q*40); P.append(off(box('tooth',(.0030,.0080,.0030),(0,0,0),g,0),x+.0055*math.cos(a),y+.0055*math.sin(a),zd+.0165,rz=120*i+q*40+90))
    P.append(box('heads',(.088,.030,.013),(0,-.052,zd+.0060),k,.0035,3)); P.append(box('headtrim',(.076,.0014,.0050),(0,-.0676,zd+.0070),tr,.0004,1))
    for x in(-.060,.060): P.append(off(lathe('guide',[(0,0),(.0050,0),(.0050,.011),(.0065,.012),(0,.0125)],s,16),x,-.044,zd))
    for a,b in(((-.076-.045,-.004),(-.060-.004,-.048)),((-.060,-.049),(-.044,-.050)),((.044,-.050),(.060,-.049)),((.064,-.048),(.076+.032,.006))):
        A,C=Vector((*a,zd+.0066)),Vector((*b,zd+.0066)); t_=(C-A).normalized(); n=Vector((0,0,1)); o=new('ribbon',[A-n*.003,A+n*.003,C+n*.003,C-n*.003],[(0,1,2,3),(3,2,1,0)]); P.append(_finish(o,t,0))
    for i in range(5): P.append(off(box('key',(.0215,.024,.0090),(0,0,0),tr if i!=1 else mat('RecRed',color='#7A1416',rough=.5),.0018,2),-.050+.025*i,-.100,zd+.0035,rx=8))
    P.append(box('meter',(.040,.022,.0030),(.112,-.088,zd+.0010),g,.0008,1)); P.append(box('meterf',(.034,.016,.0010),(.112,-.088,zd+.0024),w,0)); P.append(off(box('needle',(.0008,.013,.0006),(0,0,0),g,0),.106,-.0885,zd+.0034,rz=28))
    for x in(-.128,-.100): P.append(off(lathe('knob',[(0,0),(.0095,0),(.0090,.0090),(.0080,.0100),(0,.0100)],tr,28),x,-.092,zd))
    hy=B/2; P.append(tube('handle',bez([(-.070,hy-.002,z+.030),(-.072,hy+.016,z+.030),(-.060,hy+.024,z+.030),(.060,hy+.024,z+.030),(.072,hy+.016,z+.030),(.070,hy-.002,z+.030)],6),.0048,tr,10))     # to carry it. It is on the far side of the keys
    for x in(-1,1): P.append(box('hinge',(.016,.006,.018),(x*.070,hy+.002,z+.030),tr,.0015,2)); P.append(box('corner',(.026,.0030,.026),(x*(W/2-.026),hy+.0006,z+.016),tr,.0010,1))
    P.append(box('plug',(.024,.004,.018),(.118,hy+.001,z+.052),g,.0015,2)); [P.append(disc('sock',.0050,.0016,(-.130+.018*k,hy+.0004,z+.056),tr,'y+',16)) for k in range(3)]
    return join('prop_reel_recorder_black',P)

def pad(d):
    """clue P-02, as before: a mug with white pill dust, and clear tea under the corner that has come up. New: a flat white pad with four dark corners.
    Origin: middle of the pad, on the desk. The visitor is at -Y"""
    import clues as cl, dressing as dr
    q=dr.D(); q['gapdark']=d['gap']; cl.C(q,mo.M()); w,l=.760,.470; P=[]; tri=mat('PadCorner',tex=texset('padcorner','#1B2027',.08,.55,.06,bump=.20,seed=201,mottle=1.0),nstr=.5); back=mat('PadBack',color='#3A4147',rough=.8)
    P.append(box('back',(w,l,.0030),(0,0,.0015),back,.0008,1))
    im=Image.new('RGB',(1536,950),(207,212,214)); r=np.random.default_rng(3); a=np.asarray(im,float); a+=(fnoise(1536,1.7,9)[:950]*1.6)[...,None]; im=Image.fromarray(np.clip(a,0,255).astype(np.uint8)); g=ImageDraw.Draw(im,'RGBA')
    X=lambda x:(x/w+.5)*1536; Y=lambda y:(.5-y/l)*950
    for cx,cy,s in((.262,-.150,30),(.236,-.160,19),(.300,-.128,20),(.280,-.120,12)):                              # wet paper beside the corner
        g.polygon([(X(cx)+s*2.0*(1+.25*r.normal())*math.cos(t)*1.3,Y(cy)+s*2.0*(1+.25*r.normal())*math.sin(t)*.8) for t in np.linspace(0,2*pi,18)],fill=(150,150,140,90))
    im=im.filter(ImageFilter.GaussianBlur(3)); p=f'{TEX}/padpaper90.png'; im.save(p); pm=bpy.data.materials.new('PadPaper'); pm.use_nodes=True; b=next(x for x in pm.node_tree.nodes if x.type=='BSDF_PRINCIPLED'); t=pm.node_tree.nodes.new('ShaderNodeTexImage'); t.image=img(p); pm.node_tree.links.new(t.outputs[0],b.inputs['Base Color']); b.inputs['Roughness'].default_value=.88; pm.use_backface_culling=False
    def sheet(u,v):
        x=-w/2+.002+(w-.004)*u; y=-l/2+.002+(l-.004)*v; z=.0036; k=((x-(w/2-.110))+(-y-(l/2-.045)))/1.414
        if k>0: R=.036; a_=min(k/R,1.75); o=R*math.sin(a_)-k; x+=o*.707; y-=o*.707; z+=R*(1-math.cos(a_))
        return x,y,z
    P.append(grid('paper',sheet,72,48,pm)); c=.088
    for sx,sy in((-1,-1),(-1,1),(1,1)): P.append(prism('corner',[(sx*(w/2+.003),sy*(l/2+.003)),(sx*(w/2+.003),sy*(l/2-c)),(sx*(w/2-c*1.05),sy*(l/2+.003))],.0052,tri,'z',.0012,2,uv=4,center=(0,0,.0032)))
    ox,oy=.052,-.022; T=mat('ClearTea',color='#6E4A22',rough=.10,alpha=.50,spec=.6); E=mat('ClearTeaDried',color='#5A3E22',rough=.5,alpha=.42); P+=[cl.blob('teadry',(.262+ox,-.168+oy,.062,.040),.0041,E,seed=4),cl.blob('tea',(.268+ox,-.172+oy,.050,.031),.0044,T,seed=4),cl.blob('teadesk',(.318+ox,-.222+oy,.034,.017),.0006,T,seed=9),cl.blob('teadesk2',(.262+ox,-.232+oy,.018,.007),.0007,T,seed=12)]
    mug=lathe('m',[(0,.004),(.033,.004),(.0365,.010),(.0372,.096),(.0385,.099),(.0408,.098),(.0410,.094),(.0405,.006),(.038,0),(0,0)],q['ceramic'],56); h=tube('h',[(-.040-.030*math.sin(t),0,.052+.030*math.cos(t)) for t in np.linspace(.05,pi-.05,16)],.0055,q['ceramic'],12)
    s=lathe('slurry',[(0,.0785),(.020,.0790),(.0366,.0780)],q['slurry'],40); ring=lathe('ring',[(.0367,.0790),(.0369,.088)],q['slurry'],40); lumps=[sphere('l',.0035,(x,y,.0790),q['slurry'],8,5,(1.4,1,.5)) for x,y in((.012,.008),(-.015,.012),(.004,-.018),(-.010,-.006),(.022,-.006))]
    P.append(off(join('mug',[mug,h,s,ring]+lumps),-.520,.015,0,rz=8)); return join('prop_pad_tea_mug_p02_v3',P)

# ---------- on the wall and on the floor ----------
def certificate(d,W=.375,H=.285):
    """a framed certificate. You see that it is one, but nothing can be read. Origin: middle of the back"""
    fr=mat('CertFrame',tex=texset('certframe','#33231A',.07,.45,.05,grain=(16,1),bump=.10,seed=211),nstr=.5); gold=mat('CertGold',color='#8A7345',rough=.42,metal=.6); P=[]
    im=Image.new('RGB',(1100,820),(196,198,176)); a=np.asarray(im,float)+(fnoise(1100,1.6,21)[:820]*2.4)[...,None]; im=Image.fromarray(np.clip(a,0,255).astype(np.uint8)); g=ImageDraw.Draw(im,'RGBA'); ink=(44,60,54,255); green=(78,104,84,255)
    for i in range(3): g.rectangle([46+13*i,46+13*i,1053-13*i,773-13*i],outline=green,width=(7,2,3)[i])
    for t in np.arange(0,1,1/92):                                                                                  # a small woven border
        for x,y in((60+980*t,60),(60+980*t,760)): g.ellipse([x-6,y-6,x+6,y+6],outline=green,width=2)
        if t<.72:
            for x in(60,1040): y=60+980*t; g.ellipse([x-6,y-6,x+6,y+6],outline=green,width=2)
    r=np.random.default_rng(4)
    def scrawl(cx,cy,w,h,wt,dens):                                                                                 # looks like writing, says nothing
        x=np.arange(cx-w/2,cx+w/2,1.6); q=(x-x[0])/h; y=cy+h*.33*np.sin(q*dens+1.7*np.sin(q*.9))*(.55+.45*np.sin(q*2.3+r.uniform(0,6)))+h*.10*np.sin(q*5.1); g.line(list(zip(x+h*.22*np.cos(q*dens),y)),fill=ink,width=wt)
    scrawl(550,205,470,62,7,3.2); scrawl(550,290,250,26,4,3.6); scrawl(550,385,560,50,5,3.4)
    for k,wd in enumerate((640,600,430)): scrawl(550,470+36*k,wd,17,2,4.2)
    scrawl(300,672,210,44,3,2.6); scrawl(800,672,210,44,3,3.0); g.line([(190,706),(410,706)],fill=ink,width=2); g.line([(690,706),(910,706)],fill=ink,width=2)
    c=(550,655)
    for k in range(40): t=2*pi*k/40; g.polygon([(c[0]+46*math.cos(t-.08),c[1]+46*math.sin(t-.08)),(c[0]+62*math.cos(t),c[1]+62*math.sin(t)),(c[0]+46*math.cos(t+.08),c[1]+46*math.sin(t+.08))],fill=(150,122,62,255))
    g.ellipse([c[0]-48,c[1]-48,c[0]+48,c[1]+48],fill=(160,132,70,255)); g.ellipse([c[0]-36,c[1]-36,c[0]+36,c[1]+36],outline=(112,88,44,255),width=3)
    p=f'{TEX}/certificate90.png'; im.filter(ImageFilter.GaussianBlur(.8)).resize((768,572)).save(p); pm=bpy.data.materials.new('CertPaper'); pm.use_nodes=True; b=next(x for x in pm.node_tree.nodes if x.type=='BSDF_PRINCIPLED'); t=pm.node_tree.nodes.new('ShaderNodeTexImage'); t.image=img(p); pm.node_tree.links.new(t.outputs[0],b.inputs['Base Color']); b.inputs['Roughness'].default_value=.55
    b=.024; P.append(grid('paper',lambda u,v:(-(W/2-b+.002)+(W-2*b+.004)*u,-.0100,-(H/2-b+.002)+(H-2*b+.004)*v),1,1,pm)); P.append(box('back',(W-.01,.008,H-.01),(0,-.0045,0),d['dark'],0))
    for sx,sz,w,h in((0,1,W,b),(0,-1,W,b),(1,0,b,H-2*b),(-1,0,b,H-2*b)): P.append(box('rail',(w,.020,h),(sx*(W-b)/2,-.011,sz*(H-b)/2),fr,.0035,3,uv=4)); P.append(box('gold',((w-2*b+.004) if sx==0 else .003,.004,.003 if sx==0 else h),(sx*(W/2-b-.001),-.0135,sz*(H/2-b-.001)),gold,.0008,1))
    return join('prop_certificate',P)

def bookcase(d,W=.80,B=.34,H=1.04,tall=False):
    """a small old bookcase, two doors with glass. Old office books inside. Front at -Y, origin: on the floor, middle of the back. tall: the same one with five shelves, for a bigger office"""
    w=mat('CaseWood',tex=texset('casewood','#3B271C',.09,.46,.06,grain=(18,1),bump=.10,seed=221,mottle=1.4),nstr=.6); wi=mat('CaseInside',color='#3A2C22',rough=.8); gl=mat('CaseGlass',color='#9DB3BD',rough=.10,alpha=.05,spec=.5); glass=[]; br=mat('CaseBrass',color='#8A6F42',rough=.40,metal=.8); P=[]
    f=-B; T=.022; P.append(box('back',(W-.02,.010,H-.05),(0,-.006,H/2),wi,0))
    for s in(-1,1): P.append(box('side',(T,B-.024,H-.030),(s*(W/2-T/2),-(B-.024)/2,(H-.030)/2),w,.002,2,uv=2,rot=None))
    P.append(box('top',(W+.030,B+.012,.030),(0,-B/2-.004,H-.015),w,.006,3,uv=2)); P.append(box('plinth',(W-.004,.018,.070),(0,f+.036,.035),w,.002,2,uv=2)); P.append(box('floor',(W-2*T,B-.04,.020),(0,-(B-.04)/2,.080),w,.001,1,uv=2))
    sh=[.092+k*(H-.140)/5 for k in range(5)] if tall else [.092,.392,.692]                                                                                             # the height that the books stand on
    for z in sh[1:]: P.append(box('shelf',(W-2*T,B-.065,.016),(0,-(B-.065)/2,z-.008),w,.0015,2,uv=2))
    st=.052; z0,z1=.076,H-.036; fy=f+.012                                                                            # the doors
    for s in(-1,1):
        cx=s*W/4; dw=W/2-.003
        for q in(-1,1): P.append(box('stile',(st,.022,z1-z0),(cx+q*(dw/2-st/2),fy,(z0+z1)/2),w,.003,3,uv=2))
        for z,h in((z0+st/2+.006,st+.012),(z1-st/2,st)): P.append(box('rail',(dw-2*st,.021,h),(cx,fy,z),w,.003,3,uv=2))
        for zb in((sh[2]-.008,sh[3]+.10) if tall else (.532,)): P.append(box('bar',(dw-2*st,.014,.016),(cx,fy,zb),w,.0025,2,uv=2))
        glass.append(box('glass',(dw-2*st+.006,.0025,z1-z0-2*st),(cx,fy+.002,(z0+z1)/2),gl,0))
        P.append(off(lathe('knob',[(0,0),(.009,0),(.009,.002),(.004,.004),(.004,.012),(.0095,.017),(.0100,.021),(.007,.025),(0,.026)],br,24),s*.030,fy-.011,.960 if tall else .560,rx=90))
    P.append(box('meet',(.010,.012,z1-z0),(0,fy-.010,(z0+z1)/2),w,.002,2,uv=2)); P.append(box('lock',(.013,.002,.026),(.030,fy-.0118,.915 if tall else .515),br,.0015,1))
    cols=['#5A3733','#4B3D33','#3F4B55','#5D5143','#45474A','#614539','#424E47','#625849']; lea=[mat('Book%d'%k,tex=texset('book90d_%d'%k,c,.10,.62,.08,bump=.22,seed=230+k,mottle=2.1),nstr=.6) for k,c in enumerate(cols)]; pg=mat('BookPages',color='#8E8671',rough=.95); band=mat('BookGold',color='#857650',rough=.5,metal=.4); rg=np.random.default_rng(12)
    def book(t,h,dp,k,plain=False):
        Q=[]; m=lea[k]
        for s in(-1,1): Q.append(box('c',(.0032,dp,h),(s*(t/2-.0016),0,h/2),m,.0010,1,uv=3))
        Q.append(grid('sp',lambda u,v:(-math.cos(pi*u)*t/2,-dp/2-.0065*math.sin(pi*u),v*h),10,4,m,uv=3,keepuv=False)); Q.append(box('pg',(t-.0070,dp-.010,h-.008),(0,.001,h/2),pg,0,1))
        for z in((.16,.82) if not plain else ()): Q.append(grid('gold',lambda u,v,z=z:(-math.cos(.1+(pi-.2)*u)*(t/2+.0003),-dp/2-.0070*math.sin(.1+(pi-.2)*u),(z+.008*v)*h),8,1,band,keepuv=False))
        return join('book',Q)
    front=f+.075
    def row(xa,xb,z,hh,seeds):                                                                                      # books that stand, the last one leans
        x=xa
        for k in seeds:
            t=.030+.020*rg.random(); h=hh*(.86+.14*rg.random()); dp=.165+.03*rg.random()
            if x+t>xb: break
            P.append(off(book(t,h,dp,k,rg.random()<.62),x+t/2,front+dp/2+.012*rg.random(),z)); x+=t+.0012
        return x
    def lie(xc,z,ks):
        for k in ks: t=.028+.016*rg.random(); o=book(t,.215+.02*rg.random(),.160,k); off(o,0,0,0,ry=90); off(o,xc-.11,front+.085,z+t/2,rz=float(rg.normal(0,3))); P.append(o); z+=t+.0006
    L_,R_=-W/2+T+.030,W/2-T-.030
    if tall:                                                                                                          # full rows, now and then a gap or a few that lie
        for i,z in enumerate(sh):
            hh=(H-.140)/5-.055
            for a,b in((L_,-.040),(.040,R_)):
                x=row(a,b-(.215 if rg.random()<.30 else 0),z,hh,rg.integers(0,8,14))
                if b-x>.20: lie((x+b)/2+.110-.107,z,list(rg.integers(0,8,3)))
        return [join('prop_bookcase_glass_tall',P),join('BookcaseGlass',glass)]
    x=row(L_,-.045,sh[2],.225,[0,0,2,1,5,0,3,2]); lie(.215,sh[2],[5,1,0]); x=row(L_,-.030,sh[1],.235,[2,2,6,1,4,2,7,6]); o=book(.036,.225,.17,3); off(o,x+.052,front+.085,sh[1]+.002,ry=-14); P.append(o)
    row(.040,R_-.05,sh[1],.232,[1,4,4,0,5,1,2]); lie(-.185,sh[0],[4,3,1,6]); row(.050,R_,sh[0],.240,[3,3,7,1,3,4,0,1]); return [join('prop_bookcase_glass',P),join('BookcaseGlass',glass)]

def wirebin(d,r0=.122,r1=.165,H=.400):
    """a round bin of wire mesh, for paper. Origin: on the floor"""
    m=mat('BinWire',color='#828B91',rough=.45,metal=.45); P=[]; n=46; R=lambda t: r0+(r1-r0)*t
    for s in(-1,1):
        for k in range(n):
            a0=2*pi*k/n; P.append(tube('w',[(R(t)*math.cos(a0+s*1.05*t),R(t)*math.sin(a0+s*1.05*t),.012+(H-.016)*t) for t in np.linspace(0,1,11)],.0011,m,4,caps=False))
    for r,z,q in((r0,.010,.0040),(r1,H,.0052),(R(.5),.012+(H-.016)*.5,.0018)): P.append(tube('ring',[(r*math.cos(a),r*math.sin(a),z) for a in np.linspace(0,2*pi,49)[:-1]],q,m,8,closed=True))
    P.append(lathe('floor',[(0,.006),(r0,.006),(r0,.012),(0,.012)],m,40)); return join('prop_wire_bin',P)

L={'pc':pc,'ldesk':ldesk,'recorder':recorder,'pad':pad,'certificate':certificate,'bookcase':bookcase,'wirebin':wirebin}
if __name__=='__main__':
    for n,f in L.items():
        if only and n not in only: continue
        reset(); r=f(M()); rs=r if isinstance(r,list) else [r]; r=rs[0]; fn=r.name+'.glb'
        bpy.ops.export_scene.gltf(filepath=f'{OUT}/{fn}',export_format='GLB',export_yup=True,export_apply=True,export_tangents=False,export_image_format='AUTO',export_animations=False)
        print('OK',fn,dict(tris=sum(tris(o) for o in rs),size=[round(x,3) for x in r.dimensions],kb=os.path.getsize(f'{OUT}/{fn}')//1024),flush=True)
