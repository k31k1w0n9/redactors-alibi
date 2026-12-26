"""The warm room behind door 303, after Keiki's picture 5 of 26 December, but at night and empty: dark wood, books, leather, a green desk lamp.
Nobody is in it and nothing on it can be read. Original models, CC0. The shapes of chair, desk and books come from Marsh's office, in other colours and sizes.
Run: OUT=<folder> TEX=<folder> python room_303.py [names]. Units: metres, Z up, front faces -Y."""
import sys, os; HERE=os.path.dirname(os.path.abspath(__file__)); sys.path[:0]=[os.path.join(HERE,'..'),os.path.join(HERE,'..','office90s'),os.path.join(HERE,'..','marsh_office')]
from lib import *
from lib import _finish
from office90s import off, bez, loft, disc
import marsh_office as mo
OUT=os.environ.get('OUT','/home/user/work/glb'); only=sys.argv[1:]; pi=math.pi

def M():
    d=mo.M(); d['red']=mat('TanLeather',tex=texset('r3_tan2','#7F4A29',.10,.42,.07,bump=.16,seed=411,mottle=1.5),nstr=.5); d['redb']=mat('TanButton',color='#6E3B1A',rough=.42); d['brown']=d['red']; d['brownb']=d['redb']
    d['page']=mat('OldPaper',color='#CFC6B0',rough=.9); d['line']=mat('OldInk',color='#5A5348',rough=.9); return d

def clubchair(d): return mo.sofa(d,W=.98,D=.88,cu=1,name='prop_club_chair_tan')
def desk(d): return mo.desk(d,W=1.80,D=.84,HT=.78,name='prop_old_wood_desk')

def lines(P,d,x,y,z,w,h,rz=0,n=9,seed=1,up=False):
    """a page with grey strokes. Flat on something, or on a wall when up"""
    r=np.random.default_rng(seed); o=[box('pg',(w,h,.0010),(0,0,.0005),d['page'],0)]
    for k in range(n):
        l=w*.74*(1 if k%4!=3 else .55); xx=-w*.37; yy=h*.36-k*h*.74/n
        while xx<-w*.37+l: q=float(r.uniform(.05,.14))*w; o.append(box('ln',(min(q,-w*.37+l-xx+.001),h*.010,.0003),(xx+q/2,yy,.0011),d['line'],0)); xx+=q+.022*w
    for a in o: P.append(off(off(a,rx=90),x,y,z) if up else off(a,x,y,z,rz=rz))

def banker(d):
    """a brass desk lamp with a long shade of green glass, lit. Origin: on the desk, middle of the foot"""
    g=mat('GreenGlassLit',color='#1E5B33',rough=.18,spec=.6,double=True,emis='#2FA04C',estr=1.0); w=mat('LampTubeLit',color='#FFE3B0',rough=.5,emis='#FFD08A',estr=1.0); b=d['brass']; P=[prism('foot',rrect(.19,.125,.030,6),.016,b,'z',.005,3,center=(0,0,.008)),lathe('f2',[(0,.016),(.046,.016),(.040,.026),(.016,.034),(.0095,.045),(0,.045)],b,32)]
    P.append(tube('stem',bez([(0,0,.04),(0,.004,.14),(0,.030,.24),(0,.036,.31),(0,.010,.345),(0,-.022,.338)],8),.0070,b,12)); L=.128; R=.060
    def shade(u,v): a=-.62+(pi+.62+.30)*u; k=1-.10*(2*v-1)**2; return ((v-.5)*2*L,-.030-R*k*math.cos(a)*1.16,.292+R*k*math.sin(a)*.88)
    P.append(grid('sh',shade,26,12,g,keepuv=False))
    for s in(-1,1): P.append(tube('rim',[shade(u,(s+1)/2) for u in np.linspace(0,1,24)],.0032,b,6))
    P.append(tube('tube',[(-.085,-.030,.300),(.085,-.030,.300)],.011,w,12)); P.append(tube('chain',[(.045,-.03,.292),(.045,-.03,.190)],.0012,b,5)); P.append(sphere('ball',.0050,(.045,-.03,.187),b,10,8)); return join('prop_banker_lamp_green',P)

def curtain(d,W=1.30,H=2.32):
    """heavy curtains, drawn shut, on a wooden pole. Origin: on the floor, middle, on the wall"""
    c=mat('CurtainCloth',tex=texset('r3_curtain3','#7E5426',.10,.95,.03,grain=(1,18),bump=.20,seed=421,mottle=1.2),nstr=.5); w=d['wood']; P=[]; r=np.random.default_rng(8); ph=r.uniform(-.5,.5,40)
    for s in(-1,1):
        def f(u,v,s=s):
            u=u if s<0 else 1-u; q=u*5.4; k=int(q); a=2*pi*q+ph[k%40]*.7; amp=.036*(1-.25*v)*(1+.35*ph[(k+7)%40])+.003*math.sin(2*a+v*2); x=s*(W/2-(W/2+.010)*u)+.010*math.sin(a*2+v); return (x+.006*math.sin(a)*s,-.075-amp*math.sin(a),.012+(H-.055)*v)
        P.append(grid('cl',f,210,14,c,uv=2,keepuv=False))
    P.append(tube('pole',[(-W/2-.09,-.078,H),(W/2+.09,-.078,H)],.019,w,16)); [P.append(sphere('knob',.036,(s*(W/2+.11),-.078,H),w,18,12)) for s in(-1,1)]
    for s in(-1,1): P.append(box('arm',(.030,.080,.026),(s*(W/2+.055),-.040,H-.004),w,.004,2))
    for k in range(18): x=-W/2+.02+(W-.04)*k/17; P.append(tube('ring',[(x,-.078+.026*math.cos(t),H-.004+.026*math.sin(t)) for t in np.linspace(0,2*pi,14)],.0028,d['brass'],5))
    return join('prop_curtain_shut',P)

def deskthings(d):
    """what lies on the old desk: a leather pad with a page, a pile of papers, a pile of books, a pen stand. Origin: on the desk, middle. The sitter is at +Y"""
    P=[]; ls=mo.lea(); r=np.random.default_rng(12); pad=mat('GreenPad',tex=texset('r3_pad','#2C4634',.07,.70,.05,bump=.12,seed=431,mottle=1.2),nstr=.5)
    P.append(prism('pad',rrect(.62,.40,.012,4),.005,pad,'z',.002,2,uv=3,center=(0,.10,.0025))); [P.append(box('st',(.05,.40,.0035),(s*.290,.10,.0060),d['redb'],.001,1)) for s in(-1,1)]; lines(P,d,.02,.10,.0050,.21,.29,184,14,61)
    z=0
    for k in range(26): t=.0030+.0016*r.random(); P.append(off(box('p',(.215+.010*r.random(),.300,t),(0,0,t/2),d['page'],0),-.56+float(r.normal(0,.004)),.02+float(r.normal(0,.005)),z,rz=float(r.normal(4,1.6)))); z+=t+.0002
    z=0
    for k,(t,c) in enumerate(((.046,0),(.038,6),(.052,1),(.030,5))): o=mo.book(t,.255-.012*k,.185-.008*k,ls[c]); off(o,ry=90); off(o,-.127+.006*k,0,t/2); off(o,rz=float(r.normal(14,7))); P.append(off(o,.42,-.16,z)); z+=t
    P.append(prism('stand',rrect(.17,.075,.010,4),.018,d['wood'],'z',.004,2,uv=3,center=(-.16,-.20,.009))); P.append(off(lathe('ink',[(0,0),(.020,0),(.021,.020),(.013,.027),(.013,.033),(0,.033)],d['gap'],20),-.20,-.20,.018)); P.append(tube('pen',[(-.115,-.20,.022),(-.095,-.165,.135)],[.0045,.0030],d['redb'],8)); return join('prop_old_desk_things',P)

def plate(d):
    """the small dark plate beside the door. The number is written in the game. Origin: middle, on the wall"""
    P=[box('pl',(.190,.010,.118),(0,-.005,0),mat('PlateDark',tex=texset('r3_plate','#20262B',.07,.42,.07,metal=.6,bump=.08,seed=451),nstr=.4),.003,2)]; b=mat('PlateRim',color='#59646C',rough=.4,metal=.8)
    for sx,sz,w,h in((0,1,.178,.0026),(0,-1,.178,.0026),(1,0,.0026,.104),(-1,0,.0026,.104)): P.append(box('r',(w,.0014,h),(sx*.0877,-.0104,sz*.0520),b,0))
    for sx in(-1,1):
        for sz in(-1,1): P.append(sphere('s',.0034,(sx*.079,-.0100,sz*.0435),b,10,6,(1,.6,1)))
    return join('prop_door_plate',P)

L={'clubchair':clubchair,'desk':desk,'banker':banker,'curtain':curtain,'deskthings':deskthings,'plate':plate}
if __name__=='__main__':
    for n,f in L.items():
        if only and n not in only: continue
        reset(); r=f(M()); fn=(r[0] if isinstance(r,tuple) else r.name)+'.glb'; rs=r[1:] if isinstance(r,tuple) else [r]
        bpy.ops.export_scene.gltf(filepath=f'{OUT}/{fn}',export_format='GLB',export_yup=True,export_apply=True,export_tangents=False,export_image_format='AUTO',export_animations=False)
        print('OK',fn,dict(tris=sum(tris(o) for o in rs),size=[round(x,3) for x in rs[0].dimensions],kb=os.path.getsize(f'{OUT}/{fn}')//1024),flush=True)
