"""export4.py victor|novak: puts a painted head on Reyes's skeleton and writes glb/char_<who>_photo.glb. Only for photos: the game has no body for them"""
import sys; W=sys.argv[1]; sys.path.insert(0,'/home/user/work/src3')
from export3 import *; import parts
parts.PD=f'/tmp/mm/{W}/'; q=np.load(f'/tmp/mm/{W}/headmaps.npz')
def lift4(n):
    src='hair' if n=='cap' else n; a=np.asarray(Image.open(TX+f'{W}_{n}.png').convert('RGB'),float)/255; l=h2.lin(a); H,Wd=a.shape[:2]
    if src in RT:
        med=np.exp(np.median(RT[src].reshape(-1,3),0)); med=med.mean()*(.75+.25*med/med.mean())
        if n=='skin': l=l*ratio(n,q['U'].astype(float)); ii=dte(~q['hit'],return_distances=False,return_indices=True); l=l[ii[0],ii[1]]
        elif n in('eye','cap'): l=l*med
        else:
            Bx=dict(hair=(426,288,526,390),suit=suit3.CB)[n]; w=Wd//2 if n=='hair' else Wd; X,Y=np.meshgrid(Bx[0]+(np.arange(w)+.5)/w*(Bx[2]-Bx[0]),Bx[1]+(np.arange(H)+.5)/H*(Bx[3]-Bx[1])); r=ratio(src,np.stack([X,Y],-1)); r=r.mean(-1,keepdims=True)*(.7+.3*r/r.mean(-1,keepdims=True))
            if n=='hair': r=np.concatenate([r,np.broadcast_to(med,r.shape)],1)
            l=l*r
    o=TX+f'g4_{W}_{n}.png'; Image.fromarray((h2.srg(l).clip(0,1)*255+.5).astype(np.uint8)).save(o); return o
arm,B,_=load(); fl=h2.flatm; O=[]
MT=dict(head=fl('Skin',lift4('skin'),False,.7,.2),hair=fl('Hair',lift4('hair'),False,.5,.3),suit=fl('Cloth',lift4('suit'),False,.85,.15),glasses=mat('Glasses',color='#101215',rough=.4)); E=fl('Eye',lift4('eye'),False,.12,.5)
MT['extra']=fl('Cap',lift4('cap'),False,.85,.15) if W=='novak' else mat('Bow',color='#5E2226',rough=.7)
for p in ('head','hair','suit','extra','glasses'):
    if not os.path.exists(parts.PD+p+'.pkl'): continue
    for o in fetch(p): o.data.materials.clear(); o.data.materials.append(E if 'Eye' in o.name else MT[p]); o['part']=p; O.append(o); print(p,o.name)
bpy.context.view_layer.objects.active=arm; arm.select_set(True); bpy.ops.object.mode_set(mode='EDIT')
for o in O:
    if 'Eye' in o.name: c=np.array([v.co for v in o.data.vertices]); c=(c.min(0)+c.max(0))/2; e=arm.data.edit_bones.new('eye_'+o.name[-1]); e.head=Vector(c); e.tail=Vector(c)+Vector((0,0,.03)); e.parent=arm.data.edit_bones['head']; e.align_roll(Vector((0,-1,0)))
for n in('neck_01','head'): e=arm.data.edit_bones[n]; h_=e.head.copy(); e.use_connect=False; e.tail=h_+Vector((0,0,.08)); e.align_roll(Vector((0,-1,0)))
bpy.ops.object.mode_set(mode='OBJECT'); fd=np.array(t3.CAM)-np.array([0,-.05,1.52]); fd/=np.linalg.norm(fd); fd=fd+[0,0,.35]; fd/=np.linalg.norm(fd)
for o in O:
    if o['part']=='head' and 'Eye' not in o.name: nv=np.array([v.normal for v in o.data.vertices]); nn=.32*nv+.68*fd; nn/=np.linalg.norm(nn,axis=1,keepdims=True); o.data.normals_split_custom_set_from_vertices([tuple(v) for v in nn])
    for g in list(o.vertex_groups): o.vertex_groups.remove(g)
    onhead=o['part'] in('head','hair','glasses') or (o['part']=='extra' and W=='novak')
    g=o.vertex_groups.new(name='eye_'+o.name[-1] if 'Eye' in o.name else 'head' if onhead else 'spine_03'); g.add(range(len(o.data.vertices)),1.,'REPLACE')
    if o['part']=='head' and 'Eye' not in o.name:      # the neck stays with the body
        k=o.vertex_groups.new(name='neck_01'); z=np.array([v.co.z for v in o.data.vertices]); t=np.clip((1.46-z)/.05,0,1)
        for i,w in enumerate(t):
            if w>0: g.add([i],1-float(w),'REPLACE'); k.add([i],float(w),'REPLACE')
    o.parent=arm; md=o.modifiers.new('Armature','ARMATURE'); md.object=arm
bpy.ops.object.select_all(action='DESELECT'); arm.select_set(True); [o.select_set(True) for o in O]
F=f'/home/user/work/glb/char_{W}_photo.glb'; bpy.ops.export_scene.gltf(filepath=F,export_format='GLB',use_selection=True,export_animations=False,export_skins=True,export_yup=True,export_tangents=False,export_image_format='AUTO'); print('size',round(os.path.getsize(F)/1e6,2),'MB')
