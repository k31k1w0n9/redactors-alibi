"""The things on Hale's desk, late 1990s, after Keiki's picture 4 of 26 December: a white office phone, a black desk lamp with an arm, a clock
with red digits (made in the game), a wooden stamp on its ink pad, a leather badge case. Original models, CC0. Nothing on them can be read.
Run: OUT=<folder> TEX=<folder> python hale_desk.py [names]. Units: metres, Z up, front faces -Y."""
import sys, os; HERE=os.path.dirname(os.path.abspath(__file__)); sys.path[:0]=[os.path.join(HERE,'..'),os.path.join(HERE,'..','office90s')]
from lib import *
from lib import _finish
from office90s import off, bez, disc
OUT=os.environ.get('OUT','/home/user/work/glb'); only=sys.argv[1:]; pi=math.pi

def phone():
    """a white desk phone with a small screen. The receiver lies on the left side and is a part of its own (PhoneHandset)"""
    w=mat('PhoneWhite',tex=texset('hd_phone','#C6C8C2',.03,.42,.04,bump=.05,seed=601,mottle=.8),nstr=.3); k_=mat('PhoneKey',color='#A9ACA8',rough=.45); dk=mat('PhoneDark',color='#15191D',rough=.5); lcd=mat('PhoneScreen',color='#7E8F84',rough=.18,spec=.5,emis='#7E8F84',estr=.12); red=mat('PhoneLamp',color='#7A1518',rough=.3)
    P=[]; W,D=.212,.225; z=lambda y:.030+(y+D/2)*.20; tilt=math.degrees(math.atan(.20))
    P.append(prism('body',[(-D/2,.004),(-D/2,.030),(D/2,.075),(D/2,.004)],W,w,'x',.009,4,uv=2)); P.append(box('foot',(W-.03,D-.03,.006),(0,0,.003),dk,.001,1))
    def on(o,x,y,up=0): off(o,rx=tilt); return off(o,x,y,z(y)+up)
    P.append(on(box('scr',(.112,.044,.006),(0,0,0),dk,.002,2),.040,.082,.0010)); P.append(on(box('lcd',(.094,.026,.002),(0,0,0),lcd,.0005,1),.040,.082,.0040))
    for r in range(4):
        for c in range(3): P.append(on(box('key',(.0165,.0125,.007),(0,0,0),k_,.0025,3),.004+.0225*c,.018-.0190*r,.0020))
    for r in range(5): P.append(on(box('line',(.022,.0085,.005),(0,0,0),k_,.0018,2),.084,.034-.0172*r,.0014)); P.append(on(box('led',(.0035,.0035,.003),(0,0,0),red if r==1 else dk,0),.0675,.034-.0172*r,.0004))
    P.append(on(box('sep',(.0016,.200,.0012),(0,0,0),k_,0),-.0235,0,.0004)); 
    for y in(-.074,.074): P.append(on(box('well',(.052,.050,.004),(0,0,0),dk,.012,3),-.066,y,-.0008))
    # the spiral cord, from the front end of the receiver round to the side of the phone
    way=[Vector(q) for q in bez([(-.066,-.112,.030),(-.070,-.150,.018),(-.120,-.170,.010),(-.160,-.110,.0085),(-.158,-.030,.0085),(-.135,.030,.010),(-.104,.046,.016)],26)]; n=len(way); T=64; pts=[]; N=T*9
    for i in range(N+1):
        t=i/N*(n-1); a=int(min(t,n-2)); p=way[a].lerp(way[a+1],t-a); d=(way[a+1]-way[a]).normalized(); s=d.cross(Vector((0,0,1))).normalized(); u=s.cross(d); g=2*pi*T*i/N; pts.append(tuple(p+s*.0052*math.cos(g)+u*.0052*math.sin(g)))
    P.append(tube('coil',pts,.0017,w,6)); base=join('PhoneBase',P)
    def hs(u,v):                                                                                           # the receiver: thick at both ends, a slim bow between
        a=2*pi*u; t=2*v-1; e=max(0,1-abs(t)**9)**.5; q=abs(t)**2.4; wd=(.0185+.0085*q)*e+1e-5; th=(.0105+.0050*q)*e+1e-5; sg=lambda c,p:math.copysign(abs(c)**p,c); return (wd*sg(math.cos(a),.62),t*.1055,.0165*(1-t*t)+th*sg(math.sin(a),.72))
    H=[grid('h',hs,40,48,w,closedu=True,uv=2,keepuv=False)]
    for y in(-.078,.078): H.append(off(lathe('cup',[(0,0),(.0215,0),(.0225,.004),(.0215,.011),(0,.011)],w,32),0,y,-.0205))
    h=join('PhoneHandset',H); off(h,rx=0); h.data.transform(Matrix.Rotation(math.radians(tilt),4,'X')); h.location=(-.066,0,z(0)+.0250); return ('prop_office_phone_90s',base,h)

def phoneline():
    """the black line of Hale's phone: from its back straight over the edge of the desk, down to the floor and under the red carpet. Real metres, not scaled with the phone.
    Origin: on the desk, under the middle of the phone. The edge of the desk is .46 m behind it, the floor .7465 m below"""
    dk=mat('PhoneLine',color='#15191D',rough=.5); e=.4615; way=bez([(.0636,.104,.0215),(.0640,.140,.0190),(.0640,.165,.0060),(.0640,.200,.0030)],10)+[(.0640,.30,.0028),(.0640,e-.012,.0028)]+bez([(.0640,e-.006,.0028),(.0640,e+.0026,.0024),(.0640,e+.0030,-.0040),(.0640,e+.0030,-.0160)],8)+[(.0640,e+.0030,-.20),(.0640,e+.0030,-.45)]+bez([(.0640,e+.0030,-.690),(.0640,e+.0030,-.735),(.0645,e+.012,-.7435),(.0650,e+.050,-.7437)],10)+[(.0650,e+.150,-.7437),(.0650,e+.200,-.7437)]
    return tube('prop_phone_line',way,.0025,dk,8)

def armlamp():
    """a black desk lamp: a heavy round foot, two thin arms, a small deep shade. It leans to +X. Origin: on the desk, middle of the foot"""
    b=mat('ArmLampBlack',color='#14181C',rough=.36,spec=.45); g=mat('ArmLampFoot',tex=texset('hd_foot','#2A3036',.06,.46,.06,bump=.08,seed=611),nstr=.4); ins=mat('ArmLampInside',color='#C9D0D2',rough=.5,double=True,emis='#E8EEF0',estr=.5); bu=mat('ArmLampBulb',color='#FFFFFF',rough=.3,emis='#F6FAFF',estr=3.); st=mat('ArmLampSteel',color='#7E868B',rough=.32,metal=.9); P=[lathe('f',[(0,0),(.082,0),(.085,.004),(.085,.016),(.079,.022),(.020,.026),(.016,.034),(.016,.058),(0,.058)],g,56)]
    a=Vector((0,0,.050)); e=Vector((-.135,0,.275)); h=Vector((.060,0,.418))                                 # foot, elbow, head
    for s in(-1,1):
        for q in(-1,1): P.append(tube('low',[tuple(a+Vector((q*.0085,s*.0070,0))),tuple(e+Vector((q*.0085,s*.0070,0)))],.0032,b,10)); P.append(tube('up',[tuple(e+Vector((q*.004,s*.0060,q*.0085))),tuple(h+Vector((q*.004,s*.0060,q*.0085)))],.0030,b,10))
        P.append(box('plate',(.030,.0025,.034),(e.x,s*.0100,e.z),b,.006,2)); P.append(box('plate',(.026,.0025,.030),(a.x,s*.0100,a.z+.006),b,.006,2)); P.append(box('plate',(.028,.0025,.032),(h.x+.004,s*.0092,h.z),b,.006,2))
    for p in(e,a,h): P.append(off(off(lathe('nut',[(0,-.0135),(.0075,-.0135),(.0075,.0135),(0,.0135)],st,18),rx=90),*p))
    d=(e-a).normalized(); n=46
    for s in(-1,1): P.append(tube('spring',[tuple(a+d*(.050+.075*i/(n*6))+Vector((0,s*.0070,0))+Vector((.0032*math.cos(2*pi*i/6),.0032*math.sin(2*pi*i/6),0))) for i in range(n*6+1)],.0006,st,4))
    # the shade: built along Z, then turned so that it looks down and to the desk
    prof=[(.013,.062),(.0165,.058),(.018,.030),(.024,.018),(.040,-.012),(.056,-.052),(.0605,-.072)]; q=lathe('sh',prof,b,56,angle=50); i=lathe('in',[(r-.0016,z) for r,z in prof[2:]],ins,56,angle=50); bm=bmesh.new(); bm.from_mesh(i.data); bmesh.ops.reverse_faces(bm,faces=bm.faces); bm.to_mesh(i.data); bm.free()
    S=[q,i,tube('rim',[(.0605*math.cos(t),.0605*math.sin(t),-.072) for t in np.linspace(0,2*pi,49)[:-1]],.0014,b,6,closed=True),lathe('cap',[(0,.070),(.008,.070),(.013,.062),(.013,.050),(0,.050)],b,24),sphere('bulb',.0225,(0,0,-.030),bu,24,16,(1,1,1.25))]
    for o in S: P.append(off(off(off(o,0,0,-.020),ry=-22),h.x+.022,0,h.z-.012))
    return join('prop_arm_lamp_black',P)

def clock():
    """a small black clock with a dark red window. The digits are made in the game. Origin: on the desk, middle"""
    b=mat('ClockBlack',tex=texset('hd_clock','#171A1D',.05,.46,.05,bump=.06,seed=621),nstr=.3); g=mat('ClockWindow',color='#0B0304',rough=.12,spec=.6); k=mat('ClockKey',color='#30353A',rough=.5); P=[prism('b',[(-.040,.004),(-.034,.074),(.028,.080),(.040,.060),(.040,.004)],.196,b,'x',.006,4,uv=2),box('ft',(.17,.060,.005),(0,0,.0025),k,.001,1)]
    P.append(off(off(box('win',(.172,.0030,.054),(0,0,0),g,.001,2),rx=-4.9),0,-.0378,.0385)); P.append(box('snooze',(.070,.020,.006),(0,.004,.0785),k,.0025,3)); [P.append(box('bt',(.015,.012,.005),(x,.004,.0780),k,.002,2)) for x in(-.075,-.054,.054,.075)]; return join('prop_led_clock',P)

def stamp():
    """a wooden stamp with a turned grip. Origin: under the rubber"""
    w=mat('StampWood',tex=texset('hd_beech','#8A5A34',.09,.40,.06,grain=(1,14),bump=.08,seed=631,mottle=1.2),nstr=.4); r=mat('StampRubber',color='#3A0A10',rough=.7); b=mat('StampRing',color='#97793F',rough=.34,metal=.9)
    P=[box('r',(.150,.050,.006),(0,0,.003),r,.001,1),prism('b',rrect(.158,.058,.005,4),.020,w,'z',.0035,3,uv=4,center=(0,0,.016)),lathe('ring',[(0,.026),(.0170,.026),(.0170,.0305),(.0140,.033),(0,.033)],b,32)]
    P.append(lathe('g',[(0,.031),(.0125,.031),(.0105,.040),(.0100,.050),(.0125,.060),(.0175,.071),(.0200,.082),(.0190,.092),(.0140,.0995),(.0060,.1030),(0,.1035)],w,36,uvs=(2,3))); return join('prop_wood_stamp',P)
def inkpad():
    """a black tin with a red ink pad, its lid under it. Origin: on the desk, middle"""
    t=mat('PadTin',tex=texset('hd_tin','#14171A',.06,.38,.06,bump=.06,seed=641),nstr=.3); f=mat('PadInk',tex=texset('hd_ink','#4A0D14',.10,.80,.04,bump=.16,seed=642,mottle=1.5),nstr=.5)
    P=[prism('lid',rrect(.192,.092,.008,5),.007,t,'z',.0015,2,uv=3,center=(0,0,.0035)),prism('tin',rrect(.186,.086,.007,5),.010,t,'z',.0012,2,uv=3,center=(0,0,.0120)),prism('ink',rrect(.174,.074,.004,4),.003,f,'z',.0008,2,uv=4,center=(0,0,.0175))]; return join('prop_ink_pad',P)

def badgecase():
    """an open leather case: a brass shield above, a place for the card below. Origin: middle of the lower half, on the desk"""
    l=mat('BadgeLeather',tex=texset('hd_leather','#231A16',.10,.50,.07,bump=.22,seed=651,mottle=1.4),nstr=.6); b=mat('BadgeBrass',tex=texset('hd_brass','#A8864A',.06,.32,.06,metal=.9,bump=.06,seed=652),nstr=.3); bd=mat('BadgeBrassDark',color='#4F3D1E',rough=.5,metal=.7); th=mat('BadgeThread',color='#5A4636',rough=.8); P=[]; W,H=.124,.084
    for y in(0,.0885): P.append(prism('half',rrect(W,H,.008,5),.0034,l,'z',.0012,2,uv=4,center=(0,y,.0017)))
    P.append(box('spine',(W-.012,.010,.0022),(0,.0443,.0011),l,.001,1))
    for y in(0,.0885):
        for s in(-1,1):
            for x in np.arange(-W/2+.008,W/2-.006,.0052): P.append(box('st',(.0032,.0006,.0004),(x,y+s*(H/2-.0036),.0035),th,0))
            for q in np.arange(-H/2+.008,H/2-.006,.0052): P.append(box('st',(.0006,.0032,.0004),(s*(W/2-.0036),y+q,.0035),th,0))
    def shield(k): return [(k*x,k*y) for x,y in [(0,.0300),(.0065,.0255),(.0140,.0265),(.0215,.0225),(.0225,.0120),(.0215,-.0020),(.0165,-.0150),(.0085,-.0240),(0,-.0295),(-.0085,-.0240),(-.0165,-.0150),(-.0215,-.0020),(-.0225,.0120),(-.0215,.0225),(-.0140,.0265),(-.0065,.0255)][::-1]]
    c=(0,.0885); P.append(prism('s0',shield(1.0),.0030,b,'z',.0008,2,uv=5,center=(*c,.0049))); P.append(prism('s1',shield(.86),.0006,bd,'z',0,1,uv=5,center=(*c,.0066)))
    for k in range(20): a=2*pi*k/20; r0,r1=.0098,.0158 if k%2 else .0138; P.append(tube('ray',[(c[0]+r0*math.cos(a),c[1]+.002+r0*math.sin(a),.0070),(c[0]+r1*math.cos(a),c[1]+.002+r1*math.sin(a),.0070)],[.0009,.0003],b,6))
    P.append(lathe('ring',[(0,.0066),(.0092,.0066),(.0092,.0078),(.0080,.0082),(.0072,.0076),(0,.0076)],b,40)); off(P[-1],c[0],c[1]+.002,0); P.append(sphere('boss',.0046,(c[0],c[1]+.002,.0076),b,18,10,(1,1,.4))); return join('prop_badge_case',P)

L={'phone':phone,'phoneline':phoneline,'armlamp':armlamp,'clock':clock,'stamp':stamp,'inkpad':inkpad,'badgecase':badgecase}
if __name__=='__main__':
    for n,f in L.items():
        if only and n not in only: continue
        reset(); r=f(); fn=(r[0] if isinstance(r,tuple) else r.name)+'.glb'; rs=r[1:] if isinstance(r,tuple) else [r]
        bpy.ops.export_scene.gltf(filepath=f'{OUT}/{fn}',export_format='GLB',export_yup=True,export_apply=True,export_tangents=False,export_image_format='AUTO',export_animations=False)
        print('OK',fn,dict(tris=sum(tris(o) for o in rs),size=[round(x,3) for x in rs[0].dimensions],kb=os.path.getsize(f'{OUT}/{fn}')//1024),flush=True)
