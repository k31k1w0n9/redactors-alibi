"""Game-ready versions of the clue props, restyled to match the target pictures. Every fact the clue texts name is still shown:
P-02 white slurry in the mug + clear amber tea under the blotter corner, P-03 cord twisted towards the visitor side + crescent chip on the LEFT cradle prong,
P-04 98 cm steel corner with a wiped streak, one grey hair and a pinhead blood trace. Original work, CC0."""
from lib import *
from lib import _finish
import dressing as dr
def C(d,m):
    d['tea']=mat('AmberTea',color='#A8661C',rough=.42,alpha=.78); d['teaedge']=mat('AmberTeaDried',color='#7A4A16',rough=.6,alpha=.7)
    d['slurry']=mat('ChalkySlurry',color='#E9E8E2',rough=.75); d['framesteel']=mat('BlotterSteel',color='#1D242B',rough=.38,metal=.35)
    d['chip']=mat('ChippedBakelite',color='#6B5F52',rough=.95); d['blood']=mat('DriedBlood',color='#3A0608',rough=.55); d['hair']=mat('GreyHair',color='#B8BCC0',rough=.4); d['wiped']=mat('WipedSteel',color='#8096A6',rough=.30,alpha=.55)
    d['ivory']=mat('IvoryBakelite',tex=texset('ivory','#B4B8B9',.02,.36,.05,bump=.04,seed=81),nstr=.2)
    d['cabin']=mat('CupboardPaint',tex=texset('cupb','#31434F',.06,.5,.04,bump=.06,seed=71),nstr=.3); d['cabglass']=mat('CupboardGlass',color='#0A0F13',rough=.32,spec=.35)
    for i,c in enumerate(('#2E3E4C','#3B3A3E','#27323B','#46525C')): d['bk%d'%i]=mat('Binder%d'%i,color=c,rough=.7)
    return d
def blob(name,pts_r,z,mt,n=40,seed=1):
    r=np.random.default_rng(seed); ph=r.uniform(0,6.28,4); f=lambda a:1+.10*math.sin(2*a+ph[0])+.07*math.sin(3*a+ph[1])+.04*math.sin(5*a+ph[2])
    (cx,cy,rx,ry)=pts_r; v=[(cx,cy,z)]+[(cx+rx*f(2*math.pi*i/n)*math.cos(2*math.pi*i/n),cy+ry*f(2*math.pi*i/n)*math.sin(2*math.pi*i/n),z) for i in range(n)]
    return _finish(new(name,v,[(0,i+1,(i+1)%n+1) for i in range(n)]),mt,0)
def p02(d):
    """origin on the desk top at the blotter centre"""
    b=dr.blotter(d); b.data.materials[0]=d['framesteel']; P=[b]
    # tea: pool on the steel under the curled corner, soaking out over the edge to the desk
    P+= [blob('teadry',(.262,-.168,.062,.040),.0061,d['teaedge'],seed=4),blob('tea',(.268,-.172,.050,.031),.0064,d['tea'],seed=4),blob('teadesk',(.318,-.222,.034,.017),.0006,d['tea'],seed=9),blob('teadesk2',(.262,-.232,.018,.007),.0007,d['tea'],seed=12)]
    mug=lathe('m',[(0,.004),(.033,.004),(.0365,.010),(.0372,.096),(.0385,.099),(.0408,.098),(.0410,.094),(.0405,.006),(.038,0),(0,0)],d['ceramic'],56)
    h=tube('h',[(-.040-.030*math.sin(t),0,.052+.030*math.cos(t)) for t in np.linspace(.05,math.pi-.05,16)],.0055,d['ceramic'],12)
    s=lathe('slurry',[(0,.0785),(.020,.0790),(.0366,.0780)],d['slurry'],40); ring=lathe('ring',[(.0367,.0790),(.0369,.088)],d['slurry'],40)
    lumps=[sphere('l',.0035,(x,y,.0790),d['slurry'],8,5,(1.4,1,.5)) for x,y in((.012,.008),(-.015,.012),(.004,-.018),(-.010,-.006),(.022,-.006))]
    g=join('mug',[mug,h,s,ring]+lumps); g.data.transform(Matrix.Translation((-.467,.023,0))@Matrix.Rotation(math.radians(8),4,'Z')); return join('prop_blotter_tea_mug_p02_v2',[b]+P[1:]+[g])
def p03(d):
    dd=dict(d); dd['phone']=d['ivory']; o=dr.phone(dd); o.name='x'
    # crescent chip on the left cradle prong: a bite with raw material showing
    M=Matrix.Translation((-.045,.029,.1285)); c=lathe('chip',[(0,0),(.0062,.0002),(.0066,.0016),(.0040,.0034),(0,.0040)],d['chip'],18,scale=(1.25,.85)); c.data.transform(M); c2=lathe('chip2',[(0,0),(.0042,0),(.0030,.0030),(0,.0036)],d['gapdark'],14); c2.data.transform(Matrix.Translation((-.0405,.0215,.1262))@Matrix.Rotation(math.radians(55),4,'X'))
    return join('prop_bakelite_phone_p03_v2',[o,c,c2])
def p04(d,m):
    """4 bay steel filing credenza, 2.06 x 0.62 x 0.98 m. The trace is on the front LEFT corner, next to the desk chair."""
    s=m['steel']; W,D,H=2.00,.590,.955; P=[box('body',(W,D,H-.05),(0,0,.05+(H-.05)/2),s,.003,2),box('kick',(W-.06,D-.06,.05),(0,.0,.025),m['steelin'],0),box('top',(2.06,.62,.026),(0,0,.967),s,.0022,2)]
    fy=-D/2; bw=W/4
    for i in range(4):
        x=-W/2+bw*(i+.5); z=H-.012
        for h in(.425,.425):
            cz=z-h/2; P.append(box('gap',(bw-.026,.004,h-.008),(x,fy-.0006,cz),m['gasket'],0)); P.append(box('dr',(bw-.034,.018,h-.018),(x,fy-.006,cz),s,.003,3))
            y=fy-.015; lz=cz+h*.20; a,b,c=.072,.050,.0055; P.append(box('card',(a-.006,.0012,b-.006),(x,y-.0008,lz),m['card'],0))
            for q in(-1,1): P.append(box('lh',(a,.004,c),(x,y-.002,lz+q*(b-c)/2),m['handle'],.001,1)); P.append(box('lv',(c,.004,b),(x+q*(a-c)/2,y-.002,lz),m['handle'],.001,1))
            hz=cz-h*.20; P.append(box('bar',(.118,.0125,.0105),(x,y-.030,hz),m['handle'],.0028,2)); [P.append(box('leg',(.010,.028,.0095),(x+q*.05,y-.014,hz),m['handle'],.0014,1)) for q in(-1,1)]
            z-=h+.006
    cx,cy,zt=-1.03,-.31,.9802
    P.append(prism('wipe',[(cx+.004,cy+.006),(cx+.20,cy+.010),(cx+.26,cy+.050),(cx+.20,cy+.105),(cx+.05,cy+.085),(cx+.004,cy+.045)],.0004,d['wiped'],'z',center=(0,0,zt+.0002)))
    P.append(tube('hair',[(cx+.030+.055*t,cy+.012+.018*math.sin(3.2*t),zt+.0012+.002*math.sin(6*t)) for t in np.linspace(0,1,14)],.00045,d['hair'],5))
    P+= [sphere('b1',.0032,(cx+.011,cy+.009,zt),d['blood'],12,6,(1,1,.25)),sphere('b2',.0016,(cx+.020,cy+.006,zt),d['blood'],8,5,(1,1,.25)),prism('b3',[(cx+.012+x,.9722+z) for x,z in((-.0026,.0072),(.0024,.0072),(.0016,.0042),(.0010,.0010),(.0011,-.0040),(.0019,-.0068),(.0019,-.0090),(.0010,-.0104),(-.0003,-.0104),(-.0011,-.0090),(-.0010,-.0066),(-.0004,-.0040),(-.0006,.0012),(-.0016,.0044))],.0005,d['blood'],'y',0,center=(0,cy-.0002,0))]
    return join('prop_steel_credenza_p04_v2',P)
def cupboard(d,W=.958,H=1.235,D=.16):
    """wall cupboard with one dark glass door, binders inside. A cupboard on purpose: a second door would change the locked room. Origin: bottom centre on the wall, faces -Y."""
    c=d['cabin']; P=[box('b',(W,.012,H),(0,-.006,H/2),c,0)]
    for s in(-1,1): P.append(box('side',(.018,D,H),(s*(W/2-.009),-D/2,H/2),c,.0015,1))
    for z in(.009,H-.009): P.append(box('tb',(W,D,.018),(0,-D/2,z),c,.0015,1))
    f=-D-.012; st=.155; x0,x1,z0,z1=-W/2+st,W/2-st,.150,H-.165
    for s in(-1,1): P.append(box('st',(st,.024,H),(s*(W/2-st/2),f,H/2),c,.002,2))
    P+= [box('rt',(W-2*st,.024,.165),(0,f,H-.0825),c,.002,2),box('rb',(W-2*st,.024,.150),(0,f,.075),c,.002,2)]
    for(w,h,x,z) in((x1-x0+.03,.022,0,z0),(x1-x0+.03,.022,0,z1),(.022,z1-z0,x0,(z0+z1)/2),(.022,z1-z0,x1,(z0+z1)/2)): P.append(box('bead',(w,.014,h),(x,f-.014,z),c,.005,3))
    gl=box('glass',(x1-x0,.004,z1-z0),(0,f+.002,(z0+z1)/2),d['cabglass'],0); P.append(gl)
    for s in(-1,1):
        P.append(box('cs',(.072,.030,H+.075),(s*(W/2+.036),-D-.010,(H+.075)/2),c,.004,3)); P.append(box('cs2',(.030,.046,H+.075),(s*(W/2+.055),-D-.012,(H+.075)/2),c,.005,3)); P.append(box('csb',(.072,D,H+.075),(s*(W/2+.036),-D/2,(H+.075)/2),c,.002,1))
    P+= [box('ct',(W+.144,.030,.075),(0,-D-.010,H+.0375),c,.004,3),box('ct2',(W+.164,.050,.030),(0,-D-.014,H+.062),c,.005,3),box('ctb',(W+.144,D,.075),(0,-D/2,H+.0375),c,.002,1)]
    P.append(box('plate',(.040,.005,.090),(-W/2+.070,f-.0145,.30),d['wire'],.0015,2)); kn=lathe('kn',[(0,0),(.006,0),(.006,.014),(.013,.020),(.0145,.026),(.011,.032),(0,.034)],d['wire'],20); kn.data.transform(Matrix.Translation((-W/2+.070,f-.016,.315))@Matrix.Rotation(math.pi/2,4,'X')); P.append(kn)
    return join('prop_glass_cupboard_v2',P)


# ---------------- interview room (target picture 3)
def baydesk(d,m):
    """long slate desk of the glass bay. x -2.25..0.72, front edge at y -0.743 (game z 0.743), top 0.86"""
    T=m['desk']; Bd=m['deskbody']; P=[]
    P.append(box('slab',(2.97,.670,.042),(-.765,-.408,.839),T,.0035,3))
    P.append(box('bodyR',(.455,.520,.818),(.430,-.415,.409),Bd,.004,2)); P.append(box('bodyL',(2.41,.520,.818),(-1.040,-.415,.409),Bd,.004,2)); P.append(box('gap',(.06,.50,.80),(.185,-.405,.405),m['gasket'],0))
    P.append(box('plinth',(2.86,.50,.07),(-.77,-.42,.035),m['gasket'],0))
    return join('prop_interview_desk_v2',P)
def baycabinet(d,m):
    o=mo_cab(m,opened=0,W=.56,D=.56,H=1.455); o.name='prop_filing_cabinet_closed_v2'; return o
def baydoor(d,m):
    """plain dark steel door with frame, seen behind Marsh. 0.90 x 2.20, faces -Y"""
    s=mat('BayDoorPaint',color='#22313E',rough=.55); f=mat('BayDoorFrame',color='#1A2631',rough=.5); P=[]
    for q in(-1,1): P.append(box('jamb',(.070,.075,2.20),(q*.415,-.030,1.10),f,.004,2))
    P.append(box('head',(.90,.075,.070),(0,-.030,2.165),f,.004,2)); P.append(box('leaf',(.755,.040,2.125),(0,-.008,1.065),s,.003,2)); P.append(box('gapd',(.768,.012,2.13),(0,.004,1.066),m['gasket'],0))
    for z in(.30,1.12,1.88): P.append(box('hinge',(.020,.018,.105),(.373,-.036,z),f,.003,2))
    P.append(box('plate',(.050,.006,.20),(-.315,-.031,1.02),f,.002,1)); P.append(lathe_x('knob',.022,.05,(-.315,-.060,1.05),f)); return join('prop_bay_door_v2',P)
def lathe_x(n,r,l,c,mt):
    o=lathe(n,[(0,-l/2),(r*.6,-l/2),(r*.5,0),(r,l*.2),(r,l*.45),(0,l/2)],mt,20); place(o,c,(90,0,0)); return o
def bayframe(d,m):
    """steel frame of the sliding fluted pane, 1.02 wide. origin = right end of the pane at desk height. Glass itself is made in the game"""
    st=mat('BayFrameSteel',color='#66747F',rough=.42,metal=.15); dk=mat('BayFrameDark',color='#2B3640',rough=.45,metal=.15); P=[]; W=1.02
    P+=[box('top1',(W+.030,.050,.020),(-W/2+.015,0,.811),st,.0025,2),box('top2',(W+.006,.036,.016),(-W/2+.001,0,.793),dk,.002,2),box('post',(.0145,.034,.780),(-.0072,0,.402),st,.0025,2),box('postin',(.006,.020,.77),(-.0170,0,.402),dk,.001,1),box('postL',(.0145,.034,.780),(-W+.0072,0,.402),st,.0025,2),box('bot1',(W+.022,.052,.020),(-W/2+.011,0,.010),dk,.0025,2),box('bot2',(W+.004,.034,.010),(-W/2,0,.0245),st,.002,2)]
    return join('prop_bay_glass_frame_v2',P)
