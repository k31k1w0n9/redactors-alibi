"""takes the old heads out of the game files, in the frame of the head joint"""
import json,struct,numpy as np,sys
def glb(path):
    b=open(path,'rb').read(); n=struct.unpack('<I',b[12:16])[0]; j=json.loads(b[20:20+n]); B=b[20+n+8:]
    def acc(i):
        a=j['accessors'][i]; v=j['bufferViews'][a['bufferView']]; T={5126:'<f4',5123:'<u2',5125:'<u4',5121:'u1'}[a['componentType']]; k={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[a['type']]; off=v.get('byteOffset',0)+a.get('byteOffset',0); st=v.get('byteStride'); it=np.dtype(T).itemsize*k
        if st and st!=it: return np.stack([np.frombuffer(B,T,k,off+q*st) for q in range(a['count'])])
        return np.frombuffer(B,T,a['count']*k,off).reshape(-1,k) if k>1 else np.frombuffer(B,T,a['count'],off)
    return j,acc
def world(j):
    import math
    M=[None]*len(j['nodes']); par={c:i for i,n in enumerate(j['nodes']) for c in n.get('children',[])}
    def loc(n):
        if 'matrix' in n: return np.array(n['matrix'],float).reshape(4,4).T
        t=np.eye(4); t[:3,3]=n.get('translation',[0,0,0]); x,y,z,w=n.get('rotation',[0,0,0,1]); R=np.eye(4); R[:3,:3]=[[1-2*(y*y+z*z),2*(x*y-z*w),2*(x*z+y*w)],[2*(x*y+z*w),1-2*(x*x+z*z),2*(y*z-x*w)],[2*(x*z-y*w),2*(y*z+x*w),1-2*(x*x+y*y)]]; s=np.diag([*n.get('scale',[1,1,1]),1]); return t@R@s
    def g(i):
        if M[i] is None: M[i]=(g(par[i]) if i in par else np.eye(4))@loc(j['nodes'][i])
        return M[i]
    return [g(i) for i in range(len(j['nodes']))]
def parts(path):
    j,acc=glb(path); W=world(j); R={}; name={n.get('name'):i for i,n in enumerate(j['nodes'])}
    for i,n in enumerate(j['nodes']):
        if 'mesh' not in n: continue
        m=j['meshes'][n['mesh']]; p=m['primitives'][0]; v=acc(p['attributes']['POSITION']).astype(float)
        # skinned meshes are stored in the bind pose
        M=np.eye(4) if 'skin' in n else W[i]; v=v@M[:3,:3].T+M[:3,3]; R[n['name']]=dict(V=v,F=acc(p['indices']).reshape(-1,3).astype(int),N=acc(p['attributes']['NORMAL']).astype(float) if 'NORMAL' in p['attributes'] else None,UV=acc(p['attributes']['TEXCOORD_0']).astype(float) if 'TEXCOORD_0' in p['attributes'] else None,J=acc(p['attributes']['JOINTS_0']) if 'JOINTS_0' in p['attributes'] else None,Wt=acc(p['attributes']['WEIGHTS_0']) if 'WEIGHTS_0' in p['attributes'] else None,skin=n.get('skin'))
    bones={}
    for s in j.get('skins',[]):
        for b in s['joints']: bones[j['nodes'][b]['name']]=W[b]
    return R,bones,j
if __name__=='__main__':
    A='/home/user/redactors-alibi/assets/characters/'; S='/mnt/project-files/redactors-alibi/art-source/'
    for n,f in dict(reyes=A+'char_reyes_1968_v2.glb',sterling=A+'char_marsh_office.glb',leah=A+'char_leah_1968.glb',victor=S+'char_victor_photo.glb',novak=S+'char_novak_photo.glb').items():
        R,B,j=parts(f); print(n,{k:(len(v['V']),v['V'].min(0).round(3).tolist(),v['V'].max(0).round(3).tolist()) for k,v in R.items() if any(q in k for q in ('Head','Eye','Hair','Face','Sphere'))}); print({k:B[k][:3,3].round(4).tolist() for k in B if k in('head','neck_01','spine_03','eye_l','eye_r')})
