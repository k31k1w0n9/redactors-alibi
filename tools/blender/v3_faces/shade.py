"""light and shadow that really come from the bones of the face, then drawn in a few flat tones"""
import numpy as np; from chisel import *; from mathutils.bvhtree import BVHTree; from mathutils import Vector
def rays(T,P,D,eps=.0006,far=.4):
    e=P+D*eps; return np.array([T.ray_cast(Vector(a),Vector(b),far)[0] is not None for a,b in zip(e.tolist(),D.tolist())])
def around(n,k,seed=0):
    """k directions over the half ball around n, more in the middle"""
    r=np.random.default_rng(seed); g=(np.arange(k)+.5)/k; a=np.sqrt(g); b=np.pi*(1+5**.5)*np.arange(k); L=np.stack([a*np.cos(b),a*np.sin(b),np.sqrt(1-g)],1); up=np.where(np.abs(n[:,1:2])<.9,[[0,1.,0]],[[1.,0,0]]); u=nz(np.cross(up,n)); v=np.cross(n,u); return L,u,v
def light(V,F,topo,L,planes=True,ao=20,soft=5,extra=None,sr=.22,rounds=40):
    """per point: key (0..1, with cast shadow), open (0..1, how open to the sky), n (the plane normal)"""
    N=topo.vn(V); n=topo.toverts(V,V,0) if False else (topo.toverts(V,topo.planes(V,rounds,sr)) if planes else N); BV=V; BF=F
    if extra is not None: BV=np.concatenate([V]+[e[0] for e in extra]); o=len(V); BF=[F]; 
    if extra is not None:
        for v,f in extra: BF.append(np.asarray(f)+o); o+=len(v)
        BF=np.concatenate(BF)
    T=BVHTree.FromPolygons(BV.tolist(),BF.tolist()); P=V+N*.0007; L=nz(np.array(L,float)); sun=np.zeros(len(V)); up=nz(np.cross(L,[0,1,0])); w=np.cross(L,up); front=(N@L)>-.05
    for i in range(soft):
        a=2*np.pi*i/soft; d=nz(L+.055*(np.cos(a)*up+np.sin(a)*w)); h=np.zeros(len(V),bool); h[front]=rays(T,P[front],np.repeat(d[None],front.sum(),0)); sun+=~h
    sun=sun/soft*front; K,u,v=around(N,ao); op=np.zeros(len(V))
    for l in K: d=l[0]*u+l[1]*v+l[2]*N; op+=~rays(T,P,d,far=.09)
    return sun,op/ao,n,N
def curve(V,topo,rounds=2):
    """how much the skin bends, 1/mm: + = a fold, - = an edge. Does not care how fine the net is"""
    N=topo.vn(V); F=topo.F; e=np.concatenate([F[:,[0,1]],F[:,[1,2]],F[:,[2,0]]]); d=V[e[:,1]]-V[e[:,0]]; L=np.linalg.norm(d,axis=1)+1e-9; k=2*(d*N[e[:,0]]).sum(1)/L**2; a=np.zeros(len(V)); w=np.zeros(len(V)); np.add.at(a,e[:,0],k*L); np.add.at(w,e[:,0],L); return topo.smooth(a/np.maximum(w,1e-12),rounds,.6)/1e3
