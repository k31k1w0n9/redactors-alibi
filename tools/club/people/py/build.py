"""puts all clothes of the fencer into one file for Godot (tools/club/people/people_in.gd). build.py <out.bin>"""
import sys,struct; from gear import *; from mathutils.bvhtree import BVHTree; from mathutils import Vector
SHAPES=('guard','lunge','stand'); ix=BODY.index
def four(W):
    """at most four bones for each point"""
    o=np.argsort(-W,1)[:,:4]; w=np.take_along_axis(W,o,1); w/=w.sum(1,keepdims=True); full=np.zeros_like(W); np.put_along_axis(full,o,w,1); return o,w,full
def mats(P,R): return np.stack([P[b]@np.linalg.inv(R[b]) for b in BODY])
def back(V,N,W,P,R):
    """from a pose back to the quiet pose, so that bending it again gives exactly V"""
    A=np.einsum('vb,bij->vij',W,mats(P,R)); M=np.linalg.inv(A[:,:3,:3]); return np.einsum('vij,vj->vi',M,V-A[:,:3,3]),norm3(np.einsum('vij,vj->vi',M,N))
from light import *
from drape import neat,outside,around,untangle; import folds,hair as HR
from bodymap import *
import shoes as SH, glove as GL
def shade(pieces,rays=28,far=.35,seed=1):
    """how much light from around reaches each point. pieces: list of (V,F,N)"""
    V=np.concatenate([a[0] for a in pieces]); n=0; F=[]
    for a in pieces: F.append(a[1]+n); n+=len(a[0])
    T=BVHTree.FromPolygons(V.tolist(),np.concatenate(F).tolist()); r=np.random.default_rng(seed); D=norm3(r.normal(size=(rays,3))); out=[]
    for V,F,N in pieces:
        o=np.zeros(len(V))
        for i,(v,n) in enumerate(zip(V,N)):
            d=norm3(D+n*1.02); p=Vector(v+n*.0025); c=0.
            for q in d:
                h=T.ray_cast(p,q.tolist(),far)
                if h[3] is not None: c+=1-(h[3]/far)**.7
            o[i]=1-c/rays
        out.append(o)
    return out
class Out:
    def __init__(s,path): s.f=open(path,'wb'); s.sum={}
    def put(s,name,V,F,N=None,W=None,seam=None,ao=None,uv=None,col=None,shapes=None,light=None,arm=None):
        if light is not None and seam is None: seam=np.full((len(V),8),.06)
        n=len(V); N=normals(V,F) if N is None else N; f=np.float32; nb=0 if W is None else 1; ns=0 if shapes is None else len(shapes); s.f.write(name.encode().ljust(24,b'\0')+struct.pack('<5I',n,len(F),nb,ns,0 if seam is None else 1 if light is None else 2))
        for a,k in ((V,3),(N,3)): s.f.write(a.astype(f).tobytes())
        c=np.ones((n,4)); 
        if col is not None: c[:,:3]=col
        if ao is not None: c[:,3]=ao
        s.f.write(c.astype(f).tobytes()); s.f.write((np.zeros((n,2)) if uv is None else uv).astype(f).tobytes())
        if seam is not None: s.f.write(np.where(seam>.15,seam,np.clip(seam,-.06,.06)).astype(f).tobytes())     # more than .15 is no seam but a number for the shader
        if light is not None: o7=np.zeros((n,2),f); o7[:,0]=arm if arm is not None else 0 if W is None else sm(.15,.75,sum(W[:,ix(b)] for b in ('upperarm_r','lowerarm_r','hand_r'))); s.f.write(np.concatenate([light,o7],1).astype(f).tobytes()) # the 7th number: how much this point goes with the sword arm
        if W is not None: o,w,_=four(W); s.f.write(o.astype(np.int32).tobytes()); s.f.write(w.astype(f).tobytes())
        s.f.write(F.astype(np.int32).tobytes())
        for k,(v,m) in (shapes or {}).items(): s.f.write(k.encode().ljust(16,b'\0')); s.f.write(v.astype(f).tobytes()); s.f.write(m.astype(f).tobytes())
        s.sum[name]=(n,len(F))
def thick(F,n,deep=.0035):
    """a cut edge gets a small width. gives new faces, and for each new point the old one it belongs to"""
    E=np.concatenate([F[:,[0,1]],F[:,[1,2]],F[:,[2,0]]]); k=np.sort(E,1); u,i,c=np.unique(k,axis=0,return_index=True,return_counts=True); B=E[i[c==1]]; o=np.unique(B); new={int(a):n+j for j,a in enumerate(o)}
    more=[]; 
    for a,b in B: a,b=int(a),int(b); more+=[(b,a,new[a]),(b,new[a],new[b])]
    return np.concatenate([F,np.array(more)]),o
def somebody(V,F):
    """behind the wire: only a soft shape of a face, the same for everybody. No eyes, no colour of anyone"""
    N=normals(V,F); z=-N[:,2]; x,y,zz=V.T; f=V[z>.8]; top=y.max(); low=V[(zz<np.percentile(zz,12))][:,1]; e=np.percentile(low,72); wide=.031
    c=.10+.55*sm(.25,1.,z)*sm(.085,.040,np.abs(x)); eye=np.exp(-((np.abs(x)-wide)/.020)**2-((y-e+.002)/.012)**2); c=c*(1-.80*eye); c=c+.60*np.exp(-(x/.0095)**2)*sm(e+.012,e-.004,y)*sm(e-.056,e-.044,y)+.38*np.exp(-((y-e-.020)/.0085)**2)*sm(.062,.040,np.abs(x))+.22*np.exp(-((np.abs(x)-.040)/.016)**2-((y-e+.030)/.014)**2); c=c*(1-.45*np.exp(-(x/.026)**2-((y-e+.068)/.007)**2))
    import masks as MK; t=np.linspace(-np.pi,np.pi,241); R=MK.rim(t); f=MK.window(t); wx=R[:,0]*f; wy=(R[:,1]-MK.MID)*f; a=np.arctan2(wy,wx); o=np.argsort(a); far=np.interp(np.arctan2(y-MK.MID,x),a[o],np.hypot(wx,wy)[o],period=2*np.pi); u=np.hypot(x,y-MK.MID)/far
    c=c*sm(.98,.45,u)*1.05; return c[:,None]*np.ones(3) # a soft patch without an edge
def calm_light(V,F,a,rounds=26):
    """the light on smooth cloth has no spots"""
    A=around(F,len(V))
    for _ in range(rounds): a=.5*a+.5*(A@a)
    return a
class Stick:
    """something flat that lies on a piece of cloth and goes with it"""
    def __init__(s,V,F,N,Q,out):
        T=BVHTree.FromPolygons(V.tolist(),F.tolist()); s.i=[];s.b=[]; Q=np.asarray(Q,float)
        for q in Q:
            p,n,f,d=T.find_nearest(Vector(q)); a,b,c=V[F[f]]; p=np.array(p); m=np.linalg.lstsq(np.stack([a,b,c],1),p,rcond=None)[0] if False else bary(p,a,b,c); s.i.append(F[f]); s.b.append(m)
        s.i=np.array(s.i); s.b=np.array(s.b); s.out=np.broadcast_to(out,len(Q))[:,None]
    def mix(s,A): return np.einsum('ij,ijk->ik',s.b,A[s.i])
    def at(s,V,N): n=norm3(s.mix(N)); return s.mix(V)+n*s.out,n
def bary(p,a,b,c):
    v0,v1,v2=b-a,c-a,p-a; d00,d01,d11,d20,d21=v0@v0,v0@v1,v1@v1,v2@v0,v2@v1; k=d00*d11-d01*d01; v=(d11*d20-d01*d21)/k; w=(d00*d21-d01*d20)/k; return np.array([1-v-w,v,w])
def tau(V,F,rounds):
    """takes out small dents without making the shape smaller"""
    A=around(F,len(V)); k=1.-border(F,len(V))[:,None]
    for _ in range(rounds):
        for a in (.5,-.53): V=V+(A@V-V)*a*k
    return V
FRONT_OF={}
def keep_folds(V,F,rounds):
    """takes out the smallest ripples and keeps the folds that you can see from a few steps away. rounds: one number for each point"""
    A=around(F,len(V)); k=1.-border(F,len(V)); n=int(np.max(rounds))
    for r in range(n):
        w=(k*np.clip(rounds-r,0,1))[:,None]
        for a in (.5,-.53): V=V+(A@V-V)*a*w
    return V
def no_warts(V,F,rounds=14):
    """one point that stands out of smooth cloth is no fold: it goes back"""
    A=around(F,len(V)); k=1.-border(F,len(V)); s=np.linalg.norm(A@V-V,axis=1); m=s.copy()
    for _ in range(8): m=.4*m+.6*(A@m)
    w=sm(1.9,3.2,s/np.maximum(m,1e-6))*sm(.0003,.0006,s)*k
    for _ in range(4): w=np.maximum(w,(A@w)*1.5)
    w=np.clip(w,0,1)[:,None]
    for _ in range(rounds): V=V+(A@V-V)*.6*w
    return V,int((w>.5).sum())
DRAWN=dict(hale=.55,sterling=.55)       # how high the folds that are drawn by hand are now: the cloth makes its own, these only help the eye
def finish(pose,s,Sb,Fb,Sj,Fj):
    """the thin cloth from Blender, with clean hems. Nothing gets thicker here: the cloth stays where it fell"""
    raw=np.load(f'/tmp/raw_{WHO}_{pose}.npz'); V,F,X=s.breeches; V2,F2,X2=s.jacket; low=Sb@X[1][:,0]; iw=Sj@X2[1][:,0]; arm=sum(X2[0][:,ix(k+q)] for k in ('upperarm','lowerarm','hand') for q in ('_r','_l')); armF=Sj@arm; Q=poses()[pose]; st=WHO=='sterling'; rb,rj=Sb@V,Sj@V2; yj=Sj@X2[3][:,0]; folds.REST.update(FRONT_OF)
    b=keep_folds(raw['bf'],Fb,np.full(len(rb),9.)); b=neat(b,Fb,low,.018,3)
    front=np.cos(np.arctan2(rj[:,0]/.135,-(rj[:,2]+.02)/.10)); name=sm(1.17,1.22,yj)*sm(.20,.14,np.abs(rj[:,0]))*sm(.1,-.3,front)     # behind the name the cloth is calm
    j=keep_folds(raw['jf'],Fj,np.where(armF>.5,8.,np.maximum(30.+30.*name,(50.*sm(-.1,.3,front) if st else 0.)))); edge=rim_far(rj,Fj); j=even(j,Fj,16)
    if not st: j,n=no_warts(j,Fj); print(pose,'points that stood out',n,flush=True)
    if not st: j=folds.fuller(j,Fj,Q,armF,{'guard':.25,'lunge':.20,'stand':.25}[pose],out_=.0,side=1.)
    if st: # a woman wears a hard chest protector: the front is one calm line down to the point
        j=folds.fuller(j,Fj,Q,armF,{'guard':.80,'lunge':.60,'stand':.80}[pose],out_=.0010,side=.85); armB=np.zeros(len(b)); ln=(folds.front_line(b,Q,armB,-.12)+.004,folds.front_line(j,Q,armF,.58)-.002); print(pose,'front line',np.round(ln,4),flush=True); b=folds.board(b,Q,armB,ln,.0045,(.105,.045)); j=folds.calm(folds.board(j,Q,armF,ln),Fj,Q,armF,6); b=folds.under(b,rb,j,Fj,rj,edge)
    d=DRAWN[WHO]; b,_=untangle(b,Fb); b=b+(folds.draw(b,Fb,Q,folds.breeches(pose))-b)*d; bn=normals(b,Fb); A=around(Fj,len(j)); gap=.0026+.0022*sm(.030,.006,edge)
    j=outside(j,rj,b,bn,rb,gap,A,4); j=even(j,Fj,12); j=j+(folds.draw(j,Fj,Q,folds.jacket(pose,WHO),sm(.006,.030,edge))-j)*d; j=outside(j,rj,b,bn,rb,gap*.8,A,2)
    hold=np.exp(-(np.linalg.norm(rj-rj[np.argmin(np.where(armF<.4,rj[:,1],9.))],axis=1)/.026)**2)*.97; j=hemline(j,Fj,edge,24,hold)      # the point of the V stays a point
    j=hemline(folds.lie(j,rj,np.where(armF>.4,1.,edge),b,bn,rb,.0045),Fj,edge,20,hold); j,bad=untangle(j,Fj); print(pose,'turned over',bad,flush=True); j=hemline(j,Fj,edge,40,hold)
    j=outside(j,rj,b,bn,rb,.0026+.0040*sm(.034,.004,edge)*sm(.88,.985,yj),A,3); return b,collar_line(j,Fj,rj,edge,armF)
def collar_line(j,F,rest,edge,armF):
    """the top of the collar is one even line around the neck, without waves"""
    top=(rest[:,1]>rest[:,1].max()-.085)&(armF<.3); rim=top&(edge<.0015); 
    if rim.sum()<20: print('no collar edge found',rim.sum(),flush=True); return j
    R_=rest[rim]; J=j[rim]; c=R_.mean(0); an=lambda P:np.arctan2(P[:,0]-c[0],-(P[:,2]-c[2])); B=lambda a:np.stack([1+0*a]+[f(k*a) for k in (1,2,3) for f in (np.cos,np.sin)],1); K=np.linalg.lstsq(B(an(R_)),J,rcond=None)[0]; off=B(an(R_))@K-J
    from scipy.spatial import cKDTree; d,i=cKDTree(R_).query(rest,k=6); w=1/(d+.002); w/=w.sum(1,keepdims=True); f=sm(.045,.004,edge)*top; mid=(J+off).mean(0); away=j-mid; away[:,1]=0; away=away/(np.linalg.norm(away,axis=1,keepdims=True)+1e-9); move=(off[i]*w[...,None]).sum(1)*(sm(.040,.0,edge)*top)[:,None]+away*(f*.0065)[:,None]+np.array([0,.0030,0])*f[:,None]; print('collar line moved mm, most',round(1000*np.linalg.norm(off,axis=1).max(),1),flush=True); return j+move
def edge_way(v,F,rest,rounds=16):
    """normals. Near a cut edge they turn evenly: where the cloth folds over itself for a moment there is no dark spot"""
    N=normals(v,F); A=around(F,len(v)); w=sm(.026,.010,rim_far(rest,F))[:,None]; M=N.copy()
    for _ in range(rounds): M=norm3(.3*M+.7*(A@M))
    return norm3(N*(1-w)+M*w)
def hemline(V,F,edge,rounds=22,hold=0.):
    """the cut edges run in one even line, and the cloth beside them follows"""
    E=np.concatenate([F[:,[0,1]],F[:,[1,2]],F[:,[2,0]]]); k=np.sort(E,1); u,c=np.unique(k,axis=0,return_counts=True); B=u[c==1]; n=len(V); from scipy.sparse import csr_matrix; B=np.concatenate([B,B[:,::-1]]); cnt=np.bincount(B[:,0],minlength=n); L=csr_matrix((1/np.maximum(cnt,1)[B[:,0]],(B[:,0],B[:,1])),shape=(n,n)); on=((cnt==2)*(1.-hold))[:,None]; V0=V.copy()
    for _ in range(rounds):
        for a in (.5,-.52): V=V+(L@V-V)*a*on
    D=(V-V0); A=around(F,n); d=D.copy(); near=((edge<.028)&(cnt==0))[:,None]*1.
    for _ in range(14): d=d*(1-near)+(A@d)*near
    V=V0+d; w=sm(.026,.008,edge)[:,None]*(cnt==0)[:,None]
    for _ in range(4): V=V+(A@V-V)*.45*w
    return V
def calm_rim(N,F,e,rounds=16):
    """the way in which a cut edge is thick: even along the edge, so that its inner line has no teeth"""
    from scipy.sparse import csr_matrix; E=np.concatenate([F[:,[0,1]],F[:,[1,2]],F[:,[2,0]]]); k=np.sort(E,1); u,c=np.unique(k,axis=0,return_counts=True); B=u[c==1]; n=len(N); B=np.concatenate([B,B[:,::-1]]); q=np.maximum(np.bincount(B[:,0],minlength=n),1); L=csr_matrix((1/q[B[:,0]],(B[:,0],B[:,1])),shape=(n,n)); M=N.copy()
    for _ in range(rounds): M=np.where((np.bincount(B[:,0],minlength=n)>0)[:,None],.4*M+.6*(L@M),M)
    return norm3(M[e])
def rim_far(V,F):
    """how far every point is from the nearest open edge"""
    from scipy.spatial import cKDTree
    E=np.concatenate([F[:,[0,1]],F[:,[1,2]],F[:,[2,0]]]); k=np.sort(E,1); u,c=np.unique(k,axis=0,return_counts=True); B=u[c==1]; t=np.linspace(0,1,6)[:,None,None]; P=(V[B[:,0]]*(1-t)+V[B[:,1]]*t).reshape(-1,3); return np.minimum(cKDTree(P).query(V)[0],.06)
def at(P,b,V): M=P[b]; return V@M[:3,:3].T+M[:3,3]
def soft_head(p):
    """only the soft shape of a head: no eyes, no lips, nobody"""
    from scipy.ndimage import gaussian_filter
    h=p.J['head']; f=[g for g in p.faces('body') if all(p.V[i,1]>h[1]-.13 for i in g)]; T=BVHTree.FromPolygons((p.V-h).tolist(),[list(map(int,g)) for g in f]); c=np.array([0,.030,-.010]); a=np.linspace(-1.75,1.75,57); e=np.linspace(-1.05,1.45,45); d=np.stack([np.sin(a)*np.cos(e)[:,None],np.broadcast_to(np.sin(e)[:,None],(45,57)),-np.cos(a)*np.cos(e)[:,None]],-1)
    r=np.array([[.30-(T.ray_cast(Vector(c+x*.30),Vector(-x),.30)[3] or .20) for x in y] for y in d],float); r=gaussian_filter(np.minimum(r,.150),(3.2,3.6)); return grid(c+d*(r+.004)[...,None],False,True)
def make_masks(p,big,Q):
    """the bib lies on the jacket of the guard. Behind the wire there is only a dark, soft shape: nobody can say who it is"""
    M=Q['guard']['head']; J=big['jacket']; jv=(J['pose']['guard'][0]-M[:3,3])@M[:3,:3]; V,F=soft_head(p)

    return {k:Mask(k,(jv,J['F']),(V,F),MASK[WHO] if k=='own' or WHO=='hale' else MASK['member']) for k in ('club','own')}
def one_pose(a):
    k,want,block=a; return [(bake_open if thin else bake)(V,N,block,n=n) for V,N,n,thin in want]
def main(path):
    import look,multiprocessing as mp; look.clear(); p=Person(**FENCER); s=Suit(p); R=s.R; FRONT_OF.update({k:np.linalg.inv(R[k][:3,:3])@np.array([0,0,-1.]) for k in ('pelvis','spine_03')}); Q=poses(); o=Out(path); arm=[ix(b+'_r') for b in ('upperarm','lowerarm','hand')]; big={}; ny=lambda y:float(new_y(p,y))
    Sm={n:loop(getattr(s,n)[1],len(getattr(s,n)[0])) for n in ('breeches','jacket','socks')}; D={k:dict(zip(('breeches','jacket'),finish(k,s,*Sm['breeches'],*Sm['jacket']))) for k in SHAPES}
    for name in ('breeches','jacket'):
        V,F,X=getattr(s,name); S,F1=Sm[name]; V=S@V; W=four(S@X[0])[2]; F2,edge=thick(F1,len(V)); big[name]=dict(V=V,F=F1,F2=F2,edge=edge,W=W,X=[S@x for x in X],S=S,n=S.shape[1],pose={k:(D[k][name],edge_way(D[k][name],F1,V) if name=='jacket' else normals(D[k][name],F1)) for k in SHAPES})
    S,F=Sm['socks']; V,_,X=s.socks; V=V.copy(); nk=normals(V,s.socks[1])
    for q,sg in (('_r',1),('_l',-1)): # a few small, soft folds where the sock bends at the ankle
        c_=V-p.J['foot'+q]; on=V[:,0]*sg>0; an=np.arctan2(c_[:,2],c_[:,0]); V+=nk*(on*sm(.010,.026,c_[:,1])*sm(.095,.050,c_[:,1])*.0013*np.sin(c_[:,1]/.0145*2*np.pi+1.3*np.sin(an+.6)+.8*np.sin(2*an)))[:,None]
    socks=(S@V,F,four(S@X[0])[2],S@X[1])
    # the bare parts, the glove
    h=p.J['head']; f=[f for f in p.faces('body') if all((1.40<old_y(p,p.V[i,1])<1.595) and abs(p.V[i,0])<.062+.09*max(0,old_y(p,p.V[i,1])-1.47) and (p.V[i,2]-h[2]>-.055 or p.V[i,1]<h[1]-.05) for i in f)]; nV,nF,nW=subdiv(p.V,f,p.W,1); bare={'neck':(nV,nF,four(nW)[2])}
    H=Hand(p,'_l'); V=H.pose(LOOSE,3,(6,0,8,6)); W=np.zeros((len(V),len(BODY))); W[:,ix('lowerarm_l')]=H.W[:,-1]; W[:,ix('hand_l')]=1-H.W[:,-1]; bare['hand_l']=(V,H.F,four(W)[2])
    _,gv,gf,gw,glove_seams,glove_col=GL.leather(p,'_r',GRIP,0,THUMB,'old'); bare['glove_r']=(gv,gf,four(gw)[2])
    if WHO=='sterling': _,gv2,_,_,own_seams,own_col=GL.leather(p,'_r',GRIP,0,THUMB,'own') # the same body wears two gloves: the other member an old one, she her own
    # the long cuff of the glove goes over the sleeve, and the sleeve goes into the cuff
    f=R['lowerarm_r']; C=GL.Cuff(p,R,gv); cv,cf=C.mesh(); P0=cv@f[:3,:3].T+f[:3,3]; cn_,cm_=C.n; hs=sm(.030,.006,(C.L-cv[:,1]))[:,None]; from scipy.spatial import cKDTree as KD
    W=np.zeros((len(P0),len(BODY))); W[:,ix('lowerarm_r')]=1; WG=np.stack([bare['glove_r'][2][i].mean(0) for i in KD(gv).query(P0,10)[1]]); W=four(W*(1-hs)+WG*hs)[2]; cuffs={k:P0 for k in SHAPES}
    for k in SHAPES:
        J=big['jacket']; A=Q[k]['lowerarm_r']; w=sm(.25,.60,J['W'][:,ix('lowerarm_r')]+J['W'][:,ix('hand_r')]); v,n=J['pose'][k]; v2=C.tuck(v,A,w); J['pose'][k]=(v2,edge_way(v2,J['F'],J['V'])); q=(v2[w>.9]-A[:3,3])@A[:3,:3]; t=C.L-q[:,1]; r=np.hypot(q[:,0],q[:,2]); d=(GL.read(C.r,C.ts,q)-r)*1000; z=(t<GL.CUFF-.018)&(t>.05); o_=(t>GL.CUFF+.006)&(t<GL.CUFF+.016); print('cuff',k,'mm over the sleeve inside: least %.1f middle %.1f; the sleeve beside it stands out %.1f mm'%(d[z].min(),np.median(d[z]),-np.median(d[o_])),flush=True)
    S=np.full((len(P0),8),.06); y=C.L-cv[:,1]; S[:,5]=np.where(np.arange(len(P0))<cn_*48,GL.CUFF-y-.006,.06); S[:,6]=np.where(np.arange(len(P0))<cn_*48,GL.CUFF-y-.0095,.06); S[:,2]=np.where(np.arange(len(P0))<cn_*48,y-.004,.06); an_=np.arctan2(cv[:,2],cv[:,0]); way=lambda a:np.arctan2(np.sin(an_-a),np.cos(an_-a))*np.hypot(cv[:,0],cv[:,2]); side=lambda d:np.arctan2(*(f[:3,:3].T@d)[[2,0]]); H_=Hand(p,'_r'); slit=side(H_.palm*.80-H_.x*.60); S[:cn_*48,0]=np.clip(way(slit),-.06,.06)[:cn_*48]; S[:cn_*48,7]=.06   # the long seam under the arm, where the cord goes in
    if WHO=='sterling': S[:cn_*48,1]=np.clip(way(slit)*np.sign(np.sin(side(-H_.x)-slit))-.018,-.06,.06)[:cn_*48]; S[:cn_*48,3]=np.clip(way(side(H_.x*.95-H_.palm*.30)),-.06,.06)[:cn_*48]   # hers has a sewn strip beside the opening, and a seam on the thumb's side
    cuff_col=GL.stain(.03+.34*sm(.50,.80,.6*GL.spots(P0,.036)+.4*GL.spots(P0,.019))+.44*sm(GL.CUFF-.018,GL.CUFF-.002,y)+.28*sm(.040,.012,y)) if WHO=='hale' else np.ones((len(P0),3)) # Hale's old cuff: cleaner than the hand, but not its edge
    cuff_seams=S; bare['cuff_r']=(P0,cf,W)
    masks=make_masks(p,big,Q); head=[(V,F) for n,(V,F) in masks['own' if WHO=='sterling' else 'club'].parts if n in ('wire','bib','lining')]; fl=p.J['foot_r'][1]; sk={q:np.concatenate([(move(socks[0],socks[2],R,Q[k])[socks[0][:,0]*sg>0]-Q[k]['foot'+q][:3,3])@Q[k]['foot'+q][:3,:3] for k in SHAPES]) for q,sg in (('_r',1),('_l',-1))}; shoes={(k,q):SH.shoe(kind,fl,sg,sk[q]) for k,kind in ((('shoe','club'),) if WHO=='hale' else (('shoe','low'),('high','high'))) for q,sg in (('_r',1),('_l',-1))}
    jobs=[]; names=['breeches','jacket','socks']+list(bare)
    for k in SHAPES:
        P=Q[k]; L=[big[n]['pose'][k][0] for n in ('breeches','jacket')]+[move(socks[0],socks[2],R,P)]+[move(cuffs[k] if n_=='cuff_r' else v,w,R,P) for n_,(v,f,w) in bare.items()]; Fs=[big['breeches']['F'],big['jacket']['F'],socks[1]]+[f for v,f,w in bare.values()]; block=list(zip(L,Fs))+[(at(P,'head',v),f) for v,f in head]+[(at(P,'foot'+q,v),f) for (k,q) in shoes if k=='shoe' for v,f in (shoes[k,q]['upper'][:2],shoes[k,q]['sole'][:2])]
        want=[]
        for n,v,f in zip(names,L,Fs): c=big[n]['n'] if n in big else len(s.socks[0]) if n=='socks' else len(v); want.append((v[:c],normals(v,f)[:c],72 if n in big else 40,n=='cuff_r'))
        jobs.append((k,want,block))
    with mp.get_context('fork').Pool(3) as pool: got=pool.map(one_pose,jobs)
    def contact(k):
        """the thin dark line where the edge of the jacket lies on the breeches"""
        J=big['jacket']; E=np.unique(np.concatenate([J['F'][:,[0,1]],J['F'][:,[1,2]],J['F'][:,[2,0]]]),axis=0); r=np.nonzero(border(J['F'],len(J['V']))&(np.abs(J['V'][:,1]-ny(.92))<.16)&(J['W'][:,arm].sum(1)<.3))[0]; from scipy.spatial import cKDTree
        d=cKDTree(J['pose'][k][0][r]).query(big['breeches']['pose'][k][0])[0]; return 1-(.42*np.exp(-(d/.010)**2)+.14*np.exp(-(d/.030)**2))[:,None]
    hemshade=[contact(k) if WHO=='sterling' else 1. for k in SHAPES]
    Ac=around(bare['cuff_r'][1],len(bare['cuff_r'][0])); ic=names.index('cuff_r')
    for a in range(3): # the light on the cuff is as calm as on the sleeve
        g_=got[a][ic]
        for _ in range(9): g_=.45*g_+.55*(Ac@g_)
        got[a][ic]=g_
    def even_hem(g):
        """no single dark spot at the lower edge of the jacket: a point is never much darker than the points around it"""
        J=big['jacket']; Aj=around(J['F'],len(J['V'])); on=(rim_far(J['V'],J['F'])<.020)[:,None]*1. if np.ndim(g)>1 else (rim_far(J['V'],J['F'])<.020)*1.; low=g
        for _ in range(26): low=.35*low+.65*(Aj@low)
        g=g*(1-on)+np.maximum(g,low)*on
        for _ in range(5): g=g*(1-on)+(.4*g+.6*(Aj@g))*on
        return g
    def soft_crook(g):
        """inside a bent arm the shadow is soft and wide, never a dark stain"""
        J=big['jacket']; Aj=around(J['F'],len(J['V'])); on=(sm(.4,.8,sum(J['W'][:,ix(k+q)] for k in ('upperarm','lowerarm') for q in ('_r','_l')))*.72)[:,None]; low=g
        for _ in range(60): low=.3*low+.7*(Aj@low)
        dark=sm(.0,.10,low[:,:1]-g[:,:1]); g=g+(low-g)*on*dark
        for _ in range(4): g=g*(1-on)+(.4*g+.6*(Aj@g))*on
        return g
    lamp={n:pack([((lambda g:soft_crook(even_hem(g))) if n=='jacket' else (lambda g:g))((big[n]['S'] if n in big else Sm['socks'][0] if n=='socks' else 1)@got[a][i]*(hemshade[a] if n=='breeches' else 1.)) if n in big or n=='socks' else got[a][i] for a in range(3)]) for i,n in enumerate(names)}
    for i,name in enumerate(('breeches','jacket')):
        g=big[name]; V,F,W=g['V'],g['F'],g['W']; x,_,z=V.T; y=g['X'][3][:,0]; e=g['edge']; N0=normals(V,F); front=np.cos(np.arctan2(x/.135,-(z+.02)/.10)); S=np.full((len(V),8),.06); isarm=sum(W[:,ix(b+q)] for b in ('upperarm','lowerarm','hand') for q in ('_r','_l'))
        def limb(b):
            r=np.where(x>0,1,0); A=(V-R[b+'_r'][:3,3])@R[b+'_r'][:3,:3]; B=(V-R[b+'_l'][:3,3])@R[b+'_l'][:3,:3]; return np.where(r[:,None]>0,A,B)
        if name=='jacket':
            h=g['X'][1][:,0]; t=isarm<.5; ua=limb('upperarm'); fa=limb('lowerarm'); la=np.where((fa[:,1]>0)[:,None],fa,ua); c=.046+.044*sm(1.05,1.42,y)
            S[:,0]=np.where(t&(front<.1),np.abs(x)-c,.06); sx=abs(p.J['upperarm_r'][0]); q=y-1.37; S[:,2]=np.where((y>1.29)|(isarm>.5),np.abs(x)-(sx-.006+.10*q-.9*q*q),-.06); S[:,4]=np.where((isarm>.5)&(la[:,2]>0),la[:,0],.06); S[:,5]=rim_far(V,F)-.0125; S[:,2]=.06 if WHO=='sterling' else S[:,2]; S[:,7]=np.where(t&(V[:,1]>V[t,1].max()-.085),.030-rim_far(V,F),-.06); ph=np.arctan2(x/.135,-(z+.02)/.10); zip_=np.where(t&(y<1.49)&(np.abs(ph)<1.9),(ph+.07+.95*np.clip((1.475-y)/(1.475-.90),0,1.2)**.9)*.112,.06); S[:,3]=zip_; S[:,6]=np.where(np.abs(zip_)<.05,zip_-.019,.06); S[:,1]=np.where((front>(-.25 if WHO=='sterling' else .05))&(y<1.475)&(y>(1.262 if WHO=='sterling' else 1.285)),np.abs(x)-(.200-.134*sm(1.255,1.49,y)**1.0 if WHO=='sterling' else .158-.092*sm(1.27,1.49,y)**1.3),.06)
        else:
            kn=g['X'][2][:,0]; low=g['X'][1][:,0]; th=limb('thigh'); ca=limb('calf'); l=np.where((ca[:,1]>0)[:,None],ca,th); out=np.where(x>0,1,-1); S[:,0]=np.where((l[:,0]*out>0)&(y<.93),l[:,2]+.010,.06); q=rim_far(V,F); S[:,2]=np.where(y<.75,q-.050,.06); S[:,3]=np.where(y<.75,q-.0455,.06); S[:,4]=np.where(y<.75,q-.004,.06)
        ex=lambda A:np.concatenate([A,A[e]]); m=sm(.15,.75,W[:,arm].sum(1)); sh={}; rim=lambda v,n:np.concatenate([v,v[e]-calm_rim(n,F,e)*(.0040 if WHO=='sterling' else .0030)]); W2=ex(W); V0=rim(V,N0)
        for k in SHAPES:
            v,n=g['pose'][k]; vr,nr=back(rim(v,n),ex(n),W2,Q[k],R); mm=ex(m)[:,None]; sh[k]=((vr-V0)*(1-mm),(nr-ex(N0))*(1-mm)); sh[k+'_arm']=((vr-V0)*mm,(nr-ex(N0))*mm)
        o.put(name,V0,g['F2'],ex(N0),W2,ex(S),None,np.stack([ex(x),ex(V[:,1])],1),None,sh,ex(lamp[name])); g['N0']=N0; g['m']=m
        if name=='jacket' and WHO=='hale': # the same jacket with nobody in it, on one hook: flat, the shoulders fall, the front looks to +z
            v,n=g['pose']['stand']; q=rim(v,n); q=(q-Q['stand']['pelvis'][:3,3])@Q['stand']['pelvis'][:3,:3]@R['pelvis'][:3,:3].T; top=q[:,1].max(); d=top-q[:,1]; q[:,2]-=np.median(q[:,2]); wide=np.abs(q[:,0]); q[:,1]=-d+.045-.42*np.maximum(wide-.055,0)*sm(.03,.12,d)
            q=np.stack([-q[:,0]*(.93-.20*sm(.10,.28,d)),q[:,1],-q[:,2]*(.62-.20*sm(.05,.35,d))],1); Ah=around(g['F2'],len(q))
            for _ in range(2): q=q+(Ah@q-q)*.4*sm(.004,.02,np.r_[rim_far(V,F),rim_far(V,F)[e]])[:,None]
            nq=normals(q,g['F2']); o.put('jacket_hung',q,g['F2'],nq,None,ex(S),shade([(q,g['F2'],nq)],24,.10)[0],np.stack([ex(x),ex(V[:,1])],1)); print('hung jacket cm',np.round(np.ptp(q,0)*100,1),q.min(0).round(2),q.max(0).round(2))
    from scipy.spatial import cKDTree
    def stick(name,on,P,out,F,uv=None,col=None,two=False,straight=False,tight=False):
        """P: points near the cloth in the quiet pose"""
        g=big[on]; t=Stick(g['V'],g['F'],g['N0'],P,out); W=four(t.mix(g['W']))[2]; V0,N0=t.at(g['V'],g['N0']); m=t.mix(g['m'][:,None]); sh={}; N0=normals(V0,F) if two else N0
        def printed(v,Vc,Nc): # letters are sewn on in one straight row: in every pose the row is a flat, even grid, and only its depth follows the cloth
            a=P-P.mean(0); c=v.mean(0); u,_,w=np.linalg.svd(a.T@(v-c)); r=u@np.diag([1,1,np.linalg.det(u@w)])@w; q=c+a@r; d=np.cross(a[1]@r,a[33]@r) if len(P)>33 else r[2]; d=d/np.linalg.norm(d); d=d*np.sign((t.mix(Nc).mean(0)*d).sum()); T=BVHTree.FromPolygons(Vc.tolist(),g['F'].tolist()); got=[]
            for x in q:
                h=T.ray_cast(Vector(x+d*.10),Vector(-d),.25); got.append(np.array(h[0]) if h[0] is not None else x)
            got=np.array(got); dep=((got-q)@d).reshape(17,33); from scipy.ndimage import gaussian_filter; s_=gaussian_filter(dep,1.,mode='nearest'); dep=np.maximum(s_,dep); return q+d*(dep.ravel()+out)[:,None],np.tile(d,(len(q),1))
        if straight: V0=printed(V0,g['V'],g['N0'])[0]
        def across(v): # a strap that is pulled tight goes straight over a hollow
            from scipy.ndimage import gaussian_filter1d,gaussian_filter; A=v.reshape(-1,11,3); T=norm3(np.gradient(gaussian_filter1d(A[:,5],2.,axis=0),axis=0)); Sd=gaussian_filter1d(A[:,-1]-A[:,0],2.,axis=0); nn=norm3(np.cross(T,Sd)); mid=t.mix(g['N0']).reshape(-1,11,3).mean(1) if False else None; nn=nn*SIGN[0]; e=np.array(FLATS); u=(e-e[0])/(e[-1]-e[0]); chord=A[:,:1]+(A[:,-1:]-A[:,:1])*u[None,:,None]; fr=FRONT[0][:,None]; rise=.0016*(1-(2*u-1)**2); up=((chord-A)*nn[:,None]).sum(-1)+rise[None]; up=np.maximum(up,0); up=np.maximum(gaussian_filter(up,(2.2,.6),mode='nearest'),up); up=gaussian_filter(up,(1.2,.4),mode='nearest'); up=np.minimum(up,.030-.024*fr); A=A+nn[:,None]*up[...,None]; B_=gaussian_filter1d(A,3.2,axis=0,mode='nearest'); A=B_*(1-.7*fr[...,None])+gaussian_filter1d(A,1.0,axis=0,mode='nearest')*.7*fr[...,None]; return A.reshape(-1,3)
        if tight: V0=across(V0); N0=normals(V0,F)
        own_light=[]
        def bright(q_,a_): # in front it is as light as the cloth beside it
            l_=big[on]['S']@got[a_][names.index(on)]; T_=cKDTree(g['V']); j=T_.query(P,48)[1]; v_=l_[j]; o_=np.argsort(-v_[:,:,0],1)[:,:20]; m_=np.take_along_axis(v_,o_[...,None],1).mean(1); f_=(.80*FRONT[0]).repeat(11)[:,None]; return q_*(1-f_)+m_*f_
        for k in SHAPES:
            v,n=t.at(*g['pose'][k]); v=printed(v,*g['pose'][k])[0] if straight else across(v) if tight else v; n=normals(v,F) if two else n; own_light.append(bake(v,n,[(big[x]['pose'][k][0],big[x]['F']) for x in ('breeches','jacket')],eps=.004) if tight else None); vr,nr=back(v,n,W,Q[k],R); sh[k]=((vr-V0)*(1-m),(nr-N0)*(1-m)); sh[k+'_arm']=((vr-V0)*m,(nr-N0)*m)
        o.put(name,V0,F,N0,W,None,None,uv,col,sh,pack([bright(q_,a_) for a_,q_ in enumerate(own_light)]) if tight else lamp[on][cKDTree(g['V']).query(P)[1]])
    # one white strap: from under the jacket's back edge, down the middle, between the legs. Two loops hold it
    g=big['breeches']; c=np.array([0,ny(.905),-.012]); v=g['V'][np.abs(g['V'][:,0])<.010]-c; an=np.arctan2(v[:,1],v[:,2]); an=np.where(an>2.4,an-2*np.pi,an); r=np.hypot(v[:,1],v[:,2]); ord_=np.argsort(an); an,r=an[ord_],r[ord_]; ta=np.linspace(1.16,-1.46,86); tr=np.interp(ta,an,r); tr=np.convolve(np.r_[[tr[0]]*3,tr,[tr[-1]]*3],np.ones(7)/7,'valid'); path_=c+np.stack([0*ta,np.sin(ta)*tr,np.cos(ta)*tr],1); L=np.r_[0,np.cumsum(np.linalg.norm(np.diff(path_,axis=0),axis=1))]
    P=[];F=[];O=[];C=[];n=0; FRONT=[0]
    def band(pa,wide,prof):
        nonlocal n
        pa=np.asarray(pa); T=norm3(np.gradient(pa,axis=0)); nn=norm3(pa-c); Sd=norm3(np.cross(T,nn)); wide=np.broadcast_to(wide,len(pa)); A=np.stack([pa+Sd*(wide*a)[:,None] for a,b,d in prof],1); vv,ff=grid(A); P.append(vv);F.append(ff+n);O.append(np.tile([b for a,b,d in prof],len(pa)));C.append(np.tile([d for a,b,d in prof],len(pa))); n+=len(vv)
    flat=[(-.74,.0004,1),(-.60,.0008,.90),(-.545,.0014,.46),(-.485,.0034,.50),(-.42,.0050,1.),(0,.0054,1.05),(.42,.0050,1.),(.485,.0034,.50),(.545,.0014,.46),(.60,.0008,.90),(.74,.0004,1)]; y_=path_[:,1]; w=np.interp(y_,[ny(.900),ny(.950)],[.030,.034])*(1-.55*sm(-1.05,-1.44,ta)); band(path_,w,flat); FRONT[0]=sm(-1.00,-1.40,ta); fr_=FRONT[0].repeat(11); O[-1]=O[-1]*(1-fr_)-.0100*fr_; C[-1]=C[-1]*(1-fr_)+fr_*(1-.30*(1-np.minimum(C[-1],1))) # it goes in under the cloth between the legs, and the front of the jacket holds it there
    P=np.concatenate(P); F=np.concatenate(F); FLATS=[a for a,b,d in flat]; m_=path_-c; T_=norm3(np.gradient(path_,axis=0)); SIGN=[1. if (np.cross(T_,P.reshape(-1,11,3)[:,-1]-P.reshape(-1,11,3)[:,0])*m_).sum()>0 else -1.]; stick('strap','breeches',P,np.concatenate(O),F if (normals(P,F)*np.repeat(m_,11,0)).sum()>0 else F[:,::-1],col=np.concatenate(C)[:,None]*np.ones(3),two=True,tight=True)
    # places for a name and for badges
    def patch(name,on,centre,right,up,wide,high,n,k,out=.0012):
        A,Bb=np.meshgrid(np.linspace(-.5,.5,k),np.linspace(-.5,.5,n),indexing='ij'); P=np.asarray(centre)+Bb.ravel()[:,None]*wide*np.asarray(right)+A.ravel()[:,None]*high*np.asarray(up); g=grid(P.reshape(k,n,3))[1]; nn=np.cross(right,up); f=g if np.dot(np.cross(P[g[0,1]]-P[g[0,0]],P[g[0,2]]-P[g[0,0]]),nn)>0 else g[:,::-1]; stick(name,on,P,out,f,np.stack([Bb.ravel()+.5,.5-A.ravel()],1),straight=name=='patch_name')
    # the American rules of September 2005: capital letters of 8 to 10 cm. The word begins about 9 cm under the collar, and the letters of the country are just as high
    patch('patch_name','jacket',(0,ny(1.277 if WHO=='sterling' else 1.322),.115),(1,0,0),(0,1,0),*((.300,.215) if WHO=='sterling' else (.260,.110)),33,17,.0012)
    f=R['upperarm_l']; patch('patch_arm','jacket',f[:3,3]+f[:3,1]*.130+np.array([-.05,.045,0]),norm(np.array([.06,.05,.99])),-f[:3,1],.056,.062,13,13,.0016)
    if WHO=='sterling': # the other member's old jacket is mended at one elbow
        f=R['lowerarm_l']; dn=norm(f[:3,1]+R['upperarm_l'][:3,1]); n_=norm(np.array([-.35,0,1.])-dn*np.dot(dn,np.array([-.35,0,1.]))); up=-dn; rt=norm(np.cross(up,n_)); patch('patch_elbow','jacket',f[:3,3]+n_*.055-dn*.004,rt,up,.092,.118,17,17,.0014)
    for q,sg in (('_r',1),('_l',-1)): f=R['thigh'+q]; n_=norm(np.array([.02 if sg>0 else -.12,0,-.995])); up=-f[:3,1] if f[1,1]<0 else f[:3,1]; rt=norm(np.cross(up,n_)); patch('patch_thigh'+q,'breeches',f[:3,3]+f[:3,1]*.20+n_*.09,rt,norm(np.cross(n_,rt)),.074,.084,15,15,.0016)
    # what only follows the bones
    V,F,W=s.V,s.F,s.W; V=smooth(V,F,3,.5); o.put('shadow',V-normals(V,F)*.011,F,None,four(W)[2])
    V,F,W,kn=socks; S=np.full((len(V),8),.06); o.put('socks',V,F,None,W,S,None,np.stack([np.arctan2(V[:,2]+.03,np.abs(V[:,0])-.17)*.05,V[:,1]],1),None,None,lamp['socks'])
    for nm in bare:
        V,F,W=bare[nm]; cc=np.concatenate([np.ones(cn_*48),np.full(48,.90),np.full((cm_-cn_-1)*48,.50)])[:,None]*cuff_col if nm=='cuff_r' else glove_col if nm=='glove_r' else None; S=np.full((len(V),8),.06); S=cuff_seams if nm=='cuff_r' else glove_seams if nm=='glove_r' else S; sh={}
        if nm=='cuff_r':
            n0=normals(V,F)
            for k in SHAPES: sh[k]=(0*V,0*V); sh[k+'_arm']=(cuffs[k]-V,normals(cuffs[k],F)-n0)
        o.put(nm,V,F,None,W,S,None,None,cc,sh or None,lamp[nm])
        if nm=='glove_r' and WHO=='sterling': o.put('glove_own',gv2,F,None,W,own_seams,None,None,own_col,None,lamp[nm])
    # stiff things
    own=lambda L,far=.10,stop=None,soft=0:[pack([q]*3) for q in [calm_light(V,F,bake_open(V,normals(V,F),stop or L,far=far,n=48,eps=.002),soft) for V,F in L]] # stop: what holds the light back. The wire of a mask doesn't
    for (k,q),P in shoes.items():
        V,F,c,S=SH.whole(P); vs,fs,ss=P['sole']; aa=own([(V,F),(vs,fs)],.06)
        if k=='high': # the high one bends with the ankle: its upper part goes with the lower leg
            W=np.zeros((len(V),len(BODY))); u=.80*sm(.004,.070,V[:,1]); W[:,ix('calf'+q)]=u; W[:,ix('foot'+q)]=1-u; o.put(k+q,at(R,'foot'+q,V),F,None,four(W)[2],S,None,None,c,None,aa[0])
        else: o.put(k+q,V,F,None,None,S,None,None,c,None,aa[0])
        o.put(('sole' if k=='shoe' else 'highsole')+q,vs,fs,None,None,ss,None,None,None,None,aa[1])
    def head(name,V,F,**k): o.put(name,V,F,**k)
    for kind in ('club','own'):
        if kind=='own' and WHO=='hale': continue
        M=masks[kind]; L=[(V,F) for n,(V,F) in M.parts if n!='wire']; b=own([(V,F) for n,(V,F) in M.parts],.16,L,24)
        for (n,(V,F)),a in zip(M.parts,b): o.put(f'{kind}_{n}',V,F,None,None,M.seams.get(n),None,M.uv[n],somebody(V,F) if n=='dark' else M.shade[:,None]*np.ones(3) if n=='lining' else None,None,a)
    
    if WHO!='hale': V,F=cap(p); o.put('cap',V,F,None,None,np.full((len(V),8),.06))
    else:
        (V,F),(v2,f2,n2,u2,c2)=HR.bob(p,MASK['hale'][0]); a=own([(V,F),(v2,f2)],.05); o.put('hair',V,F,light=a[0]); o.put('strands',v2,f2,n2,uv=u2,col=c2,light=pack([bake(v2,n2,[(V-normals(V,F)*.003,F)]+[(v,f) for n,(v,f) in masks['club'].parts if n in ('bib','strap','tongue','wire')],far=.07,n=48,eps=.004)]*3))
    for nm,kind in (('glove_hint','hint'),('glove_old','old')): V,F,N,S,c=GL.flat(p,kind); a=shade([(V,F,N)],24,.07)[0]; a=np.where((V[:,0]>-.034)&(V[:,0]<-.0195),np.maximum(a,.80),a); o.put(nm,V,F,N,None,S,a,None,c) # the wrist inside the cuff is dark, and a piece of that dark looked out. empty gloves that lie on their palms
    print(o.sum)
if __name__=='__main__': main(sys.argv[1])
