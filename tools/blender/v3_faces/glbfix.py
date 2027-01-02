"""changes single meshes and pictures inside a .glb and leaves everything else exactly as it is"""
import json,struct,numpy as np
class Glb:
    def __init__(s,path): b=open(path,'rb').read(); n=struct.unpack('<I',b[12:16])[0]; s.j=json.loads(b[20:20+n]); s.B=bytearray(b[20+n+8:20+n+8+struct.unpack('<I',b[20+n:20+n+4])[0]]); s.used=set()
    def view(s,data,target=None):
        while len(s.B)%4: s.B.append(0)
        v=dict(buffer=0,byteOffset=len(s.B),byteLength=len(data)); target and v.update(target=target); s.B+=data; s.j['bufferViews'].append(v); return len(s.j['bufferViews'])-1
    def acc(s,a,kind,ct,box=False,target=34962):
        a=np.ascontiguousarray(a); q=dict(bufferView=s.view(a.tobytes(),target),componentType=ct,count=len(a) if kind!='SCALAR' else a.size,type=kind)
        if box: q['min']=a.min(0).astype(float).tolist(); q['max']=a.max(0).astype(float).tolist()
        s.j['accessors'].append(q); return len(s.j['accessors'])-1
    def node(s,name): return next(n for n in s.j['nodes'] if n.get('name')==name)
    def mesh(s,name,V,F,N,UV=None,J=None,W=None):
        p=s.j['meshes'][s.node(name)['mesh']]['primitives'][0]; at=dict(POSITION=s.acc(V.astype('<f4'),'VEC3',5126,True),NORMAL=s.acc(N.astype('<f4'),'VEC3',5126))
        if UV is not None: at['TEXCOORD_0']=s.acc(UV.astype('<f4'),'VEC2',5126)
        if J is not None: at['JOINTS_0']=s.acc(J.astype('u1'),'VEC4',5121); at['WEIGHTS_0']=s.acc(W.astype('<f4'),'VEC4',5126)
        p['attributes']=at; p['indices']=s.acc(F.astype('<u4').ravel(),'SCALAR',5125,target=34963); p.pop('targets',None)
    def moves(s,D):
        """one movement: only the points that really move are written (a sparse accessor)"""
        D=np.where(np.linalg.norm(D,axis=1,keepdims=True)<1e-5,0,D).astype('<f4'); i=np.nonzero((D!=0).any(1))[0]; i=i if len(i) else np.array([0]); ct=5123 if len(D)<65536 else 5125; q=dict(componentType=5126,count=len(D),type='VEC3',min=D.min(0).astype(float).tolist(),max=D.max(0).astype(float).tolist(),sparse=dict(count=len(i),indices=dict(bufferView=s.view(i.astype('<u2' if ct==5123 else '<u4').tobytes()),componentType=ct),values=dict(bufferView=s.view(D[i].tobytes())))); s.j['accessors'].append(q); return len(s.j['accessors'])-1
    def shapes(s,name,D):
        """D: name -> movement of every point. Goes into the mesh as morph targets with names"""
        m=s.j['meshes'][s.node(name)['mesh']]; m['primitives'][0]['targets']=[dict(POSITION=s.moves(d)) for d in D.values()]; m['weights']=[0.]*len(D); m['extras']=dict(m.get('extras') or {},targetNames=list(D))
    def add(s,name,like,V,F,N,J,W,material,color=None):
        """a new part beside the node `like`, on the same bones, with its own material (dict)"""
        s.j['materials'].append(material); at=dict(POSITION=s.acc(V.astype('<f4'),'VEC3',5126,True),NORMAL=s.acc(N.astype('<f4'),'VEC3',5126),JOINTS_0=s.acc(J.astype('u1'),'VEC4',5121),WEIGHTS_0=s.acc(W.astype('<f4'),'VEC4',5126))
        if color is not None: at['COLOR_0']=s.acc(color.astype('<f4'),'VEC4',5126)
        s.j['meshes'].append(dict(name=name,primitives=[dict(attributes=at,indices=s.acc(F.astype('<u4').ravel(),'SCALAR',5125,target=34963),material=len(s.j['materials'])-1)])); k=next(i for i,n in enumerate(s.j['nodes']) if n.get('name')==like); n=dict(s.j['nodes'][k]); n.update(name=name,mesh=len(s.j['meshes'])-1); s.j['nodes'].append(n); q=len(s.j['nodes'])-1
        for p in s.j['nodes']:
            if k in p.get('children',[]): p['children'].append(q); return
        for c in s.j['scenes']:
            if k in c['nodes']: c['nodes'].append(q)
    def picture(s,part,png):
        for i in s.j['images']:
            if part in i.get('name',''): i['bufferView']=s.view(open(png,'rb').read()); i['mimeType']='image/png'; return i['name']
        raise KeyError(part)
    def save(s,path):
        # keeps only the data that is still used
        used=sorted({a['bufferView'] for a in s.j['accessors'] if False}|set()); acc=set()
        for m in s.j['meshes']:
            for p in m['primitives']:
                acc|=set(p['attributes'].values())|({p['indices']} if 'indices' in p else set()); [acc.update(t.values()) for t in p.get('targets',[])]
        for k in s.j.get('skins',[]): acc|={k['inverseBindMatrices']} if 'inverseBindMatrices' in k else set()
        for a in s.j.get('animations',[]):
            for q in a['samplers']: acc|={q['input'],q['output']}
        ac=sorted(acc); na={a:i for i,a in enumerate(ac)}; s.j['accessors']=[s.j['accessors'][a] for a in ac]; g=lambda d:{k:na[v] for k,v in d.items()}
        for m in s.j['meshes']:
            for p in m['primitives']: p['attributes']=g(p['attributes']); p.update(indices=na[p['indices']]) if 'indices' in p else None; p.update(targets=[g(t) for t in p['targets']]) if 'targets' in p else None
        for k in s.j.get('skins',[]): 
            if 'inverseBindMatrices' in k: k['inverseBindMatrices']=na[k['inverseBindMatrices']]
        for a in s.j.get('animations',[]):
            for q in a['samplers']: q['input']=na[q['input']]; q['output']=na[q['output']]
        vs=sorted({a['bufferView'] for a in s.j['accessors'] if 'bufferView' in a}|{a['sparse'][w]['bufferView'] for a in s.j['accessors'] if 'sparse' in a for w in ('indices','values')}|{i['bufferView'] for i in s.j.get('images',[]) if 'bufferView' in i}); nv={v:i for i,v in enumerate(vs)}; B=bytearray(); L=[]
        for v in vs:
            q=dict(s.j['bufferViews'][v]); o=q.get('byteOffset',0)
            while len(B)%4: B.append(0)
            d=s.B[o:o+q['byteLength']]; q['byteOffset']=len(B); B+=d; L.append(q)
        for a in s.j['accessors']:
            if 'bufferView' in a: a['bufferView']=nv[a['bufferView']]
            if 'sparse' in a:
                for w in ('indices','values'): a['sparse'][w]['bufferView']=nv[a['sparse'][w]['bufferView']]
        for i in s.j.get('images',[]): i.update(bufferView=nv[i['bufferView']]) if 'bufferView' in i else None
        while len(B)%4: B.append(0)
        s.j['bufferViews']=L; s.j['buffers']=[dict(byteLength=len(B))]; t=json.dumps(s.j,separators=(',',':')).encode(); t+=b' '*(-len(t)%4); open(path,'wb').write(b'glTF'+struct.pack('<II',2,12+8+len(t)+8+len(B))+struct.pack('<I',len(t))+b'JSON'+t+struct.pack('<I',len(B))+b'BIN\0'+bytes(B))
