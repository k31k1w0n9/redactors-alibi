"""facial expressions as shapes of the head: every shape is a movement of the points. The free expression data (CC0 body data) gives the muscles,
the lids turn around the eyeball by themselves, and a few drawn lines (forehead, between the brows, cheek) lie under the skin until a shape brings them out"""
from fit import *; from eyehole import opening
UNITS=[f'eye-{s}-{k}' for s in ('left','right') for k in ('closure','opened-up','slit')]+[f'eyebrows-{s}-{k}' for s in ('left','right') for k in ('down','extern-up','inner-up','up')]+['mouth-'+k for k in ('compression','corner-puller','depression','depression-retraction','elevation','eversion','open','parling','part-later','protusion','pursing','retraction','upward-retraction')]+['nose-compression','nose-depression']+[f'nose-{s}-{k}' for s in ('left','right') for k in ('dilatation','elevation')]
_U=None
def units(race='caucasian'):
    global _U
    f=f'/root/work/faces/expr_{race}.npz'
    if not os.path.exists(f):
        b=headV(make(old=.05,thin=.7)); D=[]
        for n in UNITS: D.append((headV(make(old=.05,thin=.7,shape=[(f'expression/units/{race}/{n}',1.)]))-b).astype(np.float32))
        np.savez(f,N=UNITS,D=np.array(D))
    if _U is None: z=np.load(f); _U=dict(zip(z['N'].tolist(),z['D'].astype(float)))
    return _U
# sides as one sees them in the picture: L = left in the picture = his right side (x > 0), R = right in the picture
SIDE=dict(L=lambda x:sm(-.010,.010,x),R=lambda x:sm(.010,-.010,x))
BROW={'L':'right','R':'left'}
class Face:
    def __init__(s,V,F,EY):
        s.V,s.F,s.EY=V,F,EY; s.eye={}; s.taper=.0006; s.teeth_move=(0.,0.); s.teeth_bow=.0048; s.throat=0.; s.corner=None; s.mouth_y=-.0285; s.teeth_z=-.0955; s.browline=([8,20,33,46,58],[9.5,12.,14.6,16.,10.5]); s.U=None
        for c,r in EY: X,a,b=opening(V,F,(c,r)); k=(X-X.mean())/np.ptp(X); fit_=lambda y:np.polyval(np.polyfit(k,y,5),k); s.eye['L' if c[0]>0 else 'R']=(c,r,(X,fit_(a),fit_(b)))      # smooth lid lines
    def lid(s,side,a,b=0.,squint=0.):
        """a: how far the upper lid goes down (1 = shut, below 0 = wide open). b: the lower lid goes up. They turn around the ball of the eye"""
        c,r,(X,up,lo)=s.eye[side]; q=(np.abs(s.V-c)<.030).all(1); i=np.nonzero(q)[0]; p=s.V[i]-c; x=s.V[i,0]; u=np.interp(x,X,up); l=np.interp(x,X,lo); out=np.maximum(np.maximum(X[0]-x,x-X[-1]),0); near=sm(.0055,.0005,out); mid=(u+l)/2; y=s.V[i,1]; upper=y>mid; R0=np.sqrt(np.maximum(r**2-(x-c[0])**2,(.35*r)**2)); ang=lambda yy:np.arcsin(np.clip((yy-c[1])/R0,-.98,.98))
        meet=l+.16*(u-l); ends=sm(-.0004-s.taper,s.taper,np.minimum(x-X[0],X[-1]-x)); hu=y-u; hl=l-y; fu=sm(.0120,.0046,hu)*near*upper; fl=sm(.0085,.0016,hl)*near*(~upper); t=np.zeros(len(i)); da=(ang(u)-ang(meet))*ends; t=np.where(upper,-a*da*fu,b*(ang(meet)-ang(l))*fl); t=t*sm(-.004,-.0085,p[:,2]) if False else t
        cs,sn=np.cos(t),np.sin(t); Y=p[:,1]*cs-p[:,2]*sn; Z=p[:,2]*cs+p[:,1]*sn; D=np.zeros_like(s.V); D[i,1]=Y-p[:,1]; D[i,2]=Z-p[:,2]; return D
    def mix(s,**k):
        """name=(left, right) or one number for both. lid=, low= for the lids, brow_down= and so on for the brows, everything else is a muscle of the free data"""
        U=s.U or units(); D=np.zeros_like(s.V); x=s.V[:,0]; two_=lambda v:v if isinstance(v,(tuple,list)) else (v,v); lid=two_(k.pop('lid',0.)); low=two_(k.pop('low',0.)); browL=k.pop('browL',None); browR=k.pop('browR',None); knit=k.pop('knit',0.)
        for sd,a,b in zip('LR',lid,low):
            if a or b: D+=s.lid(sd,a,b)
        for sd,b in (('L',browL),('R',browR)):
            if b is not None or knit: D+=s.brow(sd,b or (0,)*5,knit)
        for n,v in k.items():
            n=n.replace('_','-')
            for sd,a in zip('LR',two_(v)):
                if not a: continue
                if n=='mouth-part-later' and s.corner: D+=U[n]*(a*SIDE[sd](x)*s.shut_corner())[:,None]; continue
                if n.startswith('brow-'): D+=U[f'eyebrows-{BROW[sd]}-{n[5:]}']*a
                elif n.startswith('nose-') and f'nose-left-{n[5:]}' in U: D+=U[f'nose-{BROW[sd]}-{n[5:]}']*a
                else: D+=U[n]*a*SIDE[sd](x)[:,None]
        return D
    def shut_corner(s):
        """the last millimetres of the mouth stay shut when it opens, so the painted line ends in one point"""
        x=np.abs(s.V[:,0]); y=np.abs(s.V[:,1]-s.mouth_y); return 1-sm(s.corner-.0058,s.corner+.0002,x)*sm(.0150,.0050,y)
    # --- the brows: a band of skin that slides over the bone
    BU=np.array([6.,14.,25.,37.,48.,60.])
    def front(s,V,P):
        """depth of the face, seen from the front, at (x,y)"""
        T=s.__dict__.setdefault('_t',{}); k=id(V); T.setdefault(k,BVHTree.FromPolygons(V.tolist(),s.F.tolist())); return np.array([(lambda h:np.nan if h is None else h[2])(T[k].ray_cast(Vector((x,y,-.3)),Vector((0,0,1)),.3)[0]) for x,y in P.tolist()])
    def brow(s,side,dy,dx=0.):
        """dy: how far the brow goes up at 5 places from the inner end to the outer end, in mm. dx: the inner end goes to the middle"""
        sg=1 if side=='L' else -1; c=s.eye[side][0]; x=s.V[:,0]*sg*1e3; y=(s.V[:,1]-c[1])*1e3; q=(s.V[:,2]<c[2]+.0323)&(y>3.5)&(y<46)&(x>-14); i=np.nonzero(q)[0]; xi,yi=x[i],y[i]; mid=np.interp(xi,*s.browline); d=np.interp(xi,s.BU,[dy[0],*dy]); from scipy.ndimage import gaussian_filter1d as g1
        gx=np.arange(-20,80,1.); gd=g1(np.interp(gx,s.BU,[dy[0],*dy]),3.,mode='nearest'); d=np.interp(xi,gx,gd)*sm(-9.,3.,xi)*sm(68,56,xi); h=yi-mid; w=np.where(h>0,sm(20.,4.5,h),sm(-(mid-4.4).clip(4.8,20),-3.8,h)); mv=d*w/1e3; mx=-dx*sm(26,9,xi)*sm(-2,7,xi)*w/1e3*sg
        P=np.c_[s.V[i,0],s.V[i,1]]; Q=P+np.c_[mx,mv]; z0=s.front(s.V,P); z1=s.front(s.V,Q); dz=np.nan_to_num(z1-z0); D=np.zeros_like(s.V); D[i]=np.c_[mx,mv,dz]; return D
    # --- things that the paint of the calm face can't show: teeth, and lines that come only with a shape
    def teeth(s,jaw=None):
        """two simple curved bands behind the lips. jaw = the movement of the head for a shape: the lower band goes along"""
        y0=s.mouth_y; X=np.linspace(-.0195,.0195,25); ta=1-.75*np.abs(X/.0195)**3; out=[]
        for (top,bot),mv in zip(((y0+.0110,y0+.0012),(y0-.0030,y0-.0110)),s.teeth_move):
            mv=mv or 0.
            z=s.teeth_z+mv+s.teeth_bow*(X/.012)**2; V=np.concatenate([np.c_[X,(top if top>y0 else bot)+(yy-(top if top>y0 else bot))*ta,z+(0 if k else .0006)] for k,yy in enumerate((top,(top+bot)/2,bot))]); F=[]
            for r in range(2):
                for c in range(24): a=r*25+c; F+=[(a,a+25,a+1),(a+1,a+25,a+26)]
            out.append((V,np.array(F)))
        return out
    def line(s,P,w,Vd,lift=.00035,deep=.0035):
        """a drawn line on the changed face Vd. P: (u, height over the eye) in mm, w: widths in mm. Gives the hidden place and the shown place of the same points"""
        import drawn_paint as DP; c=s.EY[0][0]; q=DP.curve(P,6); q=np.array(q); n=len(q); ws=np.interp(np.linspace(0,1,n),np.linspace(0,1,len(w)),w); t=np.gradient(q,axis=0); t/=np.linalg.norm(t,axis=1)[:,None]; nn=np.c_[-t[:,1],t[:,0]]; A=np.concatenate([q+nn*ws[:,None]/2,q,q-nn*ws[:,None]/2]); xy=np.c_[-A[:,0]/1e3,A[:,1]/1e3+c[1]]; z=s.front(Vd,xy); z=np.where(np.isnan(z),np.nanmedian(z),z); on=np.c_[xy,z-lift]; cxy=np.tile(np.c_[-q[:,0]/1e3,q[:,1]/1e3+c[1]],(3,1)); z=s.front(s.V,cxy); z=np.where(np.isnan(z),np.nanmedian(z),z); off=np.c_[cxy,z+deep]; F=[]
        for r in range(2):
            for k in range(n-1): a=r*n+k; F+=[(a,a+1,a+n),(a+1,a+n+1,a+n)]
        return off,on,np.array(F)
def inside(V,F,at=(0.,0.,0.)):
    """0..1 per point: the hollow of the mouth behind the lips = everything one can reach there without coming to the front"""
    from scipy.sparse.csgraph import connected_components as cc; import scipy.sparse as sp; e=np.concatenate([F[:,[0,1]],F[:,[1,2]],F[:,[2,0]]]); V=V-np.array(at); box=(np.abs(V[:,0])<.05)&(V[:,1]<.03)&(V[:,1]>-.085)&(V[:,2]<.03); i=np.nonzero(box)[0]; f=Face.__new__(Face); f.F=F; z=np.full(len(V),np.nan); z[i]=f.front(V,V[i,:2]); back=np.nan_to_num(V[:,2]-z); hid=box&(back>.0034); q=e[hid[e].all(1)]; n,l=cc(sp.coo_matrix((np.ones(len(q)),(q[:,0],q[:,1])),(len(V),)*2),directed=False)
    c=np.nonzero(hid&(np.abs(V[:,0])<.012)&(V[:,1]<-.012)&(V[:,1]>-.05)&(V[:,2]>-.09)&(V[:,2]<-.06))[0]; k=np.bincount(l[c]).argmax(); m=l==k; print('inside of the mouth:',int(m.sum()),'points'); assert m.sum()<20000
    return np.where(m,sm(.0030,.0042,back),0)
PATCH=dict(mouth='#26130F',teeth='#A8957D',teeth2='#7C6A58',line='#3A241B',soft='#9C6B50',deep='#7E5342')
def finish_paint(png,out,on=None):
    """puts a few plain colours for the added parts into free corners of the picture. Gives the place (u,v) of each"""
    from PIL import Image; from facepaint import ON; im=np.asarray(Image.open(png).convert('RGB'),float).copy(); TEX=im.shape[0]
    if on is None: on=np.zeros(TEX*TEX,bool); on[ON]=1
    far=dte_(~on.reshape(TEX,TEX)); far=np.minimum(far,dte_(np.pad(np.ones((TEX,TEX)),1))[1:-1,1:-1]); P={}
    for n,c in PATCH.items():
        j=np.unravel_index(np.argmax(far),far.shape); y,x=j; h=int(min(far[j]*.70,26)); assert h>=10,(n,far[j]); im[y-h:y+h,x-h:x+h]=[int(c[i:i+2],16) for i in (1,3,5)]; print(n,y,x,h); far=np.minimum(far,np.maximum(np.abs(np.arange(TEX)[:,None]-y),np.abs(np.arange(TEX)[None]-x))-h); P[n]=((x+.5)/TEX,1-(y+.5)/TEX)
    Image.fromarray(im.clip(0,255).astype(np.uint8)).save(out,optimize=True); return P
from scipy.ndimage import distance_transform_edt as dte_

def carry(V,F,UVt,v,f,u,X):
    """values X (points x k) of the full head for every point of the lighter head, found over the place on the picture, so that upper and lower lip never mix"""
    from scipy.spatial import cKDTree; c=UVt.mean(1); T=cKDTree(c); q=u.reshape(-1,2); a,b,e=UVt[:,0],UVt[:,1]-UVt[:,0],UVt[:,2]-UVt[:,0]; det=b[:,0]*e[:,1]-b[:,1]*e[:,0]; best=np.full(len(q),-9.); tri=np.zeros(len(q),int); W=np.zeros((len(q),3)); _,N=T.query(q,k=40); P3=v[f].reshape(-1,3); C3=V[F].mean(1)
    for k in range(40):
        n=N[:,k]; d=q-a[n]; dt=np.where(np.abs(det[n])<1e-14,np.nan,det[n]); s_=(d[:,0]*e[n,1]-d[:,1]*e[n,0])/dt; t=(b[n,0]*d[:,1]-b[n,1]*d[:,0])/dt; w=np.stack([1-s_-t,s_,t],1); m=np.nan_to_num(w.min(1),nan=-9.)-50*np.maximum(np.linalg.norm(C3[n]-P3,axis=1)-.006,0); g=m>best; best[g]=m[g]; tri[g]=n[g]; W[g]=w[g]
    W=W.clip(0,1); W/=np.maximum(W.sum(1,keepdims=True),1e-9); R=np.einsum('nk,nk...->n...',W,X[F[tri]]); bad=best<-.5; i=cKDTree(V).query(P3[bad])[1]; R[bad]=X[i]; out=np.zeros((len(v),X.shape[1])); cnt=np.zeros(len(v)); np.add.at(out,f.ravel(),R); np.add.at(cnt,f.ravel(),1); print('carried over the surface in 3d instead:',int(bad.sum()),'of',len(q)); return out/np.maximum(cnt,1)[:,None]
def dark_mouth(F,uvc,ins,P):
    """the hollow of the mouth has no place of its own on the picture: it takes the plain dark colour. uvc: one (u,v) for every corner of every triangle"""
    u=uvc.reshape(-1,3,2).copy(); u[(ins[F]>.5).all(1)]=P['mouth']; return u
# what each person does. u = mm from the middle (+ = right in the picture), heights over the eye. _eyes comes first, _mouth a moment later
LOOKS=dict(
 reyes=dict(
  blink=dict(lid=1.,low=1.), talk=dict(mouth_part_later=.30,mouth_depression=.10),
  evasive_eyes=dict(lid=(.26,.26),low=(.2,.2),browL=(4.5,2.5,0,-1.5,-2),browR=(3.,1.5,0,-1.5,-2.)), evasive_mouth=dict(mouth_depression=.45,mouth_parling=-.4,mouth_retraction=.2),
  lying_eyes=dict(lid=(.34,.24),low=(.7,.6),browL=(-1.5,-1.5,-1.,-.5,0),browR=(1.,3.,5.5,6.,4.)), lying_mouth=dict(mouth_corner_puller=(.80,.08),mouth_retraction=(.40,.0)),
  caught_eyes=dict(lid=(-.70,-.60),low=-.4,browL=(6.5,6.,4.5,2.5,0.),browR=(5.5,5.,4.,2.5,1.),knit=1.2), caught_mouth=dict(mouth_part_later=.44,mouth_depression=(.45,.70),mouth_retraction=(.25,.10))),
)
LOOKS['sterling']=dict(   # posh and controlled. She never looks small: her lie is a kind face, and when she is caught the mask falls
  blink=dict(lid=1.,low=1.), talk=dict(mouth_part_later=.30,mouth_depression=.10),
  evasive_eyes=dict(lid=(.30,.30),low=(.1,.1),browL=(2.5,3.5,4.5,4.,2.),browR=(1.,1.,.5,0.,0.)), evasive_mouth=dict(mouth_parling=-.5,mouth_depression=.35,mouth_retraction=.15),
  lying_eyes=dict(lid=(.20,.24),low=(.55,.55),browL=(5.5,4.5,2.5,0.,-1.),browR=(5.5,5.,4.,2.5,1.)), lying_mouth=dict(mouth_corner_puller=(.68,.36),mouth_retraction=(.30,.15)),
  caught_eyes=dict(lid=(-.50,-.46),low=-.45,browL=(7.,6.5,5.,3.,1.),browR=(8.,7.5,6.,4.,2.),knit=2.5), caught_mouth=dict(mouth_part_later=.38,mouth_depression=(.65,.35),mouth_retraction=(.1,.25)))
LOOKS['varga']=dict(     # a kind old teacher: his smile reaches the eyes, and he can look strict
  blink=dict(lid=1.,low=1.), talk=dict(mouth_part_later=.30,mouth_depression=.05),
  smile=dict(lid=(.16,.16),low=(1.0,1.0),browL=(1.,1.5,1.5,1.,.5),browR=(1.,1.5,1.5,1.,.5),mouth_corner_puller=(.50,.58),mouth_retraction=.2),
  stern=dict(lid=(.12,.12),low=(.4,.4),browL=(-3.,-2.,-.5,0.,0.),browR=(-3.,-2.,-.5,0.,0.),knit=1.5,mouth_depression=.5,mouth_parling=-.4))
LINES=dict(
 sterling=[('lying_mouth','deep',[(-20,-46.5),(-27.,-50.),(-32.8,-56.),(-36.,-63.5)],[.1,1.2,1.4,.15]),('caught_eyes','soft',[(-4.6,15),(-3.8,20),(-4.6,26)],[.1,1.4,.1]),('caught_eyes','soft',[(4.6,16),(3.9,21),(4.8,27)],[.1,1.4,.1])],
 reyes=[('lying_mouth','deep',[(-16.5,-37),(-24.5,-42.5),(-31.5,-50.5),(-35.5,-59.5)],[.1,1.4,1.7,.2]),
  ('caught_eyes','soft',[(-15,37.4),(-6,39.8),(4,39.8),(14,37.6)],[.1,1.7,1.7,.1]),('caught_eyes','soft',[(-10.5,31.4),(-3.5,33.4),(3.5,33.4),(10,31.6)],[.1,1.5,1.5,.1])],
)
TEETH=dict(talk=1,caught_mouth=1)
class Shapes:
    """all movements of one person: D[name] = movement of every point of the head, and the added parts with their own movements"""
    def __init__(s,who,V,F,EY,face=None,low=None):
        s.f=face or Face(V,F,EY); s.V,s.F=V,F; s.f.corner=s.f.corner or (.0200 if who=='reyes' else None); s.D={k:s.f.mix(**c) for k,c in LOOKS[who].items()}; s.parts=[]; low=masks()['low']>.6 if low is None else low; j=np.nonzero(low&(np.abs(V[:,0])<.012))[0]
        (a,q),(b,q2)=s.f.teeth(); low=s.f.teeth_move[1] is not None; s.parts+=[dict(V=a,F=q[:,::-1],col='teeth',D={}),dict(V=b,F=q2[:,::-1],col='teeth2',D={k:np.tile(s.D[k][j].mean(0)*[0,1,1],(len(b),1)) for k in s.D if k in TEETH})][:1+low]
        if s.f.throat: x,y,z=.016,s.f.mouth_y,s.f.teeth_z+s.f.throat; s.parts.append(dict(V=np.array([[-x,y+.014,z],[x,y+.014,z],[x,y-.022,z],[-x,y-.022,z]]),F=np.array([(0,2,1),(0,3,2),(0,1,2),(0,2,3)]),col='mouth',D={}))   # a dark wall, so that nobody can look through the mouth into the empty head
        for name,col,P,w in LINES.get(who,[]):
            full=V+s.D[name]; k2=name.replace('_mouth','_eyes') if '_mouth' in name else name.replace('_eyes','_mouth'); full=full+s.D.get(k2,0); off,on,q=s.f.line(P,w,full); s.parts.append(dict(V=off,F=q,col=col,D={name:on-off}))
    def at(s,**w):
        V=s.V+sum(s.D[k]*a for k,a in w.items()); P=[(p['V']+sum(p['D'][k]*a for k,a in w.items() if k in p['D']),p['F'],p['col']) for p in s.parts]; return V,P

def put(g,mesh,who,m,V,F,UVt,v,f,u,nv,png,un,turn,JW,flat,face=None,at=None):
    """writes the lighter head (v,f,u, directions nv) with all shapes and added parts into the model g. turn: the axes of the model, JW(points) -> joints, weights"""
    from finish import corners; out=png.replace('.png','_o.png'); P=finish_paint(png,out); ins=inside(V,F,at) if at is not None else inside(V,F); S=Shapes(who,V,F,m.EY,face); names=list(S.D); X=np.concatenate([S.D[k] for k in names]+[ins[:,None]],1); R=carry(V,F,UVt,v,f,u,X); u=u.copy(); u[(R[:,-1][f]>.5).all(1)]=P['mouth']
    vv,ff,nn,uu,p=corners(v,f,u,nv); D={k:[R[p,3*i:3*i+3]] for i,k in enumerate(names)}; A=[vv]; B=[ff]; C=[nn]; U=[uu]; o=len(vv)
    for q in S.parts:
        v_=q['V']+sum(q['D'].values()) if q['D'] else q['V']; fl=q['F']; ny=np.cross(v_[fl[:,1]]-v_[fl[:,0]],v_[fl[:,2]]-v_[fl[:,0]]).sum(0); q['F']=fl if ny[2]<0 else fl[:,::-1]      # they look to the front
        n=len(q['V']); A.append(q['V']); B.append(q['F']+o); C.append(np.tile(flat,(n,1))); U.append(np.tile(P[q['col']],(n,1))); o+=n
        for k in names: D[k].append(q['D'].get(k,np.zeros((n,3))))
    A,B,C,U=[np.concatenate(x) for x in (A,B,C,U)]; J,W=JW(A); g.mesh(mesh,un(A),B,C*turn,U*[1,-1]+[0,1],J,W); g.shapes(mesh,{k:np.concatenate(d)*turn for k,d in D.items()}); print('head',len(A),'points',len(B),'triangles, shapes:',names); return A,B,U,{k:np.concatenate(d) for k,d in D.items()},out
