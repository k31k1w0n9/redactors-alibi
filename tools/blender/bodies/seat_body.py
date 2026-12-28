"""gives a sitting person of the talk scene joints that really lie in the arms, and a jacket that bends with them.
Blender works out the weights (weights_in_blender.py). Only the joints and weights in the file change: every point, colour and picture stays the same.
python3 seat_body.py ../../../assets/characters/char_reyes_1968_v2.glb reyes_joints.json ../../../assets/characters/char_reyes_1968_v3.glb suit=ReyesSuit hands=ReyesHands cuffs=ReyesShirtCuff_l,ReyesShirtCuff_r
It also works for a Reyes with another head, as long as the jacket and the hands are the same. It needs 3 seconds, numpy, scipy and Blender 5.3 as a Python module (bpy, python3.13)"""
import sys,os,json,struct,subprocess,numpy as np
from glb_read import Glb,CT,NC,normals
from scipy.spatial import cKDTree
def frame(a,b,side):
    y=b-a; y/=np.linalg.norm(y); z=side-y*(side@y); z/=np.linalg.norm(z); M=np.eye(4); M[:3,0]=np.cross(y,z); M[:3,1]=y; M[:3,2]=z; M[:3,3]=a; return M
def quat(R):
    from scipy.spatial.transform import Rotation; return Rotation.from_matrix(R).as_quat().tolist()
def main(src,joints,out,**kw):
    raw=bytearray(open(src,'rb').read()); n=struct.unpack('<I',raw[12:16])[0]; g=Glb(src); j=g.j; blob=bytearray(g.b); W=g.world(); names=g.names; skin=j['skins'][0]; order=[names[k] for k in skin['joints']]
    M={a:(V,T) for a,V,T in g.meshes()}; J={k:np.array(v,float) for k,v in json.load(open(joints)).items()}
    # 1. Blender: how much each joint holds of the jacket
    V,T=M[kw['suit']]; np.savez('/tmp/jw_in.npz',joints=json.dumps({k:v.tolist() for k,v in J.items()}),names='suit',suit_v=V,suit_t=T); r=subprocess.run(['python3.13',os.path.join(os.path.dirname(os.path.abspath(__file__)),'weights_in_blender.py'),'/tmp/jw_in.npz','/tmp/jw_out.npz'],capture_output=True,text=True); print(r.stdout.strip()[-200:])
    D=np.load('/tmp/jw_out.npz'); B=str(D['bones']).split(','); U=D['suit_u']; ix=D['suit_ix']; w=D['suit'].copy(); w/=w.sum(1,keepdims=True); I={b:i for i,b in enumerate(B)}
    # 2. the middle of the chest (tie, collar, shirt) stays with the chest. The shoulders pull only what lies over them
    for s in ('_l','_r'):
        c=I['clavicle'+s]; k=np.clip((abs(U[:,0])-.045)/.075,0,1); k=k*k*(3-2*k)*.85; give=w[:,c]*(1-k); w[:,c]-=give; w[:,I['spine_03']]+=give
        for b in ('upperarm','lowerarm','hand'): c=I[b+s]; k=np.clip((abs(U[:,0])-.085)/.05,0,1); give=w[:,c]*(1-k); w[:,c]-=give; w[:,I['spine_03']]+=give
    # 3. cloth that lies on cloth moves with it: mix with the points around that look the same way
    N=normals(U,np.array([[ix[a] for a in t] for t in T])); tr=cKDTree(U); arm=np.array([I[b+s] for s in('_l','_r') for b in('lowerarm','hand')])
    for _ in range(4):
        q=np.zeros_like(w); far=w[:,arm].sum(1)
        for i,nb in enumerate(tr.query_ball_point(U,.022)):
            nb=np.array(nb); d=np.linalg.norm(U[nb]-U[i],axis=1); a=np.exp(-(d/.012)**2)*np.clip((N[nb]@N[i])+.2,0,1)*(abs(far[nb]-far[i])<.5); a[nb==i]+=.2; q[i]=(a[:,None]*w[nb]).sum(0)/a.sum()
        w=q
    suit=w[ix]; tu=cKDTree(U)
    # 4. the new joints
    new={}; 
    for s,k in (('_l',1.),('_r',-1.)):
        for b in ('clavicle','upperarm','lowerarm','hand'):
            a,e=J[b+s]; new[b+s]=frame(a,e,np.array([0,1.,0]) if b=='clavicle' else np.array([.55*k,-.45,-.7]) if b in('upperarm','lowerarm') else np.array([0,1.,0]))
    W2=dict(W)
    def put(i,L):
        q=np.linalg.norm(L[:3,:3],axis=0); nd=j['nodes'][i]; nd.pop('matrix',None); nd['translation']=L[:3,3].tolist(); nd['rotation']=quat(L[:3,:3]/q); nd['scale']=q.tolist()
    for s in ('_l','_r'):
        for b in ('clavicle','upperarm','lowerarm','hand'):
            i=names.index(b+s); W2[i]=new[b+s]; put(i,np.linalg.inv(W2[g.par[i]])@W2[i])
        for c in j['nodes'][names.index('hand'+s)]['children']: put(c,np.linalg.inv(W2[names.index('hand'+s)])@W[c]) # the fingers stay where they were
    ib=j['accessors'][skin['inverseBindMatrices']]
    def write(acc,A):
        a=j['accessors'][acc]; v=j['bufferViews'][a['bufferView']]; t=CT[a['componentType']]; c=NC[a['type']]; o=v.get('byteOffset',0)+a.get('byteOffset',0); st=v.get('byteStride',0) or np.dtype(t).itemsize*c
        if a.get('normalized'): A=np.round(A*np.iinfo(t).max)
        A=np.asarray(A).astype(t).reshape(a['count'],c)
        for k in range(a['count']): blob[o+k*st:o+k*st+A[k].nbytes]=A[k].tobytes()
    IB=g.acc(skin['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1).copy()
    for k,nm in enumerate(order):
        if nm in new: IB[k]=np.linalg.inv(new[nm])
    write(skin['inverseBindMatrices'],IB.transpose(0,2,1).reshape(-1,16))
    def give(mesh,Q):
        o=np.argsort(-Q,axis=1)[:,:4]; q=np.take_along_axis(Q,o,1); q[q<.004]=0; q/=q.sum(1,keepdims=True); jn=np.array([order.index(b) for b in B])[o]; jn[q==0]=0
        for m in [x for x in j['nodes'] if x.get('name')==mesh]:
            p=j['meshes'][m['mesh']]['primitives']; assert len(p)==1; write(p[0]['attributes']['JOINTS_0'],jn); write(p[0]['attributes']['WEIGHTS_0'],q)
    one=lambda n,b:np.eye(len(B))[[I[b]]*n]
    give(kw['suit'],suit); H=M[kw['hands']][0]; Q=np.zeros((len(H),len(B))); Q[H[:,0]>0,I['hand_l']]=1; Q[H[:,0]<=0,I['hand_r']]=1; give(kw['hands'],Q)
    for c in kw.get('cuffs','').split(','):
        if c: s='_l' if M[c][0][:,0].mean()>0 else '_r'; Q=.45*one(len(M[c][0]),'lowerarm'+s)+.55*one(len(M[c][0]),'hand'+s); give(c,Q)
    js=json.dumps(j,separators=(',',':')).encode(); js+=b' '*(-len(js)%4); bl=bytes(blob); open(out,'wb').write(struct.pack('<4sII',b'glTF',2,12+8+len(js)+8+len(bl))+struct.pack('<I4s',len(js),b'JSON')+js+struct.pack('<I4s',len(bl),b'BIN\0')+bl); print('wrote',out,len(js),len(bl))
if __name__=='__main__': main(*sys.argv[1:4],**dict(a.split('=') for a in sys.argv[4:]))
