"""makes a head light enough for the game: fewer triangles where the face is flat, corners split where the picture has a seam"""
from facepaint import *
from scipy.spatial import cKDTree
def neck(V,oldV,oldF,y0=-.066,y1=-.100,low=-.128,axis=(0,.012),shrink=0.):
    """the lower neck gets the old place, so that it still fits the collar"""
    T=BVHTree.FromPolygons(oldV.tolist(),oldF.tolist()); V=V.copy(); i=np.nonzero(V[:,1]<y0)[0]
    for k in i:
        x,y,z=V[k]; d=np.array([x-axis[0],0,z-axis[1]]); r=np.hypot(d[0],d[2]); d/=max(r,1e-9); yy=max(y,low); h=None
        while h is None and yy<y0+.004: h=T.ray_cast(Vector((axis[0]+d[0]*.3,yy,axis[1]+d[2]*.3)),Vector(-d),.3)[0]; yy+=.003
        if h is None: continue
        ro=np.hypot(h[0]-axis[0],h[2]-axis[1])-shrink; w=sm(y0,y1,y); q=r*(1-w)+ro*w; V[k,0]=axis[0]+d[0]*q; V[k,2]=axis[1]+d[2]*q
    return V
def slim(V,k=.12):
    """the neck between jaw and collar gets thinner from the front. The jaw, the throat and the place in the collar stay"""
    V=V.copy(); y=V[:,1]; w=sm(-.058,-.076,y)*sm(-.116,-.098,y)*sm(-.080,-.052,V[:,2]); V[:,0]*=1-k*w; return V
FACTOR=.12
def thin(V,F,L,U,keep,ratio):
    """keep: 0..1 per point, how much of the detail must stay"""
    look_=__import__('look'); look_.clear(); m=bpy.data.meshes.new('t'); m.from_pydata(V.tolist(),[],F.tolist()); l=m.uv_layers.new(name='UVMap'); l.data.foreach_set('uv',U[L].reshape(-1)); o=bpy.data.objects.new('t',m); bpy.context.scene.collection.objects.link(o); bpy.context.view_layer.objects.active=o; g=o.vertex_groups.new(name='k')
    for a in np.unique(np.round(keep,1)): g.add(np.nonzero(np.round(keep,1)==a)[0].tolist(),float(a),'REPLACE')
    d=o.modifiers.new('d','DECIMATE'); d.ratio=ratio; d.use_collapse_triangulate=True; e=o.evaluated_get(bpy.context.evaluated_depsgraph_get()); q=e.to_mesh(); q.calc_loop_triangles(); n=len(q.loop_triangles); v=np.empty(len(q.vertices)*3,np.float32); q.vertices.foreach_get('co',v); t=np.empty(n*3,np.int32); q.loop_triangles.foreach_get('vertices',t); lo=np.empty(n*3,np.int32); q.loop_triangles.foreach_get('loops',lo); uv=np.empty(len(q.loops)*2,np.float32); q.uv_layers[0].data.foreach_get('uv',uv); return v.reshape(-1,3).astype(float),t.reshape(-1,3),uv.reshape(-1,2)[lo].astype(float).reshape(-1,3,2)
def corners(V,F,UVt,N):
    """one point for each pair of place and place on the picture"""
    k=np.c_[F.ravel(),np.round(UVt.reshape(-1,2)*65535).astype(int)]; q,first,inv=np.unique(k,axis=0,return_index=True,return_inverse=True); p=F.ravel()[first]; return V[p],inv.reshape(-1,3),N[p],UVt.reshape(-1,2)[first],p
def seen(V,F,low): f=V[F]; return F[~((f[:,:,1]<low).any(1))]

def thinhair(v,f,n,uv,most):
    if len(f)<=most: return v,f,n,uv
    a,b,c=thin(v,f,f,uv,np.zeros(len(v)),most/len(f)); d,i=cKDTree(v).query(a); return corners(a,b,c,n[i])[:4]
