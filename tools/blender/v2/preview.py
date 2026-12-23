"""BLENDER RENDER of one model for checking its shape. usage: preview.py <model> [az] [el] [out]"""
import sys,time; sys.path.insert(0,'/home/user/work/src'); T0=time.time()
from lib import *; import models as mo, shade_tex
name=sys.argv[1]; az=float(sys.argv[2]) if len(sys.argv)>2 else 25; el=float(sys.argv[3]) if len(sys.argv)>3 else 14; out=sys.argv[4] if len(sys.argv)>4 else f'out/prev_{name}.png'
reset(); m=mo.M(); go,gi=shade_tex.glow()
m['shade']=mat('RedShadeGlass',color='#A80F12',rough=.22,emis_tex=go,estr=.75,coat=.5); m['shadein']=mat('RedShadeInside',color='#D9564A',rough=.5,emis_tex=gi,estr=1.0)
m['glass']=mat('FlutedGlass',color='#A9C3D2',rough=.16,transmission=1.0,ior=1.45)
r=getattr(mo,name)(m); obs=[r] if not isinstance(r,tuple) else [r[0],*r[1]]
print(name,'tris',sum(tris(o) for o in obs),'dims',[tuple(round(x,3) for x in o.dimensions) for o in obs][:2])
co=np.concatenate([np.array([v.co[:] for v in o.data.vertices]) for o in obs]); lo,hi=co.min(0),co.max(0); c=(lo+hi)/2
if name=='pendant': hi[2]=.24; c=(lo+hi)/2
R=np.linalg.norm(hi-lo)/2; s=bpy.context.scene
cam=bpy.data.cameras.new('c'); cam.lens=70; ob=bpy.data.objects.new('c',cam); s.collection.objects.link(ob); s.camera=ob
a,e=math.radians(az),math.radians(el); d=Vector((math.sin(a)*math.cos(e),-math.cos(a)*math.cos(e),math.sin(e))); ob.location=Vector(c)+d*R*4.6; ob.rotation_euler=(-d).to_track_quat('-Z','Y').to_euler()
def area(loc,sz,pw,col): 
    l=bpy.data.lights.new('a','AREA'); l.size=sz*R; l.energy=pw*R*R; l.color=col; q=bpy.data.objects.new('a',l); s.collection.objects.link(q); q.location=Vector(c)+Vector(loc)*R; q.rotation_euler=(Vector(c)-q.location).to_track_quat('-Z','Y').to_euler()
area((-2.5,-2.5,3),2,95,(1,1,1)); area((3,-1.5,1),2,30,(.75,.87,1)); area((0,3,2.5),2,60,(.8,.9,1))
w=bpy.data.worlds.new('w'); s.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(.14,.19,.24,1); w.node_tree.nodes['Background'].inputs[1].default_value=.7
s.render.engine='CYCLES'; s.cycles.device='CPU'; s.cycles.samples=24; s.cycles.use_denoising=True; s.cycles.max_bounces=6; s.render.threads_mode='FIXED'; s.render.threads=2
s.render.resolution_x,s.render.resolution_y=640,560; s.view_settings.view_transform='AgX'; s.render.filepath=os.path.abspath(out); bpy.ops.render.render(write_still=True); print(name,'took',round(time.time()-T0,1))
