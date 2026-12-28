"""lets the clothes fall over the moving body, so that the folds are real. sim.py <pose> <out.npz>"""
import sys,time; from garment import *; from mathutils import Matrix,Quaternion
C=np.array([[1,0,0,0],[0,0,-1,0],[0,1,0,0],[0,0,0,1.]])
def armature(R,P,n):
    a=bpy.data.armatures.new('a'); o=bpy.data.objects.new('a',a); sc=bpy.context.scene; sc.collection.objects.link(o); bpy.context.view_layer.objects.active=o; bpy.ops.object.mode_set(mode='EDIT')
    for b in BODY:
        M=C@R[b]; e=a.edit_bones.new(b); e.head=M[:3,3]; e.tail=M[:3,3]+M[:3,1]*.1; e.align_roll(M[:3,2])
    bpy.ops.object.mode_set(mode='POSE')
    for b in BODY:
        pb=o.pose.bones[b]; pb.rotation_mode='QUATERNION'; A=Matrix((C@R[b]).tolist()); B=Matrix((C@P[b]).tolist()); qa,qb=A.to_quaternion(),B.to_quaternion()
        if qa.dot(qb)<0: qb.negate()
        for f in range(0,n+1,2):
            t=f/n; t=t*t*(3-2*t); M=Matrix.Translation(A.translation.lerp(B.translation,t))@qa.slerp(qb,t).to_matrix().to_4x4()
            L=Matrix((C@R[b]).tolist()).inverted()@M; pb.location=L.to_translation(); q=L.to_quaternion(); pb.rotation_quaternion=q; pb.keyframe_insert('location',frame=1+f); pb.keyframe_insert('rotation_quaternion',frame=1+f)
    bpy.ops.object.mode_set(mode='OBJECT'); return o
def skinned(name,V,F,W,arm):
    o=look.mesh(name,Bl(V),F)
    for j,b in enumerate(BODY):
        g=o.vertex_groups.new(name=b)
        for i in np.nonzero(W[:,j]>1e-4)[0]: g.add([int(i)],float(W[i,j]),'REPLACE')
    m=o.modifiers.new('arm','ARMATURE'); m.object=arm; return o
def cloth(o,pin,**k):
    g=o.vertex_groups.new(name='pin')
    for i in np.nonzero(pin>1e-3)[0]: g.add([int(i)],float(pin[i]),'REPLACE')
    c=o.modifiers.new('c','CLOTH'); s=c.settings; s.vertex_group_mass='pin'; s.pin_stiffness=k.get('hold',1.); s.quality=k.get('q',7); s.mass=.25; s.air_damping=3
    s.bending_model='ANGULAR'; s.tension_stiffness=s.compression_stiffness=k.get('stiff',25); s.shear_stiffness=k.get('shear',8); s.bending_stiffness=k.get('bend',1.2); s.tension_damping=s.compression_damping=s.shear_damping=8; s.bending_damping=.8; s.shrink_min=k.get('shrink',-.03)
    c.collision_settings.distance_min=k.get('gap',.0025); c.collision_settings.collision_quality=4; c.collision_settings.use_self_collision=k.get('self',False); c.collision_settings.self_distance_min=.002; return c
def solid(o,thick=.004):
    o.modifiers.new('col','COLLISION'); o.collision.thickness_outer=thick; o.collision.thickness_inner=.05; o.collision.cloth_friction=8
def read(o):
    e=o.evaluated_get(bpy.context.evaluated_depsgraph_get()); m=e.to_mesh(); v=np.empty(len(m.vertices)*3,np.float32); m.vertices.foreach_get('co',v); e.to_mesh_clear(); v=v.reshape(-1,3); return np.stack([v[:,0],v[:,2],-v[:,1]],1).astype(float)
def run(objs,n):
    s=bpy.context.scene; s.frame_start=1; s.frame_end=n
    for o in objs:
        for m in o.modifiers:
            if m.type=='CLOTH': m.point_cache.frame_start=1; m.point_cache.frame_end=n
    t=time.time()
    for f in range(1,n+1): s.frame_set(f)
    print('sim',round(time.time()-t,1),'s')
def go(pose,piece,out,N=64,END=80):
    look.clear(); p=Person(**FENCER); s=Suit(p); P=poses()[pose]; A=armature(s.R,P,N); V1,F1,W1=subdiv(p.V,p.faces('helper-tights'),p.W,1); solid(skinned('body',V1,F1,W1,A)); ix=BODY.index
    if piece=='breeches':
        V,F,X=s.breeches; W,low,kn=X; pin=np.maximum(np.maximum(sm(.028,.012,low[:,0]),sm(1.0,1.03,V[:,1])),.10); kw=dict(shrink=-.025)
    else:
        V,F,X=s.jacket; W,h,a=X; iw=h[:,0]; fore=W[:,[ix('lowerarm_r'),ix('lowerarm_l')]].sum(1)>.6; pin=np.maximum(sm(.012,.0,iw)*np.where(fore|(V[:,1]>1.4),1.,.55),.10); kw=dict(shrink=-.025)
    o=skinned(piece,V,F,W,A); cloth(o,pin,q=7,**kw); run([o],END); np.save(out,read(o))
if __name__=='__main__': import look; go(sys.argv[1],sys.argv[2],f'/tmp/sim_{sys.argv[1]}_{sys.argv[2]}.npy')
