"""paints Marsh's skin and eyes. Colours are placed by 3D position, shapes are drawn by hand in the picture's grid and mirrored."""
from marsh_face import *
from PIL import Image,ImageDraw,ImageFilter
def posmap(p,n=2048):
    """3D position and normal for every texel"""
    co=p['co']; pos=np.zeros((n,n,3),np.float32); hit=np.zeros((n,n),bool); k=0; uv=p['uv']*[n,-n]+[0,n]
    for f in p['F']:
        u=uv[k:k+len(f)]; k+=len(f)
        for a,b,c in ([(0,i,i+1) for i in range(1,len(f)-1)]):
            A,Bq,C=u[a],u[b],u[c]; lo=np.floor(np.minimum(np.minimum(A,Bq),C)-1.5).astype(int); hi=np.ceil(np.maximum(np.maximum(A,Bq),C)+1.5).astype(int); lo=np.maximum(lo,0); hi=np.minimum(hi,n)
            if (hi<=lo).any(): continue
            X,Y=np.meshgrid(np.arange(lo[0],hi[0])+.5,np.arange(lo[1],hi[1])+.5); d=(Bq[1]-C[1])*(A[0]-C[0])+(C[0]-Bq[0])*(A[1]-C[1])
            if abs(d)<1e-9: continue
            w0=((Bq[1]-C[1])*(X-C[0])+(C[0]-Bq[0])*(Y-C[1]))/d; w1=((C[1]-A[1])*(X-C[0])+(A[0]-C[0])*(Y-C[1]))/d; w2=1-w0-w1; e=.12+1.2/max(1,math.sqrt(abs(d)))
            m=(w0>-e)&(w1>-e)&(w2>-e); s=pos[lo[1]:hi[1],lo[0]:hi[0]]; h=hit[lo[1]:hi[1],lo[0]:hi[0]]; inside=(w0>=0)&(w1>=0)&(w2>=0); m&=inside|~h
            P=w0[...,None]*co[f[a]]+w1[...,None]*co[f[b]]+w2[...,None]*co[f[c]]; s[m]=P[m]; h|=m
    return pos,hit
SS=4
def mask(polys,blur=0,lines=()):
    """grayscale drawing on the 960x900 grid, soft edge"""
    im=Image.new('L',(960*SS//2,900*SS//2),0); d=ImageDraw.Draw(im); q=SS/2
    for P in polys: d.polygon([(x*q,y*q) for x,y in P],fill=255)
    for L,wd in lines:
        L=curve(L); 
        for (x0,y0),(x1,y1),t in zip(L[:-1],L[1:],np.linspace(0,1,len(L)-1)): r=max(.6,(wd(t) if callable(wd) else wd))*q/2; d.ellipse((x0*q-r,y0*q-r,x0*q+r,y0*q+r),fill=255)
    return np.asarray(im.filter(ImageFilter.GaussianBlur(max(.6,blur*q))) if blur or True else im,float)/255
def curve(P,n=24):
    P=np.array(P,float); Q=[P[0]]
    if len(P)<3: return [tuple(p) for p in np.linspace(P[0],P[-1],n*2)]
    E=np.vstack([2*P[0]-P[1],P,2*P[-1]-P[-2]])
    for i in range(1,len(E)-2):
        for t in np.linspace(0,1,n+1)[1:]: a,b,c,d=E[i-1:i+3]; Q.append(.5*((2*b)+(-a+c)*t+(2*a-5*b+4*c-d)*t*t+(-a+3*b-3*c+d)*t**3))
    return [tuple(q) for q in Q]
def sample(M,P,mirror):
    """look the drawing up at 3D points. mirror: use the viewer-left drawing for both sides"""
    Q=P.copy(); 
    if mirror: Q[...,0]=-np.abs(Q[...,0])
    s=t3.proj(Q.reshape(-1,3)); gx=((s[:,0]-380)*6*SS/2).clip(0,M.shape[1]-1.01); gy=((s[:,1]-215)*6*SS/2).clip(0,M.shape[0]-1.01)
    i,j=gx.astype(int),gy.astype(int); u,v=gx-i,gy-j; r=M[j,i]*(1-u)*(1-v)+M[j,i+1]*u*(1-v)+M[j+1,i]*(1-u)*v+M[j+1,i+1]*u*v; return r.reshape(P.shape[:-1])
from lib import srgb,lin
def paint(p,nrm,out='/home/user/work/tex/marsh_skin.png',n=2048):
    pos,hit=posmap(p,n); skin=srgb('#DAAA8C'); img=np.ones((n,n,3))*skin; front=hit&(pos[...,2]>1.36)&(pos[...,1]<.0)
    P=pos[front]; c=np.ones((len(P),3))*skin
    def lay(col,a): c[:]=c*(1-a[:,None])+srgb(col)*a[:,None]
    S=lambda polys=(),blur=6,lines=(),mirror=True:sample(mask(polys,blur,lines),P,mirror)
    lay('#B4745A',.60*S([[(330,470),(425,505),(470,585),(515,680),(548,760),(560,830),(380,800),(300,600)]],5)*np.clip(1.15-S([[(200,300),(395,300),(400,520),(410,640),(440,900),(200,900)]],40),0,1))           # flat plane from the eye to the jaw
    lay('#D08E72',.35*S([[(440,520),(520,545),(545,610),(500,640),(465,580)]],16))                      # colour on the cheek
    lay('#B98672',.35*S([[(400,760),(470,740),(600,800),(640,840),(480,840)]],22))                     # under the jaw
    lay('#74483A',.86*S([[(392,742),(480,797),(560,818),(625,822),(665,800),(690,900),(380,900)]],6,mirror=False)*(1-smooth(1.437,1.448,P[:,2])*(P[:,1]<-.10)))   # shade below the chin
    lay('#9A5F4A',.72*S([[(462,462),(490,430),(530,418),(575,432),(596,470),(590,484),(560,452),(525,438),(485,448)]],7)) # upper lid
    lay('#B07A66',.45*S([[(485,500),(530,508),(580,498),(560,520),(515,520)]],8))                       # under the eye
    lay('#A66E55',.62*S([[(596,452),(618,455),(632,500),(636,590),(596,606),(584,585),(604,520)]],4))             # side of the nose
    lay('#8E5842',.80*S([[(588,598),(640,602),(692,606),(662,638),(622,630)]],6,mirror=False)); lay('#6A3A2F',.75*S([[(606,616),(630,612),(640,624),(620,630)]],3))                                 # nostril
    up=[(550,691),(585,676),(622,662),(645,668),(662,662),(688,676),(703,691),(672,694),(645,697),(600,695)]; lo=[(550,691),(600,695),(645,697),(672,694),(703,691),(686,712),(650,726),(610,722),(578,708)]
    lay('#8A4B3E',.95*S([up],2.2,mirror=False)); lay('#A9604F',.95*S([lo],2.4,mirror=False)); lay('#C58A78',.5*S([[(612,706),(655,707),(650,716),(618,716)]],5,mirror=False))
    lay('#4B211C',.9*S((),1.2,[([(550,691),(600,694),(645,697),(680,694),(704,691)],lambda t:3.2+2*math.sin(math.pi*t))],mirror=False))
    lay('#110F11',.98*S([[(440,414),(470,396),(498,389),(545,402),(590,420),(612,428),(610,439),(585,437),(540,421),(500,408),(470,407)]],1.6))   # brow
    lay('#120C0D',.97*S((),1.3,[([(452,472),(472,463),(500,455),(530,452),(562,463),(590,491)],lambda t:12*math.sin(math.pi*min(1,.25+.75*t))**.6+1.0)]))          # upper lash line
    lay('#8A5A4B',.45*S((),2.0,[([(478,482),(500,494),(530,498),(562,492),(588,486)],3)]))              # lower lash line
    oval=S([[(500,246),(600,252),(660,278),(720,350),(772,402),(792,470),(800,900),(340,900),(345,500),(372,440),(430,340),(480,262)]],3,mirror=False); ear=S([[(235,425),(362,425),(362,640),(235,640)]],2,mirror=False)   # hairline
    lay('#1B1B1F',(1-np.maximum(oval,ear))*smooth(1.475,1.49,P[:,2])*.97)
    img[front]=c; img[~hit]=skin; img[hit&~front&(pos[...,2]>1.49)&(pos[...,2]<2)]=srgb('#1B1B1F')
    # hands: a little warmer at the knuckles and finger tips
    im=Image.fromarray((np.clip(img,0,1)*255+.5).astype(np.uint8)); im.save(out); return out
def eye_tex(out='/home/user/work/tex/marsh_eye.png',n=512):
    """front view of an eyeball, x,y -1..1"""
    y,x=np.mgrid[0:n,0:n]; x=(x+.5)/n*2-1; y=1-(y+.5)/n*2; r=np.hypot(x,y); a=np.arctan2(y,x); R=.42
    c=np.ones((n,n,3))*srgb('#B4BBBF'); c*=(1-.35*smooth(.45,1,r))[...,None]; c*=(1-.80*smooth(-.02,.50,y))[...,None]
    g=np.random.default_rng(4); ph=g.uniform(0,6.28,14); fib=sum(np.sin(a*k+ph[i])/(1+i*.3) for i,k in enumerate(range(9,65,4)))
    ir=srgb('#36444F')[None,None]*(1+.10*fib[...,None]*smooth(.12,.35,r)[...,None])*(1-.70*smooth(-.02,.36,y)[...,None]+.35*smooth(-.05,-.38,y)[...,None])
    m=1-smooth(R-.02,R+.02,r); c=c*(1-m[...,None])+ir*m[...,None]; ring=np.exp(-((r-R*.95)/.045)**2)*.85; c*=(1-ring)[...,None]
    pu=1-smooth(.17,.20,r); c=c*(1-pu[...,None])+.02*pu[...,None]; hl=np.exp(-(((x+.16)/.055)**2+((y-.15)/.055)**2)**2); c=c*(1-hl[...,None])+.80*hl[...,None]
    Image.fromarray((np.clip(c,0,1)*255+.5).astype(np.uint8)).save(out); return out
# ---------------- normals like a painting: flat planes with soft edges between them
def vnormals(co,F):
    T=[(f[0],f[i],f[i+1]) for f in F for i in range(1,len(f)-1)]; T=np.array(T); N=np.cross(co[T[:,1]]-co[T[:,0]],co[T[:,2]]-co[T[:,0]]); v=np.zeros_like(co)
    for k in range(3): np.add.at(v,T[:,k],N)
    return v/np.maximum(np.linalg.norm(v,axis=1,keepdims=True),1e-12)
def planes(co,F,it=20,s_ang=.35,s_d=.012,mix=.8):
    """bilateral filter on face normals. returns one normal per loop"""
    from scipy.spatial import cKDTree
    fc=np.array([co[list(f)].mean(0) for f in F]); n=[]; ar=[]
    for f in F: 
        q=co[list(f)]; v=np.cross(q[1]-q[0],q[2]-q[0])+(np.cross(q[2]-q[0],q[3]-q[0]) if len(f)>3 else 0); l=np.linalg.norm(v); n.append(v/max(l,1e-12)); ar.append(l)
    n=np.array(n); ar=np.array(ar); tr=cKDTree(fc); d,ix=tr.query(fc,k=min(48,len(F)-1)); wd=np.exp(-(d/s_d)**2/2)*ar[ix]; n0=n.copy()
    for _ in range(it):
        dn=((n[ix]-n[:,None])**2).sum(-1); w=wd*np.exp(-dn/(2*s_ang**2)); n=(n[ix]*w[...,None]).sum(1); n/=np.maximum(np.linalg.norm(n,axis=1,keepdims=True),1e-12)
    # loop normals: average of near faces that look the same way
    vf=[[] for _ in co]
    for i,f in enumerate(F):
        for v in f: vf[v].append(i)
    vn=vnormals(co,F); L=[]
    for i,f in enumerate(F):
        for v in f:
            q=np.array(vf[v]); w=np.exp(-((n[q]-n[i])**2).sum(1)/(2*.22**2)); m=(n[q]*w[:,None]).sum(0); m/=np.linalg.norm(m); r=m*mix+vn[v]*(1-mix); L.append(r/np.linalg.norm(r))
    return np.array(L)

def relax(co,F,w,it=12):
    """smooths small wrinkles, w = how much per vertex"""
    n=len(co); a=np.concatenate([np.array(f) for f in F]); b=np.concatenate([np.roll(np.array(f),-1) for f in F]); i=np.r_[a,b]; j=np.r_[b,a]; deg=np.bincount(i,minlength=n)[:,None]; q=co.copy()
    for _ in range(it):
        s=np.zeros_like(q)
        for k in range(3): s[:,k]=np.bincount(i,weights=q[j,k],minlength=n)
        q=q+(s/np.maximum(deg,1)-q)*w[:,None]*.6
    return q

def vertex_ao(p,meshes,reach=.045,rays=48,seed=1):
    """how open each vertex is, 0..1"""
    from mathutils.bvhtree import BVHTree
    bv=[BVHTree.FromPolygons([Vector(v) for v in m['co']],m['F']) for m in meshes]; g=np.random.default_rng(seed); d=g.normal(size=(rays,3)); d/=np.linalg.norm(d,axis=1,keepdims=True); N=vnormals(p['co'],p['F']); r=np.zeros(len(N))
    for i,(c,n) in enumerate(zip(p['co'],N)):
        dd=np.where((d@n)[:,None]<0,-d,d); w=dd@n; o=Vector(c+n*.0012); h=0
        for q,wi in zip(dd,w):
            if any(b.ray_cast(o,Vector(q),reach)[0] is not None for b in bv): h+=wi
        r[i]=1-h/w.sum()
    return r
def ao_layer(p,ao,n=2048):
    """spreads a per-vertex value over the skin texture"""
    q=dict(p); q['co']=np.c_[ao,ao,ao]; m,hit=posmap(q,n); return m[...,0],hit
