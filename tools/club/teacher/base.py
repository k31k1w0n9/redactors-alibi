import numpy as np, sys, os
CHARACTERS=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../../assets/characters/')
from glbin import load
def grab(f,names):
    j,acc,img=load(f); out={}
    for m in j['meshes']:
        if m['name'] in names:
            p=m['primitives'][0]; a=p['attributes']; out[m['name']]=dict(v=acc(a['POSITION']).astype(float),n=acc(a['NORMAL']).astype(float),uv=acc(a['TEXCOORD_0']).astype(float),j=acc(a['JOINTS_0']),w=acc(a['WEIGHTS_0']).astype(float),f=acc(p['indices']).reshape(-1,3).astype(int),mat=p.get('material'))
    return out,j,acc,img
def raster(uv,f,attr,W,H):
    """uv in pixels (x right, y down); attr per vertex -> image of attributes and a mask. nearest z wins if attr[:,0] is depth"""
    img=np.zeros((H,W,attr.shape[1])); z=np.full((H,W),-1e9)
    P=uv[f]; lo=np.floor(P.min(1)).astype(int); hi=np.ceil(P.max(1)).astype(int); A=attr[f]
    d=(P[:,1,0]-P[:,0,0])*(P[:,2,1]-P[:,0,1])-(P[:,2,0]-P[:,0,0])*(P[:,1,1]-P[:,0,1])
    for k in np.nonzero(np.abs(d)>1e-12)[0]:
        x0,y0=max(lo[k,0],0),max(lo[k,1],0); x1,y1=min(hi[k,0]+1,W),min(hi[k,1]+1,H)
        if x1<=x0 or y1<=y0: continue
        X,Y=np.meshgrid(np.arange(x0,x1)+.5,np.arange(y0,y1)+.5); p=P[k]
        b=((X-p[0,0])*(p[2,1]-p[0,1])-(p[2,0]-p[0,0])*(Y-p[0,1]))/d[k]; c=((p[1,0]-p[0,0])*(Y-p[0,1])-(X-p[0,0])*(p[1,1]-p[0,1]))/d[k]; a=1-b-c
        m=(a>=-1e-4)&(b>=-1e-4)&(c>=-1e-4)
        if not m.any(): continue
        q=a[...,None]*A[k,0]+b[...,None]*A[k,1]+c[...,None]*A[k,2]; m&=q[...,0]>z[y0:y1,x0:x1]
        s=(slice(y0,y1),slice(x0,x1)); z[s]=np.where(m,q[...,0],z[s]); img[s]=np.where(m[...,None],q,img[s])
    return img,z>-1e8
def normals(v,f):
    n=np.cross(v[f[:,1]]-v[f[:,0]],v[f[:,2]]-v[f[:,0]]); o=np.zeros_like(v)
    for i in range(3): np.add.at(o,f[:,i],n)
    return o/np.maximum(np.linalg.norm(o,axis=1,keepdims=True),1e-12)
def weld(v,f,e=1e-5):
    k=np.round(v/e).astype(np.int64); _,i,inv=np.unique(k,axis=0,return_index=True,return_inverse=True); return i,inv.ravel()
