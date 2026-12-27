"""hair as games make it: strips with painted strands and soft ends, in layers from inside to outside.
hair.py <file.png> paints the strands. bob() = Hale, combed() = Mr. Varga"""
import sys; from gear import *; from mathutils.bvhtree import BVHTree; from mathutils import Vector
def paint(path,seed=4,W=256,H=1024):
    """four strips side by side: full, half full, one pointed lock, a few loose hairs. red = light or dark strand, alpha = hair"""
    from PIL import Image; r=np.random.default_rng(seed); out=[]; S=3; v=np.linspace(0,1,H)[:,None]; px=(np.arange(W*S)+.5)/(W*S)
    for kind,(count,tips,first,wide) in enumerate(((330,3,.72,.0085),(240,2,.60,.0085),(190,1,.55,.0080),(26,26,.30,.0070))):
        A=np.zeros((H,W*S)); T=np.full((H,W*S),.5); c=np.linspace(.12,.88,tips)+r.normal(0,.02,tips) if tips>1 else np.array([.5]); ends=r.uniform(.88,1.,tips) if tips<26 else np.ones(tips); tone_=r.normal(0,.16,tips)
        for i in range(count):
            x0=r.uniform(.05,.95) if kind<3 else r.uniform(.08,.92); k=int(np.argmin(np.abs(c-x0))) if kind<3 else i%tips; e=min(1.,ends[k]*(1-1.1*(abs(x0-c[k])*tips/1.1)**2*.22)*r.uniform(.93,1.)) if kind<3 else r.uniform(.70,1.); s=r.uniform(0,.13)*(.35+abs(x0-.5)*1.6); pull=sm(first,1.10,v[:,0])*(.62 if kind<3 else .0); x=x0+(c[k]-x0)*pull+.010*np.sin(v[:,0]*r.uniform(3,9)+r.uniform(0,6.3))+(.045*np.sin(v[:,0]*r.uniform(1.5,3)+r.uniform(0,6.3)) if kind==3 else 0)
            w=wide*r.uniform(.6,1.25)*sm(s,s+.10,v[:,0])**.6*np.clip((e-v[:,0])/.13,0,1)**.6; a=np.clip((w[:,None]-np.abs(px-x[:,None]))*W*S/2+.5,0,1)*(w[:,None]>1e-4); t=.5+r.normal(0,.13)+(tone_[k] if kind<3 else 0)*sm(.2,.9,v)+.05*np.sin(v*r.uniform(4,14)+i); m=a>.02; T=np.where(m,T*(1-a)+t*a,T); A=np.maximum(A,a)
        g=lambda q:q.reshape(H,W,S).mean(2); a=g(A); t=g(T*A)/np.maximum(g(A),1e-3); t=np.where(a>.01,t,.5); out.append(np.stack([t,t*0+v,t*0+kind/4,a],2))
    I=np.concatenate(out,1); Image.fromarray((np.clip(I,0,1)*255+.5).astype(np.uint8),'RGBA').resize((512,512),Image.LANCZOS).save(path)
def strip(P,N,wide,kind,across=5,curve=.12,flip=False,v0=0.,v1=1.,turn=.45):
    """a bent strip along a path. N: away from the head. gives points, faces, normals, uv"""
    P=np.asarray(P,float); T=norm3(np.gradient(P,axis=0)); N=norm3(np.asarray(N,float)-T*(T*N).sum(1,keepdims=True)); S=norm3(np.cross(T,N)); a=np.linspace(-1,1,across); w=np.broadcast_to(wide,len(P))[:,None,None]/2
    V=P[:,None]+S[:,None]*w*a[None,:,None]-N[:,None]*(a[None,:,None]**2)*w*curve*2; n=norm3(N[:,None]+S[:,None]*a[None,:,None]*turn); u=(a+1)/2; u=1-u if flip else u
    uv=np.stack(np.broadcast_arrays((kind+.02+.96*u)[None,:]/4,np.linspace(v0,v1,len(P))[:,None]),-1); v,f=grid(V); return v,f,n.reshape(-1,3),uv.reshape(-1,2)
def pile(L):
    V=[];F=[];N=[];U=[];C=[];n=0
    for (v,f,m,u),c in L: V.append(v);F.append(f+n);N.append(m);U.append(u);C.append(np.full((len(v),3),c)); n+=len(v)
    return [np.concatenate(q) for q in (V,F,N,U,C)]
def bob(p,k=1.,seed=5):
    """short dark hair: it lies on the head, goes under the strap and hangs to the collar. Longer at the back, the ends are soft points that turn in"""
    r=np.random.default_rng(seed); c0=np.array([0,.030,0]); h=p.J['head']; f=[g for g in p.faces('body') if all(p.V[i,1]>h[1]-.10 for i in g)]; T=BVHTree.FromPolygons((p.V-h).tolist(),[list(map(int,g)) for g in f]); o=np.array([0,.045,.004]); skin={}
    def head_r(a,e):
        d=np.array([np.sin(a)*np.cos(e),np.sin(e),np.cos(a)*np.cos(e)]); q=T.ray_cast(Vector(o),Vector(d),.3); return q[3] if q[3] else .09
    A=np.linspace(-2.2,2.2,45); E=np.linspace(0,rad(88),14); H=np.array([[head_r(a,e) for a in A] for e in E]); from scipy.ndimage import gaussian_filter; from scipy.interpolate import RegularGridInterpolator; H=gaussian_filter(H,(1.,2.)); R=RegularGridInterpolator((E,A),H,bounds_error=False,fill_value=None)
    strap=lambda a:1/np.sqrt((np.sin(a)/(.092*k))**2+(np.cos(a)/(.1060*k))**2)          # nothing may come through the strap of the mask
    def path(a,thick,end,flare,tuck,m1=7,m2=11,drift=0.):
        """from the crown over the head, then straight down"""
        e=np.linspace(rad(80),0,m1); aa=np.full(m1,a); rr=R(np.stack([e,aa],1))+thick; up=o+np.stack([np.sin(a)*np.cos(e)*rr,np.sin(e)*rr,np.cos(a)*np.cos(e)*rr],1); r0=min(rr[-1],strap(a)-.0035); y=np.linspace(o[1],end,m2+1)[1:]; t=np.linspace(0,1,m2+1)[1:]; under=sm(.016,-.012,y); rad_=r0+(flare+.006)*under-tuck*sm(.70,1.,t)**1.5; ab=a+drift*t**2; dn=np.stack([np.sin(ab)*rad_,y,o[2]+np.cos(ab)*rad_],1); lim=np.minimum(1,(strap(a)-.0030)/np.maximum(np.hypot(up[:,0],up[:,2]-o[2]),1e-6)); mask_=(up[:,1]<.080)[:,None]*1.; up[:,[0,2]]=(up[:,[0,2]]-[0,o[2]])*(1-mask_*(1-lim[:,None]))+[0,o[2]]; P=np.concatenate([up,dn]); N=np.concatenate([np.stack([np.sin(a)*np.cos(e),np.sin(e),np.cos(a)*np.cos(e)],1),np.stack([np.sin(ab),-.10-.25*sm(.7,1,t),np.cos(ab)],1)]); return P,norm3(N)
    an=rad(np.linspace(-100,100,41)); rows=np.array([path(a,.0035,-.012,-.004,0.)[0] for a in an]).transpose(1,0,2); inn=grid(rows); L=[]
    for layer,(count,wide,thick,flare,low,kinds,most) in enumerate(((19,.036,.0050,.000,-.052,(0,0,1),92),(18,.033,.0062,.006,-.062,(0,1,1),84),(15,.030,.0072,.011,-.063,(1,2,2),76),(9,.018,.0080,.0145,-.061,(2,2,3),70))):
        a0=rad(np.linspace(-most,most,count))+r.normal(0,.030,count); wave=lambda a:.0050*np.sin(a*8.5+1.1*layer)+.0035*np.sin(a*17+2.3*layer)
        for a in a0[np.argsort(np.abs(a0))[::-1]]:
            back=np.clip(np.cos(a),0,1)**1.5; end=low-.024*back+.008+wave(a)+r.normal(0,.0035); P,N=path(a,thick,end,flare+r.normal(0,.0020),r.normal(.018,.005) if layer<3 else r.normal(.006,.006),drift=r.normal(0,.05)+.05*np.sin(a*3+layer)); m=len(P); t=np.linspace(0,1,m); w=wide*np.interp(t,[0,.12,.35,.72,.9,1],[.25,.55,1.,1.05,.90,(.80,.62,.55,.6)[layer]])*r.uniform(.88,1.12); L.append((strip(P,N,w,r.choice(kinds),curve=(.10,.16,.24,.20)[layer],turn=(.45,.7,1.,.9)[layer],flip=r.random()<.5),np.clip(r.normal(1,.10),.75,1.25)))
    V,F,N,U,C=pile(L); return (inn[0],inn[1]),(V,F,N,U,C)
def combed(H,seed=3):
    """white hair, combed back from the forehead, with soft roots. H: the head of Mr. Varga"""
    from scipy.spatial import cKDTree; V,Nn=H.V,H.N; r=np.random.default_rng(seed); x,y,z=V.T; top=y.max()
    ax_=np.abs(x); front=-.0940+.049*sm(.008,.064,ax_)+.0012*np.sin(y*520+3*np.sin(x*200))+.0009*np.sin(x*620+1.); line=z-front             # the hairline: low in front, further back at the temples
    low=y-np.interp(z,[-.074,-.058,-.048,-.038,-.030,-.022,.016,.026,.05,.09],[.100,.066,.034,.012,.004,.004,-.016,-.024,-.031,-.034]); ear=np.hypot((z-.002)/.027,(y-.017)/.043)-1; ear=np.where(ax_>.055,ear*.034,1.); burn=sm(-.012,-.022,z)*sm(.050,.036,y)      # burn: the short hair in front of the ear
    d=np.minimum(np.minimum(line,low),ear); d=np.where((y<.080)&(z<-.055),np.minimum(d,z+.055),d); H.hairy=d; H.burn=burn
    ok=d>-.004; u=np.unique(H.F[np.all(ok[H.F],1)]); new=-np.ones(len(V),int); new[u]=np.arange(len(u)); f=new[H.F[np.all(ok[H.F],1)]]; v,n,de=V[u],Nn[u],d[u]; v=smooth(v,f,4,.5); n=normals(v,f)
    high=np.clip((v[:,1]-.045)/(top-.045),0,1); fr=sm(.062,.012,de)*sm(.070,.105,v[:,1])*sm(.066,.030,np.abs(v[:,0])); bu=burn[u]; lift=(.0040+.0055*high+.0105*fr)*sm(-.004,.018,de)*(1-.75*bu); hull=v+n*lift[:,None]; hull=smooth(hull,f,6,.5); hn=normals(hull,f); base=(v+n*(lift*.55-.0016)[:,None],f)
    T=cKDTree(hull); T0=cKDTree(V); g=lambda q:np.clip((q[1]-.070)/.045,0,1)
    def on(q):
        dd,i=T.query(q,k=6); w=1/(dd+1e-4); w/=w.sum(); a=(hull[i]*w[:,None]).sum(0); m=norm((hn[i]*w[:,None]).sum(0)); return q-m*np.dot(q-a,m),m,(de[i]*w).sum()
    def comb(q):
        k=g(q); s=np.sign(q[0]) if abs(q[0])>1e-3 else 0.; side=np.clip(abs(q[0])/.05,0,1); return norm(np.array([.16*s*side,.0,1.])*k+np.array([.02*s,-.50-.50*sm(.02,.08,q[2]),.86-.45*sm(.03,.09,q[2])])*(1-k))
    L=[]; rows=((-.003,.0036),(.005,.0032),(.014,.0028),(.030,.0024),(.055,.0020),(.085,.0017),(.115,.0014),(.145,.0011),(.172,.0009))
    order=[(q,o,k) for k,(q,o) in enumerate(rows)][::-1]            # what lies further back is under what comes from the front
    for dist,off,k in order:
        c=np.nonzero(np.abs(de-dist)<.0035)[0]; pts=hull[c]; keep=[]; thin=bu[c]
        for i in r.permutation(len(c)):
            if all(np.linalg.norm(pts[i]-pts[j])>.0085 for j in keep): keep.append(i)
        for i in keep:
            q=pts[i].copy(); top_=g(q); long=r.uniform(.120,.160)*top_+r.uniform(.080,.112)*(1-top_); long=long*(1-thin[i])+r.uniform(.016,.024)*thin[i]; m=16; P=[];M=[]; wob=r.normal(0,.10); step=long/(m-1)
            for j in range(m):
                a,n_,e=on(q)
                if j>2 and d[T0.query(a-n_*.004)[1]]<-.0015: break          # the ear, or where the hair ends
                P.append(a+n_*(off*(1-.6*thin[i])*min(1,.25+j/4)+.0004+.0006*np.sin(np.pi*j/(m-1))-.0006*max(0,j-m+4)/3)); M.append(n_); w=comb(a); w=norm(w*(1-thin[i])+np.array([0,-1.,.35])*thin[i]); sd=np.cross(n_,w); w=norm(w+sd*wob*.35); w=norm(w-n_*np.dot(w,n_)); q=a+w*step
            if len(P)<5: continue
            P=np.array(P); m=len(P); kind=r.choice((0,0,0,1) if k>1 else (0,0,1)) if thin[i]<.4 else 3; L.append((strip(P,np.array(M),r.uniform(.019,.028)*(1-.40*thin[i])*np.interp(np.linspace(0,1,m),[0,.2,.7,1],[.85,1,.95,.60]),kind,curve=.03,flip=r.random()<.5),np.clip(r.normal(1,.030),.92,1.08)))
    return base,pile(L)
if __name__=='__main__': paint(sys.argv[1])
