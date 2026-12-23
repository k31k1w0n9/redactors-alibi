"""joins Reyes's painted parts on the game's skeleton and writes glb/char_reyes_1968_v2.glb"""
from build3 import *; from lib import mat; from scipy.ndimage import map_coordinates as mc
RBX=(340,285,660,612); RS=1920/1344; RT=dict(np.load('/home/user/work/ratio3.npz')) if os.path.exists('/home/user/work/ratio3.npz') else {}
def ratio(n,U): R=RT[n]; y=((U[...,1]-RBX[1])*RS).clip(0,R.shape[0]-1); x_=((U[...,0]-RBX[0])*RS).clip(0,R.shape[1]-1); return np.exp(np.stack([mc(R[...,k],[y,x_],order=1) for k in range(3)],-1))
def lift(n):
    a=np.asarray(Image.open(TX+f'r3_{n}.png').convert('RGB'),float)/255; l=h2.lin(a); H,W=a.shape[:2]
    if n in RT:
        med=np.exp(np.median(RT[n].reshape(-1,3),0))
        if n=='skin': q=np.load('/tmp/mm/rheadmaps.npz'); l=l*ratio(n,q['U'].astype(float)); ii=dte(~q['hit'],return_distances=False,return_indices=True); l=l[ii[0],ii[1]]
        elif n in('eye','hands'): l=l*med
        else:
            Bx=dict(hair=(426,288,526,390),suit=suit3.CB)[n]; w=W//2 if n=='hair' else W; X,Y=np.meshgrid(Bx[0]+(np.arange(w)+.5)/w*(Bx[2]-Bx[0]),Bx[1]+(np.arange(H)+.5)/H*(Bx[3]-Bx[1])); r=ratio(n,np.stack([X,Y],-1))
            if n=='suit': r=r.copy(); r[:200,-34:]=np.median(ratio(n,np.array([[470,430.],[500,425],[505,470]])),0)
            if n=='hair': r=np.concatenate([r,np.broadcast_to(med,r.shape)],1)
            sh=np.clip((l.max(-1,keepdims=True)-.17)/.05,0,1); wm=np.clip((l[...,:1]/np.maximum(l[...,2:],1e-4)-1.02)/.2,0,1); kp=np.maximum(sh,wm); l=l*r*((np.array([.66,.72,.75])*(1-kp)+kp) if n=='suit' else 1.)
    o=TX+f'g3_{n}.png'; Image.fromarray((h2.srg(l).clip(0,1)*255+.5).astype(np.uint8)).save(o); return o
if __name__=='__main__':
    arm,B,_=load(); fl=h2.flatm
    MT=dict(head=fl('ReyesSkin',lift('skin'),False,.7,.2),hair=fl('ReyesHair',lift('hair'),False,.5,.3),suit=fl('ReyesCloth',lift('suit'),False,.85,.15),hands=fl('ReyesHandSkin',lift('hands'),False,.7,.2),glasses=mat('ReyesGlasses',color='#101215',rough=.4)); E=fl('ReyesEye',lift('eye'),False,.12,.5); K=mat('ReyesClip',color='#8A1319',rough=.35); O=[]
    for p in ('head','hair','suit','hands','glasses'):
        for o in fetch(p): o.data.materials.clear(); o.data.materials.append(E if 'Eye' in o.name else K if 'Clip' in o.name else MT[p]); o['part']=p; O.append(o)
    bpy.context.view_layer.objects.active=arm; arm.select_set(True); bpy.ops.object.mode_set(mode='EDIT')
    for o in O:
        if 'Eye' in o.name: c=np.array([v.co for v in o.data.vertices]); c=(c.min(0)+c.max(0))/2; e=arm.data.edit_bones.new('eye_'+o.name[-1]); e.head=Vector(c); e.tail=Vector(c)+Vector((0,0,.03)); e.parent=arm.data.edit_bones['head']; e.align_roll(Vector((0,-1,0)))
    for n in('neck_01','head'): e=arm.data.edit_bones[n]; z=e.z_axis.copy(); h_=e.head.copy(); e.use_connect=False; e.tail=h_+Vector((0,0,.08)); e.align_roll(Vector((0,-1,0)))
    bpy.ops.object.mode_set(mode='OBJECT'); tri=0; fd=np.array(t3.CAM)-np.array([0,-.05,1.52]); fd/=np.linalg.norm(fd); fd=fd+[0,0,.35]; fd/=np.linalg.norm(fd)
    for o in O:
        if o.name.startswith('ReyesHead'): nv=np.array([v.normal for v in o.data.vertices]); nn=.32*nv+.68*fd; nn/=np.linalg.norm(nn,axis=1,keepdims=True); o.data.normals_split_custom_set_from_vertices([tuple(v) for v in nn])
        else:
            for g in list(o.vertex_groups): o.vertex_groups.remove(g)
            g=o.vertex_groups.new(name='eye_'+o.name[-1] if 'Eye' in o.name else 'head' if o['part'] in('hair','glasses') else 'spine_03'); g.add(range(len(o.data.vertices)),1.,'REPLACE')
        o.parent=arm; md=o.modifiers.new('Armature','ARMATURE'); md.object=arm; tri+=sum(len(p.vertices)-2 for p in o.data.polygons)
    bpy.ops.object.select_all(action='DESELECT'); arm.select_set(True); [o.select_set(True) for o in O]
    F='/home/user/work/glb/char_reyes_1968_v2.glb'; bpy.ops.export_scene.gltf(filepath=F,export_format='GLB',use_selection=True,export_animations=False,export_skins=True,export_yup=True,export_tangents=False,export_image_format='AUTO'); print('triangles',tri,'size',round(os.path.getsize(F)/1e6,2),'MB')
