"""quick pictures of meshes with Cycles. look.shot(objs, cams, out)"""
import bpy, os, numpy as np, math
from mathutils import Vector
def clear():
    bpy.ops.wm.read_factory_settings(use_empty=True)
def mesh(name, V, F, colour=(.8,.8,.8), smooth=True, rough=.8, mat=None):
    m=bpy.data.meshes.new(name); m.from_pydata([tuple(map(float,v)) for v in V],[],[tuple(int(i) for i in f) for f in F]); m.update()
    if smooth: m.polygons.foreach_set('use_smooth',[True]*len(m.polygons))
    o=bpy.data.objects.new(name,m); bpy.context.scene.collection.objects.link(o)
    o.data.materials.append(mat or paint(name,colour,rough)); return o
def paint(name,colour,rough=.8,metal=0.):
    a=bpy.data.materials.new(name); a.use_nodes=True; b=next(n for n in a.node_tree.nodes if n.type=='BSDF_PRINCIPLED'); b.inputs['Base Color'].default_value=(*colour[:3],1); b.inputs['Roughness'].default_value=rough; b.inputs['Metallic'].default_value=metal; return a
def light(kind='studio'):
    s=bpy.context.scene; w=bpy.data.worlds.new('w'); s.world=w; w.use_nodes=True; bg=next(n for n in w.node_tree.nodes if n.type=='BACKGROUND'); bg.inputs[0].default_value=(.10,.16,.26,1); bg.inputs[1].default_value=1.0
    def sun(rot,e,c,a=6):
        l=bpy.data.lights.new('s','SUN'); l.energy=e; l.color=c; l.angle=math.radians(a); o=bpy.data.objects.new('s',l); o.rotation_euler=[math.radians(q) for q in rot]; s.collection.objects.link(o)
    sun((50,0,-50),2.6,(.80,.90,1)); sun((60,0,130),.7,(.7,.85,1),30); sun((20,0,30),.6,(1,.95,.9),40)
def shot(cams,out,size=(500,800),samples=24):
    """cams: list of (from, to, lens or ortho size<0)"""
    from PIL import Image
    s=bpy.context.scene; s.render.engine='CYCLES'; s.cycles.samples=samples; s.cycles.use_denoising=True; s.cycles.max_bounces=4; s.render.resolution_x,s.render.resolution_y=size; s.render.threads_mode='AUTO'
    s.view_settings.view_transform='AgX' if False else 'Standard'
    ims=[]
    for i,(a,b,l) in enumerate(cams):
        c=bpy.data.cameras.new('c'); o=bpy.data.objects.new('c',c); s.collection.objects.link(o); o.location=a; o.rotation_euler=(Vector(b)-Vector(a)).to_track_quat('-Z','Y').to_euler()
        if l<0: c.type='ORTHO'; c.ortho_scale=-l
        else: c.lens=l
        s.camera=o; s.render.filepath=f'/tmp/_sh{os.getpid()}_{i}.png'; bpy.ops.render.render(write_still=True); ims.append(Image.open(f'/tmp/_sh{os.getpid()}_{i}.png').convert('RGB'))
    W=Image.new('RGB',(sum(i.width for i in ims),size[1])); x=0
    for i in ims: W.paste(i,(x,0)); x+=i.width
    W.save(out,quality=92)
