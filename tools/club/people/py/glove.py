"""the glove of the sword hand: thin leather, so that every finger is there, one flat pad on the back of the hand, and a cuff that goes over the sleeve but is narrower than the sleeve.
Real ones: look/gloves-and-suits.md (Leipzig, 9 October 2005; the fencing FAQ of 2002: "padding only in the back of the hand and fingers")"""
from gear import *; from scipy.ndimage import gaussian_filter
ix=BODY.index
LEATHER=.0011; PAD=.0019                         # metres
CUFF=.165                                        # it covers a little more than half of the forearm (US rules m.25.6)
def place(H,V):
    """where a point of the quiet hand is: to the thumb, along the hand, out of the back of the hand"""
    q=V-H.o; return q@H.x,q@H.y,-(q@H.palm)
def pad(H):
    """1 on the pad on the back of the hand, 0 beside it, and how far a point is from its edge (metres, + = inside)"""
    N=normals(H.V,H.F); u,v,w=place(H,H.V); J=H.p.J; k=lambda f:place(H,J[f+H.q][None])
    ui,vi,_=k('index_01'); up,vp,_=k('pinky_01'); t=np.clip((u-up[0])/(ui[0]-up[0]),-.5,1.5); top=vp[0]+(vi[0]-vp[0])*t-.006; lo=.026; a,b=up[0]-.005,ui[0]+.005; mid,half=(a+b)/2,(b-a)/2*np.interp(v,[lo,.08],[.90,1.])
    d=np.minimum(np.minimum(v-lo,top-v),half-np.abs(u-mid)); d=np.where((N@-H.palm>.25),d,-.03); return sm(-.0012,.0012,d),d
def leather(p,q,curl,spread,thumb):
    """the hand in the glove. gives points, triangles, weights of the bones, and lines to draw"""
    H=Hand(p,q); on,d=pad(H); N0=normals(H.V,H.F); back_=sm(.15,.6,N0@-H.palm); u,v,w=place(H,H.V); finger=H.W[:,[i for i,n in enumerate(H.names) if not n.startswith('hand')]].sum(1); V=H.pose(curl,spread,thumb); V=smooth(V,H.F,1,.35); N=normals(V,H.F)
    wr=sm(.030,.010,v)*sm(-.045,-.020,v); fold=np.sin(v/.0098*2*np.pi+2.2*np.sin(np.arctan2(w,u)+.4))          # soft leather makes a few folds round the wrist
    # between two fingers: here the leather goes in and is a bit darker, so that you can count the fingers from far too
    fw=np.stack([H.W[:,[i for i,n in enumerate(H.names) if n.startswith(f)]].sum(1) for f in FING],1); two=np.sort(fw,1); gap=np.clip(two[:,-2]/np.maximum(two[:,-1],1e-3),0,1)*sm(.12,.5,two[:,-1]+two[:,-2]); kn=sm(.055,.085,v)*gap
    out=LEATHER+PAD*on+.0007*back_*finger*(1-gap)-.0026*kn+.0017*wr*fold+.0012*wr; V=V+N*out[:,None]; A=around_(H.F,len(V))
    for _ in range(2): V=V+(A@V-V)*.30*(1-on*.6)[:,None]
    W=np.zeros((len(V),len(BODY))); W[:,ix('lowerarm'+q)]=H.W[:,-1]; W[:,ix('hand'+q)]=1-H.W[:,-1]
    S=np.full((len(V),8),.06); S[:,2]=np.where(np.abs(d)<.02,d,.06); col=1-.34*kn-.13*sm(.1,-.5,N0@-H.palm)-.10*on*sm(.004,.0,d); return H,V,H.F,W,S,col[:,None]*np.ones(3)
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
        f=R['lowerarm_r']; s.L=np.linalg.norm(p.J['hand_r']-p.J['lowerarm_r']); s.ts=np.linspace(s.L+.004,s.L-CUFF,26); g=lambda A,a,b:gaussian_filter(A,(a,b),mode=('nearest','wrap')); loc=lambda V:(V-f[:3,3])@f[:3,:3]; w=p.W[:,ix('lowerarm_r')]+p.W[:,ix('hand_r')]>.5; u=np.unique([i for a in p.faces('body') for i in a]); u=u[w[u]]; skin=girth(loc(p.V[u]),s.ts,75,.40,.014); s.skin=g(skin,2.2,3.5)
        hand=g(girth(loc(gv),s.ts,72,.26,.008),1.2,2.); t=(s.L-s.ts)[:,None]; an=np.linspace(0,2*np.pi,48,endpoint=False)[None]; s.an=an[0]
        k=sm(.004,.040,t); wide=.0052+.0030*sm(.03,CUFF,t); r=s.skin+wide; r=r*k+(hand+.0012)*(1-k)
        # a few folds where the hand bends, and two long soft dents: cloth and thin leather, no pipe
        r=r-.0024*np.exp(-((t-.034-.007*np.sin(an+.5))/.0055)**2)*(.55+.45*np.sin(an+2.4))-.0021*np.exp(-((t-.056+.009*np.sin(an-.6))/.0060)**2)*(.5+.5*np.sin(an+.4))+.0010*np.exp(-((t-.045)/.008)**2)-.0016*sm(.05,.11,t)*(np.exp(-((np.arctan2(np.sin(an-.9),np.cos(an-.9)))/.30)**2)+np.exp(-((np.arctan2(np.sin(an+2.1),np.cos(an+2.1)))/.34)**2))
        r=r+.0007*np.exp(-((t-CUFF+.006)/.0045)**2)     # the sewn edge
        s.r=r; s.hand=hand
    def mesh(s):
        r,ts=s.r,s.ts; inner=r-.0016; G=np.concatenate([r,r[-1:]-.0006,inner[-1:],inner[::-1][1:6]]); T=np.concatenate([ts,ts[-1:]-.0008,ts[-1:]-.0004,ts[::-1][1:6]]); P=np.stack([np.cos(s.an)[None]*G,np.repeat(T[:,None],48,1),np.sin(s.an)[None]*G],2); s.n=(len(ts),len(G)); return P.reshape(-1,3),grid(P,True,True)[1]
    def tuck(s,V,A,w):
        """the sleeve goes into the cuff: inside it lies on the arm, and just before the edge it stands out a little over the cuff. V in the pose, A = the forearm's frame, w = how much a point belongs to this arm"""
        q=(V-A[:3,3])@A[:3,:3]; r=np.hypot(q[:,0],q[:,2]); t=s.L-q[:,1]; lim=read(s.r,s.ts,q)-.0034; k=sm(CUFF+.004,CUFF-.016,t); over=np.maximum(r-lim,0)*k; rr=np.maximum(r-over,.5*r); low=read(s.skin,s.ts,q)+.0012; rr=np.where(k>0,np.maximum(rr,np.minimum(low,lim)),rr)
        near=np.exp(-((t-CUFF-.010)/.011)**2); want=read(s.r,s.ts,np.stack([q[:,0],np.full(len(q),s.ts[-1]),q[:,2]],1))+.0026; rr=np.where(near>.02,rr+np.maximum(want-rr,0)*near,rr)
        f=(1+(rr/np.maximum(r,1e-6)-1)*w)[:,None]; q=q*np.concatenate([f,np.ones_like(f),f],1); return q@A[:3,:3].T+A[:3,3]
def flat(p):
    """an empty glove that lies on its palm, the fingers to +x: nobody is inside, so the fingers are flat and thin, and the cuff is two layers of cloth that lie on each other"""
    from scipy.spatial import cKDTree
    H=Hand(p,'_r'); on,d=pad(H); fw=H.W[:,[i for i,n in enumerate(H.names) if not n.startswith('hand')]].sum(1); V=H.pose(((-6,2,1),(-6,3,2),(-6,4,2),(-6,5,3)),-7.0,(-12,-20,4,2)); V=smooth(V,H.F,3,.5); N=normals(V,H.F); V=V+N*.0027; A1=around_(H.F,len(V))
    # the fingers of an empty glove have no joints
    for _ in range(8): V=V+(A1@V-V)*.5*fw[:,None]; V=V+normals(V,H.F)*(.00042*fw)[:,None]
    q=(V-H.o)@np.stack([H.y,-H.palm,-H.x],1); keep=q[:,0]>-.045; F=H.F[np.all(keep[H.F],1)]; A=around_(H.F,len(q))
    nb=cKDTree(q[keep][:,[0,2]]).query_ball_point(q[:,[0,2]],.011); yk=q[keep][:,1]; low=np.array([yk[i].min() if len(i) else 0. for i in nb])
    for _ in range(10): low=.5*low+.5*(A@low)
    q[:,0]+=.22*np.maximum(q[:,0]-.082,0); mz=q[keep&(np.abs(q[:,0]+.03)<.012),2].mean(); q[:,2]=mz+(q[:,2]-mz)*(1+.46*(1-sm(-.030,.066,q[:,0]))) # a wrist as wide as the hand
    h=(q[:,1]-low)*np.interp(q[:,0],[-.05,.02,.08,.16],[.34,.40,.46,.50]); h=np.maximum(h-h[keep].min(),.0004); top_=np.interp(q[:,0],[.06,.10],[.030,.0125]); h=top_*(1-np.exp(-h/top_*1.15))   # flat on top
    wave=.0016*np.sin(q[:,0]*120+q[:,2]*30)*sm(.002,.008,h)+.0011*np.sin(q[:,0]*210-q[:,2]*55+1.)*sm(.002,.008,h)+.0022*on; q[:,1]=h+wave*(1-.7*on)+.0010*on
    for _ in range(4): q[:,1]=.5*q[:,1]+.5*(A@q[:,1])
    q[:,1]+=np.clip(.040-q[:,2],0,.10)*.26*sm(-.035,.045,q[:,0]) # the thumb lies under it and lifts this side a little
    e=q[keep]; e=e[e[:,0]<-.03]; cy,cz=(e[:,1].min()+e[:,1].max())/2,(e[:,2].min()+e[:,2].max())/2; ry,rz=np.ptp(e[:,1])/2+.0008,np.ptp(e[:,2])/2+.0010; an=np.linspace(0,2*np.pi,44,endpoint=False); rows=[]
    for k in np.linspace(0,1,22): rr=(rz+.0010)*(1.01+.34*k**.9); hy=(ry+.0006)*(1+.15*np.sin(np.pi*min(1,k+.05)))*(1-.15*k); rows.append(np.stack([np.full(44,-.036-.125*k)+.004*np.sin(an)*k,np.sign(np.sin(an))*np.abs(np.sin(an))**.75*hy*(1+.16*np.sin(k*8.5+.6)*np.cos(an)+.10*np.sin(k*15+2*an))+hy+.0008+(cy-ry)*(1-k),np.cos(an)*rr+cz],1))
    inn=[r.mean(0)+(r-r.mean(0))*[1,.80,.975] for r in rows[::-1][:10]]; Vc,Fc=grid(np.array([rows[0].mean(0)+(rows[0]-rows[0].mean(0))*[1,.70,.80]]+rows+inn),True,False); n=len(q); V,F=join((q,F),(Vc,Fc)); c=np.ones(len(V)); c[:n]=1-.10*on*sm(.004,.0,d); S=np.full((len(V),8),.06); S[:,5]=V[:,0]+.152; S[:,2]=np.where(V[:,0]<-.02,V[:,0]+.045,.06); S[:n,3]=np.where(np.abs(d)<.02,d,.06); u=np.unique(F); new=-np.ones(len(V),int); new[u]=np.arange(len(u)); V,F,c,S=V[u],new[F],c[u],S[u]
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
