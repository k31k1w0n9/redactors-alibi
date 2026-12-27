"""a head from the CC0 body data, not smoothed: V (x = his right, y up, -z = face), F the same triangles for everybody"""
import sys,os; sys.path.insert(0,'/root/work/mh/src'); os.chdir('/root/work/mh/src')
from drawn_head import *; from person import both as B2
PL=np.load('/root/work/mh/dh/plain.npz') if os.path.exists('/root/work/mh/dh/plain.npz') else None
def make(fem=0.,old=0.,thin=.5,strong=0.,shape=(),k=None,muscle='averagemuscle'):
    p=Person(scale=k or K_,fem=fem,old=old,thin=thin,strong=strong,muscle=muscle,extra=list(shape)); return p
P0=person(PLAIN,k=K_); H0=P0.J['head']; IX=[i for i,(f,g) in enumerate(zip(P0.F,P0.G)) if g=='body' and all(P0.V[j,1]>H0[1]-.17 and abs(P0.V[j,0])<.12 for j in f)]; FQ=[P0.F[i] for i in IX]; GR=groups()
MASKS=dict(ear=('ears/l-ear-scale-incr','ears/r-ear-scale-incr'),lips=('mouth/mouth-lowerlip-volume-incr','mouth/mouth-upperlip-volume-incr'),up=('mouth/mouth-upperlip-volume-incr',),low=('mouth/mouth-lowerlip-volume-incr',),nose=('nose/nose-point-width-incr',),bag=('eyes/l-eye-bag-incr','eyes/r-eye-bag-incr'),brow=('eyebrows/eyebrows-trans-up',))
_M=None
def masks():
    global _M
    f='/root/work/faces/masks.npz'
    if _M is None:
        if not os.path.exists(f):
            D={}
            for n,L in MASKS.items(): m=np.clip(sum(mask(a) for a in L),0,1); D[n]=subdiv(P0.V,FQ,np.stack([m+1e-3,1.001-m],1),2)[2][:,0].clip(0,1)
            np.savez(f,**D)
        _M=dict(np.load(f))
    return _M
def head(p):
    h=p.J['head']; V,F,_=subdiv(p.V,FQ,np.ones((len(p.V),1)),2); assert (F==PL['F']).all(); eyes=[p.V[GR[f'helper-{q}-eye']]-h for q in 'rl']; EY=[(e.mean(0),np.linalg.norm(e-e.mean(0),axis=1).max()) for e in eyes]; return V-h,F,EY
