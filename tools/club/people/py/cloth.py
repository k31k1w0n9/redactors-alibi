"""a small cloth solver: the clothes keep their true size, lie on the body, and too much cloth makes folds"""
import numpy as np,time; from scipy.spatial import cKDTree; from scipy.sparse import csr_matrix
def edges(F):
    E=np.sort(np.concatenate([F[:,[0,1]],F[:,[1,2]],F[:,[2,0]]]),1); return np.unique(E,axis=0)
def across(F):
    """the two far corners of triangles that share an edge"""
    E=np.concatenate([F[:,[0,1]],F[:,[1,2]],F[:,[2,0]]]); O=np.concatenate([F[:,2],F[:,0],F[:,1]]); k=np.sort(E,1); o=np.lexsort((k[:,1],k[:,0])); k,O=k[o],O[o]; s=np.all(k[1:]==k[:-1],1); return np.stack([O[:-1][s],O[1:][s]],1)
class Pull:
    def __init__(s,E,L,n,press,pull=1.):
        s.E,s.L,s.press,s.pull=E,L,press,pull; m=len(E); s.A=csr_matrix((np.r_[np.ones(m),-np.ones(m)],(np.r_[E[:,0],E[:,1]],np.r_[np.arange(m),np.arange(m)])),shape=(n,m)); s.c=np.maximum(np.bincount(E.ravel(),minlength=n),1)[:,None]
    def step(s,x,w,over=1.4):
        d=x[s.E[:,1]]-x[s.E[:,0]]; l=np.sqrt((d*d).sum(1))+1e-9; r=(l-s.L)/l; r=np.where(r>0,r*s.pull,r*s.press); return x+(s.A@(d*(r*.5)[:,None]))/s.c*over*w*2*.5*1.6
def far(rest,F,lo,hi,most=8,seed=3):
    """pairs of points a few centimetres apart: cloth is stiff, so small ripples don't stay"""
    n=len(rest); T=cKDTree(rest); rng=np.random.default_rng(seed); d,k=T.query(rest,k=60,distance_upper_bound=hi,workers=4); i=np.repeat(np.arange(n),60); k=k.ravel(); d=d.ravel(); m=(d>lo)&(d<hi)&(k<n); i,k=i[m],k[m]; N=np.cross(rest[F[:,1]]-rest[F[:,0]],rest[F[:,2]]-rest[F[:,0]]); vn=np.zeros_like(rest)
    for j in range(3): np.add.at(vn,F[:,j],N)
    vn/=np.linalg.norm(vn,axis=1,keepdims=True)+1e-12; m=(vn[i]*vn[k]).sum(1)>.55; i,k=i[m],k[m]; o=rng.permutation(len(i)); i,k=i[o],k[o]; o=np.argsort(i,kind='stable'); i,k=i[o],k[o]; r=np.arange(len(i))-np.concatenate([[0],np.cumsum(np.bincount(i,minlength=n))[:-1]])[i]; m=r<most; return np.unique(np.sort(np.stack([i[m],k[m]],1),1),axis=0)
def settle(rest,start,F,pin,target,body,bodyN,gap,steps=120,inner=8,slack=(1.,),press=.7,bend=.12,thick=.42,reach=(.018,.036),g=.0006,damp=.86,wave=0.,seed=1,W=None,quiet=False,extra_len=None):
    n=len(rest); E=edges(F); X=across(F); L=np.linalg.norm(rest[E[:,1]]-rest[E[:,0]],axis=1); 
    if extra_len is not None: L=L*extra_len(E,rest)
    S=Pull(E,L,n,press); B=Pull(X,np.linalg.norm(rest[X[:,1]]-rest[X[:,0]],axis=1),n,bend,.02); Z=far(rest,F,*reach); Q=Pull(Z,np.linalg.norm(rest[Z[:,1]]-rest[Z[:,0]],axis=1),n,thick,.05); T=cKDTree(body); x=start.copy(); old=x.copy(); w=(1-pin)[:,None]; t=time.time(); rng=np.random.default_rng(seed)
    if wave: x=x+rng.normal(0,wave,x.shape)*w
    for i in range(steps):
        v=(x-old)*damp; old=x.copy(); x=x+v*w; x[:,1]-=g*w[:,0]
        d,k=T.query(x,workers=4); 
        for j in range(inner):
            x=S.step(x,w); x=B.step(x,w); x=Q.step(x,w)
            q=x-body[k]; h=(q*bodyN[k]).sum(1); m=(h<gap)&(h>-.05); x[m]+=(bodyN[k][m]*(gap-h[m])[:,None])
            x=x*w+target*(1-w)
    if not quiet:
        d=np.linalg.norm(x[E[:,1]]-x[E[:,0]],axis=1)/L; print('settled',round(time.time()-t,1),'s, stretch',np.percentile(d,[1,50,99]).round(3),'moved',np.linalg.norm(x-start,axis=1).mean().round(4))
    return x
