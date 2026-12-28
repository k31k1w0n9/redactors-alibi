"""reads a .glb file: meshes, joints, weights"""
import json,struct,numpy as np
CT={5120:np.int8,5121:np.uint8,5122:np.int16,5123:np.uint16,5125:np.uint32,5126:np.float32}; NC=dict(SCALAR=1,VEC2=2,VEC3=3,VEC4=4,MAT4=16)
class Glb:
    def __init__(s,p):
        b=open(p,'rb').read(); n=struct.unpack('<I',b[12:16])[0]; s.j=json.loads(b[20:20+n]); s.b=b[28+n:]; N=s.j['nodes']; s.par={c:i for i,x in enumerate(N) for c in x.get('children',[])}; s.names=[x.get('name') for x in N]
    def acc(s,i):
        a=s.j['accessors'][i]; v=s.j['bufferViews'][a['bufferView']]; t=CT[a['componentType']]; c=NC[a['type']]; o=v.get('byteOffset',0)+a.get('byteOffset',0); st=v.get('byteStride',0); z=np.dtype(t).itemsize*c
        if st and st!=z: x=np.stack([np.frombuffer(s.b,t,c,o+k*st) for k in range(a['count'])])
        else: x=np.frombuffer(s.b,t,c*a['count'],o).reshape(a['count'],c)
        x=x.astype(np.float64) if a['type']!='SCALAR' else x
        if a.get('normalized'): x=x/np.iinfo(t).max
        return x
    def local(s,i):
        n=s.j['nodes'][i]
        if 'matrix' in n: return np.array(n['matrix'],float).reshape(4,4).T
        x,y,z,w=n.get('rotation',[0,0,0,1]); R=np.array([[1-2*(y*y+z*z),2*(x*y-z*w),2*(x*z+y*w)],[2*(x*y+z*w),1-2*(x*x+z*z),2*(y*z-x*w)],[2*(x*z-y*w),2*(y*z+x*w),1-2*(x*x+y*y)]]); M=np.eye(4); M[:3,:3]=R*np.array(n.get('scale',[1,1,1])); M[:3,3]=n.get('translation',[0,0,0]); return M
    def world(s,L=None):
        L=L or {}; W={}
        def w(i):
            if i not in W: W[i]=(w(s.par[i]) if i in s.par else np.eye(4))@L.get(i,s.local(i))
            return W[i]
        for i in range(len(s.j['nodes'])): w(i)
        return W
    def meshes(s,W=None):
        """every mesh, bent by its joints: name, points, triangles"""
        W=W or s.world(); o=[]
        for i,n in enumerate(s.j['nodes']):
            if 'mesh' not in n: continue
            sk=s.j['skins'][n['skin']] if 'skin' in n else None
            if sk: ib=s.acc(sk['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1); M=np.stack([W[k]@ib[q] for q,k in enumerate(sk['joints'])])
            for p in s.j['meshes'][n['mesh']]['primitives']:
                V=s.acc(p['attributes']['POSITION']); T=s.acc(p['indices']).reshape(-1,3).astype(np.int64) if 'indices' in p else np.arange(len(V)).reshape(-1,3)
                if sk:
                    Jn=s.acc(p['attributes']['JOINTS_0']).astype(int); w=s.acc(p['attributes']['WEIGHTS_0']); w=w/np.maximum(w.sum(1,keepdims=True),1e-9); A=np.einsum('vk,vkij->vij',w,M[Jn]); V=np.einsum('vij,vj->vi',A[:,:3,:3],V)+A[:,:3,3]
                else: V=V@W[i][:3,:3].T+W[i][:3,3]
                o.append((n.get('name'),V,T))
        return o
    def weights(s,mesh):
        """how much each joint holds of a mesh"""
        i=s.names.index(mesh); n=s.j['nodes'][i]; sk=s.j['skins'][n['skin']]; r={}
        for p in s.j['meshes'][n['mesh']]['primitives']:
            Jn=s.acc(p['attributes']['JOINTS_0']).astype(int); w=s.acc(p['attributes']['WEIGHTS_0'])
            for k in range(4):
                for q,x in zip(Jn[:,k],w[:,k]): r[s.names[sk['joints'][q]]]=r.get(s.names[sk['joints'][q]],0)+x
        return {k:round(v,1) for k,v in sorted(r.items(),key=lambda t:-t[1]) if v>.5}
def normals(V,T):
    n=np.cross(V[T[:,1]]-V[T[:,0]],V[T[:,2]]-V[T[:,0]]); N=np.zeros_like(V)
    for i in range(3): np.add.at(N,T[:,i],n)
    return N/np.maximum(np.linalg.norm(N,axis=1,keepdims=True),1e-12)
