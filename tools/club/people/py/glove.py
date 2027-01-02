"""the glove of the sword hand. Layout = Keiki's photo of 2 January 2027, without the brand: white cloth on the back, black leather on the finger tips, the thumb and the palm, a seam over each finger,
a dark ribbed pad at the edge of the little finger, and a long plain white cuff. Every finger is there, and the cuff goes over the sleeve but is narrower than the sleeve.
Real ones: look/gloves-and-suits.md (Leipzig, October 2005; the fencing FAQ of 2002: "padding only in the back of the hand and fingers")"""
from gear import *; from scipy.ndimage import gaussian_filter
ix=BODY.index
LEATHER=.0011; PAD=.0024                         # metres
CUFF=.150                                        # it covers a little more than half of the forearm (US rules m.25.6)
def place(H,V):
    """where a point of the quiet hand is: to the thumb, along the hand, out of the back of the hand"""
    q=V-H.o; return q@H.x,q@H.y,-(q@H.palm)
def pad_edge(u,v,p1):
    """how far a point of the back is inside the pad: straight edges, round corners, the lower edge slants down to the little finger's side"""
    up,inn=p1[1]-.0060,-.0120; low=up-.0300+(u-inn)*.0125/(p1[0]-.008-inn)*-1; a,b,c=up-v,inn-u-.009*(up-v),(v-low)*.96; R=.0045; q=np.stack([R-a,R-b,R-c],1); return R-np.where((q>0).any(1),np.linalg.norm(np.maximum(q,0),axis=1),q.max(1))
def go_with(S,F,k,how=1.):
    """when the cloth gets smoothed the points slide a little: their numbers slide with them, or every straight edge gets teeth"""
    B=around_(F,len(S)); how=np.broadcast_to(how,len(S))[:,None]
    for s in k: S=S+(B@S-S)*s*how
    return S
def parts(H):
    """how far every point is from the edge of each part (metres, + = inside), measured on the quiet hand. 0 finger tips, 1 thumb, 2 palm, 3 the ribbed pad, 4 the seam over each finger, 5 the seam along the sides of the fingers, 7 a number for the ribs"""
    J,E=H.p.J,H.p.E; V=H.V; u,v,w=place(H,V); n=len(V); out=-H.palm; S=np.full((n,8),.06); FI=FING[1:]; k=lambda f:np.array(place(H,J[f+H.q][None])).ravel()
    fw=np.stack([H.W[:,[i for i,m in enumerate(H.names) if m.startswith(f)]].sum(1) for f in FI],1); on=fw.sum(1); mine=fw.argmax(1); tip=np.full(n,-.06); cross=np.full(n,.06); high=np.zeros(n)
    thick=np.full(n,.008)
    for a,f in enumerate(FI):
        P=[J[f'{f}_0{i}{H.q}'] for i in (1,2,3)]+[E[f'{f}_03{H.q}']]; z=mine==a; best=np.full(n,1e9); h=np.zeros(n)
        for s in range(3):
            d=norm(P[s+1]-P[s]); L=np.linalg.norm(P[s+1]-P[s]); t=(V-P[s])@d; c=V-P[s]-np.clip(t,0 if s else -.02,L)[:,None]*d; r=np.linalg.norm(c,axis=1); up=norm(out-d*np.dot(d,out)); q=r<best; h=np.where(q,c@up,h); best=np.minimum(best,r)
        high=np.where(z,h,high); way=(V-P[0])@norm(P[3]-P[0]); at=np.linspace(way[z].min(),way[z].max(),14); big=np.array([np.percentile(h[z&(np.abs(way-x)<.008)],97) for x in at]); thick=np.where(z,np.interp(way,at,np.convolve(np.pad(big,1,'edge'),[.25,.5,.25],'valid')),thick); d=norm(P[3]-P[2]); tip=np.where(z,(V-P[2])@d-.001,tip); d2=norm(P[2]-P[1]); cross=np.where(z&(on>.5),(V-P[1])@d2-.0035,cross)
    i1,p1,m1,r1=(k(f+'_01') for f in ('index','pinky','middle','ring')); knee=np.interp(u,[p1[0],r1[0],m1[0],i1[0]],[p1[2],r1[2],m1[2],i1[2]]); mid=np.interp(v,[0,.09],[0,1])*knee; hand=w-mid; f=sm(.25,.75,on); height=hand*(1-f)+high*f
    S[:,0]=np.where(on>.4,tip,-.06)
    line=np.interp(v,[-.010,.030,.075,i1[1]],[.0255,.0265,.0325,i1[0]+.0085]); th=H.W[:,[i for i,m in enumerate(H.names) if m.startswith('thumb')]].sum(1); S[:,1]=np.where(on>.5,-.06,np.minimum(np.maximum(u-line,(th-.62)*.05),np.minimum(v-.004,i1[1]+.016-v)))
    two=np.sort(np.c_[fw,th],1); web=np.clip(two[:,-2]/np.maximum(two[:,-1],1e-3),0,1)*sm(.12,.5,two[:,-1]+two[:,-2])*sm(.07,.09,v); S[:,2]=np.minimum(-height-np.interp(f,[0,1],[.0060,.0056])-.005*web,v-.004)
    d=pad_edge(u,v,p1); S[:,3]=np.minimum(d,hand+.0075)
    S[:,4]=np.where(on>.5,cross,.06); S[:,5]=np.maximum(high+.28*thick,tip+.0004)+.03*(1-sm(.55,.95,on)); S[:,7]=.30+p1[1]-.0060-v
    return np.where(np.arange(8)==7,S,np.clip(S,-.06,.06))
def leather(p,q,curl,spread,thumb):
    """the hand in the glove. gives points, triangles, weights of the bones, and how far each point is from every part"""
    H=Hand(p,q); S=parts(H); on=sm(-.0008,.0022,S[:,3]); N0=normals(H.V,H.F); back_=sm(.15,.6,N0@-H.palm); u,v,w=place(H,H.V); finger=H.W[:,[i for i,n in enumerate(H.names) if not n.startswith('hand')]].sum(1); V=H.pose(curl,spread,thumb); V=smooth(V,H.F,1,.35); S=go_with(S,H.F,[.35]); N=normals(V,H.F)
    wr=sm(.030,.010,v)*sm(-.045,-.020,v); fold=np.sin(v/.0098*2*np.pi+2.2*np.sin(np.arctan2(w,u)+.4))          # soft cloth makes a few folds round the wrist
    # between two fingers: here the glove goes in and is a bit darker, so that you can count the fingers from far too
    fw=np.stack([H.W[:,[i for i,n in enumerate(H.names) if n.startswith(f)]].sum(1) for f in FING],1); two=np.sort(fw,1); gap=np.clip(two[:,-2]/np.maximum(two[:,-1],1e-3),0,1)*sm(.12,.5,two[:,-1]+two[:,-2]); kn=sm(.055,.085,v)*gap
    out=LEATHER+PAD*on+.0007*back_*finger*(1-gap)-.0026*kn+.0012*wr*fold+.0008*wr; V=V+N*out[:,None]; A=around_(H.F,len(V))
    for _ in range(2): V=V+(A@V-V)*.30*(1-on*.7)[:,None]
    S=go_with(S,H.F,[.30,.30],1-on*.7)
    W=np.zeros((len(V),len(BODY))); W[:,ix('lowerarm'+q)]=H.W[:,-1]; W[:,ix('hand'+q)]=1-H.W[:,-1]
    return H,V,H.F,W,S,(1-.30*kn)[:,None]*np.ones(3)
def around_(F,n):
    from drape import around; return around(F,n)
def girth(q,ts,p_,far=.30,deep=.010,m=48):
    """how far the points q lie from the middle of the arm, for each height and angle"""
    an=np.linspace(0,2*np.pi,m,endpoint=False); turn=lambda a:np.abs(np.arctan2(np.sin(a),np.cos(a))); ha=np.arctan2(q[:,2],q[:,0]); hr=np.hypot(q[:,0],q[:,2]); O=np.full((len(ts),m),np.nan)
    for i,t in enumerate(ts):
        z=np.abs(q[:,1]-t)<deep; a_,r_=ha[z],hr[z]
        for k,a in enumerate(an):
            s=turn(a_-a)<far
            if s.any(): O[i,k]=np.percentile(r_[s],p_)
    for k in range(m):
        c=O[:,k]; ok=~np.isnan(c); O[:,k]=np.interp(np.arange(len(ts)),np.nonzero(ok)[0],c[ok])
    return O
def read(R_,ts,q):
    """the value of a table (height x angle) at points in the frame of the arm"""
    n,m=R_.shape; o=np.argsort(ts); ii=np.clip(np.interp(q[:,1],ts[o],np.arange(n)[o]),0,n-1); jj=(np.arctan2(q[:,2],q[:,0])%(2*np.pi))/(2*np.pi)*m; i0=np.minimum(ii.astype(int),n-2); j0=jj.astype(int)%m; a,b=ii-i0,jj-np.floor(jj); return (R_[i0,j0]*(1-a)+R_[i0+1,j0]*a)*(1-b)+(R_[i0,(j0+1)%m]*(1-a)+R_[i0+1,(j0+1)%m]*a)*b
class Cuff:
    """the same cuff in every pose: it goes with the forearm"""
    def __init__(s,p,R,gv):
        f=R['lowerarm_r']; s.L=np.linalg.norm(p.J['hand_r']-p.J['lowerarm_r']); s.ts=np.concatenate([[s.L-.0040],np.linspace(s.L-.0046,s.L-CUFF,25)]); g=lambda A,a,b:gaussian_filter(A,(a,b),mode=('nearest','wrap')); loc=lambda V:(V-f[:3,3])@f[:3,:3]; w=p.W[:,ix('lowerarm_r')]+p.W[:,ix('hand_r')]>.5; u=np.unique([i for a in p.faces('body') for i in a]); u=u[w[u]]; skin=girth(loc(p.V[u]),s.ts,75,.40,.014); s.skin=g(skin,2.2,3.5)
        hand=g(girth(loc(gv),s.ts,72,.26,.008),1.2,2.); t=(s.L-s.ts)[:,None]; an=np.linspace(0,2*np.pi,48,endpoint=False)[None]; s.an=an[0]
        k=sm(.004,.040,t); wide=.0052+.0030*sm(.03,CUFF,t); r=s.skin+wide; r=r*k+(hand+.0014)*(1-k)
        # a few folds where the hand bends, and two long soft dents: cloth and thin leather, no pipe
        r=r-.0016*np.exp(-((t-.034-.007*np.sin(an+.5))/.0055)**2)*(.55+.45*np.sin(an+2.4))-.0013*np.exp(-((t-.056+.009*np.sin(an-.6))/.0060)**2)*(.5+.5*np.sin(an+.4))+.0010*np.exp(-((t-.045)/.008)**2)-.0016*sm(.05,.11,t)*(np.exp(-((np.arctan2(np.sin(an-.9),np.cos(an-.9)))/.30)**2)+np.exp(-((np.arctan2(np.sin(an+2.1),np.cos(an+2.1)))/.34)**2))
        r=r+.0007*np.exp(-((t-CUFF+.006)/.0045)**2)     # the sewn edge
        r[0]=r[1]-.0035     # the folded edge lies on the hand, without a gap
        s.r=r; s.hand=hand
    def mesh(s):
        r,ts=s.r,s.ts; inner=r-.0016; G=np.concatenate([r,r[-1:]-.0006,inner[-1:],inner[::-1][1:6]]); T=np.concatenate([ts,ts[-1:]-.0008,ts[-1:]-.0004,ts[::-1][1:6]]); P=np.stack([np.cos(s.an)[None]*G,np.repeat(T[:,None],48,1),np.sin(s.an)[None]*G],2); s.n=(len(ts),len(G)); return P.reshape(-1,3),grid(P,True,True)[1]
    def tuck(s,V,A,w):
        """the sleeve goes into the cuff: inside it lies on the arm, and just before the edge it stands out a little over the cuff. V in the pose, A = the forearm's frame, w = how much a point belongs to this arm"""
        q=(V-A[:3,3])@A[:3,:3]; r=np.hypot(q[:,0],q[:,2]); t=s.L-q[:,1]; lim=read(s.r,s.ts,q)-.0034; k=sm(CUFF+.004,CUFF-.016,t); over=np.maximum(r-lim,0)*k; rr=np.maximum(r-over,.5*r); low=read(s.skin,s.ts,q)+.0012; rr=np.where(k>0,np.maximum(rr,np.minimum(low,lim)),rr)
        near=np.exp(-((t-CUFF-.010)/.011)**2); want=read(s.r,s.ts,np.stack([q[:,0],np.full(len(q),s.ts[-1]),q[:,2]],1))+.0026; rr=np.where(near>.02,rr+np.maximum(want-rr,0)*near,rr)
        f=(1+(rr/np.maximum(r,1e-6)-1)*w)[:,None]; q=q*np.concatenate([f,np.ones_like(f),f],1); return q@A[:3,:3].T+A[:3,3]
SPREAD=(4.5,.8,-1.5,-4.)   # the fingers lie nearly side by side
def flat(p):
    """an empty glove that lies on its palm, the fingers to +x: nobody is inside, so the fingers are flat and thin, and the cuff is two layers of cloth that lie on each other"""
    from scipy.spatial import cKDTree
    H=Hand(p,'_r'); part=parts(H); on=sm(-.0008,.0022,part[:,3]); fw=H.W[:,[i for i,n in enumerate(H.names) if not n.startswith('hand')]].sum(1); V=H.pose(((-6,2,1),(-6,3,2),(-6,4,2),(-6,5,3)),SPREAD,(-26,-30,4,2)); V=smooth(V,H.F,3,.5); N=normals(V,H.F); V=V+N*.0027; A1=around_(H.F,len(V))
    # the fingers of an empty glove have no joints
    for _ in range(8): V=V+(A1@V-V)*.5*fw[:,None]; V=V+normals(V,H.F)*(.00042*fw)[:,None]
    part=go_with(go_with(part,H.F,[.5]*3),H.F,[.5]*8,fw)
    q=(V-H.o)@np.stack([H.y,-H.palm,-H.x],1); keep=q[:,0]>-.030; F=H.F[np.all(keep[H.F],1)]; A=around_(H.F,len(q))
    nb=cKDTree(q[keep][:,[0,2]]).query_ball_point(q[:,[0,2]],.011); yk=q[keep][:,1]; low=np.array([yk[i].min() if len(i) else 0. for i in nb])
    for _ in range(10): low=.5*low+.5*(A@low)
    q[:,0]+=.06*np.maximum(q[:,0]-.082,0); mz=q[keep&(np.abs(q[:,0]+.015)<.012),2].mean(); q[:,2]=mz+(q[:,2]-mz)*(1+.46*(1-sm(-.030,.066,q[:,0]))+.10*(1-sm(.070,.110,q[:,0]))) # a wrist as wide as the hand
    h=(q[:,1]-low)*np.interp(q[:,0],[-.05,.02,.08,.16],[.34,.40,.46,.50]); h=np.maximum(h-h[keep].min(),.0004); top_=np.interp(q[:,0],[.06,.10],[.030,.0125]); h=top_*(1-np.exp(-h/top_*1.15))   # flat on top
    wave=.0016*np.sin(q[:,0]*120+q[:,2]*30)*sm(.002,.008,h)+.0011*np.sin(q[:,0]*210-q[:,2]*55+1.)*sm(.002,.008,h)+.0022*on; q[:,1]=h+wave*(1-.7*on)+.0010*on
    for _ in range(4): q[:,1]=.5*q[:,1]+.5*(A@q[:,1])
    q[:,1]+=np.clip(.040-q[:,2],0,.10)*.26*sm(-.035,.045,q[:,0]) # the thumb lies under it and lifts this side a little
    # the pad and its ribs, measured on the flat glove: the same place, but with straight edges
    u0,v0,_=place(H,H.V); p1=np.array(place(H,H.p.J['pinky_01_r'][None])).ravel(); z=(part[:,3]>-.008)&(fw<.45)&keep; G=np.c_[q[:,0],q[:,2],np.ones(len(q))]; K=np.linalg.lstsq(G[z],np.c_[u0,v0][z],rcond=None)[0]; u1,v1=(G@K).T; part[:,3]=np.where(part[:,3]>-.016,np.minimum(pad_edge(u1,v1,p1),part[:,3]+.004),part[:,3]); part[:,7]=.30+p1[1]-.0060-v1
    e=q[keep]; e=e[e[:,0]<-.016]; cy,cz=(e[:,1].min()+e[:,1].max())/2,(e[:,2].min()+e[:,2].max())/2; ry,rz=np.ptp(e[:,1])/2+.0008,np.ptp(e[:,2])/2+.0010; an=np.linspace(0,2*np.pi,44,endpoint=False); rows=[]
    for k in np.linspace(0,1,22): rr=(rz+.0012)*(1.02+.09*k); hy=(ry+.0011)*(1+.12*np.sin(np.pi*min(1,k+.05)))*(1-.15*k); rows.append(np.stack([np.full(44,-.021-.135*k)+.002*np.sin(an)*k,np.sign(np.sin(an))*np.abs(np.sin(an))**.75*hy*(1+.13*np.sin(k*7.5+.6)*np.cos(an)+.06*np.sin(k*13+2*an))+hy+.0008+(cy-ry)*(1-k)+(np.sin(an)>0)*(.0022*np.sin((k*.135+.55*(rr*np.cos(an)))*150)*np.exp(-k*3.2)+.0012*np.sin((k*.135-.4*(rr*np.cos(an)))*95+1.)*np.exp(-((k-.55)/.3)**2))*sm(0,.08,k),np.cos(an)*rr+cz],1))
    inn=[r.mean(0)+(r-r.mean(0))*[1,.80,.975] for r in rows[::-1][:10]]; Vc,Fc=grid(np.array([rows[0].mean(0)+(rows[0]-rows[0].mean(0))*[1,.70,.80]]+rows+inn),True,False); n=len(q); V,F=join((q,F),(Vc,Fc)); c=np.ones(len(V)); S=np.full((len(V),8),.06); S[:n]=part; S[n:,:4]=-.06; S[n:,5]=V[n:,0]+.0255; S[n:,6]=V[n:,0]+.150; u=np.unique(F); new=-np.ones(len(V),int); new[u]=np.arange(len(u)); V,F,c,S=V[u],new[F],c[u],S[u]
    F=F[:,::-1] if (normals(V,F)*(V-[0,V[:,1].mean(),0]))[V[:,0]>0][:,1].sum()<0 else F; return V,F,normals(V,F),S,c[:,None]*np.ones(3)
if __name__=='__main__':
    import look,sys; p=Person(**FENCER); R=rest(p); H,V,F,W,S,col=leather(p,'_r',GRIP,0,THUMB); f=R['lowerarm_r']; c=Cuff(p,R,V); Vc,Fc=c.mesh(); Vc=Vc@f[:3,:3].T+f[:3,3]; print('points',len(V),'cuff cm: at the wrist %.1f, edge %.1f x %.1f'%(c.r[6].mean()*200,(c.r[-1][:24]+c.r[-1][24:]).max()*100,(c.r[-1][:24]+c.r[-1][24:]).min()*100))
    old=H.pose(GRIP,0,THUMB); old=smooth(old,H.F,2,.4); old=old+normals(old,H.F)*.0021; old=smooth(old,H.F,3,.4); M=np.stack([H.x,H.y,-H.palm],1); look.clear(); look.light(); T=lambda v,o:(lambda q:np.stack([q[:,0],-q[:,2],q[:,1]],1)+[o,0,0])((v-H.o)@M)
    from mathutils import Vector
    import bpy
    def lamp(a,e,c,w): l=bpy.data.lights.new('s','SUN'); l.energy=e; l.color=c; l.angle=w; o=bpy.data.objects.new('s',l); o.rotation_euler=Vector(a).to_track_quat('-Z','Y').to_euler(); bpy.context.scene.collection.objects.link(o)
    look.clear(); w_=bpy.data.worlds.new('w'); bpy.context.scene.world=w_; w_.use_nodes=True; next(n for n in w_.node_tree.nodes if n.type=='BACKGROUND').inputs[0].default_value=(.12,.16,.22,1); lamp((.8,.45,-.5),2.2,(1,.97,.92),.1); lamp((-.7,.5,.1),.4,(.6,.8,1),.6); lamp((.8,-.5,-.5),1.6,(1,.97,.92),.1)
    look.mesh('a',T(old,-.17),H.F,(.66,.63,.55)); look.mesh('b',T(V,0),F,(.66,.63,.55)); look.mesh('c',T(Vc,0),Fc,(.62,.60,.54))
    look.shot([((-.08,-3,0),(-.08,0,-.02),-.36),((-.08,3,0),(-.08,0,-.02),-.36)],'/tmp/glove.jpg',(900,900),20)
