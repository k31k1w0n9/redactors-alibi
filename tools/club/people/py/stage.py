"""the still picture of the game, only the shapes, drawn with Cycles: the same camera, the same poses"""
import json,look,bpy,math; from garment import *; from mathutils import Matrix
def load(path='/tmp/sc/scene.json'):
    d=json.load(open(path)); m=lambda a:(lambda M:M)(np.vstack([np.array(a).reshape(4,3).T,[0,0,0,1]])); W=np.linalg.inv(m(d['world'])); o=dict(cam=W@m(d['cam']),fov=d['fov'])
    for w in ('hale','sterling'): o[w]=dict(at=W@m(d[w]['at']),P={k:m(v) for k,v in d[w]['bones'].items()},blade=np.array(d[w]['blade']))
    return o
C=np.array([[1,0,0,0],[0,0,-1,0],[0,1,0,0],[0,0,0,1.]])      # game to blender
def turn_cam(turn,beside=2.44,high=1.25,down=2.,look_x=0.):
    """a camera beside the strip. turn: degrees between the view and the strip"""
    t=math.radians(turn); f=np.array([math.cos(t),0,-math.sin(t)]); pos=np.array([look_x,high,0])-f*(beside/math.sin(t)); pos[2]=beside; pos[1]=high; d=math.radians(down); f2=f*math.cos(d)-np.array([0,1,0])*math.sin(d); r=np.cross(f2,(0,1,0)); r/=np.linalg.norm(r); u=np.cross(r,f2); M=np.eye(4); M[:3,0],M[:3,1],M[:3,2],M[:3,3]=r,u,-f2,pos; return M
def camera(M,fov,name='c'):
    c=bpy.data.cameras.new(name); o=bpy.data.objects.new(name,c); bpy.context.scene.collection.objects.link(o); c.sensor_fit='VERTICAL'; c.angle=math.radians(fov); o.matrix_world=Matrix((C@M).tolist()); return o
def shoot(o,out,size=(1344,756),samples=16):
    s=bpy.context.scene; s.render.engine='CYCLES'; s.cycles.samples=samples; s.cycles.use_denoising=True; s.cycles.max_bounces=4; s.render.resolution_x,s.render.resolution_y=size; s.view_settings.view_transform='Standard'; s.camera=o; s.render.filepath=out; bpy.ops.render.render(write_still=True)
def hall():
    m=lambda n,V,F,c:look.mesh(n,Bl(np.array(V,float)),F,c,False); q=[(0,1,2,3)]
    m('floor',[[-9,-.03,-2.45],[9,-.03,-2.45],[9,-.03,3.35],[-9,-.03,3.35]],q,(.10,.06,.045)); m('strip',[[-7,0,-.75],[7,0,-.75],[7,0,.75],[-7,0,.75]],q,(.12,.17,.24)); m('wall',[[-9,0,-2.45],[9,0,-2.45],[9,1.3,-2.45],[-9,1.3,-2.45]],q,(.06,.04,.035)); m('wall2',[[-9,1.3,-2.45],[9,1.3,-2.45],[9,4.6,-2.45],[-9,4.6,-2.45]],q,(.08,.15,.24)); m('end',[[8.7,0,-2.45],[8.7,0,3.35],[8.7,1.3,3.35],[8.7,1.3,-2.45]],q,(.06,.04,.035)); m('end2',[[8.7,1.3,-2.45],[8.7,1.3,3.35],[8.7,4.6,3.35],[8.7,4.6,-2.45]],q,(.07,.13,.22))
def studio():
    """a big soft window light from the left and behind, a soft one from above, blue air"""
    s=bpy.context.scene; w=bpy.data.worlds.new('w'); s.world=w; w.use_nodes=True; bg=next(n for n in w.node_tree.nodes if n.type=='BACKGROUND'); bg.inputs[0].default_value=(.16,.24,.36,1); bg.inputs[1].default_value=1.
    def sun(to,e,c,a):
        l=bpy.data.lights.new('s','SUN'); l.energy=e; l.color=c; l.angle=math.radians(a); o=bpy.data.objects.new('s',l); v=Vector((to[0],-to[2],to[1])); o.rotation_euler=v.to_track_quat('-Z','Y').to_euler(); s.collection.objects.link(o)
    from mathutils import Vector
    sun((.35,-.9,-.30),1.5,(1,.95,.88),50); sun((.75,-.45,.55),1.1,(.6,.8,1),25)
