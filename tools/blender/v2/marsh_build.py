"""builds the whole new Marsh and writes glb/char_marsh_1968_v2.glb.   marsh_build.py [shot] [export]"""
from marsh_hair import *
from lib import mat,img,sphere,lathe,_finish,new
from mathutils.bvhtree import BVHTree
ARGS=sys.argv[1:]
def move(c,mean):
    k=smooth(1.385,1.47,c[:,2])[:,None]; pv=np.array([0,-.03,1.40]); return pv+(c-pv)*(1+.12*k)+mean*k
MEAN=np.array([0,.020,-.026])
def make_head(P):
    b=weld(P['Marsh_Body']); head=pick(b,b['co'][:,2]>1.3); hands=pick(b,b['co'][:,2]<1.3); ey=weld(P['Marsh_Body.low-poly']); c0=move(head['co'],np.zeros(3)); A,M,N=solve(c0,head['F'])
    M2=M-MEAN; M2[:,0]=np.clip(M2[:,0],-.009,.009); keep=np.array([n!='wing' for n in N]); A=A[keep]+MEAN; M2=M2[keep]
    def face(c): q=move(c,MEAN); k=smooth(1.40,1.44,q[:,2])[:,None]; return q+(warp(q,A,M2,.019,.012)-q)*k
    c=face(head['co']); far=np.ones(len(c))
    for s in (-1,1): far*=smooth(.0155,.0235,np.linalg.norm((c-[s*.0335,-.118,1.547])*[1,.4,1.45],axis=1))
    far*=smooth(.024,.036,np.linalg.norm((c-[0,-.13,1.478])*[1,.5,1.3],axis=1))*smooth(.018,.030,np.linalg.norm((c-[0,-.15,1.508])*[1,.6,1],axis=1))*(1-smooth(.074,.080,np.abs(c[:,0])))*smooth(1.465,1.50,c[:,2])
    jw=smooth(1.488,1.446,c[:,2])*smooth(-.045,-.085,c[:,1])*smooth(1.425,1.436,c[:,2]); c[:,0]*=1-.30*jw
    head['co']=relax(c,head['F'],far,22); head['N']=planes(relax(head['co'],head['F'],far*.9+.05,5),head['F'],s_d=.014); eyes=[]; lab=islands(ey)
    for s in range(lab.max()+1):
        q=ey['co'][lab==s]; so=np.linalg.lstsq(np.c_[2*q,np.ones(len(q))],(q*q).sum(1),rcond=None)[0]; cen=so[:3]; r=math.sqrt(so[3]+cen@cen); fr=face(np.array([[cen[0],cen[1]-r,cen[2]]]))[0]; R2=r*1.12*1.16; eyes.append((fr+np.array([0,R2-.0002,0]),R2))
    return head,hands,eyes
# ---------------- clothes
def inside(P,G):
    r=np.zeros(len(G),bool)
    for a,b in zip(P,np.roll(P,-1,0)):
        k=(a[1]>G[:,1])!=(b[1]>G[:,1]); 
        if a[1]!=b[1]: r^=k&(G[:,0]<(b[0]-a[0])*(G[:,1]-a[1])/(b[1]-a[1])+a[0])
    return r
def tri(poly,step=14):
    """fills an outline (picture grid) with small triangles"""
    from scipy.spatial import Delaunay
    P=np.array(poly,float); B=[]
    for a,b in zip(P,np.roll(P,-1,0)): n=max(1,int(np.linalg.norm(b-a)/step)); B+=[a+(b-a)*i/n for i in range(n)]
    B=np.array(B); lo,hi=B.min(0),B.max(0); X,Y=np.meshgrid(np.arange(lo[0],hi[0],step),np.arange(lo[1],hi[1],step)); G=np.c_[X.ravel(),Y.ravel()]
    G=G[inside(P,G)]; d=np.sqrt(((G[:,None]-B[None])**2).sum(-1)).min(1) if len(G) else np.zeros(0); G=G[d>step*.55]; Q=np.vstack([B,G]); T=Delaunay(Q).simplices; T=T[inside(P,Q[T].mean(1))]
    return Q,T,len(B)
class Surf:
    def __init__(s,*ms): s.b=[BVHTree.FromPolygons([Vector(v) for v in m['co']],m['F']) for m in ms]
    def hit(s,q):
        """first surface point under a pixel of the 1400x1800 close-up"""
        d=t3.ray(t3.crop(q)); best=None
        for b in s.b:
            h=b.ray_cast(Vector(t3.CAM),Vector(d))
            if h[0] is not None and (best is None or h[3]<best[2]): best=(np.array(h[0]),np.array(h[1]),h[3])
        return best
def panel(name,poly,surf,off,thick,m,step=14,mirror=False,deg=3):
    """a flat piece of cloth that lies on the body"""
    Q,T,nb=tri(poly,step); P=[]
    hits=[surf.hit(q) for q in Q]; ok=[h for h in hits if h]; 
    for q,h in zip(Q,hits):
        if h is None: k=np.argmin([np.linalg.norm(q-Q[i]) if hits[i] else 1e9 for i in range(len(Q))]); h=hits[k]
        P.append(h[0])
    P=np.array(P); F=[tuple(int(i) for i in t) for t in T]
    if deg:
        cx,cz=P[:,0].mean(),P[:,2].mean(); bs=lambda x,z:np.stack([((x-cx)*10)**i*((z-cz)*10)**j for i in range(deg+1) for j in range(deg+1-i)],1); W=np.linalg.lstsq(bs(P[:,0],P[:,2]),P[:,1],rcond=None)[0]
        d=t3.ray(t3.crop(Q)); y=bs(P[:,0],P[:,2])@W; y+=min(0,np.percentile(P[:,1]-y,4))-off
        for _ in range(6): R_=t3.CAM+d*((y-t3.CAM[1])/d[:,1])[:,None]; y=.5*y+.5*(bs(R_[:,0],R_[:,2])@W+min(0,np.percentile(P[:,1]-bs(P[:,0],P[:,2])@W,4))-off)
        P=t3.CAM+d*((y-t3.CAM[1])/d[:,1])[:,None]; n=vnormals(P,F); n*=np.sign((n@(-t3.F)).sum())
    else: P=relax(P,F,np.full(len(P),.6),5); n=vnormals(P,F); n*=np.sign((n@(-t3.F)).sum()); P=P+n*off
    V=np.vstack([P+n*thick,P]); N=len(P); G=[]
    for a,b,c in F:
        nn=np.cross(P[b]-P[a],P[c]-P[a]); f=(a,b,c) if nn@n[a]>0 else (a,c,b); G.append(f); G.append(tuple(i+N for i in f[::-1]))
    for i in range(nb): j=(i+1)%nb; G.append((i,j,j+N,i+N))
    if mirror: V=V*[-1,1,1]; G=[g[::-1] for g in G]
    o=new(name,V,G); _finish(o,m,0,angle=40); return o
def spline(P,n):
    P=np.array(P,float); return np.array([tuple(q) for q in np.vstack([_cr(P,t) for t in np.linspace(0,len(P)-1.0001,n)])])
def _cr(P,t):
    i=int(t); u=t-i; E=np.vstack([2*P[0]-P[1],P,2*P[-1]-P[-2]]); a,b,c,d=E[i:i+4]; return .5*((2*b)+(-a+c)*u+(2*a-5*b+4*c-d)*u*u+(-a+3*b-3*c+d)*u**3)
def loft(name,rows,m,thick=.003,angle=40):
    """rows of 3D curves (same length) make one cloth sheet"""
    R=np.array(rows); nr,n,_=R.shape; V=R.reshape(-1,3); F=[(i*n+j,i*n+j+1,(i+1)*n+j+1,(i+1)*n+j) for i in range(nr-1) for j in range(n-1)]; o=new(name,V,F)
    md=o.modifiers.new('s','SOLIDIFY'); md.thickness=thick; md.offset=0; return _finish(o,m,0,angle=angle)
def arr(o):
    me=o.data; c=np.empty(len(me.vertices)*3); me.vertices.foreach_get('co',c); return dict(co=c.reshape(-1,3),F=[tuple(p.vertices) for p in me.polygons])
def build():
    arm,B,P=load(); head,hands,eyes=make_head(P); suit=weld(P['Marsh_Body.toigo_female_double-breasted_suit']); out={}
    XS=np.array([.93,1,1]); 
    for b in B:
        if b not in('head','neck_01'): B[b]['h']=B[b]['h']*XS; B[b]['t']=B[b]['t']*XS
    suit['co']=suit['co']*XS; hands['co']=hands['co']*XS
    lab=islands(suit); big=[i for i in range(lab.max()+1)]; info={i:(int((lab==i).sum()),suit['co'][lab==i].min(0),suit['co'][lab==i].max(0)) for i in big}
    jid=[i for i in big if 1500<info[i][0] and info[i][1][2]>.5][0]; cuffs=[i for i in big if info[i][0]==96]
    jacket=pick(suit,lab==jid); cuff=pick(suit,np.isin(lab,cuffs)); D=pose(B,POSE); [skin(p,D) for p in (jacket,cuff,hands)]
    M=dict(coat=texmat('MarshNavyWool',strip('marsh_navy3','#303C49'),.82,spec=.25),coatd=mat('MarshNavyDark',color='#202D3A',rough=.85,spec=.2),shirt=mat('MarshShirt',color='#C9D3D8',rough=.8,spec=.25),button=mat('MarshButton',color='#2A3440',rough=.45),pin=mat('MarshPinBrass',color='#B08A3E',rough=.35,metal=.8),hole=mat('MarshSeam',color='#18222D',rough=.9))
    M['lapel']=mat('MarshNavyLapel',color='#3A4855',rough=.82,spec=.25)
    # jacket: few broad flat planes, wider sleeves
    ai=[i for i,n in enumerate(jacket['names']) if n.startswith(('upperarm','lowerarm'))]; aw=jacket['w'][:,ai].sum(1)/np.maximum(jacket['w'].sum(1),1e-9); jacket['co']=jacket['co']+vnormals(jacket['co'],jacket['F'])*(.0085*smooth(.35,.9,aw))[:,None]
    c=jacket['co']; tors=(np.abs(c[:,0])<.155)&(c[:,2]<1.24); wz=np.exp(-((c[:,2]-1.085)/.06)**2)*tors; c[:,0]*=1-.09*wz; jacket['co']=relax(c,jacket['F'],np.full(len(c),.8),7); lo=mk('MarshJacket',dict(co=jacket['co'],F=jacket['F']),None); md=lo.modifiers.new('d','DECIMATE'); md.ratio=.17; from lib import apply; apply(lo); lp=arr(lo); bpy.data.objects.remove(lo)
    g=np.random.default_rng(5); vn=vnormals(lp['co'],lp['F']); fn=[]
    for f in lp['F']: q=lp['co'][list(f)]; v=np.cross(q[1]-q[0],q[2]-q[0]); fn.append(v/max(np.linalg.norm(v),1e-12))
    lp['shade']=g.uniform(.95,1.05,len(lp['F'])); lp['N']=np.array([norm(fn[i]*.55+vn[v]*.45) for i,f in enumerate(lp['F']) for v in f]); out['jacket']=mk('MarshJacket',shade_uv(lp),M['coat'],custom=lp['N']); print('jacket faces',len(lp['F']))
    out['cuff']=mk('MarshCuffs',cuff,M['shirt'],custom=planes(cuff['co'],cuff['F'],s_d=.008)); 
    # chest under the open collar
    fr=jacket['co'][(np.abs(jacket['co'][:,0])<.10)&(jacket['co'][:,1]<-.06)&(jacket['co'][:,2]>1.12)&(jacket['co'][:,2]<1.36)]; nk=head['co'][(head['co'][:,1]<-.045)&(head['co'][:,2]<1.415)&(np.abs(head['co'][:,0])<.05)]
    pts=np.vstack([fr+[0,.014,0],nk+[0,.001,0]]); bas=lambda x,z:np.c_[np.ones_like(x),x*x*60,(z-1.28)*8,((z-1.28)*8)**2,((z-1.28)*8)**3,x*x*60*(z-1.28)*8]; co_=np.linalg.lstsq(bas(pts[:,0],pts[:,2]),pts[:,1],rcond=None)[0]
    gx,gz=np.linspace(-.12,.12,25),np.linspace(1.08,1.43,36); GX,GZ=np.meshgrid(gx,gz); chest=np.c_[GX.ravel(),bas(GX.ravel(),GZ.ravel())@co_,GZ.ravel()]; cf=[(i*25+j,i*25+j+1,(i+1)*25+j+1,(i+1)*25+j) for i in range(35) for j in range(24)]; chest=dict(co=chest,F=cf)
    Sc=Surf(chest); Sj=Surf(jacket,chest,head)
    skinm=mat('MarshSkinPlain',color='#CC9C80',rough=.62); out['chest']=panel('MarshChest',[(262,640),(330,625),(480,625),(530,640),(520,730),(470,940),(440,930),(330,760)],Sc,.0,.002,skinm,16,deg=0)
    sh=[(318,735),(372,745),(446,872),(482,985),(470,1000),(400,880),(330,790)]; out['sh1']=panel('MarshShirtL',sh,Sc,.004,.003,M['shirt'],12); out['sh2']=panel('MarshShirtR',[(446,872),(470,775),(500,730),(560,770),(530,860),(482,990)],Sc,.006,.003,M['shirt'],12)
    # lapels
    out['lapR']=panel('MarshLapelR',[(505,800),(560,795),(592,812),(662,886),(600,990),(540,1082),(500,1010),(482,975)],Sj,.004,.0045,M['lapel'],14)
    out['lapL']=panel('MarshLapelL',[(322,775),(218,918),(300,985),(400,1058),(520,1150),(588,1236),(578,1180),(545,1085),(482,975),(400,860),(350,790)],Sj,.007,.005,M['lapel'],14)
    def ring(P): P=np.array(P,float); L=spline(P,15); return np.vstack([L,(L[:-1]*[-1,1,1])[::-1]])
    top=ring([(.042,-.087,1.370),(.052,-.060,1.416),(.057,-.020,1.446),(.047,.024,1.462),(0,.044,1.467)]); low=ring([(.104,-.083,1.358),(.106,-.050,1.394),(.094,.000,1.421),(.062,.047,1.428),(0,.064,1.431)]); mid=(top+low)/2+np.c_[(top+low)[:,0]*.03,(top+low)[:,1]*.03,np.full(len(top),.006)]
    out['collar']=loft('MarshShirtCollar',[top,mid,low],M['shirt'],.003,30)
    ct=ring([(.060,-.101,1.359),(.076,-.050,1.404),(.077,.000,1.428),(.056,.044,1.438),(0,.058,1.442)]); cl=ring([(.142,-.100,1.328),(.147,-.050,1.381),(.126,.004,1.404),(.082,.058,1.406),(0,.081,1.408)]); cm=(ct+cl)/2+np.array([0,0,.005])
    out['coatcollar']=loft('MarshCoatCollar',[ct,cm,cl],M['lapel'],.0045,30)
    # shoulder straps
    jb=BVHTree.FromPolygons([Vector(v) for v in jacket['co']],jacket['F'])
    for sg in (-1,1):
        rows=[]
        for t in np.linspace(0,1,6):
            x=.098+.064*t; hw=.019*(1 if t>.12 else .72); r=[]
            for y in np.linspace(-hw,hw,5): h=jb.ray_cast(Vector((sg*x,-.014-.012*t+y,1.6)),Vector((0,0,-1))); r.append((sg*x,-.014-.012*t+y,(h[0][2] if h[0] else 1.36)))
            rows.append(r)
        R_=np.array(rows); R_[...,2]=R_[...,2].max(1,keepdims=True)*.6+R_[...,2]*.4+.0055; out[f'strap{sg}']=loft('MarshStrap',R_,M['lapel'],.004,30)
    def disc(name,p,n,r,h,m,seg=20):
        o=lathe(name,[(0,0),(r,0),(r,h*.7),(r*.86,h),(r*.70,h*.62),(0,h*.55)],m,seg); Mx=Vector(n).to_track_quat('Z','Y').to_matrix().to_4x4(); Mx.translation=Vector(p); o.data.transform(Mx); return o
    for q in ((375,1262),(550,1248)):
        h=Sj.hit(q); disc('MarshButton',h[0]+h[1]*.002,h[1],.0105,.005,M['button']); d=np.array([h[0][0]*.93,h[0][1]+.004,h[0][2]-.098]); disc('MarshButton',d+[0,-.006,0],[h[1][0]*.6,-1,-.05],.0105,.005,M['button'])
    lb=Surf(arr(out['lapL']),arr(out['lapR'])); h=lb.hit((607,895)); disc('MarshPin',h[0]+h[1]*.0006,h[1],.0086,.0042,M['pin'],24)
    h=lb.hit((290,897)); 
    if h: a_=lb.hit((272,908))[0]; b_=lb.hit((308,884))[0]; from lib import tube; tube('MarshButtonhole',[a_+h[1]*.0004,b_+h[1]*.0004],.0011,M['hole'],6)
    # cuff bands
    at=lambda b_:(D[b_]@np.append(B[b_]['h'],1))[:3]
    for sd in 'lr':
        E,W=at('lowerarm_'+sd),at('hand_'+sd); u=norm(W-E); q=jacket['co']-W; t=q@u; rad=q-t[:,None]*u; r=np.linalg.norm(rad,axis=1); k=(t>-.075)&(t<.03)&(r<.075); e1=norm(np.cross(u,[0,0,1])); e2=np.cross(u,e1); an=np.arctan2(rad[k]@e2,rad[k]@e1); tend=t[k].max(); cen=rad[k&True].mean(0) if False else (rad[k].max(0)+rad[k].min(0))/2
        rr=rad[k]-cen; an=np.arctan2(rr@e2,rr@e1); rl=np.linalg.norm(rr,axis=1); th=np.linspace(-np.pi,np.pi,21); prof=np.array([np.percentile(rl[np.abs(np.angle(np.exp(1j*(an-a0))))<.5],85) if (np.abs(np.angle(np.exp(1j*(an-a0))))<.5).any() else rl.mean() for a0 in th]); prof[-1]=prof[0]; prof=(prof+np.roll(prof[:-1],1).tolist()[0:0].__len__()*0+prof)/2
        rows=[[W+u*(tend+dt)+cen+(e1*math.cos(a0)+e2*math.sin(a0))*(p+g_) for a0,p in zip(th,prof)] for dt,g_ in ((-.052,.0015),(-.050,.0055),(-.022,.0060),(-.004,.0055),(-.001,.0010))]; out['band'+sd]=loft('MarshCuffBand',rows,M['lapel'],.002,30)
    return arm,B,D,head,hands,eyes,out,M,dict(jacket=jacket,chest=chest,Sj=Sj,Sc=Sc)
def finish_scene(head,hands,eyes):
    sk=paint(head,None); others=[arr(o) for o in bpy.data.objects if o.name.startswith(('MarshShirtCollar','MarshJacket'))]; hr=shade_uv(hair(head)); im=np.asarray(Image.open(sk),float)/255
    for p,ms,k_ in ((head,[head,dict(co=hr['co'],F=hr['F'])]+others,.75),(hands,[hands]+[arr(o) for o in bpy.data.objects if o.name.startswith('Case')],1.0)):
        a,hit=ao_layer(p,vertex_ao(p,ms)); f=np.clip((a-.30)/.62,0,1)[...,None]; tint=srgb('#A4583E')/srgb('#DAAA8C'); v=1-(1-f)*k_; im=np.where(hit[...,None],im*(tint*.78*(1-v)+v),im)
    Image.fromarray((np.clip(im,0,1)*255+.5).astype(np.uint8)).save(sk); sm=texmat('MarshSkin',sk,.62); em=texmat('MarshEye',eye_tex(),.15)
    WE['MarshHead']=head; WE['MarshHands']=hands; mk('MarshHead',head,sm,custom=head['N']); hu=dict(hands); mk('MarshHands',hu,sm,custom=planes(hands['co'],hands['F'],s_d=.008,s_ang=.5))
    for i,(C,R2) in enumerate(eyes):
        o=sphere(f'MarshEye{i}',R2,C,None,24,16); me=o.data; me.materials.clear(); me.materials.append(em); g=norm([.10,-1,-.015]); ux=norm(np.cross(g,[0,0,1])); ux=-ux if ux[0]<0 else ux; uz=np.cross(ux,g); uz=uz if uz[2]>0 else -uz
        for l in me.loops: d=np.array(me.vertices[l.vertex_index].co)-C; me.uv_layers[0].data[l.index].uv=(.5+.5*(d@ux)/R2/.98,.5+.5*(d@uz)/R2/.98)
    mk('MarshHair',hr,texmat('MarshHair',strip('marsh_hair3','#2E2E33'),.5,double=True),custom=hr['N'])
def export(arm,B,D,path='/home/user/work/glb/char_marsh_1968_v2.glb'):
    """same skeleton as before, moved to the new pose. Head parts follow the head, clothes the upper body"""
    bpy.context.view_layer.objects.active=arm; arm.hide_set(False); arm.select_set(True); bpy.ops.object.mode_set(mode='EDIT')
    for e in arm.data.edit_bones:
        b=B[e.name]; h,t=[(D[e.name]@np.append(b[k],1))[:3] for k in 'ht']
        if e.name in('neck_01','head'): h,t=move(np.array([h,t]),MEAN)
        r=Matrix([list(x) for x in D[e.name][:3,:3]]); z=r@e.z_axis; e.head=h; e.tail=t; e.align_roll(z)
    bpy.ops.object.mode_set(mode='OBJECT'); n=0
    for o in list(bpy.data.objects):
        if o.type!='MESH' or not o.name.startswith('Marsh'): continue
        p=WE.get(o.name); 
        if p is None: g=o.vertex_groups.new(name='head' if o.name.startswith(('MarshHair','MarshEye')) else 'spine_03'); g.add(range(len(o.data.vertices)),1.0,'REPLACE')
        else:
            w=p['w']/np.maximum(p['w'].sum(1,keepdims=True),1e-9)
            for i,nm in enumerate(p['names']):
                k=np.nonzero(w[:,i]>.004)[0]
                if len(k): g=o.vertex_groups.new(name=nm); [g.add([int(v)],float(w[v,i]),'REPLACE') for v in k]
        o.parent=arm; md=o.modifiers.new('Armature','ARMATURE'); md.object=arm; n+=sum(len(q.vertices)-2 for q in o.data.polygons)
    bpy.ops.object.select_all(action='DESELECT')
    for o in bpy.data.objects:
        if o==arm or (o.type=='MESH' and o.name.startswith('Marsh')): o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=path,export_format='GLB',use_selection=True,export_animations=False,export_skins=True,export_yup=True,export_tangents=False,export_image_format='AUTO')
    bpy.ops.object.select_all(action='DESELECT'); k=0
    for o in bpy.data.objects:
        if o.name.startswith('Case'): o.select_set(True); k+=1
    bpy.ops.export_scene.gltf(filepath='/home/user/work/glb/prop_case_folder_v2.glb',export_format='GLB',use_selection=True,export_animations=False); print('triangles',n,'size',round(os.path.getsize(path)/1e6,2),'MB')
WE={}
def case_folder():
    """the cream case folder under her hands, in model space"""
    from lib import prism,box
    q=[t3.on_z(t3.crop(np.array(p)),1.020)[:2] for p in ((830,1690),(1280,1600),(870,1447),(560,1492))]; q=np.array(q); c=q.mean(0); u=norm(q[1]-q[0]+q[2]-q[3]); w=np.array([-u[1],u[0]]); w=norm(w+.35*norm(q[3]-q[0]+q[2]-q[1])); W,H=.236,.335; print('folder at',c.round(3),'turn',round(math.degrees(math.atan2(u[1],u[0])),1)); z=1.0085
    cream=mat('CaseFolderCream',color='#CFCBBB',rough=.85,spec=.2); pap=mat('CasePapers',color='#7F93A1',rough=.9); lab=mat('CaseLabel',color='#D9DEDF',rough=.9); u=np.array([math.cos(math.radians(-6)),math.sin(math.radians(-6))]); w=np.array([-u[1],u[0]])
    P=lambda a,b:tuple(c+u*a+w*b)
    rect=lambda x0,x1,y0,y1:[P(x0,y0),P(x1,y0),P(x1,y1),P(x0,y1)]
    prism('CaseBack',rect(-W/2,W/2,-H/2,H/2),.0022,cream,'z',.0006,1,center=(0,0,z+.0011)); prism('CasePapers',rect(-W/2+.006,W/2-.010,-H/2+.004,H/2-.008),.0085,pap,'z',.0005,1,center=(0,0,z+.0066)); prism('CaseFront',rect(-W/2,W/2-.004,-H/2+.010,H/2-.002),.0024,cream,'z',.0006,1,center=(0,0,z+.0122))
    prism('CaseSpine',rect(-W/2-.0012,-W/2+.002,-H/2,H/2),.0125,cream,'z',.0008,1,center=(0,0,z+.0066)); prism('CaseTab',rect(-W/2-.0045,-W/2+.012,-H/2+.018,-H/2+.120),.0016,lab,'z',.0004,1,center=(0,0,z+.0142))
def shot(out='/tmp/b1.png',crop=(370,200,720,650),k=2,samples=8,cam='t3'):
    from lib import box; box('desk',(3,.67,.06),(-.75,-.448,.978),mat('desk',color='#3A4650',rough=.7),0)
    from mview import setup
    setup(cam=cam,res=(int(1344*k),int(756*k)),crop=crop,samples=samples,out=out); print('T',round(time.time()-T0,1))
if __name__=='__main__':
    Z=[float(v) for v in ARGS[0].split(',')] if ARGS and ',' in ARGS[0] else None
    arm,B,D,head,hands,eyes,o,M,X=build(); case_folder(); finish_scene(head,hands,eyes)
    if 'export' in ARGS: export(arm,B,D); sys.exit()
    crop_=tuple(Z[:4]) if Z else (370,200,720,650); shot(crop=crop_,k=Z[4] if Z else 2); a=Image.open('/mnt/project-files/redactors-alibi/targets/target-3-marsh-interrogation.jpg').convert('RGB').crop(crop_).resize((980,int(980*(crop_[3]-crop_[1])/(crop_[2]-crop_[0]))),Image.LANCZOS); q=Image.open('/tmp/b1.png').convert('RGB').resize(a.size)
    w=Image.new('RGB',(1960,a.size[1])); w.paste(a,(0,0)); w.paste(q,(980,0)); w.save('/tmp/b1c.png')
    if 'export' in ARGS: export(arm,B,D)
