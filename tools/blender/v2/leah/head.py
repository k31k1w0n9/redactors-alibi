"""Leah's head: painted face (projected from the front), eyes, and auburn hair pinned up in a bun with a pencil through it."""
from cloth import *; from PIL import Image,ImageDraw,ImageFilter,ImageChops
S=.24; Z0=1.535; N=1440; Q=2
px=lambda p:[((x+S/2)/S*N*Q,(Z0+S/2-z)/S*N*Q) for x,z in p]
hx=lambda h:tuple(int(h[i:i+2],16) for i in (1,3,5))
def curve(P,n=14,closed=False):
    P=np.array(P,float); m=len(P); out=[]
    for i in range(m if closed else m-1):
        a,b,c,d=[P[(i+k)%m] if closed else P[min(max(i+k,0),m-1)] for k in (-1,0,1,2)]
        for t in np.linspace(0,1,n,endpoint=False): out.append(.5*((2*b)+(-a+c)*t+(2*a-5*b+4*c-d)*t*t+(-a+3*b-3*c+d)*t**3))
    if not closed: out.append(P[-1])
    return np.array(out)
class Paint:
    def __init__(s,c): s.im=Image.new('RGB',(N,N),hx(c))
    def lay(s,m,c,a=1.,blur=0.):
        m=m.resize((N,N),Image.LANCZOS); m=m.filter(ImageFilter.GaussianBlur(blur*N/S)) if blur else m; s.im=Image.composite(Image.new('RGB',(N,N),hx(c)),s.im,m.point(lambda v:int(v*a)))
    def blob(s,P,c,a=1.,blur=0.,smooth=True,both=False):
        m=Image.new('L',(N*Q,N*Q)); d=ImageDraw.Draw(m)
        for k in ((1,-1) if both else (1,)): d.polygon(px([(k*x,z) for x,z in (curve(P,10,True) if smooth else P)]),fill=255)
        s.lay(m,c,a,blur)
    def line(s,P,w,c,a=1.,blur=0.,both=False):
        """a brush stroke: w = widths along the line"""
        C=curve(P,24); W=np.interp(np.linspace(0,1,len(C)),np.linspace(0,1,len(w)),w); m=Image.new('L',(N*Q,N*Q)); d=ImageDraw.Draw(m)
        for k in ((1,-1) if both else (1,)):
            for (x,z),r in zip(C,W): (u,v),=px([(k*x,z)]); r=r/2/S*N*Q; d.ellipse([u-r,v-r,u+r,v+r],fill=255)
        s.lay(m,c,a,blur)
def oval(x,z,a,b,n=24): return [(x+a*math.cos(t),z+b*math.sin(t)) for t in np.linspace(0,2*math.pi,n,endpoint=False)]
def face(out):
    p=Paint('#D3A78C'); rnd=np.random.default_rng(11)
    p.blob(oval(0,1.580,.050,.028),'#DDB499',.7,.012); p.blob(oval(0,1.512,.008,.022),'#E0B79C',.8,.004); p.blob(oval(0,1.448,.018,.009),'#DDB398',.7,.005)
    p.blob([(.052,1.560),(.075,1.560),(.090,1.52),(.080,1.47),(.050,1.435),(.040,1.440),(.060,1.480),(.066,1.52)],'#BA8871',.75,.007,both=True)      # side planes
    p.blob([(-.075,1.42),(.075,1.42),(.060,1.437),(.030,1.4315),(0,1.4290),(-.030,1.4315),(-.060,1.437)],'#9B6A56',.55,.004)                       # under the chin
    p.blob(oval(.043,1.500,.017,.011),'#CE7F6C',.55,.007,both=True); p.blob(oval(0,1.4955,.011,.007),'#CF836F',.45,.004)                            # cheeks and nose
    p.blob([(.012,1.541),(.030,1.546),(.047,1.541),(.046,1.531),(.030,1.534),(.014,1.529)],'#B47F6A',.42,.0035,both=True)                              # eye sockets
    p.blob([(.015,1.520),(.030,1.5165),(.044,1.521),(.040,1.512),(.026,1.510)],'#BE8672',.35,.003,both=True)
    p.line([(.0068,1.533),(.0075,1.518),(.0100,1.503)],(.004,.003,.002),'#B8826C',.45,.003); p.blob([(-.013,1.4865),(-.006,1.4835),(0,1.4815),(.006,1.4835),(.013,1.4865),(.009,1.4785),(-.009,1.4785)],'#AD7460',.5,.0022)
    p.line([(.0140,1.4965),(.0162,1.4920),(.0135,1.4880)],(.0008,.0016,.0008),'#A2664F',.75,.0005,True); p.blob(oval(.0082,1.4888,.0036,.0014),'#6E3A2D',.85,.0005,both=True)
    # brows: three soft strokes each
    p.line([(.0115,1.5465),(.024,1.5535),(.0370,1.5555),(.0505,1.5475)],(.0042,.0052,.0040,.0010),'#6B3F29',.95,.0006,True); p.line([(.0125,1.5455),(.024,1.5520),(.036,1.5542)],(.0018,.0022,.0012),'#48281A',.6,.0005,True)
    # lids and lashes
    p.line([(.0150,1.5305),(.0225,1.5362),(.0315,1.5377),(.0405,1.5342),(.0455,1.5290)],(.0008,.0013,.0014,.0012,.0006),'#8E5644',.7,.0005,True)
    p.line([(.0160,1.5245),(.0215,1.5288),(.0300,1.5310),(.0380,1.5298),(.0432,1.5262),(.0465,1.5278)],(.0010,.0020,.0026,.0028,.0024,.0006),'#26130F',1.,.0003,True)
    p.line([(.0200,1.5205),(.0300,1.5185),(.0400,1.5215),(.0430,1.5250)],(.0005,.0009,.0011,.0010),'#8A5141',.75,.0004,True); p.blob(oval(.0163,1.5237,.0018,.0012),'#C27C6B',.9,.0005,both=True)
    # mouth
    ml=[(-.0245,1.4722),(-.0170,1.4695),(-.0080,1.4683),(0,1.4676),(.0080,1.4683),(.0170,1.4695),(.0245,1.4722)]
    p.blob(ml+[(.0150,1.4738),(.0070,1.4768),(.0030,1.4775),(0,1.4764),(-.0030,1.4775),(-.0070,1.4768),(-.0150,1.4738)],'#AC5D50',.92,.0006); p.blob(ml+[(.0165,1.4635),(.0090,1.4590),(0,1.4576),(-.0090,1.4590),(-.0165,1.4635)],'#C2766A',.92,.0008)
    p.blob(oval(-.002,1.4632,.0085,.0020),'#D99589',.65,.0012); p.line(ml,(.0009,.0012,.0014,.0012,.0014,.0012,.0009),'#6B2B26',.95,.0003); p.line([(.0238,1.4722),(.0262,1.4742)],(.0014,.0006),'#8D4D40',.7,.0006,True); p.line([(-.010,1.4545),(0,1.4530),(.010,1.4545)],(.002,.004,.002),'#A86E5B',.5,.0018)
    # freckles
    for _ in range(54):
        a=rnd.uniform(-1,1); x=a*.052; z=1.505+.010*rnd.normal()-.004*abs(a)
        if abs(x)<.006 and z<1.5: continue
        p.blob(oval(x,z,*(rnd.uniform(.00055,.00105)*np.array([1,.9]))),'#A9684E',rnd.uniform(.35,.75),.0002,False)
    p.im.save(out)
def eye(out,n=384):
    im=Image.new('RGB',(n*3,n*3),hx('#DCD3CB')); d=ImageDraw.Draw(im); c=n*1.5; R=.0163; k=n*3/(2*R); e=lambda x,z,r,f:d.ellipse([c+(x-r)*k,c-(z+r)*k,c+(x+r)*k,c-(z-r)*k],fill=hx(f))
    e(0,0,.0072,'#2C1710'); e(0,0,.0064,'#5E351D'); e(0,-.0012,.0048,'#8E5A2F'); e(0,-.0022,.0030,'#A97239'); e(0,0,.0030,'#120A08'); im=im.filter(ImageFilter.GaussianBlur(4)); d=ImageDraw.Draw(im)
    sh=Image.new('L',im.size); ds=ImageDraw.Draw(sh); ds.rectangle([0,0,n*3,c-.0032*k],fill=150); sh=sh.filter(ImageFilter.GaussianBlur(26)); im=Image.composite(Image.new('RGB',im.size,hx('#4A2B22')),im,sh); d=ImageDraw.Draw(im); d.ellipse([c-(.0030+.0013)*k,c-(.0026+.0013)*k,c-(.0030-.0013)*k,c-(.0026-.0013)*k],fill=hx('#F4EFE8')); im.resize((n,n),Image.LANCZOS).save(out)
def tmat(name,png,rough=.75):
    m=bpy.data.materials.new(name); m.use_nodes=True; nt=m.node_tree; b=next(x for x in nt.nodes if x.type=='BSDF_PRINCIPLED'); t=nt.nodes.new('ShaderNodeTexImage'); t.image=bpy.data.images.load(png); nt.links.new(t.outputs[0],b.inputs['Base Color']); b.inputs['Roughness'].default_value=rough; return m
def frontuv(o,fn):
    me=o.data; uv=me.uv_layers.new(name='UVMap'); co=np.array([v.co for v in me.vertices]); li=np.array([l.vertex_index for l in me.loops]); uv.data.foreach_set('uv',fn(co)[li].astype('f4').ravel())
def eyes(X,F,G,png):
    O=[]
    for s in 'lr':
        ix=np.unique(np.concatenate([f for f,g in zip(F,G) if g==f'helper-{s}-eye'])); p=X[ix]; c=(p.min(0)+p.max(0))/2; R=.0163
        bpy.ops.mesh.primitive_uv_sphere_add(segments=24,ring_count=16,radius=R); o=bpy.context.object; o.name='LeahEye_'+s; o.data.transform(__import__('mathutils').Matrix.Rotation(math.pi/2,4,'X')); [setattr(f,'use_smooth',True) for f in o.data.polygons]
        while o.data.uv_layers: o.data.uv_layers.remove(o.data.uv_layers[0])
        frontuv(o,lambda q:np.c_[q[:,0]/(2*R)*.985+.5,q[:,2]/(2*R)*.985+.5]); o.location=tuple(c); o.data.materials.append(tmat('LeahEye',png,.25)); O.append(o)
    return O
HA,HL,HD=rgb('#64351F'),rgb('#A25E33'),rgb('#2A140E')
BUN=np.array([.020,-.028,1.672])
def grooves(c,seed,w):
    g=np.random.default_rng(seed); e=np.cumsum(np.r_[0,g.uniform(.6,1.6,400)*w]); e-=e[200]; i=np.searchsorted(e,c).clip(1,400); u=(c-e[i-1])/(e[i]-e[i-1]); return 1-np.abs(2*u-1)**2.4,g.uniform(0,1,401)[i]
def hair(X,F,G,W,names):
    h=.0021; ax,Gd=grid((-.112,-.215,1.415),(.112,.060,1.735),h); sh=Gd.shape[:3]; P=Gd.reshape(-1,3); x,y,z=P.T
    fs=part(F,G,W,names,('head','neck_01')); ears=lambda f:(np.abs(X[f][:,0]).mean()>.079) and X[f][:,2].mean()<1.548; fs=[f for f in fs if not ears(f)]; hf=field(X,fs,P,.05); hf=np.where((hf>=.05)&(np.abs(x)<.05)&(np.abs(y+.075)<.06)&(z<1.60),-.05,hf); hf=gaussian_filter(hf.reshape(sh),1.2).ravel()
    cy=-.075; ph=np.degrees(np.arctan2(np.abs(x),-(y-cy))); zl=np.interp(ph,[0,20,38,52,64,74,84,94,106,120,150,180],[1.606,1.603,1.592,1.572,1.545,1.512,1.516,1.545,1.520,1.480,1.455,1.448])
    # combed up to the bun: strands meet there
    q=P-BUN; axb=norm(BUN-np.array([0,-.075,1.53])); e1=norm(np.cross(axb,[0,1,0])); e2=np.cross(axb,e1); th=np.arctan2(q@e1,q@e2); rad=np.linalg.norm(q-(q@axb)[:,None]*axb,axis=1); g1,v1=grooves(th,3,.105); 
    thick=.0085+.0045*sm(1.56,1.63,z)-.004*sm(110,170,ph)*sm(1.52,1.46,z); a=hf-thick-.0022*(g1-.6)*sm(.012,.05,rad); a=smax(a,(zl-z)*.75,.007)
    # the bun: a coil
    qb=q/np.array([1.05,1.,.86]); rb_=np.linalg.norm(qb,axis=1); tw=np.arctan2(q[:,1],q[:,0]); g2,v2=grooves(np.arctan2(q[:,2]+.004,np.hypot(q[:,0],q[:,1])-.012)*.9+tw*.33,8,.36); b=rb_-.0385-.0030*(g2-.6)
    # two soft locks beside the face, parted a little to one side
    L=[]; lockv=[]
    for k,C in ((-1,[(.026,1.614),(.002,1.604),(-.030,1.584),(-.058,1.556),(-.0755,1.526),(-.0795,1.498),(-.0745,1.470)]),(1,[(.026,1.614),(.038,1.606),(.056,1.588),(.0720,1.562),(.0805,1.534),(.0815,1.508),(.0765,1.482)])):
        C=curve([(u,0) if 0 else (u,v) for u,v in C],60); t=np.linspace(0,1,len(C)); d,i=cKDTree(C).query(np.c_[x,z]); tn=np.gradient(C,axis=0); tn/=np.linalg.norm(tn,axis=1)[:,None]; sd=(x-C[i,0])*tn[i,1]-(z-C[i,1])*tn[i,0]; ti=t[i]
        w=np.interp(ti,[0,.12,.4,.62,.82,1],[.004,.0125,.0165,.0125,.0068,.0006]); g3,v3=grooves(sd,5+k,.0072); f=smax(d-w,hf-np.interp(ti,[0,.3,.7,1],[.0125,.0155,.0105,.0015])*np.sqrt(np.clip(1-(d/(w+1e-6))**2*.7,0.05,1))-.0014*(g3-.6),.0035); f=smax(f,-(hf+.002),.002); f=smax(f,y+.055-.02*sm(1.55,1.50,z),.006); L.append(f); lockv.append((g3,v3))
    f=smin(smin(a,b,.005),smin(L[0],L[1],.002),.0035); f=gaussian_filter(f.reshape(sh),.7)
    W3=np.stack([a,b,L[0],L[1]]).argmin(0); gg=np.choose(W3,[g1,g2,lockv[0][0],lockv[1][0]]); vv=np.choose(W3,[v1,v2,lockv[0][1],lockv[1][1]]); GG=gg.reshape(sh); VV=vv.reshape(sh)
    def col(p,n,ao):
        u=((p-[q[0] for q in ax])/h).T; g=map_coordinates(GG,u,order=1); v=map_coordinates(VV,u,order=0); c=mix(np.tile(HA,(len(p),1)),HL,np.clip(sm(.5,1,g)*(.25+.75*v)*sm(-.2,.8,n[:,2]*.6+.4),0,1)*.8); c=mix(c,HD,sm(.45,.0,g)*.6); return mix(c,HD,sm(.50,.74,ao)*.6)
    o=surf('LeahHair',f,ax,h,col,.45); return o
def pencil():
    d=norm([.86,-.16,.34]); M=__import__('mathutils'); q=Vector((0,0,1)).rotation_difference(Vector(d)).to_matrix().to_4x4(); O=[]; c=BUN+np.array([0,-.004,.004])
    V=[];Fc=[];Cl=[]
    prof=[(-.070,.0036,'#C9786B'),(-.062,.0037,'#C9786B'),(-.0619,.0038,'#8E8F8C'),(-.055,.0038,'#8E8F8C'),(-.0549,.0036,'#E0A62A'),(.062,.0036,'#E0A62A'),(.0621,.0035,'#D9B58A'),(.073,.0011,'#D9B58A'),(.0731,.0011,'#221E1E'),(.077,.0002,'#221E1E')]
    for i,(l,r,_) in enumerate(prof):
        for k in range(6): a=k*math.pi/3; V.append(tuple(c+np.array((q@Vector((r*math.cos(a),r*math.sin(a),l))))))
        if i: Fc+= [((i-1)*6+k,(i-1)*6+(k+1)%6,i*6+(k+1)%6,i*6+k) for k in range(6)]
    Fc.append(tuple(reversed(range(6)))); o=mesh('LeahPencil',np.array(V),Fc); paint(o,np.repeat(np.array([rgb(c_) for *_,c_ in prof]),6,0)); return o
