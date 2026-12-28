"""Blender: arm joints where the arms of a sitting person really are, and how much each joint holds of the jacket, cuffs and hands. in: people as points (npz), out: weights (npz)"""
import bpy,sys,json,numpy as np
from mathutils import Vector
src,out=sys.argv[-2:]; D=np.load(src,allow_pickle=True); J=json.loads(str(D['joints'])); bpy.ops.wm.read_factory_settings(use_empty=True)
arm=bpy.data.armatures.new('a'); ob=bpy.data.objects.new('a',arm); bpy.context.collection.objects.link(ob); bpy.context.view_layer.objects.active=ob; bpy.ops.object.mode_set(mode='EDIT')
to=lambda p:Vector((p[0],-p[2],p[1]))
for n,(a,b) in J.items(): e=arm.edit_bones.new(n); e.head=to(a); e.tail=to(b); e.use_deform=True
bpy.ops.object.mode_set(mode='OBJECT'); R={}
for m in str(D['names']).split(','):
    V=D[m+'_v']; T=D[m+'_t']; u,ix=np.unique(V.round(5),axis=0,return_inverse=True); ix=ix.reshape(-1); F=ix[T]; F=F[(F[:,0]!=F[:,1])&(F[:,1]!=F[:,2])&(F[:,0]!=F[:,2])]
    me=bpy.data.meshes.new(m); me.from_pydata([to(p) for p in u],[],F.tolist()); me.update(); o=bpy.data.objects.new(m,me); bpy.context.collection.objects.link(o)
    bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); ob.select_set(True); bpy.context.view_layer.objects.active=ob; bpy.ops.object.parent_set(type='ARMATURE_AUTO')
    W=np.zeros((len(u),len(J))); names=list(J)
    for v in me.vertices:
        for g in v.groups:
            n=o.vertex_groups[g.group].name
            if n in names: W[v.index,names.index(n)]=g.weight
    print(m,'points',len(u),'without weight',int((W.sum(1)<1e-4).sum())); R[m]=W; R[m+'_ix']=ix; R[m+'_u']=u
np.savez(out,bones=','.join(J),**R)
