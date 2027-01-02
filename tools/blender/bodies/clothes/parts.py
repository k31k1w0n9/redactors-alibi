"""pieces of clothing on top of the fallen cloth: bands with ribs, buttons, collars, edges with thickness, soft shade"""
from base import *
from mathutils.bvhtree import BVHTree; from mathutils import Vector
from scipy.interpolate import CubicSpline,PchipInterpolator
class Ground:
    """what lies under a piece"""
    def __init__(s,*M): 
        V=[];F=[];n=0
        for v,f in M: V.append(v); F.append(np.asarray(f)+n); n+=len(v)
        s.V=np.concatenate(V); s.F=np.concatenate(F); s.N=normals(s.V,s.F); s.t=BVHTree.FromPolygons(s.V.tolist(),s.F.tolist())
    def near(s,P):
        o=np.zeros((len(P),3)); n=np.zeros((len(P),3)); f=np.zeros(len(P),int); d=np.zeros(len(P))
        for i,p in enumerate(P): a,b,k,e=s.t.find_nearest(Vector(p)); o[i]=a; n[i]=b; f[i]=k; d[i]=e
        # soft normals
        T=s.F[f]; w=1/(np.linalg.norm(s.V[T]-o[:,None],axis=2)+1e-4); w/=w.sum(1,keepdims=True); m=norm((s.N[T]*w[...,None]).sum(1)); return o,m,np.where(((P-o)*n).sum(1)<0,-d,d)
    def out(s,P,gap,side=None):
        """pushes points out until they are gap above it"""
        o,n,d=s.near(P); g=np.broadcast_to(gap,len(P)); k=d<g; P=P.copy(); P[k]=o[k]+n[k]*g[k,None]; return P
def spline(P,n,closed=False):
    P=np.asarray(P,float); d=np.r_[0,np.cumsum(np.linalg.norm(np.diff(P,axis=0),axis=1))]; return (CubicSpline(d,P,bc_type='periodic') if closed else PchipInterpolator(d,P))(np.linspace(0,d[-1],n))
def chains(V,F,keep=None):
    """the open edges of a mesh as lines of points"""
    E=np.concatenate([F[:,[0,1]],F[:,[1,2]],F[:,[2,0]]]); k=np.sort(E,1); _,i,c=np.unique(k,axis=0,return_index=True,return_counts=True); R=E[i[c==1]]
    if keep is not None: R=R[keep[R].all(1)]
    nx=dict(R.tolist()); st=[a for a in nx if a not in set(nx.values())]; L=[]; seen=set()
    for a in st+list(nx):
        if a in seen: continue
        q=[a]; seen.add(a)
        while q[-1] in nx and nx[q[-1]] not in seen: q.append(nx[q[-1]]); seen.add(q[-1])
        L.append((np.array(q),nx.get(q[-1])==a))
    return sorted(L,key=lambda l:-len(l[0]))
def even(P,step,closed,soft=6):
    """the same line with even steps, without small zigzags"""
    for _ in range(soft): Q=(np.roll(P,1,0)+np.roll(P,-1,0))/2; Q[[0,-1]]=Q[[0,-1]] if closed else P[[0,-1]]; P=P+(Q-P)*.5
    R=np.r_[P,P[:1]] if closed else P; d=np.r_[0,np.cumsum(np.linalg.norm(np.diff(R,axis=0),axis=1))]; n=max(8,int(round(d[-1]/step))); t=np.linspace(0,d[-1],n+1); return np.stack([np.interp(t,d,R[:,i]) for i in range(3)],1),t
def grid(r,c,flip=False):
    i=np.arange(r*c).reshape(r,c); a,b,q,d=i[:-1,:-1].ravel(),i[:-1,1:].ravel(),i[1:,1:].ravel(),i[1:,:-1].ravel(); F=np.concatenate([np.c_[a,b,q],np.c_[a,q,d]]); return F[:,::-1] if flip else F
def band(line,t,inn,g,wide,high,over=.0015,tuck=.004,ring=False):
    """a knitted band along an edge. inn: which way the cloth lies. -> points, triangles, uv in metres (along, across)"""
    T=norm(np.gradient(line,axis=0)); 
    if ring: T=norm(np.r_[[line[1]-line[-2]],line[2:]-line[:-2],[line[1]-line[-2]]])
    o,n,_=g.near(line); I=norm(inn-T*(inn*T).sum(1,keepdims=True)); w=np.broadcast_to(wide,len(line))[:,None]
    prof=[(-over*.4,-tuck*.9,0),(-over,-.0004,.0),(-over*1.05,high*.55,.02),(-over*.55,high*.95,.05),(.08,high*1.05,.12),(.35,high*1.1,.36),(.66,high*1.1,.66),(.92,high*1.02,.93),(1.0,high*.62,.99),(1.015,-.0006,1.)]; rows=[]; uv=[]
    for a,h,v in prof:
        p=line+I*(w*max(a,0)+(a if a<0 else 0)); q,m,_=g.near(p); rows.append(q+m*h+(I*a if a<0 else 0)); uv.append(np.c_[t,w[:,0]*v])
    for _ in range(6):
        for k in range(1,len(rows)-1): a=rows[k]; b=np.vstack([(a[1]+a[-2])/2 if ring else a[0],(a[:-2]+a[2:])/2,(a[1]+a[-2])/2 if ring else a[-1]]); rows[k]=(a+b)/2
    if ring: rows=[np.vstack([a[:-1],a[:1]]) for a in rows]
    P=np.stack(rows); r,c=P.shape[:2]; F=grid(r,c); V=P.reshape(-1,3); N=normals(V,F); m=g.near(V)[1]
    if (N*m).sum(1)[3*c:8*c].mean()<0: F=F[:,::-1]
    return V,F,np.concatenate(uv)
def button(at,n,r,h=.0022,k=18):
    u=norm(np.cross(n,(0,0,1.))); w=np.cross(n,u); a=np.linspace(0,2*np.pi,k,endpoint=False); ring=np.cos(a)[:,None]*u+np.sin(a)[:,None]*w; R=[(1.,0),(1.02,.55),(.94,.95),(.80,1.),(.70,.72),(0.02,.66)]; V=np.concatenate([at+ring*r*q+n*h*z for q,z in R]); F=[]
    for i in range(len(R)-1):
        for j in range(k): a_,b_=i*k+j,i*k+(j+1)%k; F+=[(a_,b_,b_+k),(a_,b_+k,a_+k)]
    F=np.array(F); N=normals(V,F); return V,(F if (N[:k*2]*ring.repeat(1,0)[np.r_[np.arange(k),np.arange(k)]]).sum()>0 else F[:,::-1])
def solid(V,F,th,N=None):
    """thickness: the face you see stays, the back and the edge are new"""
    N=normals(V,F) if N is None else N; n=len(V); E=np.concatenate([F[:,[0,1]],F[:,[1,2]],F[:,[2,0]]]); k=np.sort(E,1); _,i,c=np.unique(k,axis=0,return_index=True,return_counts=True); R=E[i[c==1]]; B=V-N*(np.broadcast_to(th,n))[:,None]
    a,b=R.T; return np.concatenate([V,B]),np.concatenate([F,F[:,::-1]+n,np.c_[b,a,a+n],np.c_[b,a+n,b+n]])
def ball(n=28):
    i=np.arange(n)+.5; z=1-i/n; a=np.pi*(1+5**.5)*i; r=np.sqrt(1-z*z); return np.c_[r*np.cos(a),r*np.sin(a),z]
def shade(V,N,ground,far=.10,n=28,lift=.0015):
    """how much of the sky a point sees (1 = all). Light from above counts more"""
    D=ball(n); out=np.zeros(len(V)); t=ground.t; u=norm(np.cross(N,np.where(np.abs(N[:,2:])<.9,(0,0,1.),(1.,0,0)))); w=np.cross(N,u); cw=.35+D[:,2]
    for i in range(len(V)):
        d=D[:,0:1]*u[i]+D[:,1:2]*w[i]+D[:,2:]*N[i]; p=Vector(V[i]+N[i]*lift); k=cw*(.55+.45*np.clip(d[:,2]+.4,0,1)); s=0.
        for q,g in zip(d,k):
            h=t.ray_cast(p,Vector(q),far)
            if h[0] is None: s+=g
            else: s+=g*min(1.,h[3]/far)**1.5*.6
        out[i]=s/k.sum()
    return out
rgb=lambda h:np.array([int(h[i:i+2],16) for i in (1,3,5)],float)/255
mix=lambda a,b,t:np.asarray(a)*(1-np.asarray(t)[...,None])+np.asarray(b)*np.asarray(t)[...,None]
def thin(V,F,ratio,*A):
    """fewer triangles where the cloth is flat. A goes along"""
    o=obj('thin',V,F); md=o.modifiers.new('d','DECIMATE'); md.ratio=ratio; e=o.evaluated_get(bpy.context.evaluated_depsgraph_get()); m=e.to_mesh(); m.calc_loop_triangles(); v=np.empty(len(m.vertices)*3,np.float32); m.vertices.foreach_get('co',v); t=np.empty(len(m.loop_triangles)*3,np.int32); m.loop_triangles.foreach_get('vertices',t); e.to_mesh_clear(); bpy.data.objects.remove(o); v=v.reshape(-1,3).astype(float); t=t.reshape(-1,3).astype(int)
    b=BVHTree.FromPolygons(V.tolist(),F.tolist()); W_=np.zeros((len(v),3)); k=np.zeros(len(v),int)
    for i,p in enumerate(v):
        q,_,f,_=b.find_nearest(Vector(p)); k[i]=f; a,c,d=V[F[f]]; n=np.cross(c-a,d-a); s=n@n+1e-20; q=np.array(q); y=np.cross(d-c,q-c)@n/s; z=np.cross(a-d,q-d)@n/s; W_[i]=np.clip([y,z,1-y-z],0,1)
    W_/=W_.sum(1,keepdims=True); T=F[k]; return (v,t)+tuple((a[T].T*W_.T[:,None] if 0 else np.einsum('vk...,vk->v...',a[T],W_)) for a in A)
def sleeve_end(H,E,g,a,b,gap,n=44,rows=9,tilt=0.):
    """a knitted cuff: a clean ring round the arm from a to b metres above the wrist"""
    u=norm(E-H); x=norm(np.cross(u,(0,0,1.))); y=np.cross(u,x); th=np.linspace(0,2*np.pi,n,endpoint=False); ds=np.linspace(a,b,7); R=np.zeros((7,n))
    for i,d in enumerate(ds):
        c=H+u*d
        for j,t in enumerate(th):
            r=x*np.cos(t)+y*np.sin(t); h=g.t.ray_cast(Vector(c),Vector(r),.08); R[i,j]=h[3] if h[0] else np.nan
    R=np.where(np.isfinite(R),R,np.nanmedian(R)); 
    for _ in range(5): R=(np.roll(R,1,1)+2*R+np.roll(R,-1,1))/4
    from scipy.interpolate import RegularGridInterpolator
    rad=RegularGridInterpolator((ds,np.r_[th,2*np.pi]),np.c_[R,R[:,:1]],bounds_error=False,fill_value=None); dirs=np.cos(th)[:,None]*x+np.sin(th)[:,None]*y; P=[];uv=[]
    prof=[(a+.006,gap*.15),(a+.0005,gap*.35),(a,gap*.8),(a+.0015,gap*1.05)]+[(q,gap*1.1) for q in np.linspace(a+.006,b-.006,rows)]+[(b-.0015,gap*1.0),(b,gap*.55),(b-.0035,gap*.1)]
    for d,k in prof: r=rad(np.c_[np.full(n,np.clip(d,a,b)),th]); P.append(H+u*d+dirs*(r+k)[:,None]); uv.append(np.c_[th*.1/np.pi,np.full(n,d)])
    q=len(prof); V=np.concatenate(P); i=np.arange(q*n).reshape(q,n); j=np.roll(i,-1,1); F=np.concatenate([np.c_[i[:-1].ravel(),j[:-1].ravel(),j[1:].ravel()],np.c_[i[:-1].ravel(),j[1:].ravel(),i[1:].ravel()]]); N=normals(V,F)
    if (N[6*n:7*n]*dirs).sum()<0: F=F[:,::-1]
    uv=np.concatenate(uv); last=np.r_[[False]*0,(F.max(1)%n==n-1)&(F.min(1)%n==0)] # the seam of the picture: the ring closes with its own points
    V2=np.concatenate([V,V[::n]]); uv2=np.concatenate([uv,np.c_[np.full(q,.2),uv[::n,1]]]); F=F.copy()
    for t in np.nonzero(last)[0]: F[t]=[len(V)+p//n if p%n==0 else p for p in F[t]]
    return V2,F,uv2,(lambda p:(lambda d,r:(d,norm(r),np.linalg.norm(r,axis=1),rad(np.c_[np.clip(d,a,b),np.arctan2(r@y,r@x)%(2*np.pi)])))((p-H)@u,(p-H)-((p-H)@u)[:,None]*u)),u
