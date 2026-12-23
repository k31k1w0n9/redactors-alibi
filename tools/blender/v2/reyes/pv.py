"""quick Blender look at Reyes from the interview camera. Only for me, not a game picture"""
import sys; sys.path=[p for p in sys.path if not p.endswith(('/src','/src2','/src3'))]; sys.path[:0]=['/home/user/work/src3','/home/user/work/src2','/home/user/work/src']
import bpy,numpy as np,math,os; from PIL import Image; import t3,mview; from mathutils import Vector; mview.OFF=Vector(tuple(t3.OFF)); from mview import setup
def mesh(name,co,F,m=None,uv=None,smooth=True):
    me=bpy.data.meshes.new(name); me.from_pydata([tuple(map(float,v)) for v in co],[],[tuple(int(i) for i in f) for f in F])
    if uv is not None: l=me.uv_layers.new(name='UVMap'); l.data.foreach_set('uv',np.asarray(uv,float).ravel())
    if m: me.materials.append(m)
    me.polygons.foreach_set('use_smooth',[smooth]*len(me.polygons)); o=bpy.data.objects.new(name,me); bpy.context.scene.collection.objects.link(o); return o
def grid(im,crop,k,step=10):
    from PIL import ImageDraw
    d=ImageDraw.Draw(im); x0,y0,x1,y1=crop
    for x in range(int(x0//step*step),int(x1)+1,step):
        X=(x-x0)*k; d.line((X,0,X,im.size[1]),fill=(255,255,0) if x%50==0 else (90,110,120)); 
        if x%(step*2)==0: d.text((X+2,2),str(x),fill=(255,255,0))
    for y in range(int(y0//step*step),int(y1)+1,step):
        Y=(y-y0)*k; d.line((0,Y,im.size[0],Y),fill=(255,255,0) if y%50==0 else (90,110,120)); 
        if y%(step*2)==0: d.text((2,Y+2),str(y),fill=(255,255,0))
    return im
def look(crop,k,out,samples=6,cam='t3',h=900,g=0):
    x0,y0,x1,y1=crop; setup(cam=cam,res=(int(1344*k),int(756*k)),crop=crop,samples=samples,out='/tmp/mm/_rr.png'); b=Image.open('/tmp/mm/_rr.png').convert('RGB'); w=int(h*(x1-x0)/(y1-y0)); b=b.resize((w,h),Image.LANCZOS)
    if g: b=grid(b,crop,h/(y1-y0),g)
    b.save(out)
