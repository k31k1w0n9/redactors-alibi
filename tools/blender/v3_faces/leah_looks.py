"""Leah's face gets a real blink (the old one showed dark holes), a smile that reaches her eyes, and a worried look. Her calm face and her paint stay. python3 leah_looks.py -> /tmp/faces/leah.glb"""
from people import *; import expr; from expr import *; from glbfix import Glb; from sterling_looks import sphere; import json,struct
SRC=os.environ.get('LEAH','/home/user/redactors-alibi/assets/characters/char_leah_1968.glb')
def read(path=SRC):
    b=open(path,'rb').read(); n=struct.unpack('<I',b[12:16])[0]; j=json.loads(b[20:20+n]); B=b[28+n:]; T={5126:'<f4',5125:'<u4',5123:'<u2',5121:'u1'}; K=dict(SCALAR=1,VEC2=2,VEC3=3,VEC4=4,MAT4=16)
    def acc(i):
        a=j['accessors'][i]; w=K[a['type']]; out=np.zeros((a['count'],w),T[a['componentType']])
        if 'bufferView' in a: v=j['bufferViews'][a['bufferView']]; o=v.get('byteOffset',0)+a.get('byteOffset',0); assert v.get('byteStride') in (None,out.itemsize*w); out=np.frombuffer(B,T[a['componentType']],a['count']*w,o).reshape(-1,w).copy()
        if 'sparse' in a:
            q=a['sparse']; v=j['bufferViews'][q['indices']['bufferView']]; i=np.frombuffer(B,T[q['indices']['componentType']],q['count'],v.get('byteOffset',0)); v=j['bufferViews'][q['values']['bufferView']]; out[i]=np.frombuffer(B,T[a['componentType']],q['count']*w,v.get('byteOffset',0)).reshape(-1,w)
        return out
    R={}
    for nd in j['nodes']:
        if 'mesh' in nd:
            p=j['meshes'][nd['mesh']]['primitives'][0]; at={k:acc(i) for k,i in p['attributes'].items()}; R[nd['name']]=dict(V=at['POSITION'].astype(float),N=at['NORMAL'].astype(float),UV=at.get('TEXCOORD_0'),C=at.get('COLOR_0'),J=at['JOINTS_0'],W=at['WEIGHTS_0'],F=acc(p['indices']).reshape(-1,3).astype(int),D=[acc(t['POSITION']).astype(float) for t in p.get('targets',[])],T=[list(t) for t in p.get('targets',[])],names=j['meshes'][nd['mesh']].get('extras',{}).get('targetNames'))
    for i in j['images']: v=j['bufferViews'][i['bufferView']]; open('/tmp/ex/'+i['name']+'.png','wb').write(B[v.get('byteOffset',0):v.get('byteOffset',0)+v['byteLength']])
    return R
def load(src=SRC):
    M=read(src); H=M['LeahFace']; s=type('L',(),{})(); (c1,r1),(c2,r2)=sphere(M['LeahEye_l']['V']),sphere(M['LeahEye_r']['V']); s.c=(c1+c2)/2; s.go=lambda q:(q-s.c)*TT; s.M,s.H=M,H; P=s.go(H['V']); s.V,first,s.ix=np.unique(np.round(P,6),axis=0,return_index=True,return_inverse=True); s.ix=s.ix.ravel(); s.F=s.ix[H['F']]; s.EY=[(s.go(c),(r1+r2)/2) for c in (c1,c2)]; s.D={k:(H['D'][i]*TT)[first] for i,k in enumerate(H['names'])}; s.T=Topo(s.F,len(s.V)); s.N=s.T.vn(s.V); return s
def face(s):
    f=Face(s.V,s.F,s.EY); f.taper=.0020; f.browline=([8,20,33,46,58],[12.,17.5,20.,18.,12.]); return f
def shapes(s):
    f=face(s); D={}; lid=lambda a,b:f.lid('L',a,b)+f.lid('R',a,b); D['blink']=lid(1.,1.)
    D['talk']=s.D['talk']
    D['smile']=s.D['smile']+lid(.10,.85)+f.brow('L',(.6,1.,1.2,.8,.3))+f.brow('R',(.6,1.,1.2,.8,.3))
    D['worry']=lid(.06,.0)+f.brow('L',(4.6,2.8,.4,-1.2,-1.6),1.2)+f.brow('R',(4.6,2.8,.4,-1.2,-1.6),1.2)-.55*s.D['smile']
    return D
def write(src=SRC,out='/tmp/faces/leah.glb'):
    s=load(src); D=shapes(s); g=Glb(src); g.shapes('LeahFace',{k:d[s.ix]*TT for k,d in D.items()}); g.save(out); print('leah',list(D),len(s.V),'points')
if __name__=='__main__': write()
