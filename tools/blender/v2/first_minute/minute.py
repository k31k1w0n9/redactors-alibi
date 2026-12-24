"""The door of the first minute and the black pen. Original models (CC0)."""
import os, sys
HERE=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,os.path.dirname(HERE))
OUT=os.environ.get('OUT','/tmp/first_minute/'); os.environ.setdefault('TEX',OUT+'tex')
for d in [OUT,os.environ['TEX']]: os.makedirs(d,exist_ok=True)
from lib import *
def out(fn,obs):
    [tri(o) for o in obs]
    p=OUT+fn
    bpy.ops.object.select_all(action='DESELECT')
    bpy.ops.export_scene.gltf(filepath=p,export_format='GLB',export_yup=True,export_apply=True,export_tangents=True,export_image_format='AUTO',export_animations=False)
    print(fn,sum(tris(o) for o in obs),os.path.getsize(p)//1024,'KB')
def tri(o):
    bm=bmesh.new(); bm.from_mesh(o.data); bmesh.ops.triangulate(bm,faces=[f for f in bm.faces if len(f.verts)>4]); bm.to_mesh(o.data); bm.free(); return o
def at(o,p): o.location=p; return o
def hole(name,W,H,t,holes,m,bevel):
    """a flat board with rectangular openings (x0,x1,z0,z1), made of strips that touch"""
    xs=sorted({0,W,*[v for h in holes for v in h[:2]]}); zs=sorted({0,H,*[v for h in holes for v in h[2:]]})
    v={}; V=[]; F=[]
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
    o=new(name,V,F)
    bm=bmesh.new(); bm.from_mesh(o.data); bmesh.ops.dissolve_limit(bm,angle_limit=.01,verts=bm.verts,edges=bm.edges); bm.to_mesh(o.data); bm.free()
    return _fin(o,m,bevel)
def _fin(o,m,b):
    from lib import _finish
    return _finish(o,m,b,2,uv=1.0)
def tris(o): return sum(len(p.vertices)-2 for p in o.data.polygons)

def door():
    reset()
    paint=mat('DoorPaint',tex=texset('door_paint','#4A6175',var=.05,rough=.42,rvar=.05,bump=.10,seed=5),nstr=.5)
    frame=mat('DoorFrame',tex=texset('door_frame','#3A4E60',var=.05,rough=.46,rvar=.05,bump=.10,seed=9),nstr=.5)
    steel=mat('DoorSteel',tex=texset('door_steel','#8E989E',var=.05,rough=.34,rvar=.06,metal=1,grain=(1,14),bump=.10,seed=12),nstr=.35)
    dark=mat('DoorDark',color='#0A0E12',rough=.6); glass=mat('DoorGlass',color='#C9D6DC',rough=.35)
    W,H,T=.92,2.09,.046; G=(.13,.79,.98,1.92); P=(.13,.79,.33,.84)
    # frame: two posts and a head, with a stop the leaf rests against
    parts=[box('p',(.075,.17,H+.09),(-W/2-.0405,.03,(H+.09)/2),frame,.004),box('p',(.075,.17,H+.09),(W/2+.0405,.03,(H+.09)/2),frame,.004),box('p',(W+.004,.17,.085),(0,.03,H+.046),frame,.004),
           box('p',(.018,.03,H),(-W/2+.006,-.043,H/2),frame,.002),box('p',(.018,.03,H),(W/2-.006,-.043,H/2),frame,.002),box('p',(W,.03,.018),(0,-.043,H-.006),frame,.002),
           box('p',(W,.16,.012),(0,.03,.006),steel,.003)]
    fr=join('DoorFrame303',parts)
    # leaf, origin at the hinge
    parts=[hole('l',W-.008,H-.018,T,[G,P],paint,.0025)]
    for (x0,x1,z0,z1),d in ((G,.012),(P,.010)):
        for s in (-1,1):
            y=s*(T/2-.002)
            parts+=[box('m',(x1-x0+.03,d,.022),((x0+x1)/2,y,z0),paint,.004),box('m',(x1-x0+.03,d,.022),((x0+x1)/2,y,z1),paint,.004),box('m',(.022,d,z1-z0),(x0,y,(z0+z1)/2),paint,.004),box('m',(.022,d,z1-z0),(x1,y,(z0+z1)/2),paint,.004)]
    parts+=[box('m',(P[1]-P[0]+.01,.016,P[3]-P[2]+.01),((P[0]+P[1])/2,0,(P[2]+P[3])/2),paint,.001),
            box('k',(W-.09,.0025,.20),(W/2-.004,-T/2-.001,.125),steel,.001),
            box('e',(.052,.007,.235),(W-.070,-T/2-.0035,1.045),steel,.003),box('e',(.052,.007,.235),(W-.070,T/2+.0035,1.045),steel,.003),
            box('kh',(.007,.002,.020),(W-.070,-T/2-.0075,.975),dark,.0005)]
    kh=lathe('kc',[(.0,.0),(.0052,.0),(.0052,.0012),(0,.0012)],dark,20); place(kh,(0,0,0),(90,0,0)); place(kh,(W-.070,-T/2-.0068,.988)); parts.append(kh)
    for z in (.25,1.05,1.85):
        hg=lathe('h',[(0,-.05),(.008,-.05),(.008,.05),(0,.05)],steel,20); place(hg,(-.004,T/2+.004,z)); parts.append(hg)
    leaf=join('DoorLeaf303',parts); leaf.data.transform(Matrix.Translation((.004,0,.010))); at(leaf,(-W/2,0,0))
    gl=box('DoorGlass303',(G[1]-G[0]+.004,.006,G[3]-G[2]+.004),((G[0]+G[1])/2+.004,0,(G[2]+G[3])/2+.010),glass,0); gl.parent=leaf
    # handle: turns around the spindle
    hs=[]
    for s in (-1,1):
        r=lathe('r',[(0,0),(.0165,0),(.0165,.004),(.0115,.007),(.0095,.020),(.0095,.044),(0,.044)],steel,28); place(r,(0,0,0),(90*s*1,0,0)); place(r,(0,s*(T/2+.006),0)); hs.append(r)
        y=s*(T/2+.044); hs.append(tube('g',[(0.004,y,0),(-.012,y,0),(-.04,y,-.001),(-.085,y,-.004),(-.112,y,-.003),(-.122,y-.0*s,.0)],[.0092,.0095,.0088,.0082,.0076,.0060],steel,14))
    h=join('DoorHandle303',hs); h.parent=leaf; at(h,(W-.066,0,1.095))
    out('prop_door_303.glb',[fr,leaf,gl,h])

def pen():
    reset()
    black=mat('PenBlack',color='#0B0D10',rough=.22,coat=.6); steel=mat('PenSteel',color='#A9B2B8',rough=.24,metal=1); felt=mat('PenFelt',color='#060708',rough=.85); red=mat('PenRed',color='#A50A12',rough=.28)
    tip=prism('t',[(-.0026,.0072),(.0026,.0072),(.0026,.0016),(-.0026,.0)],.0040,felt,axis='y',bevel=.0004)
    o=[tip, lathe('c',[(.0028,.0066),(.0033,.0062),(.0050,.0165),(.0056,.0190),(.0056,.0205)],steel,40),
       lathe('b',[(.0056,.0205),(.0060,.0215),(.0066,.030),(.0071,.047),(.0074,.070),(.0074,.0735)],black,48),
       lathe('r',[(.0074,.0735),(.0078,.0738),(.0078,.0760),(.0074,.0763)],red,48),
       lathe('q',[(.0074,.0763),(.0081,.0768),(.0083,.080),(.0083,.133),(.0079,.1385),(.0062,.1415),(0,.1425)],black,48),
       lathe('s',[(.0083,.0815),(.0086,.0817),(.0086,.0850),(.0083,.0852)],steel,48)]
    clip=prism('cl',[(-.0024,.0),(.0024,.0),(.0019,.044),(-.0019,.044)],.0011,steel,axis='y',bevel=.0004); place(clip,(0,-.0113,.0885)); o+=[clip,box('cj',(.0042,.0040,.0045),(0,-.0098,.1305),steel,.0008)]
    p=join('BlackPen',o); out('prop_black_pen.glb',[p])
door(); pen()
