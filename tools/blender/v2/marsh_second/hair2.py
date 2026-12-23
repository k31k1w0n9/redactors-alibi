"""Marsh's bob as one smooth solid. Made from a rounded volume, cut to the outline I traced, with soft strand grooves. Planes are painted by hand."""
from pv import *; import t3,math; import canvas as cv; from PIL import Image,ImageDraw,ImageFilter; from scipy.ndimage import distance_transform_edt,map_coordinates,gaussian_filter
from skimage.measure import marching_cubes
sm=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((np.asarray(x,float)-a)/(b-a),0,1))
OUT=[(447.4,236.2),(445,235.2),(441,235.3),(434,237),(428,243),(423,250),(419.5,258),(418,266),(416.5,274),(414,284),(411.5,294),(408,303),(404.5,312),(403.3,320),(404.5,327),(407.5,333),(412,338.5),(418,343),(425,345.5),(433,346.2),(440,344),(446,342),(470,352),(496,346.5),(504.5,346.5),(504.3,350.6),(512,348.6),(518,345),(521.6,339),(524.6,331),(526.2,326),(524.8,320),(522,310),(520,300),(519.4,294),(521.6,287),(522.3,279),(520.5,271),(518,262),(515,254.5),(507,246),(498,237),(489,230),(477,227),(466,226.2),(456,227),(450,231.5)]
WIN=[(465.5,254.2),(470,254.8),(482,255.5),(491,257.5),(495,262),(501,270),(509,280.5),(510.3,290),(511,300),(510.6,308),(509,314),(505.5,322),(502,331),(498.5,340),(496,346),(494,372),(446,372),(444.4,341),(443.5,335),(442.5,328),(440.8,320),(439.4,316),(434,315),(428,310),(424,302.5),(422.8,297),(423.8,291),(428,287.4),(431.5,288),(434.5,292),(438.3,298.3),(440,293),(441,287),(443.5,282),(449,274),(453.5,266.5),(458,260.5)]
BX=(380,205,550,380); Q=6
def sdf2(P,smooth=True):
    """signed distance in picture pixels to an outline, negative inside"""
    q=cv.curve(P,6,True) if smooth else P; im=Image.new('L',((BX[2]-BX[0])*Q,(BX[3]-BX[1])*Q),0); ImageDraw.Draw(im).polygon([((x-BX[0])*Q,(y-BX[1])*Q) for x,y in q],fill=1); a=np.asarray(im)>0; return (distance_transform_edt(~a)-distance_transform_edt(a))/Q
def at2(M,U): return map_coordinates(M,[((U[:,1]-BX[1])*Q).clip(0,M.shape[0]-1),((U[:,0]-BX[0])*Q).clip(0,M.shape[1]-1)],order=1)
def smax(a,b,k): h=np.clip(.5+.5*(a-b)/k,0,1); return b*(1-h)+a*h+k*h*(1-h)
YAW=-.15; C=np.array([.024,-.026,1.56]); RX=np.array([math.cos(YAW),math.sin(YAW),0]); BY=np.array([-math.sin(YAW),math.cos(YAW),0])
Zs=[1.40,1.43,1.47,1.50,1.55,1.60,1.640,1.667,1.686,1.695]; As=[.098,.106,.112,.110,.103,.095,.080,.058,.034,.004]; Bf=[.10,.108,.112,.112,.112,.109,.094,.070,.042,.006]; Bb=[.09,.098,.103,.103,.103,.100,.088,.064,.040,.006]
def flow(X,Y,Z):
    """strand number: strands run across the head from the parting and then down"""
    top=1.68; near=X<PX_(Y); s=np.where(near,Y-.55*np.maximum(0,top-Z)*sm(1.50,1.60,Z)-.55*.13*(1-sm(1.50,1.60,Z)),Y+.10*np.maximum(0,top-.03-Z)); back=np.maximum(0,Y-.035); return s
PX_=lambda Y:-.034+.10*np.clip(Y+.10,0,.12)*0-.0*Y
def lockdepth(c,seed,w=.0155):
    """rounded bumps with irregular widths, 0 in the groove, 1 on the crest"""
    g=np.random.default_rng(seed); e=np.cumsum(np.r_[-.32,g.uniform(.7,1.5,60)*w]); i=np.searchsorted(e,c).clip(1,60); u=(c-e[i-1])/(e[i]-e[i-1]); return 1-np.abs(2*u-1)**2.6,i
def solid(h=.0028):
    ax=[np.arange(-.125,.250,h)-.05,np.arange(-.21,.13,h),np.arange(1.405,1.705,h)]; G=np.stack(np.meshgrid(*ax,indexing='ij'),-1); P=G.reshape(-1,3); d=P-C; X,Y,Z=d@RX,d@BY,P[:,2]; wide=1+.24*sm(1.56,1.46,Z)*sm(.01,-.05,X)+.30*sm(1.60,1.50,Z)*sm(.0,.05,X); U=t3.proj(P); px=((P-t3.CAM)@t3.F)/t3.f
    a=np.interp(Z,Zs,As); bf=np.interp(Z,Zs,Bf); bb=np.interp(Z,Zs,Bb); b=np.where(Y<0,bf,bb); r=(np.abs(X/(a*wide))**2.3+np.abs(Y/b)**2.3)**(1/2.3); env=(r-1)*np.minimum(a,b)*.9; env=smax(env,(Z-1.692)*1.,.02); env=smax(env,1.440-Z,.018)
    ld,i=lockdepth(flow(X,Y,Z),4); amp=.0028*sm(1.675,1.60,Z)+.0012; env=env-amp*(ld-.6)
    pd=np.abs(X-(-.034+.02*(Y+.05))); env=env+.011*np.exp(-(pd/.0085)**2)*sm(1.60,1.64,Z)*sm(.055,.02,Y)               # parting
    o=at2(sdf2(OUT),U)*px; w=at2(sdf2(WIN),U)*px; f=smax(env,o+.0004,.012); dp=d@t3.F
    f=smax(f,-np.maximum(w,dp-.012),.004); X2=X/.080; Y2=(Y-.0)/.078; inn=(np.sqrt(X2**2+Y2**2)-1)*.078; inn=smax(inn,Z-1.505,.02); f=smax(f,-inn,.006)
    # far side: the lock hangs beside the cheek, not in front of it
    yc=.034+.10*sm(1.56,1.63,Z); f=smax(f,-(Y+yc)-.12*(1-sm(.0,.035,X)),.010)
    f=gaussian_filter(f.reshape(G.shape[:3]),.7); v,F,_,_=marching_cubes(f,0); v=np.array([a_[0] for a_ in ax])+v*h; return v,F[:,::-1]
CB=(398,220,534,356); KH=9
def paint_canvas():
    """the planes of the hair, drawn over the traced outline"""
    ox=(cv.X0,cv.Y0,cv.X1,cv.Y1,cv.K,cv.W,cv.H); cv.X0,cv.Y0,cv.X1,cv.Y1=CB; cv.K=KH; cv.W,cv.H=(CB[2]-CB[0])*KH,(CB[3]-CB[1])*KH
    c=cv.C('#0D1318'); p=c.put; m=cv.mask; st=cv.stroke
    # near side
    p('#101A21',m([(434,236),(424,247),(417,262),(415,282),(408,302),(402,318),(404,330),(415,342),(412,325),(414,308),(419,290),(422,270),(428,252),(436,242)],1.2)); p('#17242D',m([(426,244),(418,258),(415,276),(411,292),(406,306),(402,318),(405,330),(409,336),(408,320),(412,305),(416,290),(420,272),(422,258),(429,247)],.8),.9)
    p('#2B2D2E',m([(433,237),(441,234),(448,234.5),(452,238.5),(457,244.5),(450,247),(446,243.4),(438,243.6),(431,249.8),(427.5,249),(430,242)],.7)); p('#3B3F41',m([(446.8,246.6),(452,243.4),(458,247.2),(466,255),(458,254),(450,253.4)],.5)); p('#333537',m([(440,236.5),(448,236),(454,241.5),(451,244),(445,240.5)],.8),.8)
    p('#232628',m([(438,253),(447,246.5),(450,253.6),(446,259),(440,262),(435,266),(437,259)],.6)); p('#2E3133',m([(450,253.4),(459,254),(464,256),(458,261),(452.5,268),(447.5,259)],.7),.9); p('#1B1F22',m([(447,260),(453,267),(446,279),(441,287),(439,276)],.9),.9); p('#080C11',m([(428,254),(437,251),(436,264),(434,274),(438,287),(430,286),(422,292),(421,272)],1.3),.9)
    p('#0A0E13',m([(422,296),(428,311),(434,317),(441,318),(446,342),(436,345),(424,343),(418,325),(417,305)],1.0),.9); p('#141621',m([(421,316),(428,316),(434,330),(441,341),(432,344),(424,338)],1.2),.9); p('#05070A',m([(430,315),(441,316.5),(444.8,342),(440,341),(434,330)],.7)); p('#2D2B28',m([(415.6,317.5),(419.5,319.5),(426,333.5),(423.2,335),(418.4,327.5)],.5),.95)
    p('#121C25',m([(410,337),(418,342),(430,345),(443,341),(440,347),(420,347)],1.0),.7)
    # far side
    p('#343638',m([(447,236),(450,230),(456,225),(480,225),(492,230),(500,238),(498,246),(494,249),(470,249),(466,240),(458,236)],.6)); p('#2C2E31',m([(469.5,239.5),(478,238.6),(488,240),(493.5,243.5),(495,249),(470,249.3)],.5)); p('#3F4144',m([(462,226),(480,226),(492,231),(496,240),(486,238),(472,237),(464,231)],1.2),.7)
    p('#121518',m([(447.6,236),(453,231.5),(460,229.8),(462,234),(467,236),(469.8,241),(469.4,249),(466,254.4),(459,247),(453,241)],.7)); p('#24272A',m([(455,235),(458.6,230.4),(460.4,231),(457,238)],.5),.7)
    p('#6C7478',m([(482,227),(490,230),(499,237.4),(508,246.4),(516.5,255),(519.5,265),(522,274),(518,270),(512,258.5),(503,248),(494.5,240),(488,234.5)],.5)); p('#7B8387',m([(494,234),(503,242),(513,252.4),(518,262),(520,270),(515,261.5),(507,251),(497,241.6)],.6),.8)
    p('#687075',m([(492.5,241),(499,245.6),(508,253.5),(516.5,266.5),(522.4,279),(521.4,286),(515,273.6),(507,261),(499,251.5),(494.5,247.5)],.5)); p('#39383D',m([(496,249.6),(503,256),(511,267),(518.6,279.6),(520.6,288),(512,279),(504.6,268),(499,257.6)],.6))
    p('#0A0A0D',m([(465.2,254.6),(470,249.2),(485,248.1),(493.4,250),(498,256.6),(503.6,266.4),(510.4,276),(517.6,283.6),(519.4,288.5),(516.5,293),(514,304),(516,318),(515.4,330),(511,338),(505.6,347),(495,348),(500,330),(508,312),(508,280),(490,254)],.45)); 
    p('#38383D',m([(516.8,291.5),(519.6,297),(520.6,306),(523,318),(522.6,329),(516.4,341),(505,351),(506,346.5),(512,338),(516.2,328),(516.8,316),(514.6,303)],.5)); p('#687075',m([(519,297.5),(521,304),(524,315),(526.6,326),(523,330),(521.6,318),(519.4,307)],.6)); p('#565C61',m([(522.6,330.5),(526.4,327),(523,340),(516,347),(505,350.6),(515,342)],.6))
    p('#4A4A4F',m([(512,340),(517,342),(511,349),(504.6,350.8),(506.4,346.4)],.6),.7)
    r=c.a.copy(); cv.X0,cv.Y0,cv.X1,cv.Y1,cv.K,cv.W,cv.H=ox; return r
def grain(X,Y,Z,seed=2):
    """thin painted strands that follow the hair"""
    c=flow(X,Y,Z); g=np.random.default_rng(seed); t=np.convolve(g.normal(size=4000),np.hanning(9)/4.5,'same'); return np.interp(c,np.linspace(-.35,.35,4000),t)
def build(tex='/home/user/work/tex/m2_hair.png'):
    v,F=solid(); o=mesh('MarshHair',v,F); bpy.context.view_layer.objects.active=o
    md=o.modifiers.new('c','CORRECTIVE_SMOOTH'); md.iterations=2; md.factor=.4; bpy.ops.object.modifier_apply(modifier='c'); md=o.modifiers.new('d','DECIMATE'); md.ratio=min(1,26000/len(F)); bpy.ops.object.modifier_apply(modifier='d')
    me=o.data; bm=__import__('bmesh').new(); bm.from_mesh(me); 
    import bmesh as B; B.ops.triangulate(bm,faces=bm.faces); 
    # drop crumbs
    bm.verts.ensure_lookup_table(); seen=set(); parts=[]
    for s in bm.verts:
        if s in seen: continue
        q=[s]; seen.add(s); g=[]
        while q:
            a=q.pop(); g.append(a)
            for e in a.link_edges:
                b=e.other_vert(a)
                if b not in seen: seen.add(b); q.append(b)
        parts.append(g)
    parts.sort(key=len); [B.ops.delete(bm,geom=g,context='VERTS') for g in parts[:-1]]; B.ops.recalc_face_normals(bm,faces=bm.faces); bm.to_mesh(me); bm.free(); me.polygons.foreach_set('use_smooth',[True]*len(me.polygons)); me.update()
    co=np.array([x.co for x in me.vertices]); no=np.array([x.normal for x in me.vertices]); vd=t3.CAM-co; vd/=np.linalg.norm(vd,axis=1)[:,None]
    # picture-side faces use the painted side of the texture, the rest the back side
    U=t3.proj(co); fc=(no*vd).sum(1); s2=t3.proj(co+no*.004)-U; s2/=np.maximum(np.linalg.norm(s2,axis=1),1e-6)[:,None]
    U=U-s2*(4.5*np.clip((.45-fc)/.45,0,1)**1.5)[:,None]   # at the rim, take the paint from a little further in (no stretched lines when the head turns)
    uvf=(U-[CB[0],CB[1]])/[CB[2]-CB[0],CB[3]-CB[1]]; me.uv_layers.new(name='UVMap'); ul=me.uv_layers[0].data; d=co-C; bx=np.c_[(np.arctan2(d@RX,-(d@BY))/(2*np.pi)+.5),(co[:,2]-1.40)/.30]
    for p in me.polygons:
        n=np.array(p.normal); w=t3.CAM-np.array(p.center); fr=n@w>-.35*np.linalg.norm(w); idx=[me.loops[l].vertex_index for l in p.loop_indices]; u=bx[idx,0]; wrap=u.max()-u.min()>.5
        for l,i in zip(p.loop_indices,idx): ul[l].uv=((uvf[i,0]*.5,1-uvf[i,1])) if fr else (.5+.5*min(.999,((bx[i,0]+1) if wrap and bx[i,0]<.5 else bx[i,0])*.96),bx[i,1])
    a=paint_canvas(); h,w=a.shape[:2]; im=np.zeros((h,2*w,3)); im[:,:w]=a
    ph=(np.arange(w)+.5)/w/.96*2*np.pi-np.pi; zz=1.40+.30*(1-(np.arange(h)+.5)/h); PH,ZZ=np.meshgrid(ph,zz); R=.1; X,Y=np.sin(PH)*R,-np.cos(PH)*R; ld,i=lockdepth(flow(X,Y,ZZ),4); tone=.75+.5*ld*sm(1.46,1.60,ZZ)*.5; side=sm(-.05,.09,X); im[:,w:]=(cv.rgb('#0F151A')*(1-side[...,None])+cv.rgb('#2B2C30')*side[...,None])*tone[...,None]
    # thin strands on the painted side, looked up on the solid
    from mathutils.bvhtree import BVHTree; from mathutils import Vector
    bv=BVHTree.FromPolygons([Vector(q) for q in co],[tuple(p.vertices) for p in me.polygons]); sh,sw=h//6,w//6; gx=CB[0]+(np.arange(sw)+.5)*6/KH; gy=CB[1]+(np.arange(sh)+.5)*6/KH; FL=np.full((sh,sw),np.nan)
    for j in range(sh):
        for k in range(sw):
            hh=bv.ray_cast(Vector(t3.CAM),Vector(t3.ray(np.array((gx[k],gy[j])))))
            if hh[0] is not None: q=np.array(hh[0]); dd=q-C; FL[j,k]=flow(np.array([dd@RX]),np.array([dd@BY]),np.array([q[2]]))[0]
    fl=np.where(np.isnan(FL),0,FL); fl=np.asarray(Image.fromarray(fl.astype('f4')).resize((w,h),Image.BICUBIC)); g=np.random.default_rng(3); t=np.convolve(g.normal(size=5000),np.hanning(11)/5.5,'same'); gr=np.interp(fl,np.linspace(-.35,.35,5000),t); im[:,:w]*=(1+.10*np.clip(gr,-2,2))[...,None]
    Image.fromarray(im.clip(0,255).astype(np.uint8)).save(tex); print('hair verts',len(me.vertices)); vg=o.vertex_groups.new(name='head'); vg.add(range(len(me.vertices)),1.,'REPLACE'); return o,tex
if __name__=='__main__':
    import head2 as h; bpy.ops.wm.read_factory_settings(use_empty=True); em='emit' in sys.argv; hd,eyes,V,B=h.build(); hd.data.materials.append(h.flatm('MarshSkin',h.TEX+'m2_skin.png',em)); [h.eyeball(e,h.flatm('MarshEye',h.TEX+'m2_eye.png',em,.12,.5)) for e in eyes]
    o,t=build(); o.data.materials.append(h.flatm('MarshHair',t,em,.5,.3)); 
    if not em: look((395,215,535,360),6,'/tmp/mm/hr.png',samples=8,h=1000)
    else: look((395,215,535,360),6,'/tmp/mm/hr.png',samples=4,h=1000)
