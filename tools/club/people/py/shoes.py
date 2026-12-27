"""three fencing shoes that could be bought in America by 2005: a new low one, a low one that a club lends out, and an old high one.
Own shapes. What they share comes from look/fencer-head-to-toe.md: a round toe, a flat thin sole, a firm heel that goes up straight, a leather guard around the toe and on the inner side.
x = to the toes, y = up, z = right, the ankle joint is at 0 and the floor at -floor. Metres."""
from shapes import *
from scipy.ndimage import gaussian_filter1d as G1
KINDS=dict(
 # collar: how high the edge is above the floor at the back, at the ankle bone and in front. toe = how high the toe box is. rows = rows of laces
 low =dict(back=.088,side=.066,front=.094,throat=.112,toe=.0400,rows=6,front_sole=.0100,heel_sole=.0210,climb=.030,pad=.0052),
 club=dict(back=.084,side=.067,front=.090,throat=.116,toe=.0410,rows=5,front_sole=.0125,heel_sole=.0190,climb=.0,pad=.0042),
 high=dict(back=.142,side=.134,front=.146,throat=.112,toe=.0420,rows=7,front_sole=.0110,heel_sole=.0210,climb=.034,pad=.0062))
BACK,FRONT=-.064,.205
def outline(n):
    """the shoe seen from above: round in front, a little narrower in the middle, and a firm round heel. Starts in the middle of the heel and goes along the outer side"""
    t=[0,.010,.035,.080,.16,.28,.42,.56,.69,.79,.87,.93,.968,.990,1]; o=[0,.0125,.0225,.0295,.0338,.0352,.0375,.0440,.0490,.0478,.0425,.0345,.0250,.0140,0]; i=[0,.0125,.0225,.0295,.0332,.0330,.0312,.0350,.0425,.0450,.0432,.0372,.0282,.0160,0]
    a=np.linspace(0,np.pi,220); s=.5-.5*np.cos(a); x=BACK+(FRONT-BACK)*s; po=smoothip(s,t,o); pi_=smoothip(s,t,i); m=-.0030*sm(.45,1.,s)   # the big toe is on the inner side
    P=np.concatenate([np.stack([x,po+m],1),np.stack([x[::-1],-pi_[::-1]+m[::-1]],1)[1:-1]]); d=np.r_[0,np.cumsum(np.linalg.norm(np.diff(np.r_[P,P[:1]],axis=0),axis=1))]; q=np.linspace(0,d[-1],n,endpoint=False); return np.stack([np.interp(q,d,np.r_[P[:,k],P[:1,k]]) for k in (0,1)],1)
def shoe(kind,floor,side,sock=None):
    """side: +1 right shoe, -1 left. gives a dict of parts: name -> (points, triangles, numbers for the shader)"""
    K=KINDS[kind]; n=132; O=outline(n); x0,z0=O.T; it=int(np.argmax(x0)); u=np.where(np.arange(n)<=it,np.arange(n)/it,(n-np.arange(n))/(n-it))    # 0 at the heel, 1 at the toe, on both sides
    out=np.where(np.arange(n)<=it,1.,-1.); sole=lambda x:K['heel_sole']+(K['front_sole']-K['heel_sole'])*sm(-.010,.085,x); spring=lambda x:.0085*np.clip((x-.135)/.070,0,1)**2
    # the edge of the opening: around the ankle, then forward along the laces to its end
    uk=[0,.10,.20,.30,.375,.42,.50,.62,.74,.86,1.]; front_x=.036 if kind!='high' else .034; tx=K['throat']
    ex=smoothip(u,uk,[*((-.0500,-.0440,-.026,.002) if kind!='high' else (-.0400,-.0360,-.022,.003)),front_x-.004,front_x+.003,.055,.077,.094,.107,tx]); ez=smoothip(u,uk,[0.,.0215,.0290,.0300,.0245,.0185,.0165,.0155,.0145,.0110,0.]); ey=smoothip(u,uk,[K['back'],K['back']-.002,(K['back']+K['side'])/2,K['side'],K['front']-.004,K['front'],.0845 if kind!='high' else .104,.0725 if kind!='high' else .0800,.0625 if kind!='high' else .0650,.0560,.0515])
    ex,ez,ey=[G1(a,1.2,mode='wrap') for a in (ex,ez*out,ey)]; m=36; a=np.linspace(0,np.pi/2,m); toe=sm(.70,.95,u); heel=sm(.34,.10,u)
    rows=[]; hs=[]
    for q in a:
        e1=1.55+.55*toe-.35*heel; e2=.80-.12*toe; h=1-np.cos(q)**e1; v=np.sin(q)**e2; h=h+(sm(.18,.80,v)-h)*(1-toe)*sm(.62,.30,u)*(kind=='high'); y0=sole(x0)+spring(x0); X=x0+(ex-x0)*h; Z=z0+(ez-z0)*h; top=ey; Y=y0-.004+(top-y0+.004)*v
        # the heel: a firm cup that goes up straight and leans in only at its upper edge. The toe box: flat on top, with a round front
        up=(Y-y0)/np.maximum(top-y0,1e-4); s_=np.sin(np.pi*np.clip(up,0,1)); nx,nz=X-(-.012 if True else 0),Z; w=heel*.0020*s_; r=np.hypot(nx,nz)+1e-9; X=X+nx/r*w; Z=Z+nz/r*w
        lim=y0+K['toe']-.004*sm(.12,.19,x0); Y=np.where(toe>0,Y*(1-toe)+np.minimum(Y,lim+(Y-lim)*.55)*toe,Y); rows.append(np.stack([X,Y,Z],1)); hs.append(q)
    R=np.array(rows); 
    for _ in range(2): R[1:-1]=.5*R[1:-1]+.25*(R[2:]+R[:-2])
    if sock is not None: # the shoe goes around the foot in every pose: nothing of the sock comes through its sides
        sk=sock*[1,1,side]+[0,floor,0]; sk=sk[sk[:,1]>.030]; pushed=np.zeros(R.shape[:2]); keep=1-np.clip((np.arange(m)/(m-1)-.0),0,1)*0
        for r_ in range(m):
            for c_ in range(n):
                x,y,z=R[r_,c_]
                if y<.030 or abs(z)<.006 or x>.075: continue
                f=(np.abs(sk[:,0]-x)<.011)&(np.abs(sk[:,1]-y)<.009)&(sk[:,2]*np.sign(z)>0)
                if f.any(): pushed[r_,c_]=np.clip(np.percentile(np.abs(sk[f,2]),96)+.0030-abs(z),0,.0095)
        from scipy.ndimage import gaussian_filter,maximum_filter; pushed=np.maximum(gaussian_filter(maximum_filter(pushed,(5,7),mode=('nearest','wrap')),(2.2,3.),mode=('nearest','wrap')),0); R[...,2]+=np.sign(R[...,2])*pushed*sm(0,.012,np.abs(R[...,2])); ez=R[-1,:,2].copy(); ex=R[-1,:,0].copy(); ey=R[-1,:,1].copy()
    X,Y,Z=R[...,0],R[...,1],R[...,2]; y_=Y-sole(X)-spring(X); inner=-(Z*1.)         # inner side = -z before the mirror
    # the leather guard: around the toe, and along the inner side up to the middle of the foot. More than 0 = on it
    edge=lambda f:f
    ang=np.arctan2(Z,X-.120); toe_line=np.minimum(X-(.150-.020*np.abs(Z)/.045),.0320-y_); inn=np.minimum(np.minimum(X-.030,.215-X),.0215+.010*sm(.05,.12,X)-y_); inn=np.where(Z<-.004,inn,-.05); guard=np.maximum(toe_line,inn) if kind!='club' else np.minimum(X-(.158-.016*np.abs(Z)/.045),.0300-y_)
    cup=np.minimum(-.012-X-.30*(y_-.02),(.050 if kind!='high' else .062)-y_); eye=.0165-np.minimum(np.hypot(X-ex[None],Z-ez[None])+.0*Y,.05); eye=np.minimum(eye,(X-.024-.10*(y_-.05))*1.); eye=np.minimum(eye,tx+.010-X)
    tab=np.minimum(.0088-np.abs(Z),np.minimum(-.036-X,(ey[0]+.02)-Y)); tab=np.minimum(tab,y_-.046) if kind=='low' else np.full_like(X,-.05)
    S=np.full((m,n,8),-.055); clip=lambda q:np.clip(q,-.055,.055); inn_e=X-.034; guard=np.where((Z<-.004)&(X<.075)&(kind!='club'),np.minimum(guard,np.maximum(inn_e,toe_line)),guard); U=np.maximum(np.maximum(guard,cup),eye); S[...,0]=clip(U); S[...,3]=clip(tab); S[...,4]=clip(U-.0032) # all guards together, with a second row of stitches beside their edge
    d=.0009*(sm(-.0006,.0006,guard)+sm(-.0006,.0006,cup)+sm(-.0006,.0006,eye)); V,F=grid(R,True,False); N=normals(V,F); c=R.mean((0,1)); 
    if (N*(V-c)).sum()<0: F=F[:,::-1]; N=-N
    V=V+N*d.reshape(-1,1); parts={'upper':[V,F,S.reshape(-1,8)]}
    # the inside: a soft lining that goes down from the edge
    E=np.stack([ex,ey,ez],1); mid=E.mean(0); inn_=[E]
    for dn,k in ((.004,.95),(.014,.90),(.030,.84)): q=E.copy(); q[:,0]=mid[0]+(E[:,0]-mid[0])*k; q[:,2]=E[:,2]*k; q[:,1]-=dn; inn_.append(q)
    parts['lining']=[*grid(np.array(inn_),True,False)]
    # the soft pad around the ankle. In front it ends beside the tongue
    j=np.nonzero(u<=.40)[0]; o=np.argsort(np.where(j<=it,j,j-n)); j=j[o]; P=E[j]; r=K['pad']*np.minimum(1,np.minimum(np.arange(len(j)),np.arange(len(j))[::-1])/5+.25); parts['pad']=[*tube(P-[0,.0025,0],r,10)]
    # the tongue: thick and soft, it looks out over the laces in front of the shin
    k=26; w=13; xs=np.linspace(0,1,k); high=K['front']+(.024 if kind=='low' else .016 if kind=='club' else .020); px=smoothip(xs,[0,.35,.70,.88,1],[tx-.006,.076,front_x+.012,front_x+.004,front_x+.007 if kind!='high' else front_x+.004]); py=smoothip(xs,[0,.35,.70,.88,1],[.0495,.0690 if kind!='high' else .076,K['front']-.004,(K['front']+high)/2+.002,high]); wd=smoothip(xs,[0,.35,.70,.90,1],[.010,.0160,.0215,.0235,.0190]); T=[]
    tdir=np.gradient(np.stack([px,py],1),axis=0); tdir/=np.linalg.norm(tdir,axis=1,keepdims=True); nn=np.stack([-tdir[:,1],tdir[:,0]],1); nn*=np.sign((nn@np.array([.6,.8]))[:,None])
    for q in range(k):
        g=np.linspace(-1,1,w); bulge=(1-g**2)**.6; th=.0032+.0040*xs[q]*(1-np.clip((xs[q]-.94)/.06,0,1)**2*.7); up=np.stack([px[q]+nn[q,0]*th*bulge-.010*np.abs(g)**2.2*xs[q],py[q]+nn[q,1]*th*bulge-.004*g**2,g*wd[q]],1); dn=np.stack([px[q]-nn[q,0]*.0030*bulge-.010*np.abs(g)**2.2*xs[q],py[q]-nn[q,1]*.0030*bulge-.004*g**2,g*wd[q]],1)[::-1]; T.append(np.concatenate([up,dn[1:-1]]))
    T=np.array(T); mm=T[-1:].mean(1,keepdims=True); cap_=np.concatenate([mm+(T[-1:]-mm)*.93+[0,.0016,0],mm+(T[-1:]-mm)*.60+[0,.0028,0],mm+(T[-1:]-mm)*.02+[0,.0030,0]]); V,F=grid(np.concatenate([T,cap_]),True,False); F=F[:,::-1] if (normals(V,F)[:(k)*T.shape[1]]*(V[:k*T.shape[1]]-np.repeat(T.mean(1),T.shape[1],0))).sum()<0 else F; parts['tongue']=[V,F]
    # flat laces across, and one bow with two ears and two ends
    ht=lambda x:np.interp(x,px[::-1],(py+nn[:,1]*.0050)[::-1]) ; order=np.argsort(px); pxs,pys=px[order],(py+nn[:,1]*.0055)[order]; hx=lambda y:np.interp(y,py,px); L=[]; ys=np.linspace(.060,K['front']-(.007 if kind!='high' else .010),K['rows']); half=lambda y:np.interp(y,ey[:it+1][u[:it+1]>.40][::-1],np.abs(ez[:it+1][u[:it+1]>.40])[::-1])
    def lay(y,z,up): x=hx(y); i=np.clip(np.searchsorted(py,y),1,k-1); return np.array([x+nn[i,0]*up,y+nn[i,1]*up,z])
    for i,y in enumerate(ys):
        dy=(ys[1]-ys[0])
        for s in (-1,1):
            if i==K['rows']-1 and s>0: continue
            z=np.linspace(-1,1,13)*(half(y)+.0045); yy=y+s*z/z[-1]*dy*.36; P=np.array([lay(b,c_,.0068+.0010*(s>0)-.0060*(abs(c_)/z[-1])**4) for b,c_ in zip(yy,z)]); L.append(tube(P,.0021,7))
    y=ys[-1]+.002; b0=lay(y,0,.0088); f_=np.array([.62,.0,0.]); 
    for s in (-1,1):
        ear=spline([b0,b0+[.007,.004,s*.012],b0+[.012,-.004,s*.027],b0+[.012,-.013,s*.032],b0+[.010,-.012,s*.020],b0+[.002,-.002,s*.003]],30); L.append(tube(ear,.0021,7)); end=spline([b0,b0+[.006,-.003,s*.008],b0+[.013,-.015,s*.015],b0+[.015,-.027,s*.017]],18); L.append(tube(end,.0020,7))
    L.append(tube(np.array([b0+[.001,0,-.0045],b0+[.0032,.0004,0],b0+[.001,0,.0045]]),.0036,8)); parts['laces']=[*join(*L)]
    # the sole: flat and thin in front, a wedge under the heel, a straight edge. On two of them the rubber climbs up at the back
    cen=O.mean(0); rows=[]; H=sole(x0); sp=spring(x0); cl=K['climb']*np.exp(-(z0/.0170)**4)*(x0<-.03)
    for f,g,cb in ((0,.950,0),(0.0,.985,0),(.10,1.,0),(.55,1.004,0),(.95,1.,.55),(1.,.992,1.),(1.,.955,1.)):
        X=cen[0]+(x0-cen[0])*(1-(1-g)*.45); Z=cen[1]+(z0-cen[1])*g; y=sp*(1-f*.0)+H*f+cl*cb; k_=.0032+.0004*(f>.3); r=np.hypot(X-cen[0],Z-cen[1]); X=X+(X-cen[0])/r*k_-0.; Z=Z+(Z-cen[1])/r*k_; X=X+cl/max(K['climb'],1e-6)*cb*.0035*(K['climb']>0); rows.append(np.stack([X,y,Z],1))
    rows[0][:,1]=rows[1][:,1]; rows[1][:,1]+=.0012; bottom=rows[0].copy(); bottom[:,0]=cen[0]; bottom[:,2]=cen[1]; V,F=grid(np.array([bottom]+rows),True,False); F=F if (normals(V,F)*(V-[.07,.010,0])).sum()>0 else F[:,::-1]; Sx=np.full((len(V),8),-.055); Sx[:,0]=-np.clip(V[:,1]-np.r_[np.repeat(0,n),np.tile(sp+.0052,len(rows))],-.05,.05) if kind!='club' else .05; parts['sole']=[V,F,Sx]
    for v in parts.values():
        v[0]=v[0]-[0,floor,0]
        if side<0: v[0]=v[0]*[1,1,-1]; v[1]=v[1][:,::-1]
    return parts
def whole(P):
    """everything but the sole as one mesh: points, triangles, colours, numbers"""
    tone=dict(upper=1.,lining=.62,pad=.97,tongue=1.,laces=1.06); L=[k for k in tone if k in P]; V,F=join(*[P[k][:2] for k in L]); c=np.concatenate([np.full((len(P[k][0]),3),tone[k]) for k in L]); S=np.concatenate([P[k][2] if len(P[k])>2 else np.full((len(P[k][0]),8),-.055) for k in L]); return V,F,c,S
if __name__=='__main__':
    for k in KINDS:
        P=shoe(k,.0695,1); print(k,{a:(len(b[0]),len(b[1])) for a,b in P.items()},'high',max(b[0][:,1].max() for b in P.values())+.0695)
