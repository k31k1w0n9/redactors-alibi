"""the clothes fall over the moving body with Blender's cloth. bcloth.py <pose> : first the breeches, then the jacket over them"""
import sys,os,struct,time,bpy; from garment import *; from bodymap import *
PAR={'spine_01':'pelvis','spine_02':'spine_01','spine_03':'spine_02','neck_01':'spine_03','head':'neck_01'}
for q in ('_r','_l'): PAR.update({'clavicle'+q:'spine_03','upperarm'+q:'clavicle'+q,'lowerarm'+q:'upperarm'+q,'hand'+q:'lowerarm'+q,'thigh'+q:'pelvis','calf'+q:'thigh'+q,'foot'+q:'calf'+q})
def between(R,P,t):
    """the body on its way from the quiet pose to the pose: all joints stay together"""
    from scipy.spatial.transform import Rotation as Ro,Slerp
    def mix(A,B):
        M=np.eye(4); r=Ro.from_matrix(np.stack([A[:3,:3],B[:3,:3]])); M[:3,:3]=Slerp([0,1],r)([t]).as_matrix()[0]; M[:3,3]=A[:3,3]*(1-t)+B[:3,3]*t; return M
    O={'pelvis':mix(R['pelvis'],P['pelvis'])}
    for b in BODY:
        if b in PAR: O[b]=O[PAR[b]]@mix(np.linalg.inv(R[PAR[b]])@R[b],np.linalg.inv(P[PAR[b]])@P[b])
    return O
def pc2(path,frames):
    f=np.asarray(frames,np.float32); open(path,'wb').write(b'POINTCACHE2\0'+struct.pack('<iiffi',1,f.shape[1],1.,1.,f.shape[0])+f.tobytes())
def obj(name,V,F,cache):
    m=bpy.data.meshes.new(name); m.from_pydata([tuple(map(float,v)) for v in V],[],[tuple(int(i) for i in f) for f in F]); m.update(); o=bpy.data.objects.new(name,m); bpy.context.scene.collection.objects.link(o)
    c=o.modifiers.new('c','MESH_CACHE'); c.cache_format='PC2'; c.filepath=cache; c.frame_start=1; c.interpolation='LINEAR'; return o
def soft(B,F,P):
    y=np.zeros(len(B))
    for b,r in (('thigh_r',.13),('thigh_l',.13),('calf_r',.08),('calf_l',.08),('upperarm_r',.10),('upperarm_l',.10),('lowerarm_r',.07),('lowerarm_l',.07)): y=np.maximum(y,sm(r,r*.45,np.linalg.norm(B-P[b][:3,3],axis=1)))
    return smooth(B,F,4,.6,fix=1-y)
def run(name,V,F,W,pin,cols,R,P,move_n=36,rest_n=20,still=None,**k):
    """cols: list of (V,F,W) in the quiet pose, or (frames,F) already moved. gives the last frame"""
    look_clear(); s=bpy.context.scene; n=move_n+rest_n; s.frame_start=1; s.frame_end=n; s.gravity=(0,0,-9.8); s.render.fps=30; T=[]
    for i in range(n): t=min(1.,i/move_n); T.append(between(R,P,t*t*(3-2*t)))
    path=f'/tmp/bc_{name}_'; G=[soft(move(V,W,R,t),F,t) for t in T]; pc2(path+'g.pc2',[Bl(g) for g in G]); o=obj('g',Bl(V),F,path+'g.pc2'); frames=[]
    for i,c in enumerate(cols):
        if len(c)==3: fr=[soft(move(c[0],c[2],R,t),c[1],t) for t in T]; f=c[1]
        else: fr,f=c
        pc2(path+f'c{i}.pc2',[Bl(g) for g in fr]); q=obj('c%d'%i,Bl(fr[0]),f,path+f'c{i}.pc2'); q.modifiers.new('hit','COLLISION'); q.collision.thickness_outer=k.get('gap',.003); q.collision.thickness_inner=.02; q.collision.cloth_friction=k.get('friction',8); q.collision.use_culling=True; q.collision.damping=.6
    g=o.vertex_groups.new(name='pin')
    for i,x in enumerate(pin):
        if x>0: g.add([i],float(x),'REPLACE')
    c=o.modifiers.new('cloth','CLOTH'); a=c.settings; a.quality=k.get('quality',7); a.mass=k.get('mass',.35); a.air_damping=k.get('air',3.); a.bending_model='ANGULAR'; a.tension_stiffness=a.compression_stiffness=k.get('stiff',60.); a.shear_stiffness=k.get('shear',30.); a.bending_stiffness=k.get('bend',12.); a.tension_damping=a.compression_damping=a.shear_damping=15.; a.bending_damping=2.; a.vertex_group_mass='pin'; a.pin_stiffness=1.; a.shrink_min=k.get('shrink',0.); a.effector_weights.gravity=k.get('gravity',.35)
    b=c.collision_settings; b.use_collision=True; b.distance_min=k.get('gap',.003); b.collision_quality=3; b.use_self_collision=k.get('own',True); b.self_distance_min=.003; b.self_friction=5
    c.point_cache.frame_start=1; c.point_cache.frame_end=n; t0=time.time(); out=[]
    for f in range(1,n+1):
        s.frame_set(f); e=o.evaluated_get(bpy.context.evaluated_depsgraph_get()); m=e.to_mesh(); v=np.empty(len(m.vertices)*3,np.float32); m.vertices.foreach_get('co',v); e.to_mesh_clear(); v=v.reshape(-1,3); frames.append(np.stack([v[:,0],v[:,2],-v[:,1]],1).astype(float))
    print(name,'seconds',round(time.time()-t0,1),'points',len(V),flush=True); return frames,G
def fall(name,V,F,W,pin,cols,R,P,steps=40,start=None,cut=None,**k):
    """the cloth starts in the pose, bent with the bones, but it knows its size from the quiet pose. cols: list of (V,F) in the pose"""
    look_clear(); s=bpy.context.scene; s.frame_start=1; s.frame_end=steps; s.gravity=(0,0,-9.8); s.render.fps=30; G=soft(move(V,W,R,P),F,P) if start is None else start
    m=bpy.data.meshes.new('g'); m.from_pydata([tuple(map(float,v)) for v in Bl(G)],[],[tuple(int(i) for i in f) for f in F]); m.update(); o=bpy.data.objects.new('g',m); s.collection.objects.link(o); o.shape_key_add(name='Basis'); r=o.shape_key_add(name='rest'); r.data.foreach_set('co',Bl(V if cut is None else cut).astype(np.float32).ravel()); r.value=0.
    for i,(cv,cf) in enumerate(cols):
        cm=bpy.data.meshes.new('c'); cm.from_pydata([tuple(map(float,v)) for v in Bl(cv)],[],[tuple(int(i) for i in f) for f in cf]); cm.update(); q=bpy.data.objects.new('c',cm); s.collection.objects.link(q); q.modifiers.new('hit','COLLISION'); q.collision.thickness_outer=k.get('gap',.003); q.collision.thickness_inner=.03; q.collision.cloth_friction=k.get('friction',5); q.collision.damping=.5; q.collision.use_culling=True
    g=o.vertex_groups.new(name='pin')
    for i,x in enumerate(pin):
        if x>0: g.add([i],float(x),'REPLACE')
    c=o.modifiers.new('cloth','CLOTH'); a=c.settings; a.rest_shape_key=r; a.quality=k.get('quality',7); a.mass=k.get('mass',.35); a.air_damping=k.get('air',4.); a.bending_model='ANGULAR'; a.tension_stiffness=a.compression_stiffness=k.get('stiff',60.); a.shear_stiffness=k.get('shear',30.); a.bending_stiffness=k.get('bend',12.); a.tension_damping=a.compression_damping=a.shear_damping=15.; a.bending_damping=3.; a.vertex_group_mass='pin'; a.pin_stiffness=1.; a.shrink_min=k.get('shrink',0.); a.effector_weights.gravity=k.get('gravity',.35)
    b=c.collision_settings; b.use_collision=True; b.distance_min=k.get('gap',.003); b.collision_quality=3; b.use_self_collision=k.get('own',False); b.self_distance_min=.003
    c.point_cache.frame_start=1; c.point_cache.frame_end=steps; t0=time.time()
    for f in range(1,steps+1): s.frame_set(f)
    e=o.evaluated_get(bpy.context.evaluated_depsgraph_get()); m=e.to_mesh(); v=np.empty(len(m.vertices)*3,np.float32); m.vertices.foreach_get('co',v); e.to_mesh_clear(); v=v.reshape(-1,3); v=np.stack([v[:,0],v[:,2],-v[:,1]],1).astype(float); print(name,'seconds',round(time.time()-t0,1),'points',len(V),'moved',np.linalg.norm(v-G,axis=1).mean().round(4),flush=True); return v
def look_clear(): bpy.ops.wm.read_factory_settings(use_empty=True)
ix=BODY.index
def longer(s,V,W,arm=.065,leg=.050,body=.035):
    """the cut is a little longer than the body: this cloth makes the few folds at the elbow, the waist and the knee"""
    R=s.R; O=V.copy(); A=sum(W[:,ix(k+q)] for k in ('upperarm','lowerarm','hand') for q in ('_r','_l')); L=sum(W[:,ix(k+q)] for k in ('thigh','calf','foot') for q in ('_r','_l')); y0=s.p.J['spine_01'][1]
    for q,sg in (('_r',1),('_l',-1)):
        on=(V[:,0]*sg>0); f=R['upperarm'+q]; g=R['lowerarm'+q]; w=(A*on)[:,None]; t=np.maximum((V-f[:3,3])@norm(s.p.J['hand'+q]-f[:3,3]),0); O+=w*(t*arm)[:,None]*norm(s.p.J['hand'+q]-f[:3,3])
        f=R['thigh'+q]; w=(L*on*(1-A))[:,None]; t=np.maximum((V-f[:3,3])@f[:3,1],0); O+=w*(t*leg)[:,None]*f[:3,1]
    O[:,1]+=(1-A)*(1-L)*np.maximum(V[:,1]-y0,0)*body; O[:,1]+=A*(s.p.J['upperarm_r'][1]-y0)*body; return O
def dress(pose,p,s,Q,bend=(12.,24.),shrink=(.0,.010)):
    P=Q[pose]; R=s.R; V,F,X=s.breeches; W,low,kn,y=X; B=soft(move(s.skin,s.W,R,P),s.F,P)
    V2,F2,X2=s.jacket; W2,h,a,y2=X2; old=f'/tmp/raw_{WHO}_{pose}.npz'
    if os.environ.get('ONLYFINE'): q=np.load(old); b,j=q['b'],q['j']
    else:
        pin=np.maximum(sm(.022,.006,low[:,0]),sm(1.00,1.03,y[:,0])); b=fall(pose+'_breeches',V,F,W,pin,[(B,s.F)],R,P,cut=longer(s,V,W),bend=bend[0],shrink=shrink[0])
        iw=h[:,0]; fore=W2[:,[ix('lowerarm_r'),ix('lowerarm_l')]].sum(1)>.6; neck=(y2[:,0]>1.44)&~fore
        pin=np.where(fore|neck,sm(.022,.006,iw),sm(.012,.0,iw)*.4); j=fall(pose+'_jacket',V2,F2,W2,pin,[(B,s.F),(b,F)],R,P,cut=longer(s,V2,W2),bend=bend[1],shrink=shrink[1])
    if os.environ.get('FINE','1')=='0': np.savez(f'/tmp/raw_{WHO}_{pose}.npz',b=b,j=j,B=B); return b,j
    # second time, with four times as many points and a cloth that is thin and limp: now it makes its own sharp small folds where the body bends
    N=dict(stiff=float(os.environ.get('STIFF',40)),shear=float(os.environ.get('SHEAR',12)),bend=float(os.environ.get('BEND',8.)),mass=.25,air=2.,gravity=float(os.environ.get('GRAV',1.)),steps=int(os.environ.get('STEPS',26)),quality=8,own=True,gap=.0022,friction=12); long_=[float(q) for q in os.environ.get('LONG','.050,.042,-.015').split(',')]
    Sb,Fb=loop(F,len(V)); Sj,Fj=loop(F2,len(V2)); Vb,Vj,Wb,Wj=Sb@V,Sj@V2,Sb@W,Sj@W2; lb,yb=(Sb@low)[:,0],(Sb@y)[:,0]
    pin=np.maximum(sm(.018,.006,lb),sm(1.00,1.03,yb)); bf=fall(pose+'_breeches_fine',Vb,Fb,Wb,pin,[(B,s.F)],R,P,start=Sb@b,cut=longer(s,Vb,Wb,*long_),**N)
    iw=(Sj@h)[:,0]; fore=Wj[:,[ix('lowerarm_r'),ix('lowerarm_l')]].sum(1)>.6; neck=((Sj@y2)[:,0]>1.44)&~fore; pin=np.where(neck,sm(.022,.006,iw),np.where(fore,sm(.006,.0,iw)*.5,sm(.010,.0,iw)*.4)); jf=fall(pose+'_jacket_fine',Vj,Fj,Wj,pin,[(B,s.F),(bf,Fb)],R,P,start=Sj@j,cut=longer(s,Vj,Wj,*long_),**N)
    np.savez(os.environ.get('OUT',old),b=b,j=j,B=B,bf=bf,jf=jf,Fb=Fb,Fj=Fj); return bf,jf
if __name__=='__main__':
    p=Person(**FENCER); s=Suit(p); print('jacket',len(s.jacket[0]),'breeches',len(s.breeches[0]),'socks',len(s.socks[0]))
    for k in sys.argv[1:]: dress(k,p,s,poses())
