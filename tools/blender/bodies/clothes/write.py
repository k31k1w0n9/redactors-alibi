"""puts the new clothes into the person's .glb: takes the old ones out, adds the pieces, joined by what they are made of"""
import sys,os,pickle,json,numpy as np; B_=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..'); sys.path.insert(0,B_)
from give_joints import Person; import paint,neck
def tidy(s):
    """pictures and materials that no mesh uses any more go out of the file. write() in give_joints.py does the same for the points"""
    j=s.j; out={i for i,n in enumerate(j['nodes']) if i in s.gone}; keep=[i for i in range(len(j['nodes'])) if i not in out]; ren={a:i for i,a in enumerate(keep)} # the empty places of the old clothes
    for n in j['nodes']:
        if 'children' in n: n['children']=[ren[c] for c in n['children'] if c in ren]
    for k in j['skins']:
        k['joints']=[ren[c] for c in k['joints']]
        if 'skeleton' in k: k['skeleton']=ren[k['skeleton']]
    for c in j['scenes']: c['nodes']=[ren[q] for q in c['nodes'] if q in ren]
    j['nodes']=[j['nodes'][i] for i in keep]
    used=sorted({p['material'] for m in j['meshes'] for p in m['primitives']}); ren={a:i for i,a in enumerate(used)}; j['materials']=[j['materials'][a] for a in used]
    for m in j['meshes']:
        for p in m['primitives']: p['material']=ren[p['material']]
    def slots(o): # every place that names a picture
        if isinstance(o,dict):
            for k,v in o.items():
                if k.endswith('Texture') and isinstance(v,dict) and 'index' in v: yield v
                else: yield from slots(v)
        elif isinstance(o,list):
            for v in o: yield from slots(v)
    T=list(slots(j['materials'])); ut=sorted({v['index'] for v in T}); ren={a:i for i,a in enumerate(ut)}
    for v in T: v['index']=ren[v['index']]
    j['textures']=[j['textures'][a] for a in ut]; ui=sorted({t['source'] for t in j['textures']}); ren={a:i for i,a in enumerate(ui)}; j['images']=[j['images'][a] for a in ui]
    for t in j['textures']: t['source']=ren[t['source']]
def put(src,out,done,take_out,groups,mats,hide=None,tex='/tmp/cltex/'):
    """groups: mesh name -> kinds. mats: kind of mesh -> (picture, roughness, tint)"""
    d=pickle.load(open(done,'rb')); s=Person(src); j=s.j; names=s.names; J=s.skin['joints']; jn={names[i]:k for k,i in enumerate(J)}; G=lambda v:np.stack([v[:,0],v[:,2],-v[:,1]],1)
    if hide: hide(s)
    s.gone={names.index(n) for n in take_out}
    for n in take_out:
        i=names.index(n); del j['nodes'][i]['mesh']; j['nodes'][i].pop('skin',None)
    mesh_parent=next(k for k,n in enumerate(j['nodes']) if names[k] and 'mesh' in n); par=s.g.par.get(mesh_parent)
    have={names[i] for i in J}; bn=d['names']; to=[b if b in have else None for b in bn]
    def up(b):
        for p in ('index','middle','ring','pinky','thumb'):
            if b.startswith(p): return 'hand_'+b[-1]
        return {'Root':'pelvis','ball_l':'foot_l','ball_r':'foot_r'}.get(b,'spine_03')
    cols=[jn[b if b in jn else up(b)] for b in bn]
    for m,kinds in groups.items():
        V=[];N=[];U=[];C=[];W=[];F=[];n=0
        for p in d['parts']:
            if p['kind'] not in kinds and p['name'] not in kinds: continue
            size=paint.TILE.get(p['kind'],1.); V.append(G(p['V'])); N.append(G(p['N'])); U.append(p['uv']/size); C.append(np.c_[paint.lin(p['col']),np.ones(len(p['V']))]); F.append(p['F']+n); n+=len(p['V']); w=np.zeros((len(p['V']),len(J)))
            for k,c in enumerate(cols): w[:,c]+=p['W'][:,k]
            W.append(w)
        V,N,U,C,W,F=map(np.concatenate,(V,N,U,C,W,F)); U=U*[1,-1]; o=np.argsort(-W,axis=1)[:,:4]; q=np.take_along_axis(W,o,1); q[q<.01]=0; q/=q.sum(1,keepdims=True); o[q==0]=0
        col=s.add(np.clip(C*65535+.5,0,65535),'VEC4',5123); j['accessors'][col]['normalized']=True
        pr=dict(attributes=dict(POSITION=s.add(V,'VEC3',5126),NORMAL=s.add(N,'VEC3',5126),TEXCOORD_0=s.add(U,'VEC2',5126),COLOR_0=col,JOINTS_0=s.add(o,'VEC4',5121),WEIGHTS_0=s.add(q,'VEC4',5126)),indices=s.add(F.reshape(-1),'SCALAR',5125),material=len(j['materials']))
        pic,rough,tint=mats[m]; mt=dict(name=m,doubleSided=True,pbrMetallicRoughness=dict(metallicFactor=0,roughnessFactor=rough),extensions={'KHR_materials_specular':{'specularFactor':.35}})
        if pic:
            ix=[]
            for f in (pic+'.png',pic+'_n.png'):
                b=open(tex+f,'rb').read(); s.blob+=b'\0'*(-len(s.blob)%4); j['bufferViews'].append(dict(buffer=0,byteOffset=len(s.blob),byteLength=len(b))); s.blob+=b; j.setdefault('images',[]).append(dict(name=m.lower()+('_n' if '_n.' in f else ''),mimeType='image/png',bufferView=len(j['bufferViews'])-1)); j.setdefault('textures',[]).append(dict(source=len(j['images'])-1)); ix.append(len(j['textures'])-1)
            mt['pbrMetallicRoughness']['baseColorTexture']=dict(index=ix[0]); mt['normalTexture']=dict(index=ix[1],scale=tint)
        j.setdefault('extensionsUsed',[]); 'KHR_materials_specular' in j['extensionsUsed'] or j['extensionsUsed'].append('KHR_materials_specular')
        j['materials'].append(mt); j['meshes'].append(dict(name=m,primitives=[pr])); j['nodes'].append(dict(name=m,mesh=len(j['meshes'])-1,skin=0)); k=len(j['nodes'])-1
        if par is not None: j['nodes'][par]['children'].append(k)
        else: j['scenes'][0]['nodes'].append(k)
        print(m,len(V),len(F))
    # meshes nobody shows any more go out
    used=sorted({n['mesh'] for n in j['nodes'] if 'mesh' in n}); ren={a:i for i,a in enumerate(used)}; j['meshes']=[j['meshes'][a] for a in used]
    for n in j['nodes']:
        if 'mesh' in n: n['mesh']=ren[n['mesh']]
    tidy(s); s.write(out)
A=os.environ.get('CHARACTERS',os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../../../assets/characters'))+'/'
def leah():
    def hide(s): # no skin where the blouse lies over it
        i=s.names.index('LeahFace'); p=s.j['meshes'][s.j['nodes'][i]['mesh']]['primitives'][0]; V=s.g.acc(p['attributes']['POSITION']); T=s.g.acc(p['indices']).reshape(-1,3).astype(int); low=V[:,1]<np.interp(V[:,2],[-.05,.07],[1.408,1.372]); k=~low[T].all(1); print('skin under the blouse taken out:',(~k).sum(),'of',len(k)); p['indices']=s.add(T[k].reshape(-1),'SCALAR',5125)
    put(A+'char_leah_1968_v2.glb',A+'char_leah_1968_v3.glb','leah_done.pkl',['LeahClothes'],dict(LeahCardigan=['knit'],LeahRibs=['rib'],LeahBlouse=['cotton','button'],LeahSkirt=['wool']),dict(LeahCardigan=('knit',.92,.8),LeahRibs=('rib',.92,1.),LeahBlouse=('cotton',.80,.5),LeahSkirt=('wool',.88,.6)),hide)
def reyes():
    def hide(s): # the clip moves onto the new tie
        i=s.names.index('ReyesHead'); p=s.j['meshes'][s.j['nodes'][i]['mesh']]['primitives'][0]; V=s.g.acc(p['attributes']['POSITION']); T=s.g.acc(p['indices']).reshape(-1,3).astype(int); low=V[:,1]<np.interp(-V[:,2],[-.085,.045],[1.376,1.412]); k=~low[T].all(1); print('skin under the shirt taken out:',(~k).sum(),'of',len(k)); p['indices']=s.add(T[k].reshape(-1),'SCALAR',5125)
        clip=pickle.load(open('rey_done.pkl','rb'))['clip']; i=s.names.index('ReyesTieClip'); p=s.j['meshes'][s.j['nodes'][i]['mesh']]['primitives'][0]; p['attributes']['POSITION']=s.add(np.stack([clip[:,0],clip[:,2],-clip[:,1]],1),'VEC3',5126)
    put(A+'char_reyes_1968_v3.glb',A+'char_reyes_1968_v4.glb','rey_done.pkl',['ReyesSuit','ReyesShirtCuff_l','ReyesShirtCuff_r'],dict(ReyesJacket=['suit','button'],ReyesShirt=['cotton'],ReyesTie=['tie']),dict(ReyesJacket=('suit',.90,.7),ReyesShirt=('cotton',.80,.5),ReyesTie=('tie',.60,.5)),hide)
def sterling():
    def hide(s): # the pin moves onto the new lapel, and no skin where the jacket lies over it
        pins=pickle.load(open('mar_done.pkl','rb'))['pins']; X=lambda z:np.interp(z,[1.0,1.235,1.36,1.45],[.010,.012,.020,.026])
        for n,v in pins.items(): p=s.j['meshes'][s.j['nodes'][s.names.index(n)]['mesh']]['primitives'][0]; p['attributes']['POSITION']=s.add(np.stack([v[:,0],v[:,2],-v[:,1]],1),'VEC3',5126)
        p=s.j['meshes'][s.j['nodes'][s.names.index('MarshHead')]['mesh']]['primitives'][0]; V=s.g.acc(p['attributes']['POSITION']); T=s.g.acc(p['indices']).reshape(-1,3).astype(int); z=V[:,1]; low=(np.abs(V[:,0]-X(z))>.47*(z-1.274)+.012)&(z<1.375); low|=(V[:,2]<-.02)&(z<1.425); low|=z<1.318; k=~low[T].all(1); neck.clean(s); print('skin under the shirt taken out:',(~k).sum(),'of',len(k)); p['indices']=s.add(T[k].reshape(-1),'SCALAR',5125)
    gone=[n for n in ('MarshCoat','MarshCollarBack','MarshCollarL','MarshCollarR','MarshCuffBand_l','MarshCuffBand_r','MarshLapelL','MarshLapelR','MarshShirtCollarBack','MarshShirtCuff_l','MarshShirtCuff_r','MarshShirtFrontL','MarshShirtFrontR','MarshShirtLeafL','MarshShirtLeafR')]+[f'MarshButton{r}{x}' for r in('','Rim') for x in('','.001','.002','.003','.004')]
    put(A+'char_marsh_office_v2.glb',A+'char_marsh_office_v3.glb','mar_done.pkl',gone,dict(MarshCoat=['suit','button'],MarshShirt=['cotton'],MarshTrim=['trim'],MarshChest=['skin']),dict(MarshCoat=('suit',.90,.7),MarshShirt=('cotton',.80,.5),MarshTrim=(None,.42,0),MarshChest=(None,.85,0)),hide)
if __name__=='__main__': {'sterling':sterling,'leah':leah,'reyes':reyes}[sys.argv[1]]()
