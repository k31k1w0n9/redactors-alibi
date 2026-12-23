"""Marsh v2 for The Redactor's Alibi. Starts from the game's own CC0 MakeHuman character and restyles it towards target picture 3.
usage: marsh.py [stage/preview options]   out: glb/char_marsh_1968_v2.glb"""
import sys,os,math,time; sys.path.insert(0,'/home/user/work/src'); T0=time.time()
import bpy,bmesh,numpy as np
from mathutils import Vector,Matrix
import t3
SRC='/home/claude/redactors-alibi/assets/characters/char_marsh_1968.glb'
norm=lambda v:np.asarray(v,float)/np.linalg.norm(v)
def smooth(a,b,x): t=np.clip((np.asarray(x,float)-a)/(b-a),0,1); return t*t*(3-2*t)
def rot(axis,ang):
    a=norm(axis); K=np.array([[0,-a[2],a[1]],[a[2],0,-a[0]],[-a[1],a[0],0]]); return np.eye(3)+math.sin(ang)*K+(1-math.cos(ang))*K@K
def rot_between(a,b):
    a,b=norm(a),norm(b); c=np.cross(a,b); s=np.linalg.norm(c); return np.eye(3) if s<1e-9 else rot(c/s,math.atan2(s,a@b))
# ---------------- load
def load():
    bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=SRC)
    bpy.data.objects.remove(bpy.data.objects['Icosphere']); arm=bpy.data.objects['MarshArmature']; P={}
    for o in list(bpy.data.objects):
        if o.type!='MESH': continue
        assert np.allclose(np.array(o.matrix_world),np.eye(4),atol=1e-5),o.name
        me=o.data; n=len(me.vertices); co=np.empty(n*3); me.vertices.foreach_get('co',co); co=co.reshape(-1,3)
        names=[g.name for g in o.vertex_groups]; w=np.zeros((n,len(names)))
        for v in me.vertices:
            for g in v.groups: w[v.index,g.group]=g.weight
        F=[tuple(p.vertices) for p in me.polygons]; uv=np.empty(len(me.loops)*2)
        if me.uv_layers: me.uv_layers[0].data.foreach_get('uv',uv)
        P[o.name]=dict(co=co,w=w,names=names,F=F,uv=uv.reshape(-1,2),mat=me.materials[0] if me.materials else None); bpy.data.objects.remove(o)
    B={b.name:dict(h=np.array(b.head_local),t=np.array(b.tail_local),p=b.parent.name if b.parent else None) for b in arm.data.bones}
    return arm,B,P
def weld(p):
    """glTF splits verts at UV seams: join them again so normals and smoothing work"""
    key=np.round(p['co'],5); _,first,inv=np.unique(key,axis=0,return_index=True,return_inverse=True); inv=inv.ravel()
    p['vmap']=inv; F=[]; lu=[]; k=0
    for f in p['F']:
        g=[inv[i] for i in f]; u=p['uv'][k:k+len(f)]; k+=len(f)
        if len(set(g))==len(g): F.append(tuple(g)); lu.append(u)
    p['co']=p['co'][first]; p['w']=p['w'][first]; p['F']=F; p['uv']=np.concatenate(lu); return p
def islands(p):
    n=len(p['co']); par=np.arange(n)
    def fd(a):
        while par[a]!=a: par[a]=par[par[a]]; a=par[a]
        return a
    for f in p['F']:
        r=fd(f[0])
        for i in f[1:]: par[fd(i)]=r; 
        r=fd(f[0])
    lab=np.array([fd(i) for i in range(n)]); _,lab=np.unique(lab,return_inverse=True); return lab
def pick(p,keep):
    """keep only the verts in the mask"""
    idx=np.cumsum(keep)-1; q=dict(p); q['co']=p['co'][keep]; q['w']=p['w'][keep]; F=[];U=[];k=0
    for f in p['F']:
        if all(keep[i] for i in f): F.append(tuple(int(idx[i]) for i in f)); U.append(p['uv'][k:k+len(f)])
        k+=len(f)
    q['F']=F; q['uv']=np.concatenate(U) if U else np.zeros((0,2)); return q
# ---------------- pose
def pose(B,cfg):
    """returns bone -> 4x4 change, from two hand targets"""
    D={b:np.eye(4) for b in B}
    def child(b,root): 
        while b: 
            if b==root: return True
            b=B[b]['p']
        return False
    def turn(root,R,piv,shift=np.zeros(3)):
        M=np.eye(4); M[:3,:3]=R; M[:3,3]=piv-R@piv+shift
        for b in D:
            if child(b,root): D[b]=M@D[b]
    at=lambda b,e='h':(D[b]@np.append(B[b][e],1))[:3]
    for s in 'lr':
        c=cfg[s]
        if 'clav' in c: turn('clavicle_'+s,rot(c['clav'][0],math.radians(c['clav'][1])),at('clavicle_'+s))
        S=at('upperarm_'+s); W=np.array(c['wrist'],float); a=np.linalg.norm(B['lowerarm_'+s]['h']-B['upperarm_'+s]['h']); b=np.linalg.norm(B['hand_'+s]['h']-B['lowerarm_'+s]['h'])
        d=W-S; L=np.linalg.norm(d); k=min(1.0,(a+b)*.995/L)
        if k<1: print('  arm',s,'short by',round(L-(a+b),3))
        L=L*k; W=S+d*k; u=norm(d); pole=np.array(c['pole'],float); pole=norm(pole-u*(pole@u)); ca=(a*a+L*L-b*b)/(2*a*L); E=S+u*a*ca+pole*a*math.sqrt(max(0,1-ca*ca))
        turn('upperarm_'+s,rot_between(at('lowerarm_'+s)-S,E-S),S); turn('lowerarm_'+s,rot_between(at('hand_'+s)-at('lowerarm_'+s),W-E),E)
        # hand frame: x along the fingers, z out of the back of the hand
        H=at('hand_'+s); m=at('middle_01_'+s)-H; ix=at('index_01_'+s)-at('pinky_01_'+s); X=norm(m); Z=norm(np.cross(ix,m)*(1 if s=='l' else -1)); Y=np.cross(Z,X)
        X2=norm(c['fingers']); Z2=np.array(c['back'],float); Z2=norm(Z2-X2*(Z2@X2)); Y2=np.cross(Z2,X2)
        turn('hand_'+s,np.stack([X2,Y2,Z2],1)@np.stack([X,Y,Z],1).T,H)
        for name,angs in c.get('curl',{}).items():
            for i,an in enumerate(angs):
                j=f'{name}_0{i+1}_{s}'; ax=np.cross(X2,Z2) if name!='thumb' else np.array(c.get('thumbax',np.cross(X2,Z2)))
                turn(j,rot(ax,math.radians(-an)),at(j))
        for name,an in c.get('spread',{}).items(): j=f'{name}_01_{s}'; turn(j,rot(Z2,math.radians(an)),at(j))
    return D
def skin(p,D):
    M=np.stack([D[n] for n in p['names']]); w=p['w']/np.maximum(p['w'].sum(1,keepdims=True),1e-9); X=np.c_[p['co'],np.ones(len(p['co']))]
    p['co']=np.einsum('vb,bij,vj->vi',w,M,X)[:,:3]; return p
POSE=dict(
  r=dict(wrist=(-.192,-.340,1.058),pole=(-.75,.35,-.55),fingers=(.95,-.26,-.14),back=(.05,-.25,1),curl=dict(index=(0,8,4),middle=(10,16,10),ring=(14,20,12),pinky=(16,22,14),thumb=(0,0,0)),clav=((0,1,0),0)),
  l=dict(wrist=(.198,-.285,1.082),pole=(.80,.30,-.50),fingers=(-.12,-.95,-.42),back=(.15,-.25,1),curl=dict(index=(6,22,16),middle=(8,24,16),ring=(10,26,18),pinky=(12,28,20),thumb=(0,0,0)),clav=((0,1,0),0)))
# ---------------- blender objects
def mk(name,p,m,flat=False,custom=None):
    me=bpy.data.meshes.new(name); me.from_pydata([tuple(map(float,v)) for v in p['co']],[],p['F'])
    if len(p.get('uv',()))==len(me.loops): l=me.uv_layers.new(name='UVMap'); l.data.foreach_set('uv',np.asarray(p['uv'],float).ravel())
    if m is not None: me.materials.append(m)
    me.polygons.foreach_set('use_smooth',[not flat]*len(me.polygons))
    ob=bpy.data.objects.new(name,me); bpy.context.scene.collection.objects.link(ob)
    if custom is not None: me.normals_split_custom_set([tuple(map(float,n)) for n in custom])
    return ob
if __name__=='__main__':
    arm,B,P=load(); P={k:weld(v) for k,v in P.items()}
    D=pose(B,POSE)
    for k in P: skin(P[k],D)
    body=P['Marsh_Body']; suit=P['Marsh_Body.toigo_female_double-breasted_suit']
    mk('body',body,body['mat']); 
    lab=islands(suit); keep=np.array([not (suit['co'][lab==i][:,2].min()<.5) for i in range(lab.max()+1)])[lab]; mk('suit',pick(suit,keep),suit['mat'])
    mk('eyes',P['Marsh_Body.low-poly'],P['Marsh_Body.low-poly']['mat'])
    from lib import mat,box
    dm=mat('desk',color='#3A4650',rough=.7); fm=mat('folder',color='#D8D6CC',rough=.8)
    box('desk',(3,.67,.06),(-.8,-.448,.978),dm,0)
    c=[t3.on_z(t3.crop(q),1.02) for q in ((830,1700),(1280,1610),(870,1445),(560,1490))]; print(np.round(c,3)); 
    from mview import setup
    setup(res=(1344,756),crop=(370,200,720,650),samples=10,out='/tmp/m1.png'); print('T',round(time.time()-T0,1))
    from PIL import Image
    a=Image.open('/mnt/project-files/redactors-alibi/targets/target-3-marsh-interrogation.jpg').convert('RGB').crop((370,200,720,650)).resize((700,900)); b=Image.open('/tmp/m1.png').convert('RGB').resize((700,900)); w=Image.new('RGB',(1400,900)); w.paste(a,(0,0)); w.paste(b,(700,0)); w.save('/tmp/m1c.png')
