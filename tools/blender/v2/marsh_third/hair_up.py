"""Marsh's hair pinned up, after Keiki's pictures 9 and 10 of 26 December: side parting, combed back over the ear, a coil at the back of her head.
Same way as hair2.py: one smooth solid cut to an outline. The paint is computed: strands follow the comb, light falls across them."""
import sys; sys.path[:0]=['/home/user/work/src','/home/user/work/src2']
import hair2 as H; from hair2 import *
from mathutils.bvhtree import BVHTree; from mathutils import Vector
OUTU=[(447.4,236.2),(445,235.2),(441,235.6),(434,238),(428,243.6),(423,250.5),(419.2,258.5),(417,267),(415.6,276),(415.6,285),(417,296),(421,307),(428,316),(436,324),(444,330),(470,334),(500,326),(510.5,316),(515,308),(519.2,298),(521.4,286),(522.0,278),(520.5,271),(518,262),(515,254.5),(507,246),(498,237),(489,230),(477,227),(466,226.2),(456,227),(450,231.5)]
WINU=[(465.5,254.2),(470,254.8),(482,255.5),(491,257.5),(495,262),(500.5,270),(506.5,280.5),(509.3,290),(511.0,298),(512.2,308),(518,318),(522,340),(496,372),(446,372),(444.4,341),(443.5,335),(442.5,328),(442,325),(440,321.5),(434,319.5),(427.4,313),(424,302.5),(422.8,297),(423.8,291),(428,287.4),(431.5,288),(434.5,292),(437.6,297.0),(440,293),(441,287),(443.5,282),(449,274),(453.5,266.5),(458,260.5)]
Zc=[1.40,1.45,1.48,1.51,1.55,1.60,1.640,1.667,1.686,1.695]; Ac=[.050,.058,.070,.084,.097,.095,.080,.058,.034,.004]; Fc=[.09,.10,.108,.112,.112,.109,.094,.070,.042,.006]; Bc=[.060,.074,.086,.094,.100,.100,.088,.064,.040,.006]
BUN=t3.on_y(np.array((423.0,305.0)),.080); BR=np.array([.042,.034,.041]); TOPZ=1.685
AX=np.array([-.62,.72,.10]); AX/=np.linalg.norm(AX)                                                   # the coil turns round this axis, it looks back and to her right
E1=np.cross(AX,[0,0,1.]); E1/=np.linalg.norm(E1); E2=np.cross(E1,AX)
def comb(P):
    """strand number: the same number all along one strand, from the parting back to the coil"""
    d=P-C; X,Y,Z=d@RX,d@BY,P[...,2]; near=X<-.034; drop=np.maximum(0,TOPZ-Z); return np.where(near,Y-1.25*drop*sm(0,.03,drop),Y-.95*drop*sm(0,.05,drop))
def coil(P): d=P-BUN; a,b=d@E1,d@E2; return np.hypot(a,b)+.0135*np.arctan2(b,a)/(2*np.pi)
def in_bun(P): return np.sqrt((((P-BUN)/BR)**2).sum(-1))<1.10
def number(P): return np.where(in_bun(P),coil(P)*1.+3.,comb(P))
def locks(P):
    a,i=lockdepth(comb(P),4,.0140); b,j=lockdepth(coil(P),9,.0088); return np.where(in_bun(P),b,a)
def solid(h=.0026):
    ax=[np.arange(-.175,.165,h),np.arange(-.21,.165,h),np.arange(1.415,1.705,h)]; G=np.stack(np.meshgrid(*ax,indexing='ij'),-1); P=G.reshape(-1,3); d=P-C; X,Y,Z=d@RX,d@BY,P[:,2]; U=t3.proj(P); px=((P-t3.CAM)@t3.F)/t3.f
    a=np.interp(Z,Zc,Ac); b=np.where(Y<0,np.interp(Z,Zc,Fc),np.interp(Z,Zc,Bc)); a=a*(1+.12*sm(1.50,1.58,Z)*sm(.03,.07,X)); r=(np.abs(X/a)**2.3+np.abs(Y/b)**2.3)**(1/2.3); env=(r-1)*np.minimum(a,b)*.9; env=smax(env,Z-1.692,.02); env=smax(env,1.462-Z,.012)
    env=env-(.0013*sm(1.675,1.60,Z)+.0007)*(lockdepth(comb(P),4,.0140)[0]-.6)-.0011*np.sin(comb(P)*97+2.1*np.sin(comb(P)*41)); pd=np.abs(X-(-.034+.02*(Y+.05))); env=env+.010*np.exp(-(pd/.0075)**2)*sm(1.60,1.64,Z)*sm(.055,.02,Y)
    o=at2(sdf2(OUTU),U)*px; w=at2(sdf2(WINU),U)*px; f=smax(env,o+.0004,.010); dp=d@t3.F; f=smax(f,-np.maximum(w,dp-.012),.004)
    X2=(X)/.074; Y2=(Y-.0)/.074; inn=(np.sqrt(X2**2+Y2**2)-1)*.074; inn=smax(inn,Z-1.500,.02); f=smax(f,-inn,.006)
    # far side: combed back beside the temple, never in front of the cheek
    yc=.034+.10*sm(1.55,1.62,Z); f=smax(f,-(Y+yc)-.12*(1-sm(.0,.035,X)),.010)
    q=(P-BUN)/BR; rr=np.linalg.norm(q,axis=1); bun=(rr-1)*BR.min(); ld,_=lockdepth(coil(P),9,.0088); bun=bun-.0026*(ld-.55); k=np.linalg.norm(np.c_[(P-BUN)@E1,(P-BUN)@E2],axis=1); bun=bun+.006*np.exp(-(k/.006)**2)*(((P-BUN)@AX)>0)
    f=-smax(-f,-bun,.0035); f=gaussian_filter(f.reshape(G.shape[:3]),.62); v,F,_,_=marching_cubes(f,0); return np.array([a_[0] for a_ in ax])+v*h,F[:,::-1],f,ax,h
L1=np.array([.62,-.46,.64]); L1/=np.linalg.norm(L1); L2=np.array([.90,.38,.22]); L2/=np.linalg.norm(L2)       # window light from the visitor's right, and a cool rim from behind
def shade(P,N,seed=5):
    """colour of the hair at places P with normals N"""
    e=.0012; g=np.stack([(number(P+np.eye(3)[k]*e)-number(P-np.eye(3)[k]*e)) for k in range(3)],-1); T=np.cross(N,g); T/=np.maximum(np.linalg.norm(T,axis=-1),1e-9)[...,None]; V=t3.CAM-P; V/=np.linalg.norm(V,axis=-1)[...,None]
    s=number(P); r=np.random.default_rng(seed); fine=np.interp(s,np.linspace(-.5,3.3,24000),np.convolve(r.normal(size=24000),np.hanning(7)/3.5,'same')); wide=np.interp(s,np.linspace(-.5,3.3,2400),np.convolve(r.normal(size=2400),np.hanning(5)/2.5,'same')); ld=locks(P)
    def spec(L,p,sh):
        h=L+V; h/=np.linalg.norm(h,axis=-1)[...,None]; t=T+N*(sh+.05*fine+.09*wide)[...,None]; t/=np.linalg.norm(t,axis=-1)[...,None]; th=(t*h).sum(-1); return np.sqrt(np.clip(1-th*th,0,1))**p*np.clip((N@L)*1.6+.15,0,1)
    # soft hair, not a helmet: nearly black, warm, with many thin strands and only one weak band of light
    dif=np.clip(N@L1*.6+.4,0,1); rim=np.clip(N@L2,0,1)**1.5*np.clip(1-(N*V).sum(-1),0,1)**1.2; tuftv=np.interp(s,np.linspace(-.5,3.3,900),np.convolve(r.normal(size=900),np.hanning(5)/2.5,'same'))
    rgb=lambda h_:cv.rgb(h_)/255.; c=rgb('#121216')*np.ones(P.shape)+rgb('#1C1C20')*(dif*(.75+.25*ld))[...,None]; c=c+rgb('#3E4046')*(spec(L1,9,.12)*np.clip(N@L1,0,1)**1.4)[...,None]*.55+rgb('#46566A')*rim[...,None]*.62
    c*=(1+.17*fine+.12*wide+.10*tuftv)[...,None]*(.86+.14*np.clip(ld*1.5,0,1))[...,None]; d=P-C; x_,y_=d@RX,d@BY; pd=np.abs(x_-(-.034+.02*(y_+.05))); top=sm(1.60,1.635,P[...,2])*sm(.06,.03,y_); k=(sm(.017,.004,pd)*top)[...,None]; flat=rgb('#0F1216')*np.ones(P.shape); c=c*(1-k)+flat*k; q=(sm(.0032,.0012,pd)*top*sm(.04,.0,y_))[...,None]; c=c*(1-q)+rgb('#30241F')*q; return c.clip(0,1)*255
def wisps(o,n=34,seed=12):
    """loose strands that stand off the head a little: along the outline, at the nape, two at the temple"""
    from lib import tube; from lib import mat; me=o.data; co=np.array([x.co for x in me.vertices]); no=np.array([x.normal for x in me.vertices]); V=t3.CAM-co; V/=np.linalg.norm(V,axis=1)[:,None]; r=np.random.default_rng(seed); e=.0012; Q=[]
    near=np.abs((no*V).sum(1))<.22; bun=in_bun(co); up=(co[:,2]>1.60)&~bun; pools=[np.where(near&up&(co[:,1]<.05))[0],np.where(near&bun)[0],np.where((co[:,2]<1.50)&~bun&((no*V).sum(1)>-.2)&(co[:,1]>.0))[0]]
    for k in range(n):
        pool=pools[0 if k<n*.52 else 1 if k<n*.80 else 2]
        if not len(pool): continue
        i=int(r.choice(pool)); p,N=co[i].copy(),no[i]; g=np.array([number(p+np.eye(3)[q]*e)-number(p-np.eye(3)[q]*e) for q in range(3)]); T=np.cross(N,g); T/=max(np.linalg.norm(T),1e-9); T*=np.sign(T[1]+1e-6)*float(r.choice([1,1,1,-1])); L=float(r.uniform(.022,.055)); lift=float(r.uniform(.0015,.0055)); side=np.cross(T,N)*float(r.normal(0,.006)); down=np.array([0,0,-1.])*float(r.uniform(0,.010))
        P_=[p-N*.0012+T*L*t+N*(lift*math.sin(math.pi*min(1,t*.8))+.0004)+side*t*t+down*t*t*t-N*np.dot(T,T)*L*L*t*t*3.2 for t in np.linspace(0,1,9)]; Q.append(P_)
    for pic,y0 in ((((437.4,287),(436.4,297),(438.6,306),(442.8,313)),-.066),(((440.4,284),(440.0,294),(443.0,302)),-.070),(((443.6,318),(445.0,326),(449.6,333)),.012),(((441.0,316),(440.6,325),(443.0,334),(448,340)),.020)):   # two at the temple, two at the neck
        P_=[t3.on_y(np.array(q,float),y0-.004*k) for k,q in enumerate(pic)]; P_=np.array(P_); t=np.linspace(0,len(P_)-1,10); Q.append([np.array([np.interp(x,range(len(P_)),P_[:,q]) for q in range(3)]) for x in t])
    m=mat('tmp',color='#101014'); W=[tube('w',[tuple(q) for q in P_],[float(x) for x in .00062*(1-.75*np.linspace(0,1,len(P_)))],m,5) for P_ in Q]; from lib import join; w=join('MarshHairLoose',W); w.data.materials.clear(); d=w.data.uv_layers[0].data if w.data.uv_layers else w.data.uv_layers.new(name='UVMap').data
    for l in d: l.uv=(.25,.35)
    vg=w.vertex_groups.new(name='head'); vg.add(range(len(w.data.vertices)),1.,'REPLACE'); w['mat']=''; return w
def build(tex='/home/user/work/tex/m2_hairup.png'):
    v,F,fld,ax,h=solid(); o=mesh('MarshHair',v,F); bpy.context.view_layer.objects.active=o; md=o.modifiers.new('c','CORRECTIVE_SMOOTH'); md.iterations=2; md.factor=.4; bpy.ops.object.modifier_apply(modifier='c'); md=o.modifiers.new('d','DECIMATE'); md.ratio=min(1,30000/len(F)); bpy.ops.object.modifier_apply(modifier='d')
    import bmesh as B; me=o.data; bm=B.new(); bm.from_mesh(me); B.ops.triangulate(bm,faces=bm.faces); bm.verts.ensure_lookup_table(); seen=set(); parts=[]
    for s in bm.verts:
        if s in seen: continue
        q=[s]; seen.add(s); g=[]
        while q:
            a=q.pop(); g.append(a)
            for e in a.link_edges:
                b=e.other_vert(a)
                if b not in seen: seen.add(b); q.append(b)
        parts.append(g)
    parts.sort(key=len); print('pieces',[len(p) for p in parts][-4:]); [B.ops.delete(bm,geom=g,context='VERTS') for g in parts[:-1]]; B.ops.recalc_face_normals(bm,faces=bm.faces); bm.to_mesh(me); bm.free(); me.polygons.foreach_set('use_smooth',[True]*len(me.polygons)); me.update()
    co=np.array([x.co for x in me.vertices]); no=np.array([x.normal for x in me.vertices]); vd=t3.CAM-co; vd/=np.linalg.norm(vd,axis=1)[:,None]; U=t3.proj(co); fc=(no*vd).sum(1); s2=t3.proj(co+no*.004)-U; s2/=np.maximum(np.linalg.norm(s2,axis=1),1e-6)[:,None]; U=U-s2*(3.0*np.clip((.45-fc)/.45,0,1)**1.5)[:,None]
    uvf=(U-[CB[0],CB[1]])/[CB[2]-CB[0],CB[3]-CB[1]]; me.uv_layers.new(name='UVMap'); ul=me.uv_layers[0].data; d=co-C; bx=np.c_[(np.arctan2(d@RX,-(d@BY))/(2*np.pi)+.5),(co[:,2]-1.40)/.30]
    for p in me.polygons:
        n=np.array(p.normal); w=t3.CAM-np.array(p.center); fr=n@w>-.35*np.linalg.norm(w); idx=[me.loops[l].vertex_index for l in p.loop_indices]; u=bx[idx,0]; wrap=u.max()-u.min()>.5
        for l,i in zip(p.loop_indices,idx): ul[l].uv=((uvf[i,0]*.5,1-uvf[i,1])) if fr else (.5+.5*min(.999,((bx[i,0]+1) if wrap and bx[i,0]<.5 else bx[i,0])*.96),bx[i,1])
    gr=np.stack(np.gradient(fld,h),-1); lo=np.array([a[0] for a in ax]); normal=lambda P:(lambda q:q/np.maximum(np.linalg.norm(q,axis=-1),1e-9)[...,None])(np.stack([map_coordinates(gr[...,k],((P-lo)/h).reshape(-1,3).T,order=1,mode='nearest').reshape(P.shape[:-1]) for k in range(3)],-1))
    w,hh=(CB[2]-CB[0])*KH,(CB[3]-CB[1])*KH; q=2; sw,sh=w//q,hh//q; gx,gy=np.meshgrid(CB[0]+(np.arange(sw)+.5)*q/KH,CB[1]+(np.arange(sh)+.5)*q/KH); R=t3.ray(np.stack([gx,gy],-1).reshape(-1,2)); bv=BVHTree.FromPolygons([Vector(p) for p in co],[tuple(p.vertices) for p in me.polygons]); cam=Vector(t3.CAM)
    hit=np.array([(lambda k:k if k is not None else (np.nan,)*3)(bv.ray_cast(cam,Vector(r))[0]) for r in R]).reshape(sh,sw,3); ok=~np.isnan(hit[...,0]); ii=distance_transform_edt(~ok,return_distances=False,return_indices=True); hit=hit[ii[0],ii[1]]; a=shade(hit,normal(hit))
    im=np.zeros((hh,2*w,3)); im[:,:w]=np.asarray(Image.fromarray(a.astype(np.uint8)).resize((w,hh),Image.BICUBIC))
    ph=(np.arange(w)+.5)/w/.96*2*np.pi-np.pi; zz=1.40+.30*(1-(np.arange(hh)+.5)/hh); PH,ZZ=np.meshgrid(ph[::4],zz[::4]); org=np.array([C[0],C[1],0.]); out=(np.sin(PH)[...,None]*RX-np.cos(PH)[...,None]*BY); O2=org+np.array([0,0,1.])*ZZ[...,None]; S=O2+out*.30
    bh=np.array([(lambda k:k if k is not None else (np.nan,)*3)(bv.ray_cast(Vector(a_),Vector(-b_))[0]) for a_,b_ in zip(S.reshape(-1,3),out.reshape(-1,3))]).reshape(PH.shape+(3,)); ok=~np.isnan(bh[...,0]); ii=distance_transform_edt(~ok,return_distances=False,return_indices=True); bh=bh[ii[0],ii[1]]; im[:,w:]=np.asarray(Image.fromarray(shade(bh,normal(bh)).astype(np.uint8)).resize((w,hh),Image.BICUBIC))
    Image.fromarray(im.clip(0,255).astype(np.uint8)).save(tex); print('hair verts',len(me.vertices),'bun at',BUN); vg=o.vertex_groups.new(name='head'); vg.add(range(len(me.vertices)),1.,'REPLACE'); o['loose']=1; wisps(o); del o['loose']; return o,tex
if __name__=='__main__':
    import head2 as h; from parts import fetch; bpy.ops.wm.read_factory_settings(use_empty=True); em='emit' in sys.argv; T=h.TEX
    S=h.flatm('MarshSkin',T+'m2_skin.png',em); E=h.flatm('MarshEye',T+'m2_eye.png',em,.12,.5); CM=h.flatm('MarshCloth',T+'m2_coat.png',em,.85,.15)
    for q in fetch('head'): q.data.materials.append(E if 'Eye' in q.name else S)
    for q in fetch('coat'): q.data.materials.append(CM)
    o,t=build(); o.data.materials.append(h.flatm('MarshHair',t,em,.5,.3)); look((385,205,545,375),6,'/tmp/mm/up.png',samples=8,h=1100)
    if 'turn' in sys.argv:
        from mview import setup; from mathutils import Vector as V_
        for k,e in enumerate(((-1.6,-.5,1.62),(-.9,1.4,1.7),(1.5,-1.1,1.6))): setup(cam=(V_(e),V_((.02,0,1.54)),12),res=(700,700),samples=8,out=f'/tmp/mm/up{k}.png')
