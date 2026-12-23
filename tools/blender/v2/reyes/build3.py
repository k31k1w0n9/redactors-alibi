"""build3.py [head hair suit hands glasses]  -> /tmp/mm/rparts/*.pkl"""
from head3 import *; import suit3,parts,extras2 as x,coat2,head2 as h2; from scipy.ndimage import distance_transform_edt as dte
parts.PD='/tmp/mm/rparts/'; os.makedirs(parts.PD,exist_ok=True); from parts import store,fetch; TX='/home/user/work/tex/'; SPH=None
def tieclip(k,s,z=1.198,x0=-.021,x1=.017,hh=.0021,th=.0024):
    """the red tie clip as a slim bar that follows the tie, at the usual height on the chest"""
    from mathutils.bvhtree import BVHTree; from mathutils import Vector
    T=BVHTree.FromPolygons([tuple(map(float,c)) for c in s['co']],[tuple(int(i) for i in f) for f in s['F']]); X=np.linspace(x0,x1,15); y=np.array([T.ray_cast(Vector((x_,-1,z)),Vector((0,1,0)))[0].y for x_ in X]); y=np.minimum(y,np.convolve(np.pad(y,2,'edge'),np.ones(5)/5,'valid')); V=[];F=[]; n=len(X)
    for x_,y_ in zip(X,y): V+=[(x_,y_+.0006,z-hh),(x_,y_-th,z-hh*.8),(x_,y_-th,z+hh*.8),(x_,y_+.0006,z+hh)]
    for i in range(n-1):
        for j in range(4): a=4*i+j; b=4*i+(j+1)%4; F.append((a+4,b+4,b,a))
    F+=[(0,1,2,3),(4*n-1,4*n-2,4*n-3,4*n-4)]; o=dict(k); o['co']=np.array(V); o['F']=[list(f) for f in F]; o['w']=np.repeat(np.asarray(k['w'])[:1],len(V),0) if len(np.shape(k['w']))==2 and np.shape(k['w'])[0] else k['w']
    if 'uv' in o: o['uv']=np.zeros((sum(map(len,F)),2)) if len(k['uv']) else k['uv']
    return o
def mk(name,q,groups=None):
    o=mesh(name,q['co'],q['F'],None,q['uv'] if len(q['uv']) else None)
    if groups:
        W=q['w']/np.maximum(q['w'].sum(1,keepdims=True),1e-9); G={g:np.zeros(len(q['co'])) for g in groups}
        for i,n in enumerate(q['names']): G[n if n in groups else 'spine_03']+=W[:,i]
        for g,w in G.items():
            vg=o.vertex_groups.new(name=g); [vg.add([int(i)],float(w[i]),'REPLACE') for i in np.nonzero(w>.004)[0]]
    return o
def sub(o,l=1): md=o.modifiers.new('s','SUBSURF'); md.levels=l; bpy.context.view_layer.objects.active=o; bpy.ops.object.modifier_apply(modifier='s')
def thin(o,r): md=o.modifiers.new('d','DECIMATE'); md.ratio=r; bpy.context.view_layer.objects.active=o; bpy.ops.object.modifier_apply(modifier='d')
def bake(ob,out,n=2048):
    lin,srg=h2.lin,h2.srg; T,lv,uv,co,no=h2.tri_uv(ob); P2=uv*[n,-n]+[0,n]; pn,hit=h2.raster(P2,np.c_[co[lv],no[lv]],T,n); Pq=pn[...,:3]; N=pn[...,3:]; N/=np.maximum(np.linalg.norm(N,axis=2,keepdims=True),1e-9); U=t3.proj(Pq); vd=t3.CAM-Pq; vd/=np.maximum(np.linalg.norm(vd,axis=2,keepdims=True),1e-9); fc=(N*vd).sum(2)
    bv=BVHTree.FromPolygons([Vector(v) for v in co],[tuple(lv[t]) for t in T]); vis=np.zeros(len(co))
    for i,(p,q) in enumerate(zip(co,no)): d=Vector(t3.CAM-p); L=d.length; d.normalize(); r=bv.ray_cast(Vector(p)+Vector(q)*.0012,d,L); vis[i]=r[0] is None
    vs,_=h2.raster(P2,vis[lv][:,None],T,n); can=face_canvas(None); col=h2.bil(can,U,FB[0],FB[1],FK); far=sm(509,516,U[...,0]); see=vs[...,0]*(sm(.02,.22,fc)*(1-far)+sm(.12,.36,fc)*far)
    eye=(N[...,1]<.35)&(((U[...,0]>474)&(U[...,0]<493)&(U[...,1]>350)&(U[...,1]<361))|((U[...,0]>504)&(U[...,0]<515.5)&(U[...,1]>350)&(U[...,1]<361))); see=np.where(eye,1.,see)
    base=cv.rgb('#B4957F')/255; under=cv.rgb('#5B463A')/255; k=np.clip(sm(-.2,-.7,N[...,2])+sm(.02,.07,Pq[...,1])*.7,0,1)[...,None]; plain=base*(1-k)+under*k
    mir=Pq*[-1,1,1]; img=lin(plain)*(1-see[...,None])+lin(col)*see[...,None]; wt=(see>.55)&hit; num=np.stack([gf(lin(col)[...,i]*wt,6) for i in range(3)],-1); den=gf(wt.astype(float),6)[...,None]; near=np.clip(den*6,0,1)*(1-np.clip(see/.55,0,1))[...,None]*hit[...,None]; img=img*(1-near)+num/np.maximum(den,1e-4)*near
    ii=dte(~hit,return_distances=False,return_indices=True); img=img[ii[0],ii[1]]; np.savez_compressed('/tmp/mm/rheadmaps.npz',see=see.astype('f2'),U=U.astype('f4'),hit=hit); Image.fromarray((srg(img).clip(0,1)*255+.5).astype(np.uint8)).save(out)
def fituv(o):
    l=o.data.uv_layers[0].data; u=np.array([d.uv for d in l]); a,b=u.min(0),u.max(0); print('uv box',a,b); u=.01+.98*(u-a)/(b-a).max(); l.foreach_set('uv',u.ravel())
def make(which):
    arm,B,P,D=posed(); q=head_mesh(P); GR=['neck_01','head','spine_03']
    clean=lambda:bpy.ops.wm.read_factory_settings(use_empty=True)
    if 'head' in which:
        clean(); o=mk('ReyesHead',q,GR); sub(o); fituv(o); bake(o,TX+'r3_skin.png'); L=[o]; e=P['low-poly']; lab=M.islands(e); s=open('/home/user/work/src2/head2.py').read()
        a=np.asarray(Image.open(TX+'m2_eye.png')) if os.path.exists(TX+'m2_eye.png') else None
        for sd,sg in (('r',-1),('l',1)):
            pts=e['co'][np.sign(e['co'][:,0])==sg]; so=np.linalg.lstsq(np.c_[2*pts,np.ones(len(pts))],(pts*pts).sum(1),rcond=None)[0]; c=so[:3]; r=math.sqrt(so[3]+c@c); print('eye',sd,np.round(c,4),round(r,4),np.round(t3.proj(c),1)); r*=1.0; g=np.array([-.10,-1,.0]); g/=np.linalg.norm(g); o=h2.eyeball(dict(side=sd,r=r,c=c,look=g),None); o.name='ReyesEye_'+sd; L.append(o)
        eye_tex(TX+'r3_eye.png'); store('head',L)
    if 'hair' in which: clean(); v,F=hair(q); hair_canvas(TX+'r3_hair.png'); o=mesh('ReyesHair',v,F); hair_finish(o); store('hair',[o])
    if 'glasses' in which: clean(); store('glasses',glasses(None))
    if 'suit' in which:
        clean(); s=P['toigo_male_suit_tie_and_jacket']; s=M.pick(s,s['co'][:,2]>.99); c_=s['co']; ax_=np.abs(c_[:,0]); c_[:,2]+=.015*sm(.10,.165,ax_)*sm(1.235,1.30,c_[:,2]); 
        for sd in 'rl':
            wr=(D['hand_'+sd]@np.append(B['hand_'+sd]['h'],1))[:3]; el=(D['lowerarm_'+sd]@np.append(B['lowerarm_'+sd]['h'],1))[:3]; f=(el-wr)/np.linalg.norm(el-wr); t=(c_-wr)@f; ra=c_-wr-t[:,None]*f; rr=np.linalg.norm(ra,axis=1); near_=(t<.09)&(t>-.05)&(rr<.09); mid=ra[near_&(t<.03)].mean(0); k_=.07*sm(.085,.01,t)*near_; c_-=((ra-mid)*k_[:,None])
        c_[:,0]+=np.sign(c_[:,0])*.006*sm(.12,.17,ax_)*sm(1.20,1.28,c_[:,2]); o=mk('ReyesSuit',s); x.picuv(o,suit3.CB); suit3.paint(TX+'r3_suit.png'); L=[o]; b=P['Reyes_Body']
        L.append(mk('ReyesTieClip',tieclip(P['Reyes_CrimsonTieClip'],s)))
        for sd in 'rl':
            wr=(D['hand_'+sd]@np.append(B['hand_'+sd]['h'],1))[:3]; el=(D['lowerarm_'+sd]@np.append(B['lowerarm_'+sd]['h'],1))[:3]; f=(el-wr)/np.linalg.norm(el-wr); kk=np.linalg.norm(b['co']-wr,axis=1)<.13; tq=M.pick(b,kk); tq['uv']=np.zeros((0,2)); to=mk('tmp',tq); sub(to,3); X=np.array([v.co for v in to.data.vertices]); bpy.data.objects.remove(to); av=(X-wr)@f; am=np.sort(av)[-40:].mean(); print('arm skin ends',round(float(am),4)); sl=X[(av>am-.012)&(av<=am)]; X=np.vstack([X[av<=am]]+[sl+f*t for t in np.arange(0,.075,.006)]+[sl-f*t for t in np.arange(0,.03,.006)*(am<.02)]); c=coat2.wristcuff('ReyesShirtCuff_'+sd,X,wr,f,(-.021,.030),dict(r=.0030,l=.0036)[sd],.0018)
            c.data.uv_layers.new(name='UVMap') if not c.data.uv_layers else None; z=np.array([v.co[2] for v in c.data.vertices]); z=(z-z.min())/(z.max()-z.min()); H=(suit3.CB[3]-suit3.CB[1])*suit3.KH; Wd=(suit3.CB[2]-suit3.CB[0])*suit3.KH
            for p in c.data.polygons:
                for l in p.loop_indices: c.data.uv_layers[0].data[l].uv=(1-12/Wd,1-(20+150*(1-z[c.data.loops[l].vertex_index]))/H)
            L.append(c)
        store('suit',L)
    if 'hands' in which:
        clean(); b=P['Reyes_Body']; ix=[i for i,n in enumerate(b['names']) if n.split('_')[0] in ('hand','index','middle','ring','pinky','thumb','lowerarm')]; keep=b['w'][:,ix].sum(1)>.6; keep&=(b['co'][:,1]<-.24); h_=M.pick(b,keep); h_['uv']=np.zeros((0,2)); o=mk('ReyesHands',h_); sub(o); thin(o,.4); ramp(o); store('hands',[o])
def ramp(o):
    """hands: painted steps from light to shade, by how each spot faces the lamp"""
    me=o.data; n=np.array([v.normal for v in me.vertices]); co=np.array([v.co for v in me.vertices]); Ld=np.array([.50,-.35,.80]); Ld/=np.linalg.norm(Ld); t=n@Ld; low=np.clip((co[:,2]-DZ)/.03,0,1); t=t*(.55+.45*low)-.35*(1-low); E=np.array([e.vertices[:] for e in me.edges]); s=t.copy()
    for _ in range(2): a=np.zeros(len(t)); c=np.zeros(len(t)); np.add.at(a,E[:,0],s[E[:,1]]); np.add.at(a,E[:,1],s[E[:,0]]); np.add.at(c,E[:,0],1); np.add.at(c,E[:,1],1); s=.5*s+.5*a/np.maximum(c,1)
    u=np.clip(.5+.5*s,.01,.99); me.uv_layers.new(name='UVMap') if not me.uv_layers else None
    for l in me.loops: me.uv_layers[0].data[l.index].uv=(u[l.vertex_index],.5)
    xs=np.linspace(0,1,512); st_=[(0,'#33241D'),(.33,'#46332A'),(.44,'#5A4437'),(.50,'#8A6857'),(.62,'#987A69'),(.70,'#B79984'),(.86,'#C6A997'),(1,'#D6BDAE')]; K=np.array([cv.rgb(c) for _,c in st_]); T=np.array([s for s,_ in st_]); im=np.stack([np.interp(xs,T,K[:,i]) for i in range(3)],-1); Image.fromarray(np.repeat(im[None],16,0).clip(0,255).astype(np.uint8)).save(TX+'r3_hands.png')
def eye_tex(out,n=512):
    y,x_=np.mgrid[0:n,0:n]; x_=(x_+.5)/n*2-1; y=1-(y+.5)/n*2; r=np.hypot(x_,y); s=lambda a,b,v:sm(a,b,v)[...,None]; c=np.ones((n,n,3))*cv.rgb('#B3A9A2'); c=c*(1-s(.05,.42,y)*.75)+cv.rgb('#352A29')*s(.05,.42,y)*.75; c=c*(1-s(.25,.62,np.abs(x_))*.45)+cv.rgb('#5A4643')*s(.25,.62,np.abs(x_))*.45
    R=.40; ir=1-s(R-.02,R+.02,r); a=np.arctan2(y,x_); fib=(.5+.5*np.sin(a*23+3*np.sin(a*7)))[...,None]; I=cv.rgb('#2A1C15')*(1-.3*fib)+cv.rgb('#4A3324')*.3*fib; I=I*(1-.5*s(0,.30,y))+cv.rgb('#7A5638')*(.45*sm(-.05,-.26,y)*sm(.33,.2,r))[...,None]; g=s(R-.10,R-.01,r); I=I*(1-g*.75)+cv.rgb('#17100D')*g*.75; c=c*(1-ir)+I*ir; pu=1-s(.145,.175,r); c=c*(1-pu)+cv.rgb('#0B0908')*pu; gl=1-s(.035,.06,np.hypot(x_-.085,y-.13)); c=c*(1-gl)+cv.rgb('#D8E0E4')*gl; Image.fromarray(c.clip(0,255).astype(np.uint8)).save(out)
def hair_finish(o):
    me=o.data; bpy.context.view_layer.objects.active=o; md=o.modifiers.new('c','CORRECTIVE_SMOOTH'); md.iterations=2; md.factor=.4; bpy.ops.object.modifier_apply(modifier='c'); md=o.modifiers.new('d','DECIMATE'); md.ratio=min(1,24000/len(me.polygons)); bpy.ops.object.modifier_apply(modifier='d')
    import bmesh as B_; bm=B_.new(); bm.from_mesh(me); seen=set(); gs=[]; bm.verts.ensure_lookup_table()
    for s in bm.verts:
        if s in seen: continue
        q=[s]; seen.add(s); g=[]
        while q:
            a=q.pop(); g.append(a)
            for e in a.link_edges:
                b=e.other_vert(a)
                if b not in seen: seen.add(b); q.append(b)
        gs.append(g)
    gs.sort(key=len); [B_.ops.delete(bm,geom=g,context='VERTS') for g in gs[:-1]]; B_.ops.recalc_face_normals(bm,faces=bm.faces); bm.to_mesh(me); bm.free(); me.polygons.foreach_set('use_smooth',[True]*len(me.polygons)); me.update()
    co=np.array([v.co for v in me.vertices]); no=np.array([v.normal for v in me.vertices]); vd=t3.CAM-co; vd/=np.linalg.norm(vd,axis=1)[:,None]; U=t3.proj(co); fc=(no*vd).sum(1); s2=t3.proj(co+no*.004)-U; s2/=np.maximum(np.linalg.norm(s2,axis=1),1e-6)[:,None]; U=U-s2*(3.5*np.clip((.45-fc)/.45,0,1)**1.5)[:,None]; HBX=(426,288,526,390); uv=(U-[HBX[0],HBX[1]])/[HBX[2]-HBX[0],HBX[3]-HBX[1]]
    me.uv_layers.new(name='UVMap') if not me.uv_layers else None; ul=me.uv_layers[0].data
    for p in me.polygons:
        w=t3.CAM-np.array(p.center); fr=np.array(p.normal)@w>-.35*np.linalg.norm(w)
        for l in p.loop_indices: i=me.loops[l].vertex_index; ul[l].uv=(uv[i,0].clip(.002,.998)*.5,1-uv[i,1].clip(.002,.998)) if fr else (.5+.5*((co[i,1]*4)%1)*.98,.5)
if __name__=='__main__': make(sys.argv[1:])
