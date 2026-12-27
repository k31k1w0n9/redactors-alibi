"""real glasses: a rim with a flat front, a depth and a bevel, a bridge on the nose, end pieces, hinges, arms that lie on the temple and bend behind the ear, lenses"""
from facepaint import *
def loop(P,n=60):
    q=np.array(DP.curve(P,24,True),float); d=np.linalg.norm(np.diff(np.r_[q,q[:1]],axis=0),axis=1); s=np.r_[0,np.cumsum(d)]; t=np.linspace(0,s[-1],n,endpoint=False); Q=np.r_[q,q[:1]]; return np.stack([np.interp(t,s,Q[:,k]) for k in (0,1)],1)
def normals(L):
    t=np.roll(L,-1,0)-np.roll(L,1,0); t/=np.linalg.norm(t,axis=1)[:,None]; n=np.stack([t[:,1],-t[:,0]],1); a=.5*(L[:,0]*np.roll(L[:,1],-1)-np.roll(L[:,0],-1)*L[:,1]).sum(); return n*np.sign(a)
def tubes(R,closed_u=True,cap=False):
    """R: (n along, m around, 3) -> V,F"""
    n,m,_=R.shape; V=R.reshape(-1,3); F=[]
    for i in range(n if closed_u else n-1):
        for j in range(m):
            a=i*m+j; b=i*m+(j+1)%m; c=((i+1)%n)*m+(j+1)%m; d=((i+1)%n)*m+j; F+=[(a,b,c),(a,c,d)]
    if cap: 
        for i,s in ((0,1),(n-1,-1)): F+=[(i*m,i*m+j,i*m+j+1)[::s] for j in range(1,m-1)]
    F=np.array(F); v=V[F]; vol=(v[:,0]*np.cross(v[:,1],v[:,2])).sum(); return V,(F if vol>0 else F[:,::-1])
def bar(P,h,w,up=(0,1,0),m=8,bev=.28):
    """a bar with a bevelled square cut along the points P (mm). h height, w thickness (lists or numbers)"""
    P=np.array(P,float); n=len(P); h=np.broadcast_to(np.asarray(h,float),n); w=np.broadcast_to(np.asarray(w,float),n); t=np.gradient(P,axis=0); t/=np.linalg.norm(t,axis=1)[:,None]; s=np.cross(t,np.array(up,float)); s/=np.linalg.norm(s,axis=1)[:,None]; u=np.cross(s,t); b=bev; C=[(1,1-b),(1-b,1),(-(1-b),1),(-1,1-b),(-1,-(1-b)),(-(1-b),-1),(1-b,-1),(1,-(1-b))]; return tubes(np.stack([P+s*(a*w/2)[:,None]+u*(c*h/2)[:,None] for a,c in C],1),False,True)
def smooth_path(P,n=40):
    P=np.array(P,float); s=np.r_[0,np.cumsum(np.linalg.norm(np.diff(P,axis=0),axis=1))]; from scipy.interpolate import PchipInterpolator as I; t=np.linspace(0,s[-1],n); return np.stack([I(s,P[:,k])(t) for k in range(3)],1),t/s[-1]
def ball_(c,r,n=10):
    a=np.linspace(0.02,np.pi-.02,n); b=np.linspace(0,2*np.pi,n*2,endpoint=False); R=np.stack([np.stack([np.sin(x)*np.cos(b),np.cos(x)*np.ones_like(b),np.sin(x)*np.sin(b)],1) for x in a]); V,F=tubes(R*np.array(r)+np.array(c),False,True); return V,F
STYLE=dict(
 # slim dark plastic, low, the upper line goes up a little to the outside
 reyes=dict(lens=[(12.4,2.6),(16.5,4.7),(30,5.6),(46,6.5),(57.5,6.6),(61.4,3.4),(61.4,-5),(59.4,-15),(53.5,-19.4),(40,-20.2),(26,-19.4),(19,-15.6),(15.2,-7.5),(12.7,-1.4)],top=3.4,side=2.8,low=2.35,depth=3.6,wrap=2.6,tilt=.09,arm=(5.0,3.4,4.2),armw=2.3,pads='solid',col='frame'),
 # thin round metal
 victor=dict(lens=[(34.2+19.6*np.cos(a),-1.6+18.6*np.sin(a)) for a in np.linspace(0,2*np.pi,16,endpoint=False)],top=1.05,side=1.0,low=.95,depth=1.7,wrap=2.0,tilt=.07,arm=(1.9,1.5,3.2),armw=1.3,pads='metal',col='metal'))
def build(style,V,F,eye,ear,hair=None,push=0.,over=0.):
    """V,F the head in metres (x = his right, -z = face), eye = (x,y,z) of his right eye, ear = mask of the ears per point. gives {name: (V,F)} in metres and the lens outline in mm"""
    S=STYLE[style]; mm=1e3; T=BVHTree.FromPolygons(V.tolist(),F.tolist()); ey=eye[1]*mm; nose=lambda y,x=0:(lambda h:h[2]*mm if h else -90.)(T.ray_cast(Vector((x/mm,y/mm,-.3)),Vector((0,0,1)),.6)[0]); y0=ey+1.; zb=min(nose(y0+k) for k in (-2,0,2))-.6-push
    L=loop(S['lens']); N=normals(L); out=dict()
    # the front must stay clear of brow and cheek
    place=lambda u,y,d:np.stack([-u,ey+y,zb-S['depth']+d+S['wrap']*(u/mm)**2*mm+S['tilt']*(y-2.)],-1)     # u: + = right in the picture = his left (x<0)
    gap=min((nose(ey+y,-s*u)-(place(np.array(u*1.),np.array(y*1.),0.)[2]+S['depth'])) for u,y in L[::4] for s in (1,)); 
    if gap<.8: zb-= (.8-gap); place=(lambda zb:lambda u,y,d:np.stack([-u,ey+y,zb-S['depth']+d+S['wrap']*(u/mm)**2*mm+S['tilt']*(y-2.)],-1))(zb)
    ang_=np.arctan2(N[:,1],N[:,0]); w=S['low']+(S['side']-S['low'])*sm(-.9,.1,N[:,1])+(S['top']-S['side'])*sm(.3,.95,N[:,1]); prof=[(0,1),(0,.18),(.16,0),(.84,0),(1,.18),(1,1)]
    for s,k in ((1,'l'),(-1,'r')):
        R=np.stack([place(*(lambda q:(q[:,0]*s,q[:,1]))(L+N*(a*w)[:,None]),b*S['depth']*np.ones(len(L))) for a,b in prof],1); out['Rim'+k]=tubes(R)
        c=L.mean(0); G=np.r_[L-N*.0,[c]]; gl=place(G[:,0]*s,G[:,1],np.full(len(G),S['depth']*.45)); n=len(L); f=np.array([(i,(i+1)%n,n) for i in range(n)]); v=gl[f]; nn=np.cross(v[:,1]-v[:,0],v[:,2]-v[:,0]); f=f if nn[:,2].mean()<0 else f[:,::-1]; out['Lens'+k]=(gl,f); out['LensUV'+k]=np.stack([(G[:,0]*s-L[:,0].min()*s)/(np.ptp(L[:,0]))*1.,(G[:,1]-L[:,1].min())/np.ptp(L[:,1])],1) if s>0 else np.stack([(L[:,0].max()-G[:,0])/np.ptp(L[:,0]),(G[:,1]-L[:,1].min())/np.ptp(L[:,1])],1)
        # end piece and arm
        i=np.argmax(L[:,0]+.55*L[:,1]); e=L[i]; pe=place(np.array((e[0]+w[i]*.6)*s),np.array(e[1]-S['arm'][0]*.35),np.array(S['depth']*.5)); m_=(ear>.3)&(np.sign(V[:,0])==-s)&(np.abs(V[:,0])>.0772)&(V[:,1]>-.02)&(V[:,1]<.07); E=V[m_]*mm; top=E[np.argmax(E[:,1])]; yr=top[1]-4.2; zr=E[E[:,1]>top[1]-16][:,2].min()+3.
        def side(y,z,add):     # how far out the skin is at the temple
            h=T.ray_cast(Vector((-s*.2,y/mm,z/mm)),Vector((s,0,0)),.4)[0]; return -s*((abs(h[0])*mm if h else 70)+add)
        P=[pe,pe+[-s*2.4,0,3.0],pe+[-s*3.0,0,8.]]; ys=lambda z:np.interp(z,[pe[2],zr],[pe[1],yr+1.5])
        for z in np.linspace(pe[2]+22,zr-8,5): x=side(ys(z),z,2.2+over*sm(pe[2]+16,pe[2]+30,z)); lim=abs(P[2][0])*np.interp(z,[pe[2],zr-8],[1,0])+abs(side(yr+1.5,zr-8,2.))*np.interp(z,[pe[2],zr-8],[0,1]); P.append(np.array([-s*max(abs(x),lim-1.5),ys(z),z]))
        xe=-s*min(abs(side(yr+6,zr+6,2.2)),78.); P+=[np.array([xe,yr+1.2,zr+6]),np.array([xe,yr-5,zr+17]),np.array([xe-(-s)*1.5,yr-22,zr+27])]; Q,t=smooth_path(P,26); h=np.interp(t,[0,.05,.55,.80,1],[S['arm'][0]*.9,S['arm'][0],S['arm'][1],S['arm'][1]*1.05,S['arm'][2]]); th=np.interp(t,[0,.8,1],[S['armw'],S['armw']*.85,S['armw']*1.1]); out['Arm'+k]=bar(Q,h,th); out['path'+k]=Q
        # hinge: a small metal leaf on the inside, two pins on the outside
        out['Hinge'+k]=bar([pe+[-s*2.9,0,2.2],pe+[-s*3.1,0,4.2],pe+[-s*3.2,0,6.4]],S['arm'][0]*.46,S['armw']*1.45)
        if S['pads']=='metal':
            c=place(np.array(8.6*s),np.array(-6.4),np.array(S['depth']+3.0)); out['Pad'+k]=ball_(c,(1.5,3.9,2.3)); a=L[np.argmin(np.hypot(L[:,0]-15.8,L[:,1]+5.))]; pa=place(np.array(a[0]*s),np.array(a[1]),np.array(S['depth'])); Q,_=smooth_path([pa,pa+[s*1.2,-1.6,2.4],pa+[s*3.6,-1.5,3.2],c],12); out['PadArm'+k]=bar(Q,.7,.7)
        else: c=place(np.array(11.0*s),np.array(-4.6),np.array(S['depth']+.6)); out['Pad'+k]=ball_(c,(1.35,4.2,2.1))
    j=np.argmin(np.hypot(L[:,0]-12.5,L[:,1]-(2.4 if S['pads']=='solid' else 1.5))) ; b0=L[j]+N[j]*w[j]*.5; U=np.linspace(-1,1,17)
    if S['pads']=='solid': Y=b0[1]+1.0*(1-U**2); H=S['top']*1.25+1.5*np.abs(U)**3; D=S['depth']*.92
    else: Y=b0[1]+3.2*(1-U**2)**.8; H=np.full(17,1.15); D=1.3
    P=np.array([place(np.array(b0[0]*u_),np.array(y_),np.array(S['depth']*.5-.9*(1-u_*u_))) for u_,y_ in zip(U,Y)]); out['Bridge']=bar(P,H,D)
    return {k:((v[0]/mm,v[1]) if isinstance(v,tuple) else v) for k,v in out.items()},L
def lens_picture(path):
    from PIL import Image; n=256; x,y=np.meshgrid(np.linspace(0,1,n),np.linspace(1,0,n)); d=x*.86+(1-y)*.52; a=.035+.13*np.exp(-((d-.52)/.035)**2)+.07*np.exp(-((d-.64)/.016)**2); a*=sm(0,.12,y)*sm(1,.7,y)*.7+.3; Image.fromarray(np.dstack([np.full((n,n),k,np.uint8) for k in (224,236,246)]+[(a*255).astype(np.uint8)]),'RGBA').save(path)

def flat(V,F):
    """every small face for itself, so the edges of the frame stay clean"""
    v=V[F].reshape(-1,3); n=np.cross(V[F][:,1]-V[F][:,0],V[F][:,2]-V[F][:,0]); n=np.repeat(nz(n),3,0); return v,np.arange(len(v)).reshape(-1,3),n
def join(L): 
    o=0; V=[];F=[]
    for v,f in L: V.append(v); F.append(f+o); o+=len(v)
    return np.concatenate(V),np.concatenate(F)
def lens_mesh(L,V,F,k,nx=18,rings=7):
    """the lens as rings, with a very light veil and one soft streak, stronger to the edge. gives V,F,N,RGBA"""
    n=len(L); c=L.mean(0); s=1 if k=='l' else -1; edge=V[:n]; mid=V[n]; P=[];C=[]
    for r in np.linspace(1,0,rings)[:-1]:
        q=mid+(edge-mid)*r; P.append(q); u=(L-c)*r+c; d=(u[:,0]*s*.80-(u[:,1])*.60); a=.0+.045*np.exp(-((d-(s*34*.80+9))/3.4)**2)+.020*np.exp(-((d-(s*34*.80+17))/1.5)**2); C.append(a)
    P=np.concatenate(P+[mid[None]]); C=np.concatenate(C+[[.0]]); f=[]
    for i in range(rings-2):
        for j in range(n): a,b,cc,d=i*n+j,i*n+(j+1)%n,(i+1)*n+(j+1)%n,(i+1)*n+j; f+=[(a,b,cc),(a,cc,d)]
    f+=[((rings-2)*n+j,(rings-2)*n+(j+1)%n,len(P)-1) for j in range(n)]; f=np.array(f); g=P[f]; nn=np.cross(g[:,1]-g[:,0],g[:,2]-g[:,0]); f=f if nn[:,2].mean()<0 else f[:,::-1]; return P,f,np.tile([0,0,-1.],(len(P),1)),np.c_[np.ones((len(P),3)),C]
