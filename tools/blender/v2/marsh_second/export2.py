"""puts all parts on the game's own skeleton and writes the two .glb files the game loads.  export2.py [gain values as json]"""
import sys,json,math; sys.path[:0]=['/home/user/work/src','/home/user/work/src2']
import marsh as M1; from parts import *; import head2 as h; from mh import rig; from lib import mat; import coat2,hair2,extras2 as x,t3; from mathutils import Vector,Matrix
from PIL import Image
G=dict(eye=[.8],skin=1.55,hair=1.3,coat=1.45,hands=1.5,case=1.15); G.update(json.load(open('/home/user/work/gain.json')) if os.path.exists('/home/user/work/gain.json') else {})
T=h.TEX
RT=dict(np.load('/home/user/work/ratio.npz')) if os.path.exists('/home/user/work/ratio.npz') else {}
RBX=(372,212,704,640); RS=1920/1344
def ratio(name,U):
    """soft correction for the game's light at picture positions U"""
    from scipy.ndimage import map_coordinates as mc
    R=RT[name]; y=((U[...,1]-RBX[1])*RS).clip(0,R.shape[0]-1); x=((U[...,0]-RBX[0])*RS).clip(0,R.shape[1]-1); return np.exp(np.stack([mc(R[...,k],[y,x],order=1) for k in range(3)],-1))
def lift(name,g):
    """painted picture colours -> surface colours for the game's light"""
    a=np.asarray(Image.open(T+f'm2_{name}.png').convert('RGB'),float)/255; l=h.lin(a); H,W=a.shape[:2]
    if name in RT:
        if name=='skin': q=np.load('/tmp/mm/headmaps.npz'); r=ratio(name,q['U'].astype(float))
        elif name=='eye': r=np.exp(np.median(RT[name].reshape(-1,3),0))[None,None]
        else:
            B={'hair':hair2.CB,'coat':coat2.CB,'hands':x.HB,'case':x.FB}[name]; w=W//2 if name=='hair' else W; X,Y=np.meshgrid(B[0]+(np.arange(w)+.5)/w*(B[2]-B[0]),B[1]+(np.arange(H)+.5)/H*(B[3]-B[1])); r=ratio(name,np.stack([X,Y],-1))
            if name=='coat': r=r.copy(); r[:200,-34:]=np.median(ratio(name,np.array([[438,378.],[500,374],[470,408]])),0); r[-34:,:34]=np.median(r.reshape(-1,3),0)
            if name=='hair': r=np.concatenate([r,np.broadcast_to(np.median(r.reshape(-1,3),0),r.shape)],1)
        l=l*r
        if name=='skin':
            from scipy.ndimage import distance_transform_edt as dte
            ii=dte(~q['hit'],return_distances=False,return_indices=True); l=l[ii[0],ii[1]]
        if name=='hair': l=l*np.array([1.03,.99,.95])
    else: l=l*g[0]
    o=T+f'g2_{name}.png'; Image.fromarray((h.srg(l).clip(0,1)*255+.5).astype(np.uint8)).save(o); return o
arm,B,_=M1.load(); 
S=h.flatm('MarshSkin',lift('skin',G['skin']),False,.7,.2); E=h.flatm('MarshEye',lift('eye',G.get('eye',1.)),False,.12,.5); HM=h.flatm('MarshHair',lift('hair',G['hair']),False,.5,.3); CM=h.flatm('MarshCloth',lift('coat',G['coat']),False,.85,.15); HS=h.flatm('MarshHandSkin',lift('hands',G['hands']),False,.7,.2)
Z=np.load('/home/user/work/fit.npz')['V']; R2,_,_=rig(Z)
for q in fetch('head'): q.data.materials.append(E if 'Eye' in q.name else S)
for q in fetch('hair'): q.data.materials.append(HM)
for q in fetch('hands'): q.data.materials.append(HS)
co=fetch('coat')
for q in co: q.data.materials.append(CM)
# buttons and pin sit on the cloth
bv=coat2.bvh(co); bm=mat('MarshButton',color='#232E38',rough=.4); br=mat('MarshButtonRim',color='#34414C',rough=.4); pm=mat('MarshPin',color='#C2B184',rough=.45,metal=.25)
def on(q): r=bv.ray_cast(Vector(t3.CAM),Vector(t3.ray(np.array(q)))); return np.array(r[0]),np.array(r[1])*(1 if np.array(r[1])@t3.F<0 else -1)
for q in ((463.6,515.4),(507.2,511.2)):
    p,n=on(q); n=n*.4+np.array([.05,-1,.0])*.6; n/=np.linalg.norm(n); coat2.button(p-n*.001,n,.0098,.0052,bm); 
    from lib import tube; e1=np.cross(n,[0,0,1.]); e1/=np.linalg.norm(e1); e2=np.cross(e1,n); tube('MarshButtonRim',[tuple(p+n*.0036+(e1*math.cos(a)+e2*math.sin(a))*.0088) for a in np.linspace(0,2*math.pi,25)[:-1]],.0011,br,6,closed=True)
p,n=on((521.4,424.2)); coat2.button(p-n*.0006,n,.0088,.0040,pm,'MarshPin',28); from lib import sphere; sphere('MarshPinDome',.0064,tuple(p-n*.0012),pm,16,10)
# skeleton in the new pose
bpy.context.view_layer.objects.active=arm; arm.hide_set(False); arm.select_set(True); bpy.ops.object.mode_set(mode='EDIT')
for e in arm.data.edit_bones:
    if e.name in('neck_01','head'): z=e.z_axis.copy(); e.use_connect=False; e.head=Vector(R2[e.name]['h']); e.tail=Vector(R2[e.name]['h'])+(Vector((0,0,1))*(.09 if e.name=='head' else .06)); e.align_roll(z)
for o_ in [q for q in bpy.data.objects if q.name.startswith('MarshEye')]:
    c_=np.array([v.co for v in o_.data.vertices]); c_=(c_.min(0)+c_.max(0))/2; e=arm.data.edit_bones.new('eye_'+o_.name[-1]); e.head=Vector(c_); e.tail=Vector(c_)+Vector((0,0,.03)); e.parent=arm.data.edit_bones['head']; e.align_roll(Vector((0,-1,0)))
bpy.ops.object.mode_set(mode='OBJECT'); n=0; names={b.name for b in arm.data.bones}
for o in list(bpy.data.objects):
    if o.type!='MESH' or not o.name.startswith('Marsh'): continue
    if not len(o.vertex_groups) or o.name.startswith(('MarshHand_','MarshEye')):
        for g in list(o.vertex_groups): o.vertex_groups.remove(g)
        g=o.vertex_groups.new(name='eye_'+o.name[-1] if o.name.startswith('MarshEye') else 'spine_03'); g.add(range(len(o.data.vertices)),1.,'REPLACE')
    for g in list(o.vertex_groups):
        if g.name not in names: o.vertex_groups.remove(g)
    o.parent=arm; md=o.modifiers.new('Armature','ARMATURE'); md.object=arm; n+=sum(len(p.vertices)-2 for p in o.data.polygons)
# painted look: the face shape is in the paint, so its shading normals lean towards the front
fd=np.array(t3.CAM)-np.array(R2['head']['h']); fd/=np.linalg.norm(fd); fd=fd+[0,0,.35]; fd/=np.linalg.norm(fd)
for o in bpy.data.objects:
    if o.type=='MESH' and o.name.startswith('MarshHead'):
        nv=np.array([v.normal for v in o.data.vertices]); nn=.32*nv+.68*fd; nn/=np.linalg.norm(nn,axis=1,keepdims=True); o.data.normals_split_custom_set_from_vertices([tuple(v) for v in nn])
bpy.ops.object.select_all(action='DESELECT')
for o in bpy.data.objects:
    if o==arm or (o.type=='MESH' and o.name.startswith('Marsh')): o.select_set(True)
P='/home/user/work/glb/char_marsh_1968_v2.glb'; bpy.ops.export_scene.gltf(filepath=P,export_format='GLB',use_selection=True,export_animations=False,export_skins=True,export_yup=True,export_tangents=False,export_image_format='AUTO')
bpy.ops.object.select_all(action='DESELECT'); FM=h.flatm('CaseFolderCream',lift('case',G['case']),False,.85,.15); PM=mat('CasePapers',color='#4A555D',rough=.9); LB=mat('CaseLabel',color='#C6C8C2',rough=.9); k=0
for o in fetch('case'): o.data.materials.append(PM if 'Sheet' in o.name else LB if 'Label' in o.name else FM); o.select_set(True); k+=sum(len(p.vertices)-2 for p in o.data.polygons)
bpy.ops.export_scene.gltf(filepath='/home/user/work/glb/prop_case_folder_v2.glb',export_format='GLB',use_selection=True,export_animations=False); print('triangles',n,'folder',k,'size',round(os.path.getsize(P)/1e6,2),'MB')
