"""Reyes: the game's own character, posed with both hands resting on the desk (same seat, same pose idea). Gives posed meshes and bones."""
from pv import *; import marsh as M
M.SRC='/home/claude/redactors-alibi/assets/characters/char_reyes_1968.glb'
def load():
    bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=M.SRC); bpy.data.objects.remove(bpy.data.objects['Icosphere']); arm=bpy.data.objects['ReyesArmature']; P={}
    for o in list(bpy.data.objects):
        if o.type!='MESH': continue
        me=o.data; n=len(me.vertices); W=np.array(o.matrix_world); co=np.array([v.co for v in me.vertices])@W[:3,:3].T+W[:3,3]; names=[g.name for g in o.vertex_groups]; w=np.zeros((n,max(1,len(names))))
        for v in me.vertices:
            for g in v.groups: w[v.index,g.group]=g.weight
        F=[tuple(p.vertices) for p in me.polygons]; uv=np.empty(len(me.loops)*2); me.uv_layers and me.uv_layers[0].data.foreach_get('uv',uv); P[o.name.replace('Reyes_Body.','')]=dict(co=co,w=w,names=names,F=F,uv=uv.reshape(-1,2),mat=None); bpy.data.objects.remove(o)
    B={b.name:dict(h=np.array(b.head_local),t=np.array(b.tail_local),p=b.parent.name if b.parent else None) for b in arm.data.bones}; return arm,B,P
def oldpose(B):
    """the arm pose the game used until now"""
    pass
DZ=1.10  # desk top in Reyes's own measure
POSE=dict(
  r=dict(wrist=(-.185,-.330,DZ+.028),pole=(-.42,.30,-.86),fingers=(.62,-.78,.0),back=(-.10,-.02,1),curl=dict(index=(-20.8,-16.0,-12.0),middle=(-27.2,-18.0,-12.0),ring=(-29.0,-18.0,-12.0),pinky=(-38.9,-16.0,-12.0),thumb=(-31.1,-6.0,-6.0)),spread=dict(index=5,pinky=-7),clav=((0,1,0),0)),
  l=dict(wrist=(.190,-.330,DZ+.028),pole=(.42,.30,-.86),fingers=(-.80,-.60,.0),back=(.10,-.02,1),curl=dict(index=(-21.3,-16.0,-12.0),middle=(-27.2,-18.0,-12.0),ring=(-28.7,-18.0,-12.0),pinky=(-38.0,-16.0,-12.0),thumb=(-31.7,-6.0,-6.0)),spread=dict(index=-5,pinky=7),clav=((0,1,0),0)))
def posed():
    arm,B,P=load(); P={k:M.weld(v) for k,v in P.items()}; D=M.pose(B,POSE)
    for k in P: 
        if k!='Reyes_CrimsonTieClip' or P[k]['names']: M.skin(P[k],D)
    return arm,B,P,D
