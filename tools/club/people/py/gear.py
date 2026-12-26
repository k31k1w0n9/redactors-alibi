"""shoes, masks, caps, hair, the long cuff: own shapes, fitted to the body. Everything in metres, in the frame of its bone"""
from hands import *
def grid(P,close=False,flip=False):
    """P: rows x columns x 3 -> points and triangles"""
    r,c=P.shape[:2]; V=P.reshape(-1,3); F=[]
    for i in range(r-1):
        for j in range(c if close else c-1):
            a,b=i*c+j,i*c+(j+1)%c; q=(a,b,b+c,a+c); F+=[(q[0],q[1],q[2]),(q[0],q[2],q[3])]
    F=np.array(F); return V,(F[:,::-1] if flip else F)
def join(*L):
    V=[];F=[];n=0
    for v,f in L: V.append(v); F.append(np.asarray(f)+n); n+=len(v)
    return np.concatenate(V),np.concatenate(F)
def tube(path,r,n=8,cap=True):
    path=np.asarray(path,float); T=np.gradient(path,axis=0); T/=np.linalg.norm(T,axis=1,keepdims=True)+1e-12; u=norm(np.cross(T[0],(.3,1,.2) if abs(T[0][1])<.9 else (1,0,0))); rows=[]
    r=np.broadcast_to(r,len(path))
    for p,t,k in zip(path,T,r):
        u=norm(u-t*np.dot(u,t)); w=np.cross(t,u); a=np.linspace(0,2*np.pi,n,endpoint=False); rows.append(p+k*(np.cos(a)[:,None]*u+np.sin(a)[:,None]*w))
    if cap: rows=[np.repeat(path[:1],n,0)]+rows+[np.repeat(path[-1:],n,0)]
    return grid(np.array(rows),True,True)
def spline(P,n):
    from scipy.interpolate import CubicSpline
    P=np.asarray(P,float); d=np.r_[0,np.cumsum(np.linalg.norm(np.diff(P,axis=0),axis=1))]; return CubicSpline(d,P)(np.linspace(0,d[-1],n))
ip=lambda x,X,Y:np.interp(x,X,Y)
def smoothip(x,X,Y):
    from scipy.interpolate import PchipInterpolator
    return PchipInterpolator(X,Y)(np.clip(x,X[0],X[-1]))
# --- the shoe: x = to the toes, y = up, z = right. The ankle joint is at 0, the floor at -floor ------------------
def shoe(floor,side,back=-.068,front=.192):
    """side: +1 right shoe, -1 left. Gives upper, sole, laces, toe cap"""
    L=front-back; T=np.linspace(0,1,54); t=.5-.5*np.cos(T*np.pi); X=back+L*t
    wo=smoothip(t,[0,.012,.04,.12,.30,.50,.68,.84,.93,.975,1],[.0,.013,.024,.032,.034,.041,.0485,.0455,.036,.022,.0]); wi=smoothip(t,[0,.012,.04,.12,.30,.50,.68,.84,.93,.975,1],[.0,.013,.024,.031,.028,.031,.0425,.0430,.037,.024,.0]); mid=smoothip(t,[0,.3,.6,.85,1],[0,.001,-.001,-.006,-.009])*-1
    top=smoothip(t,[0,.03,.10,.22,.34,.46,.60,.74,.88,.96,1],[.056,.070,.075,.065,.0675,.0595,.050,.044,.039,.030,.018]); y0=.020; rows=[]; U=np.linspace(0,1,29)
    for x,a,b,h,m in zip(X,wo,wi,top,mid):
        th=np.pi*U; c,s=np.cos(th),np.sin(th); w=np.where(c>0,a,b); e=.62; z=np.sign(c)*np.abs(c)**e*w*(1+.05*s*(1-s)); y=y0+(h-y0)*np.abs(s)**.72; z=z*(1-.16*(s**3)); rows.append(np.stack([np.full_like(z,x),y-floor,(z+m)*side],1))
    up=grid(np.array(rows),False,side<0); out=[('upper',up)]
    # sole: outline a little wider, 22 mm thick, thin line along it
    n=len(X); O=np.concatenate([np.stack([X,(wo+.0035+mid)],1),np.stack([X[::-1],(-wi-.0035+mid)[::-1]],1)]); O[0,0]=O[-1,0]=back-.0030; O[n-1,0]=O[n,0]=front+.0030; rows=[]
    cen=O.mean(0)
    for y,k in ((.0,.965),(.003,.992),(.010,1.),(.0195,1.),(.023,.985),(.0235,.93)): 
        lift=.010*np.clip((O[:,0]-.13)/.06,0,1)**2; rows.append(np.stack([cen[0]+(O[:,0]-cen[0])*(1-(1-k)*.4),y+lift*(1-y/.03)-floor,(cen[1]+(O[:,1]-cen[1])*k)*side],1))
    bottom=rows[0].copy(); bottom[:,0]=cen[0]; bottom[:,2]=cen[1]*side; out.append(('sole',grid(np.array([bottom]+rows),True,side>0)))
    # laces: five rows across, and a bow
    H=lambda x:np.interp(x,X,top); la=[]
    for i,x in enumerate(np.linspace(.030,.088,5)):
        for k in (-1,1):
            z=np.linspace(-1,1,9); w=.0165-.0008*i; hh=H(x)-floor+.0022-.0075*np.abs(z)**2.2; la.append(tube(np.stack([x+k*z*.0055,hh,z*w],1),.0021,6))
    x=.024; h=H(x)-floor+.004
    for k in (-1,1):
        la.append(tube(spline([[x,h,0],[x-.006,h+.006,k*.012],[x+.004,h+.002,k*.030],[x+.016,h-.006,k*.030],[x+.012,h,k*.014],[x+.002,h+.002,0]],20),.0018,6)); la.append(tube(spline([[x,h,0],[x+.010,h-.002,k*.010],[x+.024,h-.013,k*.027],[x+.030,h-.021,k*.036]],12),.0017,6))
    out.append(('laces',join(*la)))
    # the soft edge at the ankle
    th=np.linspace(0,2*np.pi,40,endpoint=False); cx=-.014; rx=.047; rz=.031; px=cx+rx*np.cos(th); py=np.interp(px,X,top)-floor+.001; rim=np.stack([px,py-.004*np.sin(th)**2,rz*np.sin(th)*(1-.12*np.cos(th))],1); rim=np.concatenate([rim,rim[:1]]); out.append(('rim',tube(rim,.0048,8,False))); return out
# --- masks. Frame of the head: x = right, y = up, -z = where the face looks. Origin = the head joint --------------
norm3=lambda n:n/np.maximum(np.linalg.norm(n,axis=-1,keepdims=True),1e-12)
def ribbon(path,normal,wide,thick,thin=False):
    """a flat band along a path. normal: away from the body at every point"""
    P=np.asarray(path,float); T=np.gradient(P,axis=0); T=norm3(T); N=norm3(np.asarray(normal,float)); S=norm3(np.cross(T,N)); w=np.broadcast_to(wide,len(P))[:,None]/2; t=np.broadcast_to(thick,len(P))[:,None]
    if thin: return grid(np.stack([P+S*w*a+N*t*b for a,b in ((-1,0),(0,1),(1,0))],1))
    prof=[(-1,0),(-1,.55),(-.90,1),(-.5,1.02),(0,1.04),(.5,1.02),(.90,1),(1,.55),(1,0)]; return grid(np.stack([P+S*w*a+N*t*b for a,b in prof],1),False,False)

rad=np.radians
def ring_ip(psi,X,Y):
    """a smooth value around a circle. X in degrees from -90 (chin) to 90 (crown), the same on both sides"""
    a=np.degrees(np.arcsin(np.clip(np.sin(psi),-1,1))); return smoothip(a,X,Y)
class Mask:
    """kind: 'club' = the normal one, 'own' = the special one of Corinne Sterling. psi: 0 = right ear, 90 = crown, -90 = chin"""
    C=np.array([0,.046,-.014]); R=np.array([.106,.136,.152])
    def __init__(s,kind='club'): s.kind=kind; s.own=kind=='own'; s.make()
    def edge(s,psi): return rad(ring_ip(psi,[-90,-60,-30,0,30,60,90],[56,64,82,97,103,107,110]))
    def shell(s,th,psi,out=0.):
        th,psi=np.broadcast_arrays(th,psi); d=np.stack([np.sin(th)*np.cos(psi),np.sin(th)*np.sin(psi),-np.cos(th)],-1); n=norm3(d/s.R); V=d*s.R
        keel=np.exp(-(V[...,0]/.034)**2)*np.clip(np.cos(th*.86),0,1); V[...,2]-=(.012 if not s.own else .020)*keel; V[...,1]+=(.0 if not s.own else .006)*np.exp(-(V[...,0]/.03)**2)*np.clip(np.sin(psi),0,1)*np.sin(th)
        low=np.clip(-V[...,1]/.13,0,1); V[...,0]*=1-.13*low; V[...,2]-=.006*low; return s.C+V+n*np.asarray(out)[...,None] if np.ndim(out) else s.C+V+n*out
    def make(s):
        out=[]; psi=np.linspace(0,2*np.pi,72,endpoint=False); t=np.linspace(0,1,34)**.9; T,P=np.meshgrid(t,psi,indexing='ij'); e=s.edge(P)
        out.append(('wire',grid(s.shell(T*e,P),True))); out.append(('dark',grid(s.shell(T*e*.99,P,-.014),True)))
        e=s.edge(psi)
        if not s.own:
            out.append(('trim',tube(np.concatenate([s.shell(e,psi,.0005)]+[s.shell(e,psi,.0005)[:1]]),.0052,8,False)))
            k=np.linspace(0,1,7)[:,None]; q=None  # the lining that looks out behind the edge
            b=s.shell(e+rad(15)*k*sm(.62,.10,np.sin(psi)),psi,-.002); b[...,0]*=1-.05*k; out.append(('lining',grid(b,True)))
        else:
            near=lambda c,k:np.exp(-np.abs(np.arctan2(np.sin(psi-c),np.cos(psi-c)))/k)
            into=rad(ring_ip(psi,[-90,-60,-30,0,30,60,90],[50,49,52,57,58,55,52])-26*near(np.pi/2,.20)-17*near(-.40,.20)-17*near(np.pi+.40,.20))     # where the blue ends and the mesh begins: a point on the forehead and one at each cheek
            rows=[s.shell(into+(e*a[0]-into)*a[1],psi,a[2]) for a in ((1.012,1.,-.004),(1.012,1.,.003),(1.,.97,.0060),(1.,.80,.0068),(1.,.55,.0070),(1.,.30,.0066),(1.,.06,.0058),(1.,0.,.0034),(1.,0.,-.001))]
            out.append(('frame',grid(np.array(rows),True,True)))
            q=np.linspace(0,1,64); R2=np.array([.099,.130,.118])
            th=np.linspace(0,1,26)[:,None]; e2=np.minimum(e+rad(1),rad(112)); a=e2+(np.pi-e2)*th; d=np.stack(np.broadcast_arrays(np.sin(a)*np.cos(psi),np.sin(a)*np.sin(psi),-np.cos(a)),-1); r=s.R*(1-sm(0,.22,th)[...,None])+R2*sm(0,.22,th)[...,None]; V=s.C+d*r; V[...,1]=np.where(V[...,1]<-.03,-.03+(V[...,1]+.03)*.42,V[...,1]); out.append(('shell',grid(V,True)))
            path=np.concatenate([s.shell(np.linspace(.40,1,22)*s.edge(np.array(np.pi/2)),np.pi/2,.0068)]); a=np.linspace(s.edge(np.array(np.pi/2)),rad(182),26)[1:]; path=np.concatenate([path,s.C+np.stack([0*a,np.sin(a)*(R2[1]+.0035),-np.cos(a)*(R2[2]+.0035)],1)]); nn=norm3(path-s.C); w=np.interp(np.linspace(0,1,len(path)),[0,.05,.5,1],[.001,.0065,.0075,.006]); out.append(('silver',ribbon(path,nn,w,.0032)))
        # the bib
        al=rad(np.linspace(-112,112,61) if not s.own else np.linspace(-98,98,61)); A=np.abs(al); yt=smoothip(np.degrees(A),[0,30,60,90,112],[-.056,-.045,-.018,.012,.022]); yb=smoothip(np.degrees(A),[0,25,55,85,112],[-.158,-.150,-.118,-.088,-.074]); k=np.linspace(0,1,16)[:,None]
        y=yt+(yb-yt)*k; ax=smoothip(k,[0,.35,.7,1],[.0990,.0930,.0905,.0960]); az=smoothip(k,[0,.35,.7,1],[.1360,.1210,.1165,.1260]); zc=-.012-.006*k
        def bib(o): return np.stack([np.sin(al)*(ax+o),y,zc-np.cos(al)*(az+o)*np.where(np.cos(al)>0,1,.62)],-1)
        ou=bib(.0045); inn=bib(-.0015); lip=(ou[-1]+inn[-1])/2-[0,.003,0]; out.append(('bib',grid(np.concatenate([ou,lip[None],inn[::-1]]),False,True)))
        if not s.own:
            q=rad(np.linspace(100,260,33)); hy=.052; pa=np.stack([np.sin(q)*.092,hy+.004*np.cos(2*q),-.004-np.cos(q)*.1125],1); out.append(('strap',ribbon(pa,np.stack([np.sin(q)/.089,0*q,-np.cos(q)/.108],1),.040,.0025)))
            t0=s.shell(np.array(s.edge(np.array(np.pi/2))-.06),np.array(np.pi/2),.004); pa=spline([[0,.112,.1135],[0,.090,.1185],[0,.062,.1195],[0,.036,.1165],[0,.016,.1100]],30); T=norm3(np.gradient(pa,axis=0)); nn=np.stack([0*T[:,0],-T[:,2],T[:,1]],1)*-1; nn*=np.sign((nn*(pa-[0,.05,0])).sum(1))[:,None]; w=np.interp(np.linspace(0,1,30),[0,.1,.8,.95,1],[.030,.050,.056,.050,.024]); out.append(('tongue',ribbon(pa,nn,w,.0045)))
        s.parts=out
def head_part(p,keep,out,n=1):
    """a cap or a hair shape from the head itself. keep: function of the place in the head's frame"""
    h=p.J['head']; V,F,W=subdiv(p.V,[f for f in p.faces('body') if all(p.V[i,1]>h[1]-.10 for i in f)],p.W,n); N=normals(V,F); q=V-h; m=np.all(keep(q)[F]>0,1); F=F[m]; u=np.unique(F); new=-np.ones(len(V),int); new[u]=np.arange(len(u)); return q[u]+N[u]*out,new[F],N[u]
def cap(p):
    f=lambda q:np.minimum(q[:,1]+.030-.25*np.clip(q[:,2]-.02,0,1)*0,q[:,2]+.055+.6*np.clip(q[:,1]-.08,0,1)); V,F,N=head_part(p,f,.0055); V=smooth(V,F,10,.5); return V+normals(V,F)*.004,F
def hair(p,seed=4,count=1100):
    """short dark hair at the back of the head: a base, and thin strands that all end in one soft line above the collar"""
    f=lambda q:np.minimum(q[:,1]+.038,q[:,2]+.055+.6*np.clip(q[:,1]-.08,0,1)); V,F,N=head_part(p,f,.006); V=smooth(V,F,8,.5); N=normals(V,F); base=(V+N*.004,F); from scipy.spatial import cKDTree; T=cKDTree(V); r=np.random.default_rng(seed); c=np.nonzero((V[:,2]>-.03)&(V[:,1]>-.012)&(V[:,1]<.115))[0]; L=[]
    for i in r.choice(c,count):
        x=V[i]+N[i]*.006; path=[]; n=10; end=-.047+.10*abs(x[0])**1.4+r.normal(0,.0022); long=x[1]-end if x[1]<.045 else r.uniform(.05,.08); way=np.array([r.normal(0,.05),-1,r.normal(0,.03)]); lift=r.uniform(.008,.0135)
        for k in range(n):
            path.append(x.copy()); d,j=T.query(x); nn=N[j]; w=way-nn*np.dot(way,nn) if x[1]>-.012 else way+np.array([-x[0]*2.2,0,-.10]); w=norm(w); x=x+w*max(long,.012)/(n-1)
            d,j=T.query(x)
            if x[1]>-.018: x=V[j]+N[j]*(lift+.003*np.clip((.03-x[1])/.05,0,1))
            x[1]=max(x[1],end)
        path=np.array(path); path+=np.arange(n)[:,None]*1e-6*np.array([0,-1,0]); T2=norm3(np.gradient(path,axis=0)); nn=np.array([N[T.query(a)[1]] for a in path]); nn[:,1]*=.3; L.append(ribbon(path,nn,np.interp(np.linspace(0,1,n),[0,.2,.8,1],[.003,.0070,.0066,.0036]),.0010,True))
    return base,join(*L)
