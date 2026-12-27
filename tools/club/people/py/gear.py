"""shoes, caps, hair, the long cuff: own shapes, fitted to the body. Everything in metres, in the frame of its bone. The masks are in masks.py"""
from shapes import *
from masks import Mask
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
# --- the head. x = right, y = up, -z = where the face looks. Origin = the head joint --------------
MASK=dict(hale=(.965,.965,.965),sterling=(1.01,1.02,1.04),member=(1.05,1.05,1.05)) # measured in Keiki's picture 01: Hale's mask is smaller than ours was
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
