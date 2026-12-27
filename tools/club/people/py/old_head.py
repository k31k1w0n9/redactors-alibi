"""Mr. Varga's head, new on 27 December: a natural old man from the CC0 body data, with its own shapes for old age, and painted like the other people of the game.
Nobody's real face is copied. What old faces have in common comes from photos, see look/people-one-family.md"""
import sys,os; from teacher import *; import bpy; from drape import around
HERE=os.path.dirname(os.path.abspath(__file__)); TEX=2048
E2=lambda n,k:both('eyes/*-eye-'+n,k)
FACE_=[('head/head-scale-vert-incr',.18),('head/head-fat-incr',.14),('nose/nose-hump-incr',.32),('nose/nose-scale-vert-incr',.12),('nose/nose-scale-depth-decr',.28),('nose/nose-width2-decr',.25),('nose/nose-point-width-incr',.25),('mouth/mouth-angles-up',.60),('mouth/mouth-scale-horiz-incr',.12),('chin/chin-prominent-incr',.22)]+E2('bag-incr',.35)+E2('eyefold-down',.25)+E2('corner2-down',.18)+both('ears/*-ear-scale-incr',.50)+both('ears/*-ear-lobe-incr',.6)+E2('scale-incr',.75)
SMALL_=.955      # the size of his head, so that it fits the man in Keiki's picture 01
def old_man():
    k=Person(**VARGA).k; kw=dict(VARGA); kw.pop('high'); kw['extra']=[x for x in VARGA['extra'] if x[0].split('/')[0] in ('torso','legs','arms','buttocks','neck')]+FACE_; p=Person(scale=k,**kw)
    h=p.J['head']; V=p.V-h; p.V=h+V*(1+(SMALL_-1)*sm(-.17,-.07,V[:,1]))[:,None]; return p
def smooth_uv(p,f,ft,n=2):
    """subdivides the skin and unwraps it with little stretching. gives points, triangles (points), triangles (places on the picture), the places"""
    used=np.unique([i for q in f for i in q]); new=-np.ones(len(p.V),int); new[used]=np.arange(len(used)); T=np.asarray(p.T)
    m=bpy.data.meshes.new('u'); m.from_pydata(p.V[used].tolist(),[],[[int(new[i]) for i in q] for q in f]); m.update(); l=m.uv_layers.new(name='uv'); l.data.foreach_set('uv',np.concatenate([T[q] for q in ft]).ravel())
    # the seams are where the picture of the body data has its edges
    side={}
    for q,t in zip(f,ft):
        for a in range(len(q)): i,j=q[a],q[(a+1)%len(q)]; side.setdefault((min(i,j),max(i,j)),[]).append((t[a],t[(a+1)%len(q)]) if i<j else (t[(a+1)%len(q)],t[a]))
    cut={k for k,v in side.items() if len(v)==2 and v[0]!=v[1]}; back={int(a):int(b) for b,a in enumerate(used)}
    for e in m.edges: a,b=used[e.vertices[0]],used[e.vertices[1]]; e.use_seam=(min(a,b),max(a,b)) in cut
    o=bpy.data.objects.new('u',m); bpy.context.scene.collection.objects.link(o); bpy.context.view_layer.objects.active=o; o.select_set(True)
    bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.select_all(action='SELECT') if False else None
    bpy.ops.uv.unwrap(method='MINIMUM_STRETCH',margin=.004); bpy.ops.object.mode_set(mode='OBJECT')
    d=o.modifiers.new('d','SUBSURF'); d.levels=n; d.render_levels=n; d.boundary_smooth='ALL'; e=o.evaluated_get(bpy.context.evaluated_depsgraph_get()); q=e.to_mesh(); q.calc_loop_triangles(); L=len(q.loop_triangles)
    v=np.empty(len(q.vertices)*3,np.float32); q.vertices.foreach_get('co',v); t=np.empty(L*3,np.int32); q.loop_triangles.foreach_get('vertices',t); lo=np.empty(L*3,np.int32); q.loop_triangles.foreach_get('loops',lo); uv=np.empty(len(q.loops)*2,np.float32); q.uv_layers[0].data.foreach_get('uv',uv); e.to_mesh_clear(); bpy.data.objects.remove(o)
    return v.reshape(-1,3).astype(float),t.reshape(-1,3),lo.reshape(-1,3),uv.reshape(-1,2).astype(float)
def pack_uv(V,F,L,U):
    """puts the pieces on one square picture: the face as large as possible, the neck beside it, the inside of the mouth small"""
    import scipy.sparse as sp; from scipy.sparse.csgraph import connected_components; n=len(U); E=np.concatenate([L[:,[0,1]],L[:,[1,2]]])
    # corners at the same point with the same place belong together
    key=np.unique(np.concatenate([np.repeat(0,0)]+[]),return_index=False) if False else None; r=np.round(U*1e6).astype(np.int64); _,same=np.unique(r[:,0]*10**7+r[:,1],return_inverse=True); k,lab=connected_components(sp.coo_matrix((np.ones(len(E)),(same[E[:,0]],same[E[:,1]])),(same.max()+1,)*2)); lab=lab[same]; tri=lab[L[:,0]]; size=np.bincount(tri,minlength=k); order=np.argsort(-size); out=U.copy(); used=np.zeros(n,bool); used[L.ravel()]=True
    y_=[V[F[tri==o].ravel()] for o in order if size[o]>50]; order=[o for o in order if size[o]>50]; main=order[0]; rest=order[1:]; neck=max(rest,key=lambda o:np.ptp(V[F[tri==o].ravel()][:,0])*(V[F[tri==o].ravel()][:,1].mean()<-.05)); m=lab==main; lo,hi=U[m&used].min(0),U[m&used].max(0); s=.985/max(hi-lo); out[m]=(U[m]-lo)*s+.0075; w=out[m&used].max(0)[0]
    m=lab==neck; lo,hi=U[m&used].min(0),U[m&used].max(0); q=(U[m]-lo); d=hi-lo; s=min((.985-w)/d.min(),.985/d.max(),s); q=q if d[0]<d[1] else np.stack([q[:,1],d[0]-q[:,0]],1); out[m]=q*s+[w+.0075,.0075]; print('neck piece',(d*s).round(3),'starts at',round(w,3))
    x=.0; 
    for o in order:
        if o in (main,neck): continue
        m=lab==o; lo,hi=U[m&used].min(0),U[m&used].max(0); s=.05/max(hi-lo); out[m]=(U[m]-lo)*s+[.945,.94-x]; x+=.055
    return out,lab==main,lab==neck
def cavity(V,F,n):
    """how deep (+) or high (-) a point lies against what is around it, in metres"""
    return ((smooth(V,F,n,.6)-V)*normals(V,F)).sum(1)
class OldHead(Head):
    """the same frame as Head: x = right, y = up, -z = the face"""
    sits=np.zeros(3)
    def __init__(s,p):
        s.p=p; h=p.J['head']; ix=[i for i,(f,g) in enumerate(zip(p.F,p.G)) if g=='body' and all(p.V[j,1]>h[1]-.17 and abs(p.V[j,0])<.12 for j in f)]; f=[p.F[i] for i in ix]; V,F,L,U=smooth_uv(p,f,[p.FT[i] for i in ix]); U,s.is_main,s.is_neck=pack_uv(V-h,F,L,U); s.L,s.U=L,U
        mk=lambda *n:np.clip(sum(mask(a) for a in n),0,1); M=[mk('mouth/mouth-lowerlip-volume-incr','mouth/mouth-upperlip-volume-incr'),mk('nose/nose-point-width-incr'),mk('eyes/l-eye-bag-incr','eyes/r-eye-bag-incr'),mk('cheek/l-cheek-volume-incr','cheek/r-cheek-volume-incr'),mk('eyebrows/eyebrows-trans-up'),mk('ears/l-ear-scale-incr','ears/r-ear-scale-incr')]
        W=subdiv(p.V,f,p.W,2)[2]; s.lips,s.nose,s.bag,s.cheek,s.brow,s.ear=[np.clip(subdiv(p.V,f,np.stack([m+1e-3,1.001-m],1),2)[2][:,0],0,1) for m in M]
        k_=np.maximum(sm(-.092,-.066,V[:,1]-h[1])*sm(.030,-.015,V[:,2]-h[2]),sm(-.082,-.060,V[:,1]-h[1]))[:,None]; one_=np.zeros(W.shape[1]); one_[BODY.index('head')]=1.; W=W*(1-k_)+one_*k_; s.V=V-h; s.F=F; s.W=W; s.shape(); g=groups(); s.eyes=[p.V[g[f'helper-{q}-eye']]-h for q in 'rl']; s.eye=[(e.mean(0),np.linalg.norm(e-e.mean(0),axis=1).max()) for e in s.eyes]; s.groove=np.zeros(len(s.V))
    def shape(s):
        """few clear forms: the small bumps go, the folds that make him old stay"""
        V,F=s.V,s.F; x,y,z=V.T; c=cavity(V,F,14); fold=sm(.00010,.00045,np.abs(c)); keep=np.maximum.reduce([fold*.8,sm(.05,.3,s.lips),sm(.1,.5,s.ear),sm(-.05,-.02,z)*0]); eye=np.min([np.linalg.norm(V-e,axis=1) for e in ((.028,.038,-.081),(-.028,.038,-.081))],0); keep=np.maximum(keep,sm(.034,.024,eye)); s.V=smooth(V,F,14,.5,fix=keep); s.V=s.close(s.V); s.N0=normals(s.V,F)
        soft=normals(smooth(s.V,F,10,.6),F); s.N=norm3(.45*s.N0+.55*soft); s.N=np.where((keep>.9)[:,None],s.N0,s.N); x,y,z=s.V.T; a_=np.degrees(np.arctan2(np.abs(x),-(z+.02))); r_=(np.exp(-((a_-92)/20)**2-((y+.026)/.020)**2)*sm(.75,.45,s.ear))[:,None]; s.N=norm3(s.N*(1-r_)+r_*norm3(np.stack([np.sign(x)*.92,0*x+.10,np.interp(a_,[60,90,120],[-.45,0,.45])],1)))      # behind the jaw, under the ear: one calm form
    def close(s,V):
        """the lips touch each other"""
        from mathutils.bvhtree import BVHTree; from mathutils import Vector
        for _ in range(3):
            T=BVHTree.FromPolygons(V.tolist(),s.F.tolist()); X=np.linspace(-.027,.027,55); up=[];low=[]; z1=np.median(V[(np.abs(V[:,0])<.02)&(s.lips>.5)][:,2]); ok=[]
            for a in X:
                ys=np.linspace(-.056,-.018,150); hz=np.array([(lambda h:9. if h is None else h[2])(T.ray_cast(Vector((a,b,-.3)),Vector((0,0,1)),.6)[0]) for b in ys]); from_=np.median(np.lib.stride_tricks.sliding_window_view(np.pad(hz,30,mode='edge'),61),1); g=np.nonzero((hz>from_+.003)&(ys>-.047)&(ys<-.024))[0]; ok.append(len(g)>0); low.append(ys[g[0]] if len(g) else np.nan); up.append(ys[g[-1]] if len(g) else np.nan)
            low,up=np.array(low),np.array(up); 
            if not np.any(ok): break
            print('gap between the lips, mm',np.nanmax((up-low)*1e3).round(2)); fill=lambda q:np.interp(X,X[ok],q[ok]); low,up=fill(low),fill(up); half=np.where(ok,(up-low)/2+.0002,0.); half=np.convolve(half,np.ones(5)/5,'same'); x,y,z=V.T; m=np.interp(x,X,(low+up)/2); h=np.interp(x,X,half,left=0,right=0); f=np.exp(-((y-m)/.007)**2)*sm(z1+.022,z1+.012,z); V=V+np.stack([0*y,-np.sign(y-m)*h*f,0*y],1)
        return V
    def eyeballs(s):
        from old_eye import eye; out=[]
        for e,k in s.eye: V,F,c=eye(k); out.append((e,V,F,c))
        return out
    def brow_line(s,sg,n=60):
        """inner end, arch, outer end, on the skin"""
        e=s.eye[0][0]; ys=e[1]+np.array([.0156,.0172,.0176,.0154,.0120]); xs=np.array([.0100,.018,.028,.0385,.0455]); P=spline([[a,b*10,0] for a,b in zip(xs,ys)],n); q=[]
        for a,b,_ in P: h=s.T.ray_cast(s.Vec((sg*a,b/10,-.3)),s.Vec((0,0,1)),.5)[0]; q.append(np.array(h))
        return np.array(q)
    def ready(s):
        from mathutils.bvhtree import BVHTree; from mathutils import Vector; s.Vec=lambda v:Vector([float(a) for a in v]); s.T=BVHTree.FromPolygons(s.V.tolist(),s.F.tolist())
    def brows(s,seed=5):
        """strong grey brows: strands on a painted shape. gives points, triangles, tone"""
        r=np.random.default_rng(seed); L=[]; tone=[]
        for sg in (1,-1):
            q=s.brow_line(sg,80); t=norm3(np.gradient(q,axis=0))
            for _ in range(230):
                u=r.uniform(0,1); i=min(int(u*79),78); wide=np.interp(u,[0,.15,.6,1],[.0018,.0026,.0024,.0008]); p,j=q[i]+[0,r.uniform(-1,1)*wide,0],None; h=s.T.find_nearest(s.Vec(p)); p=np.array(h[0]); n=np.array(h[1]); n=n if n[2]<0 else -n; up=np.interp(u,[0,.2,.55,1],[1.0,.50,.08,-.25])+r.normal(0,.10); d=norm(t[i]+np.array([0,1,0])*up); d=norm(d-n*np.dot(d,n)); long=np.interp(u,[0,.3,.8,1],[.0060,.0085,.0085,.0055])*r.uniform(.8,1.15)
                pa=np.stack([p+d*long*a+n*(.0003+.0006*np.sin(a*2.6)) for a in np.linspace(0,1,5)]); L.append(ribbon(pa,np.tile(n,(5,1)),[.0004,.0008,.0008,.0005,.0001],.0002,True)); tone.append(np.full(len(L[-1][0]),np.clip(r.normal(.85,.28),.35,1.5)))
        V,F=join(*L); return V,F,np.concatenate(tone)
    def glasses(s):
        """the same thin lines as Head.glasses, on the new nose and ears"""
        s.ready(); L=[]; n=2/3.4; cx,cy,ax,ay=.0336,.0300,.0240,.0170; skin=lambda x,y:s.T.ray_cast(s.Vec((x,y,-.3)),s.Vec((0,0,1)),.5)[0]
        by=.0330; nose=skin(0,by)[2]; t=np.linspace(0,2*np.pi,60); lens=np.stack([cx+ax*np.sign(np.cos(t))*np.abs(np.cos(t))**n,cy+ay*np.sign(np.sin(t))*np.abs(np.sin(t))**n],1); slope=.24; z0=nose-.0022; need=[(skin(a,b)[2]-.0016)-(z0+(a-.010)*slope) for a,b in lens]; z0+=min(0,min(need)); print('glasses: in front of the nose, mm',round((nose-z0)*1e3,1)); at=lambda x:z0+(x-.010)*slope
        half=lambda y,z:(lambda h:.07 if h is None else h[0])(s.T.ray_cast(s.Vec((.15,y,z)),s.Vec((-1,0,0)),.2)[0])
        for sg in (-1,1):
            q=lambda a,b:np.stack([sg*(cx+ax*np.sign(np.cos(t:=np.linspace(a,b,40)))*np.abs(np.cos(t))**n),cy+ay*np.sign(np.sin(t))*np.abs(np.sin(t))**n,0*t],1); up,low=q(-.10,np.pi+.10),q(np.pi+.10,2*np.pi-.10)
            for P,w in ((up,.00180),(low,.00110)): P[:,2]=at(np.abs(P[:,0])); L.append((P,w,False))
            e=cx+ax; arm=[[e-.0002,cy+.0100,at(e)],[e+.0032,cy+.0106,at(e)+.0040]]
            for y,z in ((.0422,-.062),(.0450,-.040),(.0492,-.018)): arm.append([max(half(y,z)+.0020,e+.002),y,z])
            arm+=[[.0702,.0535,.003],[.0690,.0440,.016],[.0665,.030,.022]]; a=spline(arm,34)*[sg,1,1]; L.append((a,.00160,False))
        L.append((spline([[-(cx-ax)-.0004,by+.0008,at(.0100)],[0,by+.0040,at(.0100)-.0020],[cx-ax+.0004,by+.0008,at(.0100)]],12),.00125,False)); V=[];N=[];U=[];F=[];k=0
        for P,w,ring in L: P=np.asarray(P,float); m=len(P); d=np.gradient(P,axis=0); V.append(np.repeat(P,2,0)); N.append(np.repeat(norm3(d),2,0)); U.append(np.tile([[-1.,w],[1.,w]],(m,1))); F+=[[k+2*i,k+2*i+1,k+2*i+2] for i in range(m-1)]+[[k+2*i+1,k+2*i+3,k+2*i+2] for i in range(m-1)]; k+=2*m
        return np.concatenate(V),np.array(F),np.concatenate(N),np.concatenate(U)
    # --- the picture on the skin ------------------------------------------------------------------------------
    def texels(s):
        """for every point of the picture: which triangle, and where in it"""
        n=TEX; tri=np.full(n*n,-1,np.int32); bar=np.zeros((n*n,3),np.float32); q=s.U[s.L]*n; big=np.maximum(np.ptp(q[:,:,0],1),np.ptp(q[:,:,1],1)); use=s.is_main[s.L[:,0]]|s.is_neck[s.L[:,0]]
        for lo,hi,k in ((0,4,7),(4,8,13),(8,16,25),(16,400,70)):
            t=np.nonzero((big>=lo)&(big<hi)&use)[0]
            if not len(t): continue
            a=np.array([(i,j,k-i-j) for i in range(k+1) for j in range(k+1-i)],float)/k
            for part in np.array_split(t,max(1,len(t)*len(a)//4000000)): P=np.einsum('kc,tcd->tkd',a,q[part]); x=np.clip(P[...,0].astype(int),0,n-1); y=np.clip((n-P[...,1]).astype(int),0,n-1); w=(y*n+x).ravel(); tri[w]=np.repeat(part,len(a)); bar[w]=np.tile(a,(len(part),1))
        s.on=np.nonzero(tri>=0)[0]; s.tri=tri[s.on]; s.bar=bar[s.on].astype(float); return s
    def at_(s,A): A=np.asarray(A,float); B=A[s.F[s.tri]]; return np.einsum('nk,nk...->n...',s.bar,B)
    def surface(s,pts,n=420):
        """a line from (angle, height) points on the skin"""
        P=spline([[a,y*100,0] for a,y in pts],n); q=[]
        for a,y,_ in P:
            d=np.array([np.sin(rad(a)),0,-np.cos(rad(a))]); h=s.T.ray_cast(s.Vec(np.array([0,y/100,-.02])+d*.25),s.Vec(-d),.3)[0]
            if h is not None: q.append(np.array(h))
        return np.array(q)
    def lids(s):
        """the edge of the upper and the lower eyelid, as the front sees them: outer corner to inner corner"""
        out=[]
        for (e,k) in s.eye:
            X=np.linspace(-.019,.019,96)*np.sign(e[0]); Y=np.linspace(-.012,.012,120); up=[];low=[]
            for x in X:
                open_=[]
                for y in Y:
                    r2=k*k*.955-x*x-y*y; h=s.T.ray_cast(s.Vec((e[0]+x,e[1]+y,-.3)),s.Vec((0,0,1)),.5)[0]
                    if r2>0 and (h is None or h[2]>e[2]-np.sqrt(r2)): open_.append(y)
                if len(open_)>1:
                    for l,y in ((up,open_[-1]+.0003),(low,open_[0]-.0003)): h=s.T.ray_cast(s.Vec((e[0]+x,e[1]+y,-.3)),s.Vec((0,0,1)),.5)[0]; l.append(np.array(h))
            sm_=lambda a:np.stack([np.convolve(np.r_[[c[0]]*3,c,[c[-1]]*3],np.ones(7)/7,'valid') for c in np.array(a).T],1); out.append((sm_(up)[::-1],sm_(low)[::-1]))
        return out
    def paint(s):
        """the way our other people are painted: clear light and dark forms with soft edges, a few clean lines, dark upper eyelids. In sRGB"""
        from scipy.spatial import cKDTree; s.ready(); s.texels(); V,F=s.V,s.F
        P,N=s.at_(V),norm3(s.at_(normals(smooth(V,F,16,.6),F))); x,y,z=P.T; ax_=np.abs(x); An=around(F,len(V)); calm_=lambda c,n:c if n==0 else calm_(.4*c+.6*(An@c),n-1); C=[s.at_(calm_(cavity(V,F,n),k))*1e3 for n,k in ((4,2),(16,14),(60,20))]; lips,nose,bag,cheek,ear=[s.at_(m) for m in (s.lips,s.nose,s.bag,s.cheek,s.ear)]; front=sm(.03,-.05,z); A=np.degrees(np.arctan2(x,-(z+.02))); aA=np.abs(A)
        print('deep places, mm',[np.percentile(c,[2,10,50,90,98]).round(2).tolist() for c in C]); col=lambda *a:np.array(a)/255.; c=np.tile(col(218,176,152),(len(P),1))
        def mix(to,k): nonlocal c; k=np.clip(k,0,1)[:,None]; c=c*(1-k)+np.asarray(to)*k
        def line(q,wide,to,k,ends=.18,fade=1.,soft=.35):
            """a painted stroke: thin at the ends. wide in mm"""
            q=np.asarray(q); near=np.nonzero(np.linalg.norm(P-q.mean(0),axis=1)<np.linalg.norm(q-q.mean(0),axis=1).max()+.006)[0]; d,i=cKDTree(q).query(P[near]); u=i/(len(q)-1); w=np.interp(u,[0,ends,1-ends,1],[.25,1,1,.25] if np.ndim(wide)==0 else [1]*4)*(wide if np.ndim(wide)==0 else np.interp(u,np.linspace(0,1,len(wide)),wide))*1e-3; m=np.zeros(len(P)); m[near]=sm(w*(.5+soft),w*(.5-soft),d)*np.interp(u,[0,ends,1-ends,1],[fade,1,1,fade]); mix(to,k*m)
        # 1. the big forms: what looks up is light, what looks down or to the side is darker
        t=N@norm([0,.60,-.80]); lit=sm(.80,.97,t); dark=sm(.52,.10,t); mix(col(236,203,180),.70*lit); mix(col(184,136,115),.62*dark); mix(col(140,94,80),.55*sm(-.10,-.65,N[:,1])*front)
        temple=np.exp(-(((aA-60)/13)**2+((y-.066)/.022)**2)); mix(col(186,142,122),.34*temple); hollow=np.exp(-(((aA-52)/14)**2+((y+.020)/.018)**2)); mix(col(188,142,121),.36*hollow*front)
        # 2. warm colour: cheeks, nose, ears
        blush=np.exp(-(((ax_-.045)/.021)**2+((y-.004)/.017)**2))*front; mix(col(216,140,120),.36*blush); mix(col(212,134,114),.52*sm(.05,.8,nose)*front); mix(col(212,138,120),.42*sm(.6,.97,ear)); mix(col(198,160,142),.25*sm(-.038,-.056,y)*front)
        # 3. folds: a soft dark side and a light edge. Only in the face, and never as a red spot
        eye_=np.min([np.linalg.norm(P-e,axis=1)/k for e,k in s.eye],0); face_=sm(68,48,aA)*front; near_=np.maximum(sm(.7,.95,ear),face_)
        mix(col(178,126,106),.55*sm(.15,1.1,C[1])*near_); mix(col(128,82,68),.55*sm(.07,.32,C[0])*near_); mix(col(238,206,184),.40*sm(-.2,-1.6,C[1])*(1-lips)*(1-.8*nose)*face_); mix(col(166,116,98),.35*sm(1.0,3.2,C[2])*face_)
        # 4. around the eyes: a warm shadow in the corner beside the nose, soft bags
        for (e,k) in s.eye: d=np.linalg.norm(P-(e+[-np.sign(e[0])*.017,.004,-.006]),axis=1); mix(col(150,96,82),.50*sm(.013,.004,d)); mix(col(196,136,118),.45*sm(1.9,1.2,np.linalg.norm(P-e,axis=1)/k))
        mix(col(204,142,124),.35*sm(.2,.8,bag))
        # 5. lines
        INK=col(74,42,36); SOFT=col(150,98,82)
        for pts,w,k in (([(-23,.0802),(-12,.0828),(-2,.0818)],.75,.60),([(3,.0822),(13,.0833),(24,.0800)],.75,.58),([(-20,.0920),(-9,.0944),(3,.0930),(12,.0946),(19,.0930)],.75,.50),([(-9,.1040),(1,.1052),(11,.1036)],.65,.36)): q=s.surface(pts); line(q+[0,.0010,0],1.6,col(240,208,186),k*.7,soft=.5); line(q,w,SOFT,k)
        for sg in (1,-1):
            for pts,w,k in (([(3.2*sg,.0565),(3.7*sg,.0605),(3.4*sg,.0645)],.7,.34),): line(s.surface(pts),w,SOFT,k)
        s.lid=s.lids()
        for (e,k),(up,low) in zip(s.eye,s.lid):
            sg=np.sign(e[0]); out,inn=(up[0],up[-1]) if abs(up[0][0])>abs(up[-1][0]) else (up[-1],up[0]); u=up if out is up[0] else up[::-1]; l=low if abs(low[0][0])>abs(low[-1][0]) else low[::-1]
            line(l+[0,-.0004,0],1.4,col(206,142,126),.8,soft=.5); line(l+[0,.0002,0],[1.0,.8,.6,.5],col(112,66,56),.85); line(u+[0,.0004,0],[2.9,2.6,2.1,1.5],INK,1.,soft=.25)
            for dy,da,w,q0 in ((.0035,.0045,.75,.55),(-.0010,.0005,.75,.60),(-.0055,-.0040,.7,.45)): # laughing lines beside the eye
                a0=np.degrees(np.arctan2(out[0],-(out[2]+.02))); line(s.surface([(a0+4*sg,out[1]+dy),(a0+9*sg,out[1]+dy+da*.6),(a0+14*sg,out[1]+dy+da*1.6)]),w,SOFT,q0)
        for sg in (1,-1): # the shape under the brows
            q=s.brow_line(sg,200); r=np.random.default_rng(9); near=np.nonzero(np.linalg.norm(P-q.mean(0),axis=1)<.03)[0]; d,i=cKDTree(q).query(P[near]); u=i/199; w=np.interp(u,[0,.15,.6,1],[2.6,3.4,3.0,1.0])*1e-3; f=(P[near][:,1]*.8+np.abs(P[near][:,0])*.6)*1e3; rough_=.5+.5*np.sin(f*4.4+np.sin(f*1.7)*2); m=np.zeros(len(P)); m[near]=sm(w*1.15,w*.70,d*(1+.30*rough_)); mix(col(112,104,99),.88*m)
        # 6. the mouth: quiet lips and one clear line between them
        mix(col(186,112,102),.62*sm(.30,.75,lips)); m=[]
        for a in np.linspace(-.0265,.0265,70):
            ys=np.linspace(-.052,-.022,90); hz=np.array([(lambda h:9. if h is None else h[2])(s.T.ray_cast(s.Vec((a,b,-.3)),s.Vec((0,0,1)),.5)[0]) for b in ys]); r=np.convolve(np.r_[[hz[0]]*8,hz,[hz[-1]]*8],np.ones(17)/17,'valid'); j=np.argmax(np.minimum(hz-r,.01)); h=s.T.ray_cast(s.Vec((a,ys[j]-.0003,-.3)),s.Vec((0,0,1)),.5)[0]; m.append(np.array(h))
        m=np.array(m); m=np.stack([np.convolve(np.r_[[a[0]]*4,a,[a[-1]]*4],np.ones(9)/9,'valid') for a in m.T],1); s.mouth=m; line(m,1.5,col(92,48,44),.92,ends=.12); line(m[8:-8]+[0,-.0105,.002],2.6,col(168,112,96),.35,soft=.5)
        if hasattr(s,'hairy'): # the skin gets grey where the hair starts, in single soft strands
            d=s.at_(s.hairy); f=np.sin(A*9.5+np.sin(y*260)*1.5)*.5+np.sin(A*17+1.3)*.3; mix(col(172,166,160),.85*sm(-.0055,.0100,d+.0022*f))
        # 7. a few soft spots of age, near the hair only
        for a,h,r_,k in ((-50,.086,2.4,.22),(54,.074,1.9,.20),(60,.016,2.0,.16)): d=np.hypot((A-a)*1.6,(y-h)*1e3); mix(col(150,102,80),k*sm(r_*1.4,r_*.5,d))
        ink=np.zeros((TEX*TEX,3)); ink[s.on]=np.clip(c,0,1); img=ink.reshape(TEX,TEX,3); have=np.zeros(TEX*TEX,bool); have[s.on]=True; from scipy.ndimage import distance_transform_edt; i=distance_transform_edt(~have.reshape(TEX,TEX),return_distances=False,return_indices=True); img=img[i[0],i[1]]; s.img=(img*255+.5).astype(np.uint8); return np.ones((len(V),3))
    def split(s):
        """points that lie on two places of the picture become two points: which old point each one is, its place, and the triangles"""
        key=np.stack([s.F.ravel(),np.round(s.U[s.L.ravel()][:,0]*1e6).astype(np.int64),np.round(s.U[s.L.ravel()][:,1]*1e6).astype(np.int64)],1); u,first,inv=np.unique(key,axis=0,return_index=True,return_inverse=True); return u[:,0],s.U[s.L.ravel()][first],inv.reshape(-1,3)
if __name__=='__main__':
    p=old_man(); H=OldHead(p); import hair as HR; (bv,bf),(hv,hf,hn,hu,hc)=HR.swept(H); H.paint(); b=H.brows(); g=H.glasses(); np.savez('/tmp/old_rest.npz',bv=bv,bf=bf,hv=hv,hf=hf,hn=hn,hu=hu,hc=hc,wv=b[0],wf=b[1],wt=b[2],gv=g[0],gf=g[1],gn=g[2],gu=g[3]); from PIL import Image; Image.fromarray(H.img).save('/tmp/old_skin.png'); v,u,f=H.split(); np.savez('/tmp/old_head.npz',V=H.V[v],N=H.N[v],U=u,F=f,eye=np.array([e for e,k in H.eye]),k=np.array([k for e,k in H.eye])); print('crown',H.V[:,1].max().round(4),'eyes',H.eye[0])
