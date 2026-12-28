"""drape.py <pose>: the breeches settle on the body, then the jacket on both"""
import sys; from garment import *; from cloth import *
from scipy.sparse import csr_matrix; from scipy.spatial import cKDTree
class PartOf:
    def __init__(s,V,F): s.V,s.F=V,F
def soft(B,s,P):
    """the hip, the knee and the shoulder of a bent body have a hard crease that no real body has"""
    y=np.zeros(len(B))
    for b,r in (('thigh_r',.15),('thigh_l',.15),('calf_r',.09),('calf_l',.09),('upperarm_r',.11),('upperarm_l',.11),('lowerarm_r',.085),('lowerarm_l',.085)): y=np.maximum(y,sm(r,r*.45,np.linalg.norm(B-P[b][:3,3],axis=1)))
    return smooth(B,s.F,14,.6,fix=1-y)
def neat(V,F,h,wide=.03,rounds=10):
    """a sewn hem doesn't make small waves: the open edge and the cloth near it get straight"""
    k=sm(wide,.003,h); return smooth(even(V,F,26),F,rounds,.55,fix=1-k*(~border(F,len(V))))
def crook(V,F,P,rounds=24):
    """inside a bent elbow the cloth folds into itself: make it one calm fold"""
    y=np.zeros(len(V))
    for b,r in (('lowerarm_r',.085),('lowerarm_l',.085)):
        q=(V-P[b][:3,3])@P[b][:3,:3]; y=np.maximum(y,sm(r,r*.45,np.linalg.norm(q,axis=1))*sm(.03,-.012,q[:,2]))
    return smooth(V,F,rounds,.6,fix=1-y)
def outside(V,rest0,body,bn,brest,gap,A,rounds=3,T=None,near=.075):
    """pushes the cloth out of the body, but only away from the part of the body that it covers"""
    T=T or cKDTree(body); gap=np.broadcast_to(gap,len(V))
    for r in range(rounds):
        d,i=T.query(V,k=20,workers=4); ok=np.linalg.norm(brest[i]-rest0[:,None],axis=2)<near; w=ok/(d+3e-3)**3; t=w.sum(1,keepdims=True); none=t[:,0]<=0; w/=np.maximum(t,1e-12); q=(body[i]*w[...,None]).sum(1); m=(bn[i]*w[...,None]).sum(1); m/=np.linalg.norm(m,axis=1,keepdims=True)+1e-9; h=((V-q)*m).sum(1); p=np.where(none,0,np.clip(gap-h,0,.04)); p=np.maximum(p,A@p) if r<rounds-1 else p; V=V+m*p[:,None]
    return V
def around(F,n):
    E=np.concatenate([F[:,[0,1]],F[:,[1,2]],F[:,[2,0]]]); E=np.unique(np.concatenate([E,E[:,::-1]]),axis=0); c=np.bincount(E[:,0],minlength=n); return csr_matrix((1/np.maximum(c,1)[E[:,0]],(E[:,0],E[:,1])),shape=(n,n))
def calm(V,F,rest0,body,bn,brest,gap,rounds=45,near=.075):
    """thick smooth cloth: takes out every small dent, keeps the long folds, and stays outside of the body"""
    n=len(V); A=around(F,n); T=cKDTree(body); k1=1.-border(F,n)[:,None]
    for r in range(rounds):
        for a in (.55,-.565): V=V+(A@V-V)*a*k1
        if r%8==7 or r==rounds-1: V=outside(V,rest0,body,bn,brest,gap,A,2,T,near)
    return V
def finish(pose,s,p,save=True):
    """the raw settled cloth becomes thick and clean"""
    P=poses()[pose]; ix=BODY.index; B=move(s.V,s.W,s.R,P); B=soft(B,s,P); BN=normals(B,s.F); raw=np.load(f'/tmp/raw_{WHO}_{pose}.npz'); b,j=raw['b'],raw['j']; V,F,X=s.breeches; W,low,kn=X; V2,F2,X2=s.jacket; W2,h,a=X2; iw=h[:,0]
    g=.0052; b=neat(b,F,low[:,0],.02,4); b=calm(b,F,V,B,BN,s.V,g,14); b=neat(b,F,low[:,0],.02,4); b=calm(b,F,V,B,BN,s.V,g,5); b=outside(b,V,B,BN,s.V,.0045,around(F,len(b)),3)
    hip=V[:,1]>.70; bn=normals(b,F); arm=sum(W2[:,ix(k+q)] for k in ('upperarm','lowerarm','hand') for q in ('_r','_l')); col=np.concatenate([B,b[hip]]); cn=np.concatenate([BN,bn[hip]]); cr=np.concatenate([s.V,V[hip]]); g=.0066+.0045*sm(.55,1.,arm)*sm(0.,.06,iw)+.0030*sm(.05,.01,iw)*(arm<.5)*(V2[:,1]<1.2); A=around(F2,len(j))
    j=neat(j,F2,iw,.05,14); j=calm(j,F2,V2,col,cn,cr,g,18); j=neat(j,F2,iw,.03,8); j=calm(j,F2,V2,col,cn,cr,g,7); j=crook(j,F2,P); j=outside(j,V2,col,cn,cr,np.maximum(.0055,g-.0015),A,4)
    if save: np.save(f'/tmp/sim_{pose}_breeches.npy',b); np.save(f'/tmp/sim_{pose}_jacket.npy',j)
    return b,j
def dress(pose,s,p,steps=110,save=True):
    P=poses()[pose]; ix=BODY.index; B=move(s.V,s.W,s.R,P); B=soft(B,s,P); BN=normals(B,s.F)
    V,F,X=s.breeches; W,low,kn=X; pin=np.maximum(np.maximum(sm(.026,.012,low[:,0]),sm(.93,.975,V[:,1])*.9),.012); T=move(V,W,s.R,P); T=soft(T,PartOf(V,F),P); b=settle(V,T,F,pin,T,B,BN,.0045,steps,extra_len=lambda E,r:1.02)
    V2,F2,X2=s.jacket; W2,h,a=X2; iw=h[:,0]; h_arm=sum(W2[:,ix(k+q)] for k in ('upperarm','lowerarm','hand') for q in ('_r','_l')); fore=W2[:,[ix('lowerarm_r'),ix('lowerarm_l')]].sum(1)>.6; pin=np.maximum(sm(.012,.0,iw)*np.where(fore|(V2[:,1]>1.4),1.,.6),.012); T2=move(V2,W2,s.R,P); hip=(b[:,1]>-9)&(V[:,1]>.70); bn=normals(b,F)
    j=settle(V2,T2,F2,pin,T2,np.concatenate([B,b[hip]]),np.concatenate([BN,bn[hip]]),.0055,steps,extra_len=lambda E,r:1.025)
    np.savez(f'/tmp/raw_{WHO}_{pose}.npz',b=b,j=j); return finish(pose,s,p,save)
if __name__=='__main__':
    import look; look.clear(); p=Person(**FENCER); s=Suit(p)
    for k in sys.argv[1:]:
        if k!='only_finish': (finish if 'only_finish' in sys.argv else dress)(k,s,p)

def untangle(V,F,rounds=5,sharp=.55,keep=None):
    """where the cloth turns over on itself it gets smooth again. keep: points that stay (0 to 1)"""
    n=len(V); A=around(F,n); 
    def nor(V): m=np.cross(V[F[:,1]]-V[F[:,0]],V[F[:,2]]-V[F[:,0]]); N=np.zeros_like(V); [np.add.at(N,F[:,i],m) for i in range(3)]; return m,N/np.maximum(np.linalg.norm(N,axis=1,keepdims=True),1e-12)
    total=0
    for _ in range(rounds):
        m,N=nor(V); S=N.copy()
        for _ in range(10): S=S*.4+(A@S)*.6
        S/=np.maximum(np.linalg.norm(S,axis=1,keepdims=True),1e-12); f=m/np.maximum(np.linalg.norm(m,axis=1,keepdims=True),1e-12); bad=np.zeros(n); q=(f[:,None]*S[F]).sum(2).min(1)<sharp-.35; bad[F[q].ravel()]=1; bad=np.maximum(bad,((N*S).sum(1)<sharp)*1.)
        if keep is not None: bad*=1-keep
        if not bad.any(): break
        total=max(total,int(bad.sum())); w=bad.copy()
        for _ in range(3): w=np.maximum(w,(A@w)*.98)
        for _ in range(4): w=w*.5+(A@w)*.5
        w=np.clip(w*1.6,0,1)[:,None]
        for _ in range(30): V=V+(A@V-V)*.7*w
    return V,total
