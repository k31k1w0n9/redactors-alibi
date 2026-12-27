"""geometry helpers: flat planes with clear edges, brushes"""
import numpy as np, scipy.sparse as sp
sm=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((np.asarray(x,float)-a)/(b-a),0,1))
nz=lambda n:n/np.maximum(np.linalg.norm(n,axis=-1,keepdims=True),1e-12)
class Topo:
    def __init__(s,F,n):
        s.F=F; s.n=n; m=len(F); E=np.sort(np.concatenate([F[:,[0,1]],F[:,[1,2]],F[:,[2,0]]]),1); t=np.tile(np.arange(m),3); k=E[:,0].astype(np.int64)*n+E[:,1]; o=np.argsort(k,kind='stable'); k=k[o]; t=t[o]; same=np.nonzero(k[1:]==k[:-1])[0]; s.a=t[same]; s.b=t[same+1]
        e=np.unique(E,axis=0); A=sp.coo_matrix((np.ones(len(e)*2),(np.r_[e[:,0],e[:,1]],np.r_[e[:,1],e[:,0]])),(n,n)).tocsr(); d=np.asarray(A.sum(1)).ravel(); s.avg=sp.diags(1/np.maximum(d,1))@A; s.v2f=sp.coo_matrix((np.ones(3*m),(F.ravel(),np.repeat(np.arange(m),3))),(n,m)).tocsr()
    def fn(s,V): q=np.cross(V[s.F[:,1]]-V[s.F[:,0]],V[s.F[:,2]]-V[s.F[:,0]]); a=np.linalg.norm(q,axis=1); return q/np.maximum(a,1e-15)[:,None],a/2
    def vn(s,V): n,a=s.fn(V); return nz(s.v2f@(n*a[:,None]))
    def toverts(s,V,n): _,a=s.fn(V); return nz(s.v2f@(n*a[:,None]))
    def smooth(s,X,rounds,amount=.6,keep=None):
        X=np.array(X,float); w=amount if keep is None else (amount*(1-keep))[:,None] if X.ndim>1 else amount*(1-keep)
        for _ in range(rounds): X=X+w*(s.avg@X-X)
        return X
    def planes(s,V,rounds=40,sr=.22,pre=2):
        """bilateral filter on the direction of the triangles: nearly equal ones become one plane, a strong edge stays"""
        n,a=s.fn(V); n0=n.copy(); m=len(n)
        for _ in range(pre): q=n*a[:,None]; q=q+sum(sp.coo_matrix((np.ones(len(s.a)),(i,j)),(m,m)).tocsr()@(n*a[:,None]) for i,j in ((s.a,s.b),(s.b,s.a))); n=nz(q)
        for _ in range(rounds):
            w=np.exp(-((n[s.a]-n[s.b])**2).sum(1)/(2*sr*sr)); q=n*a[:,None]*1.; np.add.at(q,s.a,n[s.b]*(w*a[s.b])[:,None]); np.add.at(q,s.b,n[s.a]*(w*a[s.a])[:,None]); n=nz(q)
        return n
    def fit(s,V,n,rounds=12,step=.5):
        """moves the points so that the triangles really look into these directions"""
        V=V.copy(); cnt=np.asarray(s.v2f.sum(1)).ravel()
        for _ in range(rounds):
            c=V[s.F].mean(1); D=np.zeros_like(V)
            for k in range(3): v=V[s.F[:,k]]; np.add.at(D,s.F[:,k],n*((c-v)*n).sum(1)[:,None])
            V+=step*D/np.maximum(cnt,1)[:,None]*1.
        return V
def bump(V,at,r,push,k=1.,two=True,squash=(1,1,1)):
    """one soft brush. at in mm (x = to his right), r in mm, push in mm (vector)"""
    out=np.zeros_like(V); 
    for sg in ((1,-1) if two and abs(at[0])>.01 else (1,)):
        c=np.array(at,float)*[sg,1,1]/1e3; d=np.linalg.norm((V-c)*np.array(squash,float),axis=1)*1e3/r; w=np.where(d<1,(1-d*d).clip(0)**2,0); out+=w[:,None]*np.array(push,float)*[sg,1,1]*k/1e3
    return V+out
