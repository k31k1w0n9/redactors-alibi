"""finds the head shape and pose whose picture-3 view has the traced eyes, nose, mouth, chin and cheek line. Writes /home/user/work/fit.npz"""
import sys; sys.path[:0]=['/home/user/work/src','/home/user/work/src2']
from mh import *; import t3; from scipy.optimize import least_squares; from scipy.spatial.transform import Rotation as Ro
S0=1.12
V0,F,G,T,FT=woman(); g=groups()
def pair(p,a='decr',b='incr'): return [(p+'-'+b,p+'-'+a)]
def sym(p,a,b): return [((f'{p[0]}/l-{p[1]}-{b}',f'{p[0]}/r-{p[1]}-{b}'),(f'{p[0]}/l-{p[1]}-{a}',f'{p[0]}/r-{p[1]}-{a}'))]
L=[]
for n in ('oval','rectangular','square','triangular','invertedtriangular'): L+=[(f'head/head-{n}',None)]
for n in ('scale-depth','scale-horiz','scale-vert','back-scale-depth'): L+=pair('head/head-'+n)
for n in ('bones','inner','volume'): L+=sym(('cheek','cheek-'+n),'decr','incr')
L+=sym(('cheek','cheek-trans'),'down','up')
for n in ('bones','height','prognathism','prominent','width'): L+=pair('chin/chin-'+n)
L+=[('chin/chin-triangle',None)]
for n in ('height1','height2','height3','scale','bag'): L+=sym(('eyes','eye-'+n),'decr','incr')
for n,a,b in (('corner1','down','up'),('corner2','down','up'),('push1','in','out'),('push2','in','out'),('trans','in','out'),('trans','down','up'),('eyefold','down','up'),('eyefold-angle','down','up')): L+=sym(('eyes','eye-'+n),a,b)
for n in ('scale-horiz','scale-vert','scale-depth','cupidsbow','cupidsbow-width','lowerlip-height','lowerlip-width','lowerlip-volume','upperlip-height','upperlip-width','upperlip-volume','philtrum-volume'): L+=pair('mouth/mouth-'+n)
for n,a,b in (('angles','down','up'),('trans','down','up'),('trans','backward','forward'),('lowerlip-ext','down','up'),('lowerlip-middle','down','up'),('upperlip-ext','down','up'),('upperlip-middle','down','up')): L+=pair('mouth/mouth-'+n,a,b)
for n in ('flaring','greek','hump','nostrils-width','point-width','scale-depth','scale-horiz','scale-vert','septumangle','volume','width1','width2','width3'): L+=pair('nose/nose-'+n)
for n,a,b in (('base','down','up'),('curve','concave','convex'),('nostrils-angle','down','up'),('point','down','up'),('trans','down','up'),('trans','backward','forward')): L+=pair('nose/nose-'+n,a,b)
for n in ('nubian','temple'): L+=pair('forehead/forehead-'+n)
for n in ('scale-horiz','scale-depth'): L+=pair('neck/neck-'+n)
L+=pair('neck/measure-neck-circ')
for n in ('scale','scale-vert','scale-depth','wing'): L+=sym(('ears','ear-'+n),'decr','incr')
for n,a,b in (('trans','down','up'),('trans','backward','forward'),('rot','backward','forward')): L+=sym(('ears','ear-'+n),a,b)
L+=pair('forehead/forehead-trans','backward','forward')
def load(n): return 0 if n is None else sum(tgt(q) for q in n) if isinstance(n,tuple) else tgt(n)
CA='/home/user/work/targets.npz'
if not os.path.exists(CA) or list(np.load(CA)['n'])!=[str(q) for q in L]: np.savez(CA,n=np.array([str(q) for q in L]),P=np.array([load(a) for a,b in L]).astype('f4'),N=np.array([load(b)*np.ones((19158,3)) for a,b in L]).astype('f4'))
_z=np.load(CA); POS,NEG=_z['P'].astype(float),_z['N'].astype(float); one=np.array([b is None for a,b in L])
def shape(w,idx=slice(None)): return V0[idx]+np.tensordot(np.maximum(w,0),POS[:,idx],1)+np.tensordot(np.maximum(-w,0),NEG[:,idx],1)
PIV=V0[g['joint-head']].mean(0) if 'joint-head' in g else np.array([0,-.02,.62])
def place(X,q,S0=None):
    S0=q[6] if S0 is None else S0
    """the head turns, the shoulders stay, the neck blends"""
    k=np.clip((X[:,2:]-.505)/(.590-.505),0,1); k=k*k*(3-2*k); D=(X-PIV)*S0; return (D@Ro.from_rotvec(q[:3]).as_matrix().T)*k+D*(1-k)+q[3:6]
# picture marks. mirror ids through the mesh symmetry
body=np.arange(13380); from scipy.spatial import cKDTree; K=cKDTree(V0[body]); mir=K.query(V0[body]*[-1,1,1])[1]
def near(x,z,front=True):
    c=body[np.hypot(V0[body,0]-x,V0[body,2]-z)<.0014]; return int(c[np.argmin(V0[c,1])]) if len(c) else int(body[np.argmin(np.hypot(V0[body,0]-x,V0[body,2]-z)+(V0[body,1]>-.10)*1)])
Lf=dict(ein=near(.0152,.6774),eout=near(.0411,.6770),eup=7774,eup2=7773,elo=7787,elo2=7786,mc=near(.0207,.6184),peak=7116,wing=near(.0130,.6470),wtop=near(.0128,.6515))
P=[] # (vertex, picture point, weight)
for k,r,l,w in (('ein',(477.0,296.0),(494.7,295.3),1.5),('eout',(460.0,294.2),(508.4,293.7),1.5),('mc',(472.3,330.2),(497.0,330.3),2),('peak',(483.7,325.4),(492.0,325.4),1.5)): P+=[(int(mir[Lf[k]]),r,w),(Lf[k],l,w)]
P+=[(int(mir[7774]),(470.0,291.8),2),(int(mir[7773]),(467.0,291.6),2),(7774,(501.0,292.9),2),(7773,(503.4,293.0),2),(int(mir[7787]),(470.0,296.7),2),(int(mir[7786]),(467.0,296.7),2),(7787,(501.0,297.4),2),(7786,(503.4,297.2),2)]
P+=[(int(mir[Lf['wing']]),(477.6,317.0),1.5),(317,(489.2,320.6),1.5),(362,(488.0,326.4),1.5),(474,(488.6,330.4),2),(492,(488.0,337.2),1.5),(132,(487.0,291.0),.8),]
ear=body[(V0[body,0]<-.070)&(V0[body,2]>.63)&(V0[body,2]<.72)&(V0[body,1]>-.05)&(V0[body,1]<.02)]
PRIOR={'lowerlip-volume-incr':.5,'upperlip-volume-incr':.4,'cheek-bones-incr':.35,'nose-point-width-incr':-.3,'nose-flaring-incr':-.3,'cheek-volume-incr':-.3,}
vi=np.array([a for a,_,_ in P]); pt=np.array([b for _,b,_ in P],float); wt=np.array([c for *_,c in P])
# outlines: the farthest point of a region in a direction has to touch the traced line
face=body[(V0[body,1]<-.055)&(V0[body,2]>.585)&(V0[body,2]<.735)]; far=body[(V0[body,0]>.02)&(V0[body,1]<-.02)&(V0[body,2]>.590)&(V0[body,2]<.72)]
nose=body[(np.abs(V0[body,0])<.02)&(V0[body,1]<-.13)&(V0[body,2]>.64)&(V0[body,2]<.67)]
jaw=body[(V0[body,0]<-.015)&(V0[body,1]<-.020)&(V0[body,2]>.588)&(V0[body,2]<.66)]
rear=body[(V0[body,0]<-.066)&(V0[body,2]>.64)&(V0[body,2]<.71)&(V0[body,1]>-.06)&(V0[body,1]<.03)]
neckb=body[(V0[body,2]>.535)&(V0[body,2]<.565)&(np.abs(V0[body,0])<.075)]
neckc=body[(V0[body,2]>.566)&(V0[body,2]<.590)&(V0[body,0]<-.02)&(V0[body,1]>-.045)&(V0[body,1]<.03)]
skull=body[(V0[body,2]>.700)&((V0[body,1]>-.10)|(V0[body,2]>.735))][::6]
def nrm(a): a=np.array(a,float); return a/np.linalg.norm(a)
O=[(nose,(495.2,315.4),(1,.1),1.5),(face,(488,349.9),(.05,1),2),(far,(511,304),(1,0),2),(far,(509.7,311),(.95,.2),1.5),(far,(505.2,323),(.93,.36),2),(far,(500.2,335.5),(.90,.45),2),(face,(494.3,345.2),(.75,.66),2),
   (jaw,(480,349.3),(-.18,.98),1.5),(jaw,(468,346),(-.35,.94),1.5),(jaw,(455,339.8),(-.60,.80),1.5),(jaw,(446.5,331),(-.80,.60),1.5),(jaw,(441.5,322),(-.92,.38),1),(rear,(422.8,300),(-1,0),1),(rear,(428,287.6),(0,-1),1),(rear,(436,315.2),(0,1),1),(neckb,(444.5,358),(-1,0),1),(neckb,(488,358),(1,0),1),(neckc,(443.2,345),(-1,0),1)]
use=np.unique(np.concatenate([vi]+[o[0] for o in O]+[g['helper-l-eye'],g['helper-r-eye'],skull])); loc={int(v):i for i,v in enumerate(use)}; li=np.array([loc[int(v)] for v in vi]); lo=[np.array([loc[int(v)] for v in o[0]]) for o in O]; le=[np.array([loc[int(v)] for v in g[f'helper-{s}-eye']]) for s in 'rl']
POS_u,NEG_u=POS[:,use],NEG[:,use]; ls=np.array([loc[int(v)] for v in skull])
SK=(V0[skull]-[0,-.02,.66])*[-.12,-.06,-.02]
MU={i:v for i,(a,b) in enumerate(L) for n,v in PRIOR.items() if (a if isinstance(a,str) else a[0]).endswith(n)}; MUv=np.array([MU.get(i,0.) for i in range(len(L))])
PRIOR_=0
def res(p,full=False):
    q,w=p[:7],p[7:]; dV=np.tensordot(np.maximum(w,0),POS_u,1)+np.tensordot(np.maximum(-w,0),NEG_u,1); X=place(V0[use]+dV,q); U=t3.proj(X)
    r=[((U[li]-pt)*wt[:,None]).ravel()]; ro=[]
    for (reg,a,n,k),i in zip(O,lo):
        n=nrm(n); s=U[i]@n; m=s.max(); ro.append(k*(np.log(np.exp((s-m)*4).sum())/4*0+m-np.array(a)@n))
    r.append(np.array(ro)); ce=[X[e].mean(0) for e in le]; mid=(ce[0]+ce[1])/2; r.append(np.array([(mid[0]-.004)/.02,(mid[1]+.095)/.012])*1.0)
    if full: return U[li],np.array(ro),X,ce
    r.append(((dV[ls]-SK)/.008).ravel()*.10); r.append((w-MUv)*LAM*RL); r.append(np.where(one&(w<0),w*20,0)); r.append(np.maximum(np.abs(w)-1.0,0)*10); r.append(np.array([q[1]*4,(q[6]-1.12)/.03])) # keep the head level
    return np.concatenate(r)
LAM=2.6; RL=np.array([2.2 if ('ear-' in str(a) or 'neck' in str(a) or 'push' in str(a)) else 1. for a,b in L])
if __name__=='__main__':
    np.set_printoptions(precision=2,suppress=True,linewidth=170)
    q0=np.r_[.03,0,-.24,0,-.045,1.50,1.12,np.zeros(len(L))]; r=least_squares(res,q0,method='trf',x_scale=np.r_[[.1]*3,[.02]*3,.05,np.ones(len(L))*.5],max_nfev=16)
    U,ro,X,ce=res(r.x,True); print('cost',r.cost,'pose',np.degrees(r.x[:3]),r.x[3:6]*1000,'scale',r.x[6],'eyes',np.array(ce)*1000); print('mark errors',np.hypot(*(U-pt).T)); print('outline errors',ro)
    for (a,b),w in sorted(zip(L,r.x[7:]),key=lambda t:-abs(t[1]))[:26]: print(round(float(w),2),(a[0] if isinstance(a,tuple) else a))
    # what is left is closed by a smooth bend of the whole head
    X=place(shape(r.x[7:]),r.x[:7]); right,up=t3.R,t3.U; PX=lambda P:((np.asarray(P)-t3.CAM)@t3.F)/t3.f
    hold=body[(V0[body,2]>.60)&(V0[body,1]>.0)][::40]; hold=np.r_[hold,skull[::4]]; low=body[(V0[body,2]>.44)&(V0[body,2]<.52)][::12]
    for it in range(4):
        U=t3.proj(X); c=[];d=[];w=[]
        for v,b,k in P: e=np.array(b)-U[v]; c.append(X[v]); d.append((right*e[0]-up*e[1])*PX(X[v])); w.append(k)
        for reg,a,n,k in O:
            if reg is rear: continue
            n=nrm(n); q=U[reg]@n; j=reg[np.argmax(q)]; e=(np.array(a)@n-q.max())*n; c.append(X[j]); d.append((right*e[0]-up*e[1])*PX(X[j])); w.append(k)
        for v in np.r_[hold,low]: c.append(X[v]); d.append(np.zeros(3)); w.append(.25)
        c,d,w=np.array(c),np.array(d),np.array(w); A=np.linalg.norm(c[:,None]-c[None],axis=2); Q=np.c_[np.ones(len(c)),c]; M=np.block([[A-np.diag(.004/w),Q],[Q.T,np.zeros((4,4))]]); so=np.linalg.solve(M,np.r_[d,np.zeros((4,3))])
        use2=np.nonzero(V0[:,2]>.40)[0]; B_=np.linalg.norm(X[use2][:,None]-c[None],axis=2); X[use2]+=B_@so[:-4]+np.c_[np.ones(len(use2)),X[use2]]@so[-4:]
    U=t3.proj(X); print('after bend',np.hypot(*(U[vi]-pt).T)); print([round(float(np.array(a)@nrm(n)-(U[reg]@nrm(n)).max()),2) for reg,a,n,k in O])
    np.savez('/home/user/work/fit.npz',x=r.x,V=X)
