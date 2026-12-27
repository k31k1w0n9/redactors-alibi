"""The quiet signs in the rooms (Keiki, 27 December: "Build all"): steel scissors, a photo frame, Marsh's small safe, a second lock for door 305 and a
thin blue sheet of copy paper. Original models, CC0. No brand, no word and no number is on a model.
Run: OUT=<folder> TEX=<folder> python signs.py [names]. Units: metres, Z up, front faces -Y."""
import sys, os; H0=os.path.dirname(os.path.abspath(__file__)); only=sys.argv[1:]; sys.argv=sys.argv[:1]
sys.path.insert(0,os.path.join(H0,'..')); sys.path.insert(0,os.path.join(H0,'..','office90s'))
from lib import *
from office90s import off, bez, disc
OUT=os.environ.get('OUT','/home/user/work/glb'); pi=math.pi
def at(o,x=0,y=0,z=0): o.location=(x,y,z); return o

def scissors():
    """office scissors with black grips, a little open. Two halves (ScissorsA, ScissorsB), both turn round the pin, so the game can open them later.
    They lie flat, the points go to +Y. Origin: the pin, on the desk"""
    s=mat('ScissorSteel',tex=texset('sci_steel','#A9B2B8',.05,.27,.06,metal=.9,grain=(1,22),bump=.05,seed=701),nstr=.25); k=mat('ScissorGrip',color='#121518',rough=.36,spec=.5); R=[]
    def loop(cx,cy,rx,ry,n=40): return [(cx+rx*math.copysign(abs(math.cos(t))**.85,math.cos(t)),cy+ry*math.sin(t)) for t in np.linspace(0,2*pi,n+1)[:-1]]
    for q,(nm,ry,cy,z) in ((1,('ScissorsA',.0215,-.0700,.0052)),(-1,('ScissorsB',.0290,-.0765,.0032))):
        P=[]; b=[(q*-.0074,-.010),(q*-.0070,.018),(q*-.0052,.062),(q*-.0012,.1080),(q*.0004,.1115),(q*.0018,.1080),(q*.0024,.050),(q*.0040,.012),(q*.0078,-.004),(q*.0098,-.030),(q*.0040,-.034)]
        P.append(prism('blade',b if q>0 else b[::-1],.0019,s,'z',.0005,2,uv=6,center=(0,0,z)))
        g=[(q*.0110,-.022),(q*.0128,-.040),(q*.0100,-.052),(q*.0030,-.050),(q*.0034,-.030)]; P.append(prism('neck',g if q>0 else g[::-1],.0074,k,'z',.0022,3,center=(0,0,z)))
        P.append(tube('ring',[(x,y,z) for x,y in loop(q*.0178,cy,.0142,ry)],.0042,k,12,closed=True)); R.append(join(nm,P))
    P=[disc('p',.0044,.0016,(0,0,.0062),s,'z',28),disc('p2',.0030,.0010,(0,0,.0074),s,'z',24)]; bpy.context.view_layer.update(); R[0]=join('ScissorsA',[R[0]]+P); return R

def frame(W=.214,H=.158):
    """a wooden photo frame that stands on the desk. The game puts the photo into "PhotoPlace". It looks to -Y and leans back. Origin: on the desk, middle"""
    w=mat('PhotoWood',tex=texset('sig_frame','#4A2A19',.08,.40,.06,grain=(14,1),bump=.08,seed=711),nstr=.45); d=mat('PhotoBack',color='#15110E',rough=.8); g=mat('PhotoGold',color='#94783F',rough=.36,metal=.75); m=mat('PhotoPaper',color='#8A9094',rough=.35); P=[]; t=.0135
    pf=[(-.008,0),(.0045,0),(.0062,.004),(.0040,.0095),(-.0040,.0115),(-.008,.0100)]
    for L,sg,ax in ((W,1,0),(W,-1,0),(H,1,1),(H,-1,1)):                                                             # four mitred bars
        v=[];n=len(pf)
        for e in(-1,1):
            for u,h in pf:
                a=(L/2-t/2+u)*e; c=((W if ax else H)/2-t/2+u)*sg; v.append((a,-h,c) if ax==0 else (c,-h,a))
        o=new('bar',v,[tuple(range(n)),tuple(range(n,2*n))[::-1]]+[(i,(i+1)%n,n+(i+1)%n,n+i) for i in range(n)]); from_=o; import lib; lib._finish(o,w,.0008,2,uv=5); P.append(o)
    P.append(box('gold',(W-2*t+.005,.0022,H-2*t+.005),(0,-.0042,0),g,0)); P.append(box('back',(W-.006,.0035,H-.006),(0,.0012,0),d,.0008,1))
    leg=box('leg',(.046,.0030,.128),(0,0,-.064),d,.0008,1); leg.data.transform(Matrix.Translation((0,.004,.050))@Matrix.Rotation(math.radians(30),4,'X')); P.append(leg); body=join('PhotoFrame',P)
    pic=grid('PhotoPlace',lambda u,v:((u-.5)*(W-2*t),-.0058,(v-.5)*(H-2*t)),1,1,m)
    M=Matrix.Translation((0,0,H/2*math.cos(math.radians(13))))@Matrix.Rotation(math.radians(-13),4,'X')
    for o in(body,pic): o.data.transform(M)
    return [body,pic]

def safe(W=.44,D=.42,H=.50,t=.034):
    """a small office safe on the floor. Its door is the node SafeDoor: turn it round Z to open (hinge on the right, as you look at it). Inside: one shelf, and nothing. Origin: floor, middle"""
    p=mat('SafePaint',tex=texset('sig_safe','#33444A',.06,.42,.06,bump=.10,seed=721,mottle=1.2),nstr=.35); i=mat('SafeInside',color='#5B6266',rough=.62); s=mat('SafeSteel',tex=texset('sci_steel','#A9B2B8',.05,.27,.06,metal=.9,grain=(1,22),bump=.05,seed=701),nstr=.25); k=mat('SafeDark',color='#0E1113',rough=.42); P=[]; f=-D/2
    P+= [box('l',(t,D-.03,H-.03),(-W/2+t/2,.015,H/2+.015),p,.004,3,uv=2),box('r',(t,D-.03,H-.03),(W/2-t/2,.015,H/2+.015),p,.004,3,uv=2),box('top',(W,D-.03,t),(0,.015,H-t/2),p,.004,3,uv=2),box('bot',(W,D-.03,t),(0,.015,.030+t/2),p,.004,3,uv=2),box('back',(W-.02,.03,H-.05),(0,D/2-.015,H/2+.015),p,.002,1,uv=2)]
    x,z0,z1=W/2-t,.030+t,H-t
    for sx in(-1,1): P.append(box('in',(.003,D-.09,z1-z0),(sx*(x-.0015),.02,(z0+z1)/2),i,0))
    P+=[box('inb',(2*x,.003,z1-z0),(0,D/2-.0325,(z0+z1)/2),i,0),box('inf',(2*x,D-.09,.003),(0,.02,z0+.0015),i,0),box('int',(2*x,D-.09,.003),(0,.02,z1-.0015),i,0),box('shelf',(2*x-.004,D-.12,.006),(0,.035,(z0+z1)/2+.03),s,.001,1)]
    for a in(-1,1):
        for b in(-1,1): P.append(lathe('foot',[(0,0),(.022,0),(.024,.004),(.020,.031),(0,.031)],k,20)); off(P[-1],a*(W/2-.05),b*(D/2-.06)+.01,0)
    body=join('SafeBody',P); P=[]; w,h=W-.012,H-.045; c=(-w/2,-.018,.030+h/2+.004)                                           # the door, written down from its hinge
    P+=[box('d',(w,.036,h),c,p,.005,3,uv=2),box('plug',(2*x-.012,.030,z1-z0-.012),(c[0],.012,(z0+z1)/2),i,.003,2)]
    for zz in(.12,.38): P.append(off(lathe('hinge',[(0,-.028),(.0085,-.028),(.0085,.028),(0,.028)],s,18),0,-.020,zz))
    dz=.335; P.append(disc('ring',.040,.006,(c[0]-.01,-.0375,dz),k,'y-',48)); P.append(disc('dial',.031,.012,(c[0]-.01,-.0440,dz),s,'y-',48)); P.append(disc('knob',.0165,.018,(c[0]-.01,-.056,dz),k,'y-',32))
    for q in range(20): a=2*pi*q/20; P.append(box('m',(.0011,.0006,.0050 if q%5 else .0085),(c[0]-.01+.0355*math.sin(a),-.0409,dz+.0355*math.cos(a)),s,0,rot=(0,math.degrees(a),0)))
    P.append(disc('hub',.017,.014,(c[0]-.01,-.043,.205),s,'y-',32)); P.append(tube('lever',[(c[0]-.01,-.052,.205),(c[0]-.045,-.055,.205),(c[0]-.092,-.053,.205)],[.0085,.0075,.0060],s,14)); P.append(sphere('end',.0095,(c[0]-.095,-.053,.205),k,18,10))
    for zz in(.10,.24,.38): P.append(off(off(lathe('bolt',[(0,0),(.0085,0),(.0085,.018),(.0070,.021),(0,.021)],s,18),ry=-90),-w+.012,.010,zz))
    door=join('SafeDoor',P); return [body,at(door,W/2-.006,f+.030,0)]

def lock():
    """a round lock, new and shiny, as somebody puts it on an old door. It sits on the wood and looks to -Y. Origin: on the wood, middle"""
    s=mat('NewSteel',color='#D5DADD',rough=.16,metal=1.0); b=mat('NewBrass',color='#D8B45A',rough=.20,metal=.95); k=mat('NewDark',color='#07080A',rough=.6); P=[]
    P.append(off(lathe('ros',[(0,0),(.0300,0),(.0300,.0035),(.0275,.0068),(.0205,.0085),(.0190,.0150),(.0165,.0172),(0,.0172)],s,48),rx=90)); P.append(disc('cyl',.0118,.0030,(0,-.0180,0),b,'y-',40))
    P.append(box('slot',(.0024,.0010,.0125),(0,-.0212,-.0012),k,0)); P.append(disc('hole',.0026,.0010,(0,-.0208,.0040),k,'y-',18)); return [join('prop_new_lock',P)]

def copysheet(W=.205,H=.285):
    """one thin sheet of blue copy paper, a little wavy. Flat, its long side goes to Y. Origin: middle"""
    m=mat('CopyBlue',tex=texset('sig_copy','#5E86B4',.05,.55,.04,bump=.05,seed=731),nstr=.2,double=True)
    return [grid('prop_copy_sheet',lambda u,v:((u-.5)*W,(v-.5)*H,.0008*math.sin(7*u+1)*math.sin(5*v)+.0060*max(0,(v-.90)/.10)**2+.0030*max(0,(u-.93)/.07)**2),14,18,m,uv=1.0)]

L={'scissors':('prop_scissors',scissors),'frame':('prop_photo_frame',frame),'safe':('prop_small_safe',safe),'lock':('prop_new_lock',lock),'copysheet':('prop_copy_sheet',copysheet)}
if __name__=='__main__':
    for n,(fn,f) in L.items():
        if only and n not in only: continue
        reset(); r=f(); bpy.context.view_layer.update()
        bpy.ops.export_scene.gltf(filepath=f'{OUT}/{fn}.glb',export_format='GLB',export_yup=True,export_apply=True,export_tangents=False,export_image_format='AUTO',export_animations=False)
        print('OK',fn,dict(tris=sum(tris(o) for o in r),parts=len(r),size=[round(x,3) for x in r[0].dimensions],kb=os.path.getsize(f'{OUT}/{fn}.glb')//1024),flush=True)
