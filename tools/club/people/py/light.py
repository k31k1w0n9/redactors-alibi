"""how the light reaches every point of a person: baked once for each pose, so that soft shadows cost nothing in the game.
For every point four numbers a, b: from the direction d the light that arrives is a + b.d (0..1)."""
import numpy as np; from mathutils.bvhtree import BVHTree; from mathutils import Vector
def ball(n=72):
    i=np.arange(n)+.5; p=np.arccos(1-2*i/n); t=np.pi*(1+5**.5)*i; return np.stack([np.cos(t)*np.sin(p),np.cos(p),np.sin(t)*np.sin(p)],1)
def bake(V,N,block,far=.75,n=72,eps=.0035):
    n=max(8,int(n*float(__import__('os').environ.get('RAYS','1'))))
    """block: list of (V,F) that stop light"""
    P=np.concatenate([b[0] for b in block]); k=0; F=[]
    for v,f in block: F.append(np.asarray(f)+k); k+=len(v)
    T=BVHTree.FromPolygons(P.tolist(),np.concatenate(F).tolist()); D=ball(n); dl=[Vector(d) for d in D]; C=N@D.T; see=np.ones((len(V),n)); cast=T.ray_cast
    for i in range(len(V)):
        p=Vector(V[i]+N[i]*eps)
        for j in np.nonzero(C[i]>.04)[0]:
            h=cast(p,dl[j],far)[3]
            if h is not None: see[i,j]=min(1.,(h/far))**1.5*.8
    w=np.clip(C,0,1)**.5*(C>.04); B=np.concatenate([np.ones((n,1)),D],1); A=np.einsum('ij,jk,jl->ikl',w,B,B)+np.diag([1e-3,.35,.35,.35])*1.; r=np.einsum('ij,ij,jk->ik',w,see,B)
    # pull to "all open" where nothing is known: solve for see-1
    r1=np.einsum('ij,ij,jk->ik',w,see-1.,B); q=np.linalg.solve(A,r1[...,None])[...,0]; q[:,0]+=1; return q
def bake_open(V,N,block,**k):
    """for thin things whose inside looks the wrong way: takes the side that is more open"""
    a,b=bake(V,N,block,**k),bake(V,-N,block,**k); g=(a[:,0]+.5*(a[:,1:]*N).sum(1))>=(b[:,0]-.5*(b[:,1:]*N).sum(1)); return np.where(g[:,None],a,b)
def pack(Q):
    """three poses x four numbers in six floats"""
    q=np.clip((np.concatenate(Q,1)+2)/4,0,1); q=np.floor(q*2047+.5); return (q[:,0::2]*2048+q[:,1::2]+1).astype(np.float32)
