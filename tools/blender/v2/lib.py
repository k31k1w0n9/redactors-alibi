"""Mesh, texture and material helpers. Everything here is original work made for The Redactor's Alibi (CC0).
Units: metres. Blender Z up, model front faces -Y (that is +Z in Godot after glTF export)."""
import bpy, bmesh, numpy as np, math, os
from mathutils import Vector, Matrix
from PIL import Image
TEX=os.environ.get('TEX','/home/user/work/tex')

def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)

# ---------- textures ----------
def fnoise(n, beta, seed, stretch=(1,1), lo=0, hi=1e9):
    """tileable noise, 0 mean, unit sd. beta = how soft it is."""
    r=np.random.default_rng(seed); fy=np.fft.fftfreq(n)*n*stretch[1]; fx=np.fft.fftfreq(n)*n*stretch[0]
    k=np.sqrt(fx[None]**2+fy[:,None]**2); k[0,0]=1; a=k**(-beta); a[(k<lo)|(k>hi)]=0; a[0,0]=0
    z=np.fft.ifft2(np.fft.fft2(r.standard_normal((n,n)))*a).real; return (z-z.mean())/z.std()
def srgb(h):
    h=h.lstrip('#'); return np.array([int(h[i:i+2],16) for i in (0,2,4)])/255
def lin(c): c=np.asarray(c,float); return np.where(c<=.04045,c/12.92,((c+.055)/1.055)**2.4)
def save(a,name):
    p=f'{TEX}/{name}.png'; Image.fromarray((np.clip(a,0,1)*255+.5).astype(np.uint8)).save(p,optimize=False); return p
def normal_from(hgt,strength):
    gx=(np.roll(hgt,-1,1)-np.roll(hgt,1,1))*strength; gy=(np.roll(hgt,-1,0)-np.roll(hgt,1,0))*strength
    v=np.stack([-gx,gy,np.ones_like(hgt)],-1); v/=np.linalg.norm(v,axis=-1,keepdims=True); return v*.5+.5
def texset(name,base,var=.05,rough=.6,rvar=.05,metal=0,n=512,grain=None,bump=.15,seed=1,mottle=1.6,tintvar=None):
    """albedo + ORM + normal, all tileable"""
    f=[f'{TEX}/{name}_{s}.png' for s in ('albedo','orm','normal')]
    if all(os.path.exists(p) for p in f): return f
    big=fnoise(n,mottle,seed); fine=fnoise(n,.4,seed+1,lo=n/16)
    g=fnoise(n,1.0,seed+2,stretch=grain) if grain else 0*big
    m=.55*big+.15*fine+(.9*g if grain else 0)
    c=srgb(base)[None,None]*(1+var*m)[...,None]
    if tintvar is not None: c=c+(srgb(tintvar)-srgb(base))[None,None]*np.clip(.5+.5*big,0,1)[...,None]*.5
    save(c,f'{name}_albedo')
    r=rough+rvar*(.7*fnoise(n,1.3,seed+3)+.3*fine); save(np.stack([np.ones_like(r),r,np.full_like(r,metal)],-1),f'{name}_orm')
    save(normal_from(fine*.6+big*1.2+(g*1.5 if grain else 0),bump),f'{name}_normal'); return f

def img(p,data=False):
    i=bpy.data.images.load(p,check_existing=True)
    if data: i.colorspace_settings.name='Non-Color'
    return i
def mat(name,color=None,rough=.5,metal=0,tex=None,nstr=1.0,emis=None,estr=0,alpha=1,transmission=0,ior=1.45,emis_tex=None,coat=0,double=False,spec=.5):
    m=bpy.data.materials.get(name)
    if m: return m
    m=bpy.data.materials.new(name); m.use_nodes=True; nt=m.node_tree; b=next(x for x in nt.nodes if x.type=='BSDF_PRINCIPLED')
    m.use_backface_culling=not double
    I=b.inputs
    if tex:
        a=nt.nodes.new('ShaderNodeTexImage'); a.image=img(tex[0]); nt.links.new(a.outputs[0],I['Base Color'])
        o=nt.nodes.new('ShaderNodeTexImage'); o.image=img(tex[1],True); s=nt.nodes.new('ShaderNodeSeparateColor')
        nt.links.new(o.outputs[0],s.inputs[0]); nt.links.new(s.outputs[1],I['Roughness']); nt.links.new(s.outputs[2],I['Metallic'])
        t=nt.nodes.new('ShaderNodeTexImage'); t.image=img(tex[2],True); nm=nt.nodes.new('ShaderNodeNormalMap'); nm.inputs['Strength'].default_value=nstr
        nt.links.new(t.outputs[0],nm.inputs['Color']); nt.links.new(nm.outputs[0],I['Normal'])
    else:
        I['Base Color'].default_value=(*lin(srgb(color)),1); I['Roughness'].default_value=rough; I['Metallic'].default_value=metal
    if emis is not None: I['Emission Color'].default_value=(*lin(srgb(emis)),1); I['Emission Strength'].default_value=estr
    if emis_tex:
        e=nt.nodes.new('ShaderNodeTexImage'); e.image=img(emis_tex); nt.links.new(e.outputs[0],I['Emission Color']); I['Emission Strength'].default_value=estr
    I['Alpha'].default_value=alpha; I['Transmission Weight'].default_value=transmission; I['IOR'].default_value=ior
    I['Coat Weight'].default_value=coat; I['Specular IOR Level'].default_value=spec
    return m

# ---------- meshes ----------
def _finish(ob,m,bevel=0,segs=2,angle=35,uv=1.0,keepuv=False):
    me=ob.data
    if m is not None:
        for x in (m if isinstance(m,(list,tuple)) else [m]): me.materials.append(x)
    if bevel>0:
        md=ob.modifiers.new('b','BEVEL'); md.width=bevel; md.segments=segs; md.limit_method='ANGLE'; md.angle_limit=math.radians(30); md.harden_normals=False
    apply(ob); me=ob.data
    me.shade_smooth(); me.set_sharp_from_angle(angle=math.radians(angle))
    if not keepuv: boxuv(ob,uv)
    return ob
def apply(ob):
    if not ob.modifiers: return
    dg=bpy.context.evaluated_depsgraph_get(); me=bpy.data.meshes.new_from_object(ob.evaluated_get(dg)); ob.modifiers.clear(); old=ob.data; ob.data=me; me.name=ob.name; bpy.data.meshes.remove(old)
def boxuv(ob,scale):
    me=ob.data; 
    if not me.uv_layers: me.uv_layers.new(name='UVMap')
    uv=me.uv_layers[0].data; n=len(me.loops)
    co=np.empty(len(me.vertices)*3); me.vertices.foreach_get('co',co); co=co.reshape(-1,3)
    vi=np.empty(n,int); me.loops.foreach_get('vertex_index',vi)
    pn=np.empty(len(me.polygons)*3); me.polygons.foreach_get('normal',pn); pn=np.abs(pn.reshape(-1,3)); lt=np.empty(len(me.polygons),int); me.polygons.foreach_get('loop_total',lt)
    ax=np.repeat(pn.argmax(1),lt); p=co[vi]*scale
    u=np.where(ax==0,p[:,1],p[:,0]); v=np.where(ax==2,p[:,1],p[:,2]); uv.foreach_set('uv',np.stack([u,v],1).ravel())
def new(name,verts,faces):
    me=bpy.data.meshes.new(name); me.from_pydata([tuple(map(float,v)) for v in verts],[],faces); me.validate()
    bm=bmesh.new(); bm.from_mesh(me); bmesh.ops.recalc_face_normals(bm,faces=bm.faces); bm.to_mesh(me); bm.free()
    ob=bpy.data.objects.new(name,me); bpy.context.scene.collection.objects.link(ob); return ob
def box(name,size,center,m,bevel=.002,segs=2,uv=1.0,rot=None):
    x,y,z=[s/2 for s in size]; v=[(a*x,b*y,c*z) for a in(-1,1) for b in(-1,1) for c in(-1,1)]
    f=[(0,1,3,2),(4,6,7,5),(0,4,5,1),(2,3,7,6),(0,2,6,4),(1,5,7,3)]
    o=new(name,v,f); _finish(o,m,bevel,segs,uv=uv); place(o,center,rot); return o
def place(o,loc=(0,0,0),rot=None):
    M=Matrix.Translation(loc)
    if rot: M=M@(Matrix.Rotation(math.radians(rot[2]),4,'Z')@Matrix.Rotation(math.radians(rot[1]),4,'Y')@Matrix.Rotation(math.radians(rot[0]),4,'X'))
    o.data.transform(M); o.data.update()
def lathe(name,prof,m,segs=48,uvs=(1,1),caps=False,angle=40,scale=(1,1)):
    """prof: list of (r,z) from bottom to top"""
    n=len(prof); v=[];f=[]
    for i in range(segs):
        a=2*math.pi*i/segs
        for r,z in prof: v.append((r*math.cos(a)*scale[0],r*math.sin(a)*scale[1],z))
    for i in range(segs):
        j=(i+1)%segs
        for k in range(n-1): f.append((i*n+k,j*n+k,j*n+k+1,i*n+k+1))
    if caps: f.append(tuple(i*n for i in range(segs))[::-1]); f.append(tuple(i*n+n-1 for i in range(segs)))
    o=new(name,v,f)
    bm=bmesh.new(); bm.from_mesh(o.data); bmesh.ops.remove_doubles(bm,verts=bm.verts,dist=1e-6); bm.to_mesh(o.data); bm.free()
    _finish(o,m,0,angle=angle,uv=uvs[0]); return o
def tube(name,pts,r,m,segs=10,closed=False,uv=1.0,caps=True):
    P=[Vector(p) for p in pts]; n=len(P); rr=r if hasattr(r,'__len__') else [r]*n
    T=[((P[(i+1)%n] if closed or i<n-1 else P[i])-(P[i-1] if closed or i>0 else P[i])).normalized() for i in range(n)]
    u=T[0].orthogonal().normalized(); v=[];f=[]
    for i in range(n):
        if i: u=(u-T[i]*u.dot(T[i])).normalized()
        w=T[i].cross(u)
        for k in range(segs):
            a=2*math.pi*k/segs; v.append(P[i]+(u*math.cos(a)+w*math.sin(a))*rr[i])
    for i in range(n if closed else n-1):
        j=(i+1)%n
        for k in range(segs): l=(k+1)%segs; f.append((i*segs+k,i*segs+l,j*segs+l,j*segs+k))
    if caps and not closed: f.append(tuple(range(segs))[::-1]); f.append(tuple((n-1)*segs+k for k in range(segs)))
    return _finish(new(name,v,f),m,0,uv=uv)
def prism(name,poly,t,m,axis='y',bevel=0,segs=2,uv=1.0,center=(0,0,0),rot=None):
    """extrude a 2D outline. axis y: outline is (x,z). axis z: (x,y). axis x: (y,z)"""
    n=len(poly); mk={'y':lambda a,b,c:(a,c,b),'z':lambda a,b,c:(a,b,c),'x':lambda a,b,c:(c,a,b)}[axis]
    v=[mk(a,b,-t/2) for a,b in poly]+[mk(a,b,t/2) for a,b in poly]
    f=[tuple(range(n)),tuple(range(2*n-1,n-1,-1))]+[(i,(i+1)%n,n+(i+1)%n,n+i) for i in range(n)]
    o=new(name,v,f); _finish(o,m,bevel,segs,uv=uv); place(o,center,rot); return o
def grid(name,fn,nu,nv,m,closedu=False,uv=1.0,keepuv=True):
    v=[];uvs=[]
    for i in range(nu+(0 if closedu else 1)):
        for j in range(nv+1): v.append(fn(i/nu,j/nv))
    N=nu if closedu else nu+1; f=[]
    for i in range(nu):
        for j in range(nv): a=i*(nv+1)+j; b=((i+1)%N)*(nv+1)+j; f.append((a,b,b+1,a+1))
    me=bpy.data.meshes.new(name); me.from_pydata([tuple(map(float,p)) for p in v],[],f)
    if keepuv:
        l=me.uv_layers.new(name='UVMap').data
        for fi,p in enumerate(me.polygons):
            i,j=fi//nv,fi%nv
            for k,li in enumerate(p.loop_indices): du,dv=[(0,0),(1,0),(1,1),(0,1)][k]; l[li].uv=((i+du)/nu,(j+dv)/nv)
    ob=bpy.data.objects.new(name,me); bpy.context.scene.collection.objects.link(ob); return _finish(ob,m,0,uv=uv,keepuv=keepuv)
def sphere(name,r,c,m,segs=16,rings=10,scale=(1,1,1)):
    prof=[(r*math.sin(math.pi*i/rings),-r*math.cos(math.pi*i/rings)) for i in range(rings+1)]; prof[0]=(0,-r); prof[-1]=(0,r)
    o=lathe(name,prof,m,segs); o.data.transform(Matrix.Translation(c)@Matrix.Diagonal((*scale,1))); return o
def join(name,obs):
    """merge meshes to one object, material slots kept"""
    mats=[]; bm=bmesh.new()
    for o in obs:
        me=o.data; idx=[]
        for mt in me.materials:
            if mt not in mats: mats.append(mt)
            idx.append(mats.index(mt))
        s=len(bm.faces); bm.from_mesh(me); bm.faces.ensure_lookup_table()
        for f in bm.faces[s:]: f.material_index=idx[f.material_index] if idx else 0
    me=bpy.data.meshes.new(name)
    for x in mats: me.materials.append(x)
    bm.to_mesh(me); bm.free()
    for o in obs: d=o.data; bpy.data.objects.remove(o); bpy.data.meshes.remove(d)
    ob=bpy.data.objects.new(name,me); bpy.context.scene.collection.objects.link(ob); return ob
def rrect(w,h,r,n=5):
    p=[]
    for cx,cy,a0 in((w/2-r,h/2-r,0),(-w/2+r,h/2-r,90),(-w/2+r,-h/2+r,180),(w/2-r,-h/2+r,270)):
        for i in range(n+1): a=math.radians(a0+90*i/n); p.append((cx+r*math.cos(a),cy+r*math.sin(a)))
    return p
def tris(o): return sum(len(p.vertices)-2 for p in o.data.polygons)
