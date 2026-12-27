"""clay.py out.jpg name=file.npz ... : heads as plain grey clay, front, half side, side. npz: V (x=his right,y up,-z=face, head joint at 0), F"""
import sys; sys.path.insert(0,'/root/work/mh/src'); import numpy as np, look, bpy, math
from PIL import Image,ImageDraw
def light():
    s=bpy.context.scene; w=bpy.data.worlds.new('w'); s.world=w; w.use_nodes=True; bg=next(n for n in w.node_tree.nodes if n.type=='BACKGROUND'); bg.inputs[0].default_value=(.35,.40,.48,1); bg.inputs[1].default_value=.55
    def sun(d,e,c,a): l=bpy.data.lights.new('s','SUN'); l.energy=e; l.color=c; l.angle=math.radians(a); o=bpy.data.objects.new('s',l); from mathutils import Vector; o.rotation_euler=Vector(d).to_track_quat('-Z','Y').to_euler(); s.collection.objects.link(o)
    sun((-.75,-1.0,-.95),3.2,(1,.96,.90),4); sun((1,-.6,.1),.35,(.7,.82,1),40)
Z=lambda v:np.stack([v[:,0],-v[:,2],v[:,1]],1)
# from the front the viewer stands at +y in blender (the face looks to -z = +y)
def cams(cy=.018,s=.30): 
    R=[]
    for deg in (0,42,90): a=math.radians(deg); R.append(((2*math.sin(a),2*math.cos(a),cy),(0,0,cy),-s))
    return R
def draw(items,out,size=(420,480),samples=12,col=(.62,.56,.52),cy=.018,s=.30):
    rows=[]
    for name,V,F in items:
        look.clear(); light(); o=look.mesh('h',Z(V),F,col); look.shot(cams(cy,s),'/tmp/_cl.png',size,samples); im=Image.open('/tmp/_cl.png').convert('RGB'); ImageDraw.Draw(im).text((8,8),name,fill=(255,230,120)); rows.append(im)
    W=Image.new('RGB',(rows[0].width,sum(r.height for r in rows))); y=0
    for r in rows: W.paste(r,(0,y)); y+=r.height
    W.save(out,quality=92)
if __name__=='__main__':
    L=[]
    for a in sys.argv[2:]: n,f=a.split('='); d=np.load(f); L.append((n,d['V'],d['F']))
    draw(L,sys.argv[1])
