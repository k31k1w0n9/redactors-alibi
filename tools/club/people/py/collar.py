"""a soft shirt collar that lies on his neck: it starts at the edge of the shirt, goes up along the skin and folds down over the shirt and the vest"""
import numpy as np; from scipy.spatial import cKDTree; from scipy.ndimage import distance_transform_edt as edt,gaussian_filter,map_coordinates
norm=lambda v:v/np.maximum(np.linalg.norm(v,axis=-1,keepdims=True),1e-12); sm=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
STEP=.0022
class Solid:
    """the outside of some meshes together, with every hollow narrower than 2*close filled, like a cloth lies over it"""
    def __init__(s,meshes,mid,close=.018,half=(.15,.15,.15)):
        s.lo=np.asarray(mid)-half; n=np.ceil(2*np.array(half)/STEP).astype(int)+1; ax=[s.lo[i]+np.arange(n[i])*STEP for i in range(3)]; G=np.stack(np.meshgrid(*ax,indexing='ij'),-1).reshape(-1,3); g=np.full(len(G),1.)
        for V,N in meshes:
            k=np.all((V>s.lo-.03)&(V<s.lo+2*np.array(half)+.03),1); V,N=V[k],N[k]; d,i=cKDTree(V).query(G,k=4,distance_upper_bound=.06,workers=-1); ok=np.isfinite(d[:,0]); i=np.where(np.isfinite(d),i,i[:,:1]); w=1/(d[ok]+.002)**2; w[~np.isfinite(w)]=0; j=i[ok]; q=((G[ok][:,None]-V[j])*N[j]).sum(2); g[ok]=np.minimum(g[ok],(q*w).sum(1)/w.sum(1))
        f=g.reshape(n)
        # what is far from every surface is outside, unless it is closed in
        out=edt(f<close)*STEP; f=np.where(f<close,close-out,f); s.f=gaussian_filter(f,1.4)
        s.g=np.stack(np.gradient(s.f,STEP),0)
    def val(s,p): return map_coordinates(s.f,((p-s.lo)/STEP).T,order=1,mode='nearest')
    def nor(s,p): c=((p-s.lo)/STEP).T; return norm(np.stack([map_coordinates(s.g[k],c,order=1,mode='nearest') for k in range(3)],1))
    def on(s,p,gap=0.,rounds=8):
        for _ in range(rounds): p=p-s.nor(p)*(s.val(p)-gap)[:,None]*.8
        return p
    def walk(s,p,way,dist,gap=0.,steps=14):
        """goes along the surface; way(p) = where to, dist = how far, for every point"""
        dist=np.broadcast_to(dist,len(p)); 
        for _ in range(steps): n=s.nor(p); t=way(p); t=norm(t-n*(t*n).sum(1,keepdims=True)); p=s.on(p+t*(dist/steps)[:,None],gap,2)
        return s.on(p,gap)
def even(p,rounds,ends=True):
    """a row of points gets a smooth line"""
    p=p.copy()
    for _ in range(rounds): p[1:-1]+=.5*(.5*(p[2:]+p[:-2])-p[1:-1])
    return p
def along(p,n):
    d=np.r_[0,np.cumsum(np.linalg.norm(np.diff(p,axis=0),axis=1))]; t=np.linspace(0,d[-1],n); return np.stack([np.interp(t,d,p[:,k]) for k in range(3)],1)
def edge_line(V,V0,F,ny):
    """the edge of the shirt around the neck, from his right front to his left front, in the pose V; V0 = the quiet pose"""
    E=np.sort(np.concatenate([F[:,[0,1]],F[:,[1,2]],F[:,[2,0]]]),1); u,c=np.unique(E,axis=0,return_counts=True); b=u[c==1]; b=b[np.all((V0[b][:,:,1]>ny-.125)&(np.abs(V0[b][:,:,0])<.10),1)]; i=np.unique(b); a=np.arctan2(V0[i,0],-(V0[i,2]+.018))%(2*np.pi); o=np.argsort(a); return V[i[o]],a[o]
def build(shirt,vest,neck,head,right,cols=97,high=None,rise=(.034,.026,.010),leaf=(.023,.020,.042),open_=27.):
    """shirt=(V,V0,F,N), vest=(V,N), neck=(V,N): points and directions in the pose. head = the joint of the head, right = his right side"""
    V,V0,F,N,ny=shirt; line,a=edge_line(V,V0,F,ny); an=np.radians(np.linspace(open_,360-open_,cols)); A=np.degrees(np.minimum(an,2*np.pi-an))
    w=np.exp(-((an[:,None]-a[None])/np.radians(4.))**2); base=(w@line)/w.sum(1,keepdims=True); base=along(even(base,30),cols); mid=line.mean(0); fw=norm((head-mid)[None])[0]
    near=Solid([(V,N),neck],mid+fw*.03,.009); far=Solid([(V,N),neck,vest],mid+fw*.01,.010); prof=lambda v:v[2]+(v[1]-v[2])*sm(open_,85,A)+(v[0]-v[1])*sm(88,142,A)
    up=lambda p:head-p; down=lambda p:p-head; k=sm(75,30,A)[:,None]*np.where(an<np.pi,1.,-1.)[:,None]*right     # in front the points of the collar go a little to the sides
    base=near.on(base); r,l=prof(rise),prof(leaf); rows=[]; T=cKDTree(neck[0][high] if high is not None else neck[0]); q=base; d=[]; go=.004
    for _ in range(17): d.append(T.query(q)[0]); q=near.walk(q,up,go,.0035,2)
    d=np.array(d); hit=np.where((d<.0085).any(0),np.argmax(d<.0085,0),d.argmin(0))*go+.007     # it goes up until it touches his neck
    from scipy.ndimage import gaussian_filter1d as g1,maximum_filter1d as mx; hit=g1(mx(np.clip(hit,.024,.062),5),5.,mode='nearest'); r=r+(np.maximum(hit,r)-r)*sm(52,85,A); print('up the neck, mm',(r[:cols//2+1:6]*1e3).round(0))
    st=lambda f,gap:near.walk(base,up,r*f,gap); rows+=[near.walk(base,down,.012,-.0015),near.on(base,.0010),st(.5,.0016),st(.92,.0022),st(1.0,.0032)]
    top=st(1.0,.0058); rows.append(top)
    side=lambda p:down(p)+k*.10; b2=far.on(base,.004)
    def lf(f,gap): # the leaf comes back over the stand; it is measured from the edge of the shirt, so it can't lift off
        t=r-(r+l)*f; q=far.walk(b2,up,np.maximum(t,0),gap,16); return np.where((t>0)[:,None],q,far.walk(b2,side,np.maximum(-t,0),gap,16))
    rows+=[lf(.10,.0072),lf(.35,.0070),lf(.65,.0062),lf(.88,.0052),lf(1.,.0044),lf(1.004,.0022),lf(.9,.0014)]
    S=np.array([even(q,n) for q,n in zip(rows,(10,10,10,14,16,16,16,18,22,26,30,30,26))])
    for _ in range(3): S[6:10]=.5*S[6:10]+.25*(S[5:9]+S[7:11])
    return S,base,near,far
