"""Marsh's head: fitted CC0 base mesh + my painted planes. gives meshes and textures"""
from pv import *; from mh import *; import t3,math; from fit_face import V0,mir,body,skull; import canvas as cv
from PIL import Image,ImageDraw,ImageFilter
TEX='/home/user/work/tex/'; sm=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((np.asarray(x,float)-a)/(b-a),0,1))
def fix_ear(V):
    """slides and stretches the near ear in the picture plane onto the traced ear"""
    m=sm(.064,.0745,-V0[:,0])*sm(.625,.640,V0[:,2])*(1-sm(.715,.73,V0[:,2]))*sm(-.055,-.035,V0[:,1]); m[13380:]=0; U=t3.proj(V); e=(-V0[:,0]>.0765)&(m>.5); u0,v0,v1=U[e,0].min(),U[e,1].min(),U[e,1].max(); att=np.median(U[(m>.05)&(m<.3)][:,0]); print('ear now',u0,v0,v1,'attach',att)
    T=np.c_[439.0+(U[:,0]-att)*(439.0-422.6)/(att-u0),287.7+(U[:,1]-v0)*(315.4-287.7)/(v1-v0)]; d=(T-U)*m[:,None]; px=((V-t3.CAM)@t3.F)/t3.f; return V+(t3.R[None]*d[:,:1]-t3.U[None]*d[:,1:])*px[:,None]
def raster(P2,A,F,n):
    """fills triangles in a n x n picture with interpolated values"""
    out=np.zeros((n,n,A.shape[1]),np.float32); hit=np.zeros((n,n),bool)
    for f in F:
        a,b,c=P2[f]; lo=np.floor(np.minimum(np.minimum(a,b),c)-1).astype(int).clip(0); hi=np.ceil(np.maximum(np.maximum(a,b),c)+1).astype(int).clip(max=n)
        if (hi<=lo).any(): continue
        X,Y=np.meshgrid(np.arange(lo[0],hi[0])+.5,np.arange(lo[1],hi[1])+.5); d=(b[1]-c[1])*(a[0]-c[0])+(c[0]-b[0])*(a[1]-c[1])
        if abs(d)<1e-9: continue
        w0=((b[1]-c[1])*(X-c[0])+(c[0]-b[0])*(Y-c[1]))/d; w1=((c[1]-a[1])*(X-c[0])+(a[0]-c[0])*(Y-c[1]))/d; w2=1-w0-w1; e=1.5/max(1,abs(d)**.5); ins=(w0>=0)&(w1>=0)&(w2>=0); h=hit[lo[1]:hi[1],lo[0]:hi[0]]; m=(w0>-e)&(w1>-e)&(w2>-e)&(ins|~h)
        out[lo[1]:hi[1],lo[0]:hi[0]][m]=(w0[...,None]*A[f[0]]+w1[...,None]*A[f[1]]+w2[...,None]*A[f[2]])[m]; h|=m
    return out,hit
BOX=[((.60,.14,1.0,.83),(.641,.149),1.45,(.012,.012)),((.19,.755,.57,.98),(.196,.76),1.18,(.545,.735)),((.75,0,.93,.14),(.758,.012),1.3,(.545,.55)),((0,.54,.081,.64),(.012,.547),1.2,(.80,.60)),((.081,.54,.16,.64),(.086,.547),1.2,(.89,.60))]
def atlas(t):
    """the base mesh's own texture islands, packed so that the head fills the picture"""
    c=t.mean(0)
    for (a,b,e,d),o,k,p in BOX:
        if a<=c[0]<=e and b<=c[1]<=d: return (t-o)*k+p
    return t*0+.99
def tri_uv(ob):
    me=ob.data; me.calc_loop_triangles(); T=np.array([t.loops for t in me.loop_triangles]); lv=np.array([l.vertex_index for l in me.loops]); uv=np.array([d.uv for d in me.uv_layers[0].data]); co=np.array([v.co for v in me.vertices]); no=np.array([v.normal for v in me.vertices]); return T,lv,uv,co,no
def bil(M,U,x0,y0,k):
    gx=((U[...,0]-x0)*k).clip(0,M.shape[1]-1.01); gy=((U[...,1]-y0)*k).clip(0,M.shape[0]-1.01); i,j=gx.astype(int),gy.astype(int); u,v=(gx-i)[...,None],(gy-j)[...,None]; return M[j,i]*(1-u)*(1-v)+M[j,i+1]*u*(1-v)+M[j+1,i]*(1-u)*v+M[j+1,i+1]*u*v
lin=lambda c:np.where(c<=.04045,c/12.92,((c+.055)/1.055)**2.4); srg=lambda c:np.where(c<=.0031308,c*12.92,1.055*np.maximum(c,1e-9)**(1/2.4)-.055)
def build(extra_subdiv=1):
    Z=np.load('/home/user/work/fit.npz'); V=fix_ear(Z['V']); _,F,G,T,FT=base(); g=groups(); B,names,W=rig(V0)
    keep=lambda f:V0[f][:,2].min()>.375 and np.abs(V0[f][:,0]).max()<(.115 if V0[f][:,2].max()<.52 else .2) and (V0[f][:,2].min()>.42 or V0[f][:,1].max()<-.02)
    hf=[f for f,q in zip(F,G) if q=='body' and keep(f)]; used=np.unique(np.concatenate(hf)); ix=-np.ones(len(V),int); ix[used]=np.arange(len(used)); fi=[i for i,(f,q) in enumerate(zip(F,G)) if q=='body' and keep(f)]; ob=mesh('MarshHead',V[used],[[ix[i] for i in f] for f in hf],uv=np.concatenate([atlas(T[FT[i]]) for i in fi]))
    for i,n in enumerate(names):
        k=np.nonzero(W[used,i]>.01)[0]
        if len(k): vg=ob.vertex_groups.new(name=n); [vg.add([int(v)],float(W[used[v],i]),'REPLACE') for v in k]
    # inside of the mouth, nose and eye sockets stays, it is dark there anyway
    if extra_subdiv: 
        md=ob.modifiers.new('s','SUBSURF'); md.levels=extra_subdiv; bpy.context.view_layer.objects.active=ob; bpy.ops.object.modifier_apply(modifier='s')
    # eyeballs: a clean ball behind each pair of lids
    eyes=[]
    for s,iris in (('r',(469.0,293.0)),('l',(501.9,294.2))):
        q=V[g[f'helper-{s}-eye']]; so=np.linalg.lstsq(np.c_[2*q,np.ones(len(q))],(q*q).sum(1),rcond=None)[0]; cen=so[:3]; r=math.sqrt(so[3]+cen@cen); d=t3.ray(np.array(iris)); oc=t3.CAM-cen; b=oc@d; disc=b*b-(oc@oc-r*r); hit=t3.CAM+d*(-b-math.sqrt(max(disc,0))); eyes.append(dict(c=cen,r=r,look=(hit-cen)/np.linalg.norm(hit-cen),side=s)); print('eye',s,cen.round(4),round(r,4),'looks',eyes[-1]['look'].round(2))
    return ob,eyes,V,B
def P2_u(uv,lv,T,n):
    """texels of the mouth's inside"""
    m=np.zeros((n,n),bool); x0,y0,x1,y1=.54,.545,.765,.715; m[int((1-y1)*n):int((1-y0)*n),int(x0*n):int(x1*n)]=True; return m
def bake(ob,out,n=2048,lift=None):
    """canvas -> texture, only where the picture-3 camera sees the skin; the rest gets a plain matching tone"""
    T,lv,uv,co,no=tri_uv(ob); P2=uv*[n,-n]+[0,n]; pn,hit=raster(P2,np.c_[co[lv],no[lv]],T,n); P=pn[...,:3]; N=pn[...,3:]; N/=np.maximum(np.linalg.norm(N,axis=2,keepdims=True),1e-9)
    U=t3.proj(P); vd=t3.CAM-P; vd/=np.maximum(np.linalg.norm(vd,axis=2,keepdims=True),1e-9); fc=(N*vd).sum(2)
    from mathutils.bvhtree import BVHTree; from mathutils import Vector
    bv=BVHTree.FromPolygons([Vector(v) for v in co],[tuple(lv[t]) for t in T]); vis=np.zeros(len(co))
    for i,(p,q) in enumerate(zip(co,no)):
        d=Vector(t3.CAM-p); L=d.length; d.normalize(); h=bv.ray_cast(Vector(p)+Vector(q)*.0012,d,L); vis[i]=h[0] is None
    vs,_=raster(P2,vis[lv][:,None],T,n); far_=sm(503,509,U[...,0])*(U[...,1]<352); see=vs[...,0]*(sm(.02,.22,fc)*(1-far_)+sm(.16,.42,fc)*far_); fr_=(N[...,1]<.35); see=np.where(fr_&(((U[...,0]>469)&(U[...,0]<500)&(U[...,1]>312)&(U[...,1]<338))|((U[...,0]>455)&(U[...,0]<508.8)&(U[...,1]>286)&(U[...,1]<300))),1.,see); can=cv.face()/255; col=bil(can,U,cv.X0,cv.Y0,cv.K); base_=cv.rgb('#B79C89')/255; under=cv.rgb('#5E483E')/255
    # unseen places: light in front, darker below the chin and behind
    k=sm(-.55,-.15,N[...,2])*sm(.75,-.2,N[...,1]); plain=under*(1-k[...,None])+base_*k[...,None]
    img=lin(plain)*(1-see[...,None])+lin(col)*see[...,None]
    from scipy.ndimage import gaussian_filter as gf
    wt=(see>.55)&hit; ear_=(U[...,0]>420)&(U[...,0]<442)&(U[...,1]>286)&(U[...,1]<317)&(P[...,0]<0); img[ear_&(see<.55)]=lin(cv.rgb('#48352E')/255); num=np.stack([gf(lin(col)[...,i]*wt,5) for i in range(3)],-1); den=gf(wt.astype(float),5)[...,None]; near=np.clip(den*6,0,1)*(1-np.clip(see/.55,0,1))[...,None]*hit[...,None]; img=img*(1-near)+num/np.maximum(den,1e-4)*near; inn=(P2_u(uv,lv,T,n)); img[inn]=lin(cv.rgb('#3A1713')/255); from scipy.ndimage import distance_transform_edt as dte
    ii=dte(~hit,return_distances=False,return_indices=True); img=img[ii[0],ii[1]]; np.savez_compressed('/tmp/mm/headmaps.npz',see=see.astype('f2'),U=U.astype('f4'),hit=hit)
    Image.fromarray((srg(img).clip(0,1)*255+.5).astype(np.uint8)).save(out); return out
def eye_tex(out,n=512):
    """iris in the middle, whites shaded towards the lid"""
    y,x=np.mgrid[0:n,0:n]; x=(x+.5)/n*2-1; y=1-(y+.5)/n*2; r=np.hypot(x,y); c=np.ones((n,n,3))*cv.rgb('#B3A9A2'); 
    sh=sm(.05,.42,y)[...,None]; c=c*(1-sh*.75)+cv.rgb('#352A29')*sh*.75; sd=sm(.25,.62,np.abs(x))[...,None]; c=c*(1-sd*.45)+cv.rgb('#5A4643')*sd*.45
    R=.395; ir=(1-sm(R-.02,R+.02,r))[...,None]; a=np.arctan2(y,x); fib=.5+.5*np.sin(a*23+3*np.sin(a*7)); I=cv.rgb('#1D242B')*(1-.25*fib[...,None])+cv.rgb('#3A444D')*(.25*fib[...,None]); I=I*(1-.55*sm(.0,.30,y)[...,None])+cv.rgb('#66747F')*(.42*sm(-.05,-.26,y)*sm(.33,.2,r))[...,None]; ring=sm(R-.10,R-.01,r)[...,None]; I=I*(1-ring*.75)+cv.rgb('#1D252D')*ring*.75; c=c*(1-ir)+I*ir
    pu=(1-sm(.145,.175,r))[...,None]; c=c*(1-pu)+cv.rgb('#0B0D10')*pu; gl=(1-sm(.035,.06,np.hypot(x-.085,y-.13)))[...,None]; c=c*(1-gl)+cv.rgb('#D8E0E4')*gl
    Image.fromarray(c.clip(0,255).astype(np.uint8)).save(out); return out
def eyeball(e,m):
    from lib import sphere
    o=sphere('MarshEye_'+e['side'],e['r'],tuple(e['c']),m,40,28); me=o.data; g=e['look']; ux=np.cross(g,[0,0,1.]); ux/=np.linalg.norm(ux); ux=-ux if ux[0]<0 else ux; uz=np.cross(ux,g); uz=uz if uz[2]>0 else -uz
    if not me.uv_layers: me.uv_layers.new(name='UVMap')
    for l in me.loops:
        d=np.array(me.vertices[l.vertex_index].co)+np.array(o.location)-e['c']; d/=e['r']; f=d@g; me.uv_layers[0].data[l.index].uv=(.5+.5*(d@ux),.5+.5*(d@uz)) if f>-.2 else (.5,.03)
    return o
def flatm(name,p,emit=False,rough=.65,spec=.2,alpha=False):
    m=bpy.data.materials.new(name); m.use_nodes=True; nt=m.node_tree; b=next(x for x in nt.nodes if x.type=='BSDF_PRINCIPLED'); t=nt.nodes.new('ShaderNodeTexImage'); t.image=bpy.data.images.load(p,check_existing=False); b.inputs['Roughness'].default_value=rough; b.inputs['Specular IOR Level'].default_value=spec
    nt.links.new(t.outputs[0],b.inputs['Emission Color' if emit else 'Base Color'])
    if emit: b.inputs['Emission Strength'].default_value=1; b.inputs['Base Color'].default_value=(0,0,0,1); b.inputs['Specular IOR Level'].default_value=0
    return m
if __name__=='__main__':
    bpy.ops.wm.read_factory_settings(use_empty=True); ob,eyes,V,B=build(); print('verts',len(ob.data.vertices)); bake(ob,TEX+'m2_skin.png'); em='emit' in sys.argv; ob.data.materials.append(flatm('MarshSkin',TEX+'m2_skin.png',em)); eye_tex(TEX+'m2_eye.png'); [eyeball(e,flatm('MarshEye',TEX+'m2_eye.png',em,.12,.5)) for e in eyes]
    bpy.data.worlds.new('q'); look((405,240,525,425),7,'/tmp/mm/h2.png',samples=6,h=1100)
