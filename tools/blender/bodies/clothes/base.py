"""the body under the clothes, on its way from the quiet pose to the pose of the game, and the cloth that falls over it (Blender's cloth).
metres, x right of the picture, -y to the front, z up"""
import bpy,struct,time,numpy as np
from scipy.spatial.transform import Rotation as Ro
from scipy.spatial import cKDTree
import scipy.sparse as sp
sm=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((np.asarray(x,float)-a)/(b-a),0,1))
norm=lambda v:np.asarray(v,float)/np.maximum(np.linalg.norm(v,axis=-1,keepdims=True),1e-12)
def between(B,D,t):
    """every joint goes a part of its way, and all stay together"""
    O={}; L={}
    def go(b):
        if b in O: return O[b]
        p=B[b]['p']; P=go(p) if p else np.eye(4); l=(np.linalg.inv(D[p]) if p else np.eye(4))@D[b]; r=Ro.from_matrix(l[:3,:3]).as_rotvec()*t; h=np.asarray(B[b]['h']); M=np.eye(4); M[:3,:3]=Ro.from_rotvec(r).as_matrix(); k=l[:3,:3]@h+l[:3,3]-h; M[:3,3]=h-M[:3,:3]@h+k*t; O[b]=P@M; return O[b]
    for b in B: go(b)
    return O
def skin(V,W,names,D):
    M=np.stack([D[n] for n in names]); A=np.einsum('vb,bij->vij',W,M); return np.einsum('vij,vj->vi',A[:,:3,:3],V)+A[:,:3,3]
def tris(F): return np.array([t for f in F for t in ([f] if len(f)==3 else [(f[0],f[1],f[2]),(f[0],f[2],f[3])])],int)
def normals(V,F):
    n=np.cross(V[F[:,1]]-V[F[:,0]],V[F[:,2]]-V[F[:,0]]); N=np.zeros_like(V)
    for i in range(3): np.add.at(N,F[:,i],n)
    return norm(N)
def edges(F): E=np.sort(np.concatenate([F[:,[0,1]],F[:,[1,2]],F[:,[2,0]]]),1); return np.unique(E,axis=0,return_counts=True)
def lap(F,n):
    E,_=edges(F); A=sp.coo_matrix((np.ones(2*len(E)),(np.r_[E[:,0],E[:,1]],np.r_[E[:,1],E[:,0]])),(n,n)).tocsr(); return sp.diags(1/np.maximum(np.asarray(A.sum(1)).ravel(),1))@A
def smooth(V,F,k=3,a=.5,fix=None):
    L=lap(F,len(V)); V=V.copy(); g=a if fix is None else (a*(1-np.asarray(fix)))[:,None]
    for _ in range(k): V=V+(L@V-V)*g
    return V
def rim(F,n): E,c=edges(F); b=np.zeros(n,bool); b[E[c==1].ravel()]=True; return b
def compact(F,*A): u=np.unique(F); m=-np.ones(F.max()+1,int); m[u]=np.arange(len(u)); return (m[F],)+tuple(a[u] for a in A)
def cut(V,F,h,*A):
    """keeps h>0 and cuts the triangles exactly on the line"""
    A=[np.asarray(a,float) for a in (V,)+A]; n=len(V); k=h>0; inn=k[F].sum(1); new=[];E={}
    def e(a,b):
        q=(min(a,b),max(a,b))
        if q not in E: E[q]=n+len(E)
        return E[q]
    for f in F[(inn>0)&(inn<3)]:
        q=k[f]; i=int(np.argmax(q)) if q.sum()==1 else int(np.argmin(q)); a,b,c=f[i],f[(i+1)%3],f[(i+2)%3]; p,r=e(a,b),e(a,c); new+=[(a,p,r)] if q.sum()==1 else [(p,b,c),(p,c,r)]
    if E: I=np.array(list(E)); t=(h[I[:,0]]/(h[I[:,0]]-h[I[:,1]])); A=[np.concatenate([x,(x[I[:,0]].T*(1-t)+x[I[:,1]].T*t).T]) for x in A]
    F=np.concatenate([F[inn==3],np.array(new,int).reshape(-1,3)]); return compact(F,*A)
def loop(V,F,*A):
    """one round of smooth subdivision (Loop). A: things that go along"""
    n=len(V); E,c=edges(F); key={tuple(e):n+i for i,e in enumerate(E)}; m=len(E); side=[[] for _ in E]
    for f in F:
        for i in range(3): a,b,o=f[i],f[(i+1)%3],f[(i+2)%3]; side[key[(min(a,b),max(a,b))]-n].append(o)
    r=[];q=[];w=[]
    for i,(e,s) in enumerate(zip(E,side)):
        if len(s)==2: r+=[n+i]*4; q+=[e[0],e[1],s[0],s[1]]; w+=[.375,.375,.125,.125]
        else: r+=[n+i]*2; q+=[e[0],e[1]]; w+=[.5,.5]
    b=np.zeros(n,bool); R=E[c==1]; b[R.ravel()]=True; D=np.concatenate([E,E[:,::-1]]); val=np.bincount(D[:,0],minlength=n); be=np.where(val==3,3/16,3/(8*np.maximum(val,1))); nb=np.zeros(n); np.add.at(nb,R.ravel(),1)
    g=~b[D[:,0]]; i=np.arange(n); r=np.r_[r,i,D[g,0]]; q=np.r_[q,i,D[g,1]]; w=np.r_[w,np.where(b,.75,1-val*be),be[D[g,0]]]; Q=np.concatenate([R,R[:,::-1]]); r=np.r_[r,Q[:,0]]; q=np.r_[q,Q[:,1]]; w=np.r_[w,.25/nb[Q[:,0]]]
    S=sp.coo_matrix((w,(r.astype(int),q.astype(int))),(n+m,n)).tocsr(); K=lambda a,b:np.array([key[(min(x,y),max(x,y))] for x,y in zip(a,b)]); x,y,z=F.T; xy,yz,zx=K(x,y),K(y,z),K(z,x); F2=np.concatenate([np.c_[x,xy,zx],np.c_[y,yz,xy],np.c_[z,zx,yz],np.c_[xy,yz,zx]]); return (S@V,F2)+tuple(S@a for a in A)
# --- Blender's cloth
def pc2(path,fr): f=np.asarray(fr,np.float32); open(path,'wb').write(b'POINTCACHE2\0'+struct.pack('<iiffi',1,f.shape[1],1.,1.,f.shape[0])+f.tobytes())
def obj(name,V,F,cache=None):
    m=bpy.data.meshes.new(name); m.from_pydata(np.asarray(V,float).tolist(),[],np.asarray(F).tolist()); m.update(); o=bpy.data.objects.new(name,m); bpy.context.scene.collection.objects.link(o)
    if cache is not None: pc2(f'/tmp/cl_{name}.pc2',cache); c=o.modifiers.new('c','MESH_CACHE'); c.cache_format='PC2'; c.filepath=f'/tmp/cl_{name}.pc2'; c.frame_start=1; c.interpolation='LINEAR'
    return o
def fall(frames,F,pin,cols,rest=None,gap=.0015,own=.0025,quality=8,mass=.25,stiff=25.,shear=8.,bend=1.5,air=2.,gravity=1.,friction=10,shrink=0.,label='cloth'):
    """frames: where the cloth would be if it only followed the bones. pin: how much it has to. cols: (frames,F) of what is under it"""
    bpy.ops.wm.read_factory_settings(use_empty=True); s=bpy.context.scene; n=len(frames); s.frame_start=1; s.frame_end=n; s.render.fps=30; o=obj('g',frames[0],F,frames)
    for i,(fr,f) in enumerate(cols): q=obj(f'b{i}',fr[0],f,fr); q.modifiers.new('hit','COLLISION'); k=q.collision; k.thickness_outer=gap; k.thickness_inner=.02; k.cloth_friction=friction; k.use_culling=True; k.damping=.5
    g=o.vertex_groups.new(name='pin')
    for i in np.nonzero(pin>0)[0]: g.add([int(i)],float(pin[i]),'REPLACE')
    c=o.modifiers.new('cloth','CLOTH'); a=c.settings; a.quality=quality; a.mass=mass; a.air_damping=air; a.bending_model='ANGULAR'; a.tension_stiffness=a.compression_stiffness=stiff; a.shear_stiffness=shear; a.bending_stiffness=bend; a.tension_damping=a.compression_damping=a.shear_damping=8.; a.bending_damping=.8; a.vertex_group_mass='pin'; a.pin_stiffness=1.; a.shrink_min=shrink; a.effector_weights.gravity=gravity
    if rest is not None: o.shape_key_add(name='Basis'); r=o.shape_key_add(name='rest'); r.data.foreach_set('co',np.asarray(rest,np.float32).ravel()); r.value=0.; a.rest_shape_key=r
    b=c.collision_settings; b.use_collision=True; b.distance_min=gap; b.collision_quality=4; b.use_self_collision=own>0; b.self_distance_min=max(own,.001); c.point_cache.frame_start=1; c.point_cache.frame_end=n; t0=time.time()
    for f in range(1,n+1): s.frame_set(f)
    e=o.evaluated_get(bpy.context.evaluated_depsgraph_get()); m=e.to_mesh(); v=np.empty(len(m.vertices)*3,np.float32); m.vertices.foreach_get('co',v); e.to_mesh_clear(); v=v.reshape(-1,3).astype(float); print(label,'seconds',round(time.time()-t0,1),'points',len(v),'moved',np.linalg.norm(v-frames[-1],axis=1).mean().round(4),flush=True); return v
