"""a few small, clear folds, drawn by hand where the body bends. Each fold is a line on the cloth: from here to there.
The big shape of the cloth comes from Blender (bcloth.py); these are the folds that the eye looks for: elbow, waist, hip, knee."""
from garment import *; from mathutils.bvhtree import BVHTree; from mathutils import Vector; from scipy.spatial import cKDTree
def norm3(n): return n/np.maximum(np.linalg.norm(n,axis=-1,keepdims=True),1e-12)
def draw(V,F,P,list_,where=None):
    """list_: (bone before, bone, bone after, [(t, direction), ...], high, wide). t = metres along the limb from the joint 'bone', the direction is seen from the middle of the limb"""
    T=BVHTree.FromPolygons(V.tolist(),F.tolist()); N=normals(V,F); up=np.zeros(len(V)); tree=cKDTree(V)
    for a,b,c,line,high,wide in list_:
        A,B,C=(P[k][:3,3] for k in (a,b,c)); d1,d2=norm(B-A),norm(C-B); q=np.linspace(0,1,len(line)); u=np.linspace(0,1,34); from scipy.interpolate import PchipInterpolator as Pc
        t=Pc(q,[l[0] for l in line])(u); D=norm3(Pc(q,norm3(np.array([l[1] for l in line],float)))(u)); pts=[]
        for tt,d in zip(t,D):
            k=np.clip(tt/.05*.5+.5,0,1); ax=norm(d1*(1-k)+d2*k); o=B+(d1 if tt<0 else d2)*tt; d=norm(d-ax*np.dot(d,ax)); h=T.ray_cast(Vector(o),Vector(d),.4)
            if h[0] is None: continue
            # the last skin on the way out
            while True:
                m=T.ray_cast(h[0]+Vector(d)*.0008,Vector(d),.05)
                if m[0] is None: break
                h=m
            pts.append(np.array(h[0]))
        if len(pts)<8: print('no line',b,line[0][0]); continue
        pts=np.array(pts)
        for _ in range(6): pts[1:-1]=pts[1:-1]*.5+(pts[2:]+pts[:-2])*.25
        T3=norm3(np.gradient(pts,axis=0)); s=np.r_[0,np.cumsum(np.linalg.norm(np.diff(pts,axis=0),axis=1))]; s/=s[-1]; near=sorted(set(i for l in tree.query_ball_point(pts,wide*3.4) for i in l)); near=np.array(near); d,i=cKDTree(pts).query(V[near]); r=V[near]-pts[i]; n=N[near]; side=norm3(np.cross(n,T3[i])); x=(r*side).sum(1)/wide; past=np.abs((r*T3[i]).sum(1))/wide; e=s[i]; w=np.sin(np.pi*np.clip(e*.90+.05,0,1))**.8*np.exp(-np.where((i==0)|(i==len(pts)-1),past,0)**2)
        g=wide*(.75+.25*np.sin(np.pi*e)); x=x*wide/g; f=np.exp(-x*x)-.62*np.exp(-((x-1.45)/.85)**2)-.18*np.exp(-((x+1.7)/1.1)**2); up[near]+=high*f*w*((n*norm3(r+n*1e-4)).sum(1)>-2)*(np.abs((r*n).sum(1))<.03)
    if where is not None: up=up*where
    return V+N*up[:,None]
def turn(d,to,k): return np.asarray(d,float)*(1-k)+np.asarray(to,float)*k
def fan(a,b,c,inner,sideway,ts,high,wide,reach=1.,lean=.012,start=0.):
    """folds that begin at the inner side of a bend and run round the limb. ts: where each one ends"""
    out=[]; i,s=np.asarray(inner,float),np.asarray(sideway,float)
    for k,t in enumerate(ts):
        h=high[k] if np.ndim(high) else high; w=wide[k] if np.ndim(wide) else wide; r=reach[k] if np.ndim(reach) else reach; a0=-.25+.18*(k%2)+start; an=np.linspace(a0,np.pi*.62*r,5); out.append((a,b,c,[(t*(.30+.70*np.clip((q-a0)/1.6,0,1))+lean*np.sin(q*1.3+k),np.cos(q)*i+np.sin(q)*s) for q in an],h,w))
    return out
S='spine_02'
def breeches(pose):
    LK=('thigh_l','calf_l','foot_l'); RK=('thigh_r','calf_r','foot_r'); RH=('pelvis','thigh_r','calf_r'); LH=('pelvis','thigh_l','calf_l')
    if pose=='lunge':
        cam=np.array([-.62,.18,.76]); return [
            (*LK,[(.030,(-.2,1,.1)),(.036,(-.4,.7,.7)),(.022,(-.3,-.1,1)),(.010,(.2,-.9,.6))],.0042,.0085),
            (*LK,[(-.004,(-.3,.9,.3)),(.004,(-.4,.5,.8)),(-.030,(-.2,-.3,1)),(-.062,(.3,-1,.4))],.0046,.0095),
            (*LK,[(-.046,(-.3,.9,.4)),(-.028,(-.4,.35,.9)),(.000,(-.1,-.5,.9)),(.004,(.3,-1,.3))],.0040,.0085),
            (*LK,[(-.090,(-.3,.7,.7)),(-.072,(-.3,.1,1)),(-.095,(.0,-.6,.8))],.0024,.0100),
            (*LK,[(.020,(.3,-.7,-.6)),(.0,(.2,.1,-1)),(-.03,(-.2,.8,-.5))],.0036,.0090),
            (*LK,[(-.03,(.3,-.7,-.6)),(-.04,(.2,.1,-1)),(-.07,(-.2,.8,-.5))],.0030,.0090),
            (*LH,[(.075,(-.7,.65,.2)),(.105,(-.55,.45,.7)),(.120,(-.2,.0,1)),(.110,(.3,-.5,.8))],.0050,.0200),
            (*LH,[(.165,(-.5,.45,.75)),(.170,(-.2,.0,1)),(.150,(.3,-.6,.7))],.0024,.0170),
            (*RH,[(.045,(-.1,1,.25)),(.062,(-.1,.7,.75)),(.105,(0,.15,1))],.0040,.0085),
            (*RH,[(.088,(.0,1,.35)),(.084,(0,.65,.8)),(.110,(0,.30,1))],.0028,.0080),
            (*RH,[(.030,(-.2,.45,.9)),(.075,(-.1,-.05,1)),(.120,(0,-.35,.9))],.0034,.0110),
            (*RK,[(.028,(-1,.1,.0)),(.022,(-.8,.1,.7)),(.006,(-.1,.3,1)),(.010,(.6,.3,.7))],.0036,.0080),
            (*RK,[(-.004,(-.9,-.5,.1)),(-.008,(-.5,-.3,.8)),(-.030,(0,.35,1))],.0034,.0080),
            (*RK,[(-.034,(-.5,-.9,.2)),(-.042,(-.2,-.35,.9)),(-.068,(.1,.35,1))],.0026,.0090),
            (*RK,[(.010,(-.8,-.2,-.6)),(-.005,(-.2,.1,-1)),(-.02,(.4,.6,-.7))],.0030,.0085)]
    if pose=='guard':
        o=[(*RH,[(.035,(.3,.2,-.9)),(.060,(.75,.45,-.45)),(.040,(.8,.65,.25))],.0036,.0100),(*RH,[(.070,(.25,-.1,-.95)),(.105,(.75,.35,-.5)),(.110,(.8,.65,.1))],.0030,.0110),(*RH,[(.120,(.1,-.3,-.95)),(.165,(.65,.2,-.7))],.0022,.0120),
           (*LH,[(.030,(.55,.1,.8)),(.055,(.95,.1,.1)),(.035,(.8,.3,-.6))],.0036,.0100),(*LH,[(.070,(.4,-.1,.9)),(.105,(.95,-.1,.2)),(.110,(.8,.0,-.6))],.0030,.0110),(*LH,[(.125,(.4,-.2,.9)),(.170,(.95,-.1,.3))],.0022,.0120)]
        for K,inn,sd in ((RK,(-.9,-.35,0),(.1,.1,-1)),(LK,(-.45,.1,-.9),(.7,-.4,.55))):
            o+=fan(*K,inn,sd,(.032,.004,-.030,-.066),(.0030,.0036,.0032,.0022),(.0080,.0085,.0090,.0105),(1.15,1.05,.95,.8)); o+=fan(*K,inn,-np.array(sd),(.026,-.008,-.045),(.0028,.0034,.0026),(.0080,.0088,.0100),(1.1,1.,.85))
        return o
    o=[]
    for K in (LK,RK): o+=fan(*K,(-1,-.1,0),(0,0,1),(.03,-.004,-.040),(.0026,.0030,.0022),(.0085,.0095,.011),(1.1,.9,.8)); o+=fan(*K,(-1,-.1,0),(0,0,-1),(.02,-.016,-.055),(.0026,.0028,.0020),(.0085,.0095,.011),(1.,1.,.8))
    for K,z in ((RH,1),(LH,-1)): o+=[(*K,[(.035,(.4,.2,-.9*z)),(.055,(.95,.3,-.1*z)),(.035,(.8,.5,.6*z))],.0030,.0110)]
    return o
def jacket(pose,who='hale'):
    LE=('upperarm_l','lowerarm_l','hand_l'); RE=('upperarm_r','lowerarm_r','hand_r'); W=('pelvis',S,'spine_03'); LS=('clavicle_l','upperarm_l','lowerarm_l'); RS=('clavicle_r','upperarm_r','lowerarm_r')
    if pose=='lunge': return [
        (*W,[(-.060,(.95,0,.35)),(-.052,(.55,0,.85)),(-.066,(.05,0,1))],.0036,.0110),(*W,[(-.022,(.98,0,.2)),(-.006,(.60,0,.80)),(-.012,(.15,0,1))],.0030,.0120),(*W,[(.030,(.98,0,.25)),(.052,(.55,0,.85))],.0020,.0130),
        (*W,[(-.030,(-.98,0,.1)),(-.050,(-.85,0,.55)),(-.050,(-.5,0,.9))],.0030,.0110),(*W,[(.020,(-.98,0,.0)),(-.006,(-.85,0,.5))],.0022,.0120),
        (*W,[(.225,(.85,0,.55)),(.170,(.55,0,.85)),(.150,(.15,0,1))],.0028,.0150),(*W,[(.200,(-.95,0,.30)),(.165,(-.72,0,.7)),(.160,(-.4,0,.9))],.0026,.0150),
        (*LE,[(-.040,(.4,-.9,.1)),(-.030,(.1,-.35,.95)),(-.052,(-.3,.5,.85))],.0028,.0085),(*LE,[(-.004,(.35,-.95,.1)),(.004,(.1,-.35,.95)),(.026,(-.3,.4,.9)),(.030,(-.5,.85,.2))],.0032,.0085),(*LE,[(.030,(.3,-.9,.3)),(.048,(.1,-.2,1)),(.076,(-.3,.5,.8))],.0022,.0085),(*LE,[(-.095,(.3,-.9,.3)),(-.080,(.0,-.2,1)),(-.100,(-.3,.4,.9))],.0018,.0100),
        (*LE,[(-.01,(.4,-.8,-.5)),(.01,(.1,.1,-1)),(.03,(-.3,.8,-.5))],.0030,.0088),
        (*RE,[(-.052,(0,1,.1)),(-.036,(0,.6,.8)),(-.010,(0,-.1,1)),(.0,(0,-.8,.5))],.0030,.0085),(*RE,[(.000,(0,1,.1)),(.012,(0,.55,.85)),(.040,(0,-.2,1))],.0028,.0080),(*RE,[(-.110,(0,1,.2)),(-.090,(0,.5,.85)),(-.072,(0,.0,1))],.0024,.0090),(*RE,[(-.030,(0,-1,.2)),(-.055,(0,-.4,.9)),(-.085,(0,.1,1))],.0024,.0085),(*RE,[(.055,(0,1,.2)),(.070,(0,.4,.9))],.0018,.0080),
        (*RS,[(.045,(0,1,.35)),(.060,(0,.5,.85)),(.090,(0,.0,1))],.0022,.0110),(*RS,[(.040,(0,-1,.35)),(.060,(0,-.4,.9)),(.100,(0,.1,1))],.0026,.0110)]
    if pose=='guard':
        f=np.array([.77,0,-.64]); r=np.array([.64,0,.77]); o=[]
        if who=='sterling':
            c=lambda k,sg: r*sg*np.sin(k)+f*np.cos(k)      # k = how far round from the front, in radians
            o+=[(*W,[(-.004,c(1.45,1)),(.010,c(1.05,1)),(.030,c(.62,1))],.0034,.0165),(*W,[(-.052,c(1.50,1)),(-.046,c(1.10,1)),(-.026,c(.75,1))],.0032,.0155),(*W,[(.004,c(1.50,-1)),(.016,c(1.10,-1)),(.036,c(.70,-1))],.0032,.0165),(*W,[(-.040,c(1.45,-1)),(-.034,c(1.10,-1)),(-.018,c(.85,-1))],.0030,.0150)]
            o+=[(*W,[(.215,c(1.25,1)),(.180,c(.85,1)),(.135,c(.55,1))],.0034,.0185),(*W,[(.215,c(1.25,-1)),(.176,c(.88,-1)),(.140,c(.62,-1))],.0032,.0185),(*W,[(.180,c(1.35,1)),(.140,c(1.05,1)),(.105,c(.85,1))],.0026,.0170)]
        else:
          for t,k,h,w in ((-.070,.30,.0034,.0130),(-.010,.45,.0026,.0140)): o.append((*W,[(t+.040,r*.98+f*.05),(t+.018,r*.75+f*.65),(t-.012,r*(.1+k)+f)],h,w))
          for t,k,h,w in ((-.045,.10,.0036,.0130),(.020,.45,.0024,.0140)): o.append((*W,[(t+.045,-r*.98+f*.05),(t+.018,-r*.75+f*.65),(t-.014,-r*(.1+k)+f)],h,w))
          o+=[(*W,[(.215,r*.8+f*.6),(.165,r*.55+f*.85),(.150,r*.2+f)],.0022,.0150),(*W,[(.215,-r*.8+f*.6),(.165,-r*.55+f*.85),(.150,-r*.2+f)],.0022,.0150)]
        o+=[(*W,[(t,-f*.62+r*.80*s),(t-.006,-f*.88+r*.46*s)],h,.0175) for t,s,h in ((-.050,1,.0020),(-.030,-1,.0018))] # soft and short, at the sides of the back
        o+=fan(*RE,(.7,.7,0),(0,.05,-1),(-.060,-.024,.008,.042),(.0026,.0036,.0036,.0024),(.0085,.0085,.0082,.0085),(1.1,1.2,1.2,1.)); o+=fan(*RE,(.7,.7,0),(0,-.05,1),(-.050,-.012,.026),(.0028,.0036,.0030),(.0085,.0085,.0085),(1.1,1.2,1.1))
        o+=fan(*LE,(.3,-.2,-.9),(.75,-.55,.2),(-.050,-.012,.022,.056),(.0024,.0034,.0034,.0020),(.0085,.0085,.0082,.0085),(1.,1.2,1.2,.9)); o+=fan(*LE,(.3,-.2,-.9),(-.75,.55,-.2),(-.030,.006,.040),(.0026,.0032,.0024),(.0085,.0085,.0085),(1.1,1.2,1.))
        return o
    o=[]
    for t,s,h in ((-.075,1,.0028),(-.035,-1,.0028),(-.060,-1,.0024),(-.010,1,.0020)):
        for q in (1,-1): o.append((*W,[(t+.018,(0.05,0,s)),(t+.006,(.7*q,0,.7*s)),(t-.004,(1*q,0,.25*s))],h,.0125))
    for E_ in (LE,RE): o+=fan(*E_,(.85,.45,0),(0,0,1),(-.050,-.012,.024),(.0026,.0034,.0028),.0086,(1.1,1.2,1.1)); o+=fan(*E_,(.85,.45,0),(0,0,-1),(-.038,.002,.040),(.0026,.0034,.0024),.0086,(1.1,1.2,1.))
    return o
def fuller(V,F,P,arm,much,out_=.004,side=1.):
    """a thick cotton jacket does not go in at the waist as the body does: fills a part of every hollow between hip and chest"""
    a,b=P['pelvis'][:3,3],P['neck_01'][:3,3]; ax=norm(b-a); L=np.linalg.norm(b-a); o=norm(np.cross(ax,(0,0,1))); w=np.cross(ax,o); q=V-a; t=(q@ax)/L; r=np.hypot(q@o,q@w); f=np.arctan2(q@w,q@o); m=arm<.35; nt,nf=36,40; ts=np.linspace(-.10,.98,nt); fs=np.linspace(-np.pi,np.pi,nf,endpoint=False); M=np.full((nt,nf),np.nan)
    d=cKDTree(np.stack([t[m]*L,np.cos(f[m])*.11,np.sin(f[m])*.11],1)); 
    for i,x in enumerate(ts): dd,ii=d.query(np.stack([np.full(nf,x*L),np.cos(fs)*.11,np.sin(fs)*.11],1),k=4); g=1/(dd+.004)**2; M[i]=np.where(dd[:,0]<.03,(r[m][ii]*g).sum(1)/g.sum(1),np.nan)
    H=np.zeros_like(M)
    for j in range(nf):
        k=np.nonzero(~np.isnan(M[:,j]))[0]
        if len(k)<4: continue
        x,y=ts[k],M[k,j]; hull=[]
        for p in zip(x,y):
            while len(hull)>1 and (hull[-1][0]-hull[-2][0])*(p[1]-hull[-2][1])-(hull[-1][1]-hull[-2][1])*(p[0]-hull[-2][0])>=0: hull.pop()
            hull.append(p)
        h=np.array(hull); H[k,j]=np.interp(x,h[:,0],h[:,1])-y
    from scipy.ndimage import gaussian_filter,map_coordinates; ok=(~np.isnan(M)).astype(float); T=np.where(ok>0,np.nan_to_num(M)+H,0.); g=lambda A:gaussian_filter(A,(1.8,2.2),mode=('nearest','wrap')); T=g(T)/np.maximum(g(ok),1e-3)     # one calm shape: no chest, ribs or belly to see
    q2=[(t+.10)/1.08*(nt-1),(f+np.pi)/(2*np.pi)*nf]; want=map_coordinates(T,q2,order=1,mode='grid-wrap'); has=map_coordinates(ok,q2,order=1,mode='grid-wrap'); f_=trunk(P)[3](t)[0]; sd=1-np.abs(((q-ax*(q@ax)[:,None])*f_).sum(1)/np.maximum(r,1e-6))**2; k=1-(1-side)*sd*sm(.62,.45,t); add=(np.clip(want-r,-.010,.055)*much*k+out_)*np.clip(has*2-1,0,1)*sm(.35,.05,arm)*sm(-.17,-.03,t)*sm(.94,.64,t); way=norm3((q@o)[:,None]*o+(q@w)[:,None]*w); return V+way*add[:,None]

FRONT=dict(low=-.17,high=.60)
def trunk(P):
    """the middle line of the body in a pose: from, along, long, and the way forward at each height"""
    a,b=P['pelvis'][:3,3],P['neck_01'][:3,3]; L=np.linalg.norm(b-a); ax=(b-a)/L; f0,f1=(norm(q-ax*(q@ax)) for q in (P['pelvis'][:3,:3]@REST['pelvis'],P['spine_03'][:3,:3]@REST['spine_03']))
    def way(t): k=sm(.0,.55,t)[:,None]; f=norm3(f0*(1-k)+f1*k); return f,np.cross(ax,f)
    return a,ax,L,way
REST={}
def board(V,P,arm,line,less=0.,wide=(.20,.14)):
    """the front of a fencing jacket hangs in one straight line from the chest to the point between the legs, like a board: nothing stands out in front of that line. line: (depth at the hip, depth at the chest)"""
    a,ax,L,way=trunk(P); q=V-a; t=q@ax/L; f,s=way(t); d=(q*f).sum(1); x=(q*s).sum(1); u=np.clip((t-FRONT['low'])/(FRONT['high']-FRONT['low']),0,1); D=line[0]+(line[1]-line[0])*u-less; D=D-2.4*x*x; w=sm(-.30,-.19,t)*sm(.98,.62,t)*sm(.35,.05,arm)*sm(-.01,.04,d)*sm(*wide,np.abs(x)); e=.008; over=e*np.logaddexp(0,(d-D)/e); return V-f*(over*w)[:,None]
def front_line(V,P,arm,at,wide=.035):
    """how far the cloth stands in front of the middle line at one height"""
    a,ax,L,way=trunk(P); q=V-a; t=q@ax/L; f,s=way(t); d=(q*f).sum(1); x=(q*s).sum(1); m=(np.abs(t-at)<.03)&(np.abs(x)<wide)&(d>0)&(arm<.3); return float(np.percentile(d[m],70))
def caps(V,F,P,arm,much=1.,rounds=40):
    """the sleeve is sewn on flat: no ball where the arm begins"""
    from drape import around; A=around(F,len(V)); w=np.zeros(len(V))
    for q in ('_r','_l'):
        S,E,C=(P[k+q][:3,3] for k in ('upperarm','lowerarm','clavicle')); up=norm(C-S)*.4+np.array([0,1.,0]); r=np.linalg.norm(V-(S+(E-S)*.12),axis=1); w=np.maximum(w,sm(.155,.070,r)*(((V-S)@up)>-.09))
    w=(w*much)[:,None]; 
    for _ in range(rounds): V=V+(A@V-V)*.6*w
    return V
def lie(V,rest0,edge,body,bn,brest,gap=.0032,reach=.030,near=.075):
    """the hem of the jacket lies on the breeches: where it hangs in the air it goes down to them"""
    T=cKDTree(body); i0=np.nonzero(edge<reach)[0]; d,i=T.query(V[i0],k=20,workers=4); ok=np.linalg.norm(brest[i]-rest0[i0][:,None],axis=2)<near; w=ok/(d+3e-3)**3; t=w.sum(1,keepdims=True); none=t[:,0]<=0; w/=np.maximum(t,1e-12); q=(body[i]*w[...,None]).sum(1); m=norm3((bn[i]*w[...,None]).sum(1)); h=((V[i0]-q)*m).sum(1); V=V.copy(); V[i0]-=m*(np.where(none,0,np.clip(h-gap,0,.03))*sm(reach,.004,edge[i0]))[:,None]; return V
def under(B,brest,J,Fj,jrest,edge,gap=.0045,near=.06):
    """the breeches stay under the jacket. Nobody sees them there, so they may not press a hip into the jacket"""
    from drape import around; T=cKDTree(J); N=normals(J,Fj); d,i=T.query(B,k=16,workers=4); ok=np.linalg.norm(jrest[i]-brest[:,None],axis=2)<near; w=ok/(d+3e-3)**3; t=w.sum(1,keepdims=True); on=t[:,0]>0; w/=np.maximum(t,1e-12); q=(J[i]*w[...,None]).sum(1); m=norm3((N[i]*w[...,None]).sum(1)); e=(edge[i]*w).sum(1); h=((B-q)*m).sum(1); return B-m*(np.where(on,np.clip(h+gap,0,.05),0)*sm(.004,.022,e))[:,None]
def calm(V,F,P,arm,rounds=26):
    """the thick cloth on the chest and the belly shows no small dents"""
    from drape import around; a,ax,L,way=trunk(P); q=V-a; t=q@ax/L; f,s=way(t); w=(sm(.30,.05,arm)*sm(-.12,.05,t)*sm(1.0,.85,t)*sm(-.02,.05,(q*f).sum(1)))[:,None]; A=around(F,len(V))
    for _ in range(rounds):
        for k in (.55,-.56): V=V+(A@V-V)*k*w
    return V
def bend(P,K):
    """the inner side of a bend and the side of it"""
    A,B,C=(P[k][:3,3] for k in K); u,v=norm(A-B),norm(C-B); i=norm(u+v); s=np.cross(u,v); return i,norm(s) if np.linalg.norm(s)>.05 else np.array([1.,0,0])
def teacher(name,pose,P):
    o=[]; sit=pose=='sit'
    for q,x in (('_l',-1),('_r',1)):
        K=('thigh'+q,'calf'+q,'foot'+q); H=('pelvis','thigh'+q,'calf'+q); E_=('upperarm'+q,'lowerarm'+q,'hand'+q)
        if name=='trousers':
            i,s=bend(P,K)
            for g in (1,-1):
                o+=fan(*K,i,s*g,(.060,.012,-.036,-.085) if sit else (.05,-.02),(.0046,.0056,.0050,.0032) if sit else .0026,(.0105,.0110,.0115,.0130) if sit else .013,(1.1,1.2,1.1,.8) if sit else 1.)
            if sit: o+=[(*H,[(.020,(.1*x,1,-.2)),(.060,(.75*x,.65,0)),(.120,(1*x,.05,0)),(.160,(.8*x,-.6,0))],.0050,.0140),(*H,[(.070,(.0,1,0)),(.105,(.7*x,.7,0)),(.180,(1*x,.15,0))],.0036,.0140),(*H,[(-.02,(.9*x,.6,0)),(.02,(1*x,.0,0)),(.08,(.8*x,-.6,0))],.0040,.0140)]
            o+=[(*K,[(.350,(0,0,-1)),(.362,(1*x,0,-.2)),(.350,(.3*x,0,1))],.0034,.0120),(*K,[(.310,(.5*x,0,1)),(.300,(1*x,0,-.1)),(.318,(.2*x,0,-1))],.0026,.0130)]
        else:
            i,s=bend(P,E_)
            for g in (1,-1): o+=fan(*E_,i,s*g,(-.075,-.034,.018,.058),(.0030,.0030,.0030,.0028) if sit else .0026,(.0095,.0095,.0095,.0100),(1.,1.2,1.2,1.)); 
            o+=[(*E_,[(.150,(.8*x,.5,.1)),(.165,(.8*x,-.4,-.3))],.0028,.0090),(*E_,[(.185,(.6*x,.8,.1)),(.178,(.9*x,-.1,-.3)),(.190,(.4*x,-.9,-.2))],.0030,.0085)]
    return o
