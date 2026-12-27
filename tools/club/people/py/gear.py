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
def shoe(floor,side,back=-.068,front=.192,sock=None):
    """side: +1 right shoe, -1 left. Gives upper, sole, laces, toe cap"""
    L=front-back; T=np.linspace(0,1,54); t=.5-.5*np.cos(T*np.pi); X=back+L*t
    wo=smoothip(t,[0,.012,.04,.12,.30,.50,.68,.84,.93,.975,1],[.0,.016,.028,.0375,.0385,.0425,.0485,.0455,.036,.022,.0]); wi=smoothip(t,[0,.012,.04,.12,.30,.50,.68,.84,.93,.975,1],[.0,.016,.028,.0365,.0355,.0360,.0425,.0430,.037,.024,.0]); mid=smoothip(t,[0,.3,.6,.85,1],[0,.001,-.001,-.006,-.009])*-1
    top=smoothip(t,[0,.03,.10,.22,.34,.46,.60,.74,.88,.96,1],[.056,.070,.075,.065,.0675,.0595,.050,.044,.039,.030,.018]); y0=.020; rows=[]; U=np.linspace(0,1,29)
    for x,a,b,h,m in zip(X,wo,wi,top,mid):
        th=np.pi*U; c,s=np.cos(th),np.sin(th); w=np.where(c>0,a,b); e=.62; z=np.sign(c)*np.abs(c)**e*w*(1+.05*s*(1-s)); y=y0+(h-y0)*np.abs(s)**.72; z=z*(1-.16*(s**3)); rows.append(np.stack([np.full_like(z,x),y-floor,(z+m)*side],1))
    rows_up=rows; up=grid(np.array(rows),False,side<0); out=[('upper',up)]
    # sole: outline a little wider, 22 mm thick, thin line along it
    n=len(X); O=np.concatenate([np.stack([X,(wo+.0035+mid)],1),np.stack([X[::-1],(-wi-.0035+mid)[::-1]],1)]); O[0,0]=O[-1,0]=back-.0030; O[n-1,0]=O[n,0]=front+.0030; rows=[]
    cen=O.mean(0)
    for y,k in ((.0,.965),(.003,.992),(.010,1.),(.0195,1.),(.023,.985),(.0235,.93)): 
        lift=.010*np.clip((O[:,0]-.13)/.06,0,1)**2; rows.append(np.stack([cen[0]+(O[:,0]-cen[0])*(1-(1-k)*.4),y+lift*(1-y/.03)-floor,(cen[1]+(O[:,1]-cen[1])*k)*side],1))
    bottom=rows[0].copy(); bottom[:,0]=cen[0]; bottom[:,2]=cen[1]*side; out.append(('sole',grid(np.array([bottom]+rows),True,side>0)))
    # laces: five rows across, and a bow. They lie on the leather
    G=np.array(rows_up)
    def on(x,z,up=.0016):
        """the height of the leather at a place (z without the side)"""
        x=np.atleast_1d(x); z=np.broadcast_to(z,x.shape); out=[]
        for a,b in zip(x,z):
            k=np.clip(np.searchsorted(X,a),1,len(X)-1); w=(a-X[k-1])/(X[k]-X[k-1]); hh=[]
            for q in (k-1,k): zz=G[q,:,2]*side; o=np.argsort(zz); hh.append(np.interp(b,zz[o],G[q,o,1]))
            out.append(hh[0]*(1-w)+hh[1]*w+up)
        return np.array(out)
    la=[]
    for i,x in enumerate(np.linspace(.034,.100,6)):
        for k in (-1,1):
            z=np.linspace(-1,1,11)*.0165; xx=x+k*z*.32; la.append(tube(np.stack([xx,on(xx,z,.0018+.0008*(k>0)),z*side],1),.0021,6))
    x=.026
    for k in (-1,1):
        q=np.array([[x,.004],[x+.004,k*.014],[x+.016,k*.027],[x+.027,k*.028],[x+.024,k*.015],[x+.006,k*.004]]); c=spline(np.column_stack([q[:,0],[.004,.009,.006,.003,.005,.004],q[:,1]]),22); la.append(tube(np.stack([c[:,0],on(c[:,0],c[:,2],0.)+c[:,1],c[:,2]*side],1),.0019,6)); q=spline([[x,0,.004],[x+.012,0,k*.012],[x+.034,0,k*.030],[x+.048,0,k*.037]],14); la.append(tube(np.stack([q[:,0],on(q[:,0],q[:,2],.002),q[:,2]*side],1),.0018,6))
    out.append(('laces',join(*la)))
    # the soft edge at the ankle: it lies around the sock
    th=np.linspace(0,2*np.pi,48,endpoint=False); cx=-.012; r=np.full(48,.040)
    if sock is not None:
        a=np.arctan2(sock[:,2],sock[:,0]-cx); d=np.hypot(sock[:,0]-cx,sock[:,2])
        for _ in range(4):
            h=np.interp(cx+r*np.cos(th),X,top)-floor; new=[]
            for q,hh in zip(th,h): m=(np.abs(sock[:,1]-hh)<.010)&(np.abs(np.arctan2(np.sin(a-q),np.cos(a-q)))<.22); new.append(np.percentile(d[m],80) if m.any() else np.nan)
            new=np.array(new); new=np.where(np.isnan(new),np.nanmean(new),new); r=np.convolve(np.r_[new[-3:],new,new[:3]],np.ones(7)/7,'valid')
    r=np.minimum(r+.0015,.052); px=cx+r*np.cos(th); rim=np.stack([px,np.interp(px,X,top)-floor-.002+.004*np.cos(th)**2*(np.cos(th)<0),r*np.sin(th)*(side if sock is None else 1)],1); rim=np.concatenate([rim,rim[:1]]); 
    if sock is not None: rim[:,2]*=side
    out.append(('rim',tube(rim,.0046,8,False))); return out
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
MASK=dict(hale=(.965,.965,.965),sterling=(1.03,1.09,1.05),member=(1.05,1.05,1.05)) # measured in Keiki's picture 01: Hale's mask is smaller than ours was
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
            into=rad(ring_ip(psi,[-90,-60,-30,0,30,60,90],[50,49,52,57,58,55,52])-9*near(np.pi/2,.16))     # where the blue ends and the mesh begins: a point on the forehead and one at each cheek
            rows=[s.shell(into+(e*a[0]-into)*a[1],psi,a[2]) for a in ((1.012,1.,-.004),(1.012,1.,.003),(1.,.97,.0060),(1.,.80,.0068),(1.,.55,.0070),(1.,.30,.0066),(1.,.06,.0058),(1.,0.,.0034),(1.,0.,-.001))]
            out.append(('frame',grid(np.array(rows),True,True)))
            q=np.linspace(0,1,64); R2=np.array([.099,.130,.118])
            th=np.linspace(0,1,26)[:,None]; e2=np.minimum(e+rad(1),rad(112)); a=e2+(np.pi-e2)*th; d=np.stack(np.broadcast_arrays(np.sin(a)*np.cos(psi),np.sin(a)*np.sin(psi),-np.cos(a)),-1); r=s.R*(1-sm(0,.22,th)[...,None])+R2*sm(0,.22,th)[...,None]; V=s.C+d*r; V[...,1]=np.where(V[...,1]<-.03,-.03+(V[...,1]+.03)*.42,V[...,1]); out.append(('shell',grid(V,True)))
            path=np.concatenate([s.shell(np.linspace(.40,1,22)*s.edge(np.array(np.pi/2)),np.pi/2,.0068)]); a=np.linspace(s.edge(np.array(np.pi/2)),rad(182),26)[1:]; path=np.concatenate([path,s.C+np.stack([0*a,np.sin(a)*(R2[1]+.0035),-np.cos(a)*(R2[2]+.0035)],1)]); nn=norm3(path-s.C); w=np.interp(np.linspace(0,1,len(path)),[0,.05,.5,1],[.001,.0065,.0075,.006]); out.append(('silver',ribbon(path,nn,w,.0032)))
        # the bib
        al=rad(np.linspace(-112,112,61) if not s.own else np.linspace(-98,98,61)); A=np.abs(al); yt=smoothip(np.degrees(A),[0,30,60,90,112],[-.056,-.045,-.018,.012,.022]); yb=smoothip(np.degrees(A),[0,25,55,85,112],[-.158,-.150,-.118,-.088,-.074]); k=np.linspace(0,1,16)[:,None]
        y=yt+(yb-yt)*k; ax=smoothip(k,[0,.35,.7,1],[.0980,.0900,.0850,.0865]); az=smoothip(k,[0,.35,.7,1],[.1340,.1170,.1090,.1130]); zc=-.012-.006*k
        def bib(o): return np.stack([np.sin(al)*(ax+o),y,zc-np.cos(al)*(az+o)*np.where(np.cos(al)>0,1,.62)],-1)
        ou=bib(.0045); inn=bib(-.0015); lip=(ou[-1]+inn[-1])/2-[0,.003,0]; bi=[grid(np.concatenate([ou,lip[None],inn[::-1]]),False,True)]
        if not s.own: # a white leather piece on each side, from the ear down to the chin, with two rivets
            for sg in (0,1):
                a=np.linspace(0,1,15)[None,:]; b_=np.linspace(0,1,17)[:,None]; ps=rad(-4-74*b_); ps=np.where(sg,np.pi-ps,ps); wide_=smoothip(b_,[0,.15,.55,.85,1],[30,31,25,15,10]); e_=s.edge(ps); th=e_+rad(1.5)-rad(wide_)*a; edge_=np.minimum(np.minimum(a,1-a)*15,np.minimum(b_,1-b_)*17); o_=.0008+.0040*np.clip(edge_/1.2,0,1); bi.append(grid(s.shell(th,np.broadcast_to(ps,th.shape),o_),False,bool(sg)))
        out.append(('bib',join(*bi)))
        if not s.own:
            for sg in (0,1):
                for a in (.24,.76): ps=rad(-10); ps=np.pi-ps if sg else ps; e_=s.edge(np.array(ps)); c_=s.shell(e_+rad(1.5)-rad(31)*a,np.array(ps),.0046); n_=norm3((c_-s.C)/s.R**2); u_=norm3(np.cross(n_,[0,1,.1])); w_=np.cross(n_,u_); q_=np.linspace(0,2*np.pi,12,endpoint=False); riv=lambda r_,h_:c_+r_*(np.cos(q_)[:,None]*u_+np.sin(q_)[:,None]*w_)+n_*h_; out[-2 if False else [k for k,(nn_,_) in enumerate(out) if nn_=='trim'][0]]=('trim',join(out[[k for k,(nn_,_) in enumerate(out) if nn_=='trim'][0]][1],grid(np.array([riv(.0036,0),riv(.0036,.0012),riv(.0020,.0022),riv(.0001,.0024)]),True,False)))
        if not s.own:
            q=rad(np.linspace(100,260,33)); hy=.052; pa=np.stack([np.sin(q)*.092,hy+.004*np.cos(2*q),-.004-np.cos(q)*.1125],1); out.append(('strap',ribbon(pa,np.stack([np.sin(q)/.089,0*q,-np.cos(q)/.108],1),.040,.0025)))
            t0=s.shell(np.array(s.edge(np.array(np.pi/2))-.06),np.array(np.pi/2),.004); pa=spline([[0,.166,.044],[0,.153,.074],[0,.124,.100],[0,.088,.1160],[0,.054,.1185],[0,.026,.1130]],30); T=norm3(np.gradient(pa,axis=0)); nn=np.stack([0*T[:,0],-T[:,2],T[:,1]],1)*-1; nn*=np.sign((nn*(pa-[0,.05,0])).sum(1))[:,None]; w=np.interp(np.linspace(0,1,30),[0,.3,.6,.88,.96,1],[.050,.056,.062,.058,.046,.022]); out.append(('tongue',ribbon(pa,nn,w,.0045)))
        k=np.array(MASK[WHO] if s.own or WHO=='hale' else MASK['member']); c=np.array([0,.030,.0]); s.parts=[(n,((V-c)*k+c,F)) for n,(V,F) in out]
def head_part(p,keep,out,n=1):
    """a cap or a hair shape from the head itself. keep: function of the place in the head's frame"""
    h=p.J['head']; V,F,W=subdiv(p.V,[f for f in p.faces('body') if all(p.V[i,1]>h[1]-.10 for i in f)],p.W,n); N=normals(V,F); q=V-h; m=np.all(keep(q)[F]>0,1); F=F[m]; u=np.unique(F); new=-np.ones(len(V),int); new[u]=np.arange(len(u)); return q[u]+N[u]*out,new[F],N[u]
def cap(p):
    f=lambda q:np.minimum(q[:,1]+.030-.25*np.clip(q[:,2]-.02,0,1)*0,q[:,2]+.055+.6*np.clip(q[:,1]-.08,0,1)); V,F,N=head_part(p,f,.0055); V=smooth(V,F,10,.5); return V+normals(V,F)*.004,F
def hair(p):
    """short dark hair: a smooth base on the head, and a bob that hangs from under the strap to the collar in soft thick locks"""
    f=lambda q:np.minimum(q[:,1]+.038,q[:,2]+.055+.6*np.clip(q[:,1]-.08,0,1)); V,F,N=head_part(p,f,.006); V=smooth(V,F,8,.5); base=(V+normals(V,F)*.004,F)
    # thick soft locks with round ends: longer at the back, shorter at the sides, they turn in a little at the collar
    n=260; ph=rad(np.linspace(-120,120,n)); m=26; t=np.linspace(0,1,m); r=np.random.default_rng(11); k=19; edge=np.sort(np.linspace(0,1,k+1)+np.r_[0,r.normal(0,.012,k-1),0]); u=np.linspace(0,1,n); lock=np.clip(np.searchsorted(edge,u,side='right')-1,0,k-1); w=(u-edge[lock])/np.maximum(edge[lock+1]-edge[lock],1e-6); bump=np.sin(np.pi*np.clip(w,0,1))**.55; long=r.normal(0,.006,k)[lock]; push=r.normal(0,.0024,k)[lock]; tone=r.uniform(.92,1.08,k)[lock]; way=r.normal(0,.045,k)[lock]; rows=[];col=[]
    for q in t:
        rx=np.interp(q,[0,.30,.65,.88,1],[.0890,.0975,.0985,.0900,.0800])*1.03; rz=np.interp(q,[0,.30,.65,.88,1],[.1150,.1240,.1240,.1130,.0990])*1.03; o=(.0006+.0068*q**.8)*(bump-.35)+push*q; tip=np.clip((q-.72)/.28,0,1)**2*(1-bump)*.030; back=np.clip(np.cos(ph),0,1); y=.066-(.128+long*q+.012*back)*q+tip; a=ph+way*np.sin(q*2.6); rows.append(np.stack([np.sin(a)*(rx+o),y,-.004+np.cos(a)*(rz+o)],1)); col.append(tone*(.80+.24*bump))
    inn=[rows[-1]*[.90,1,.90]+[0,.006,0],rows[-5]*[.86,1,.86]]; V2,F2=grid(np.array(rows+inn)); c=np.concatenate(col+[np.full(n,.4)]*2)[:,None]*np.ones(3); return base,(V2,F2,c)
