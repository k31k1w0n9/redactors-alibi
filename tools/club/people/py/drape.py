"""drape.py <pose>: the breeches settle on the body, then the jacket on both"""
import sys; from garment import *; from cloth import *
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
def dress(pose,s,p,steps=110,save=True):
    P=poses()[pose]; ix=BODY.index; B=move(s.V,s.W,s.R,P); B=soft(B,s,P); BN=normals(B,s.F)
    V,F,X=s.breeches; W,low,kn=X; pin=np.maximum(np.maximum(sm(.026,.012,low[:,0]),sm(.93,.975,V[:,1])*.9),.012); T=move(V,W,s.R,P); T=soft(T,PartOf(V,F),P); b=settle(V,T,F,pin,T,B,BN,.0045,steps,extra_len=lambda E,r:1.02)
    V2,F2,X2=s.jacket; W2,h,a=X2; iw=h[:,0]; h_arm=sum(W2[:,ix(k+q)] for k in ('upperarm','lowerarm','hand') for q in ('_r','_l')); fore=W2[:,[ix('lowerarm_r'),ix('lowerarm_l')]].sum(1)>.6; pin=np.maximum(sm(.012,.0,iw)*np.where(fore|(V2[:,1]>1.4),1.,.6),.012); T2=move(V2,W2,s.R,P); hip=(b[:,1]>-9)&(V[:,1]>.70); bn=normals(b,F)
    j=settle(V2,T2,F2,pin,T2,np.concatenate([B,b[hip]]),np.concatenate([BN,bn[hip]]),.0055,steps,extra_len=lambda E,r:1.025)
    b=smooth(b,F,8,.5); j=smooth(j,F2,10,.5)
    b=neat(b,F,low[:,0],.02,4); j=neat(j,F2,iw)
    j=crook(j,F2,P)
    if save: np.save(f'/tmp/sim_{pose}_breeches.npy',b); np.save(f'/tmp/sim_{pose}_jacket.npy',j)
    return b,j
if __name__=='__main__':
    import look; look.clear(); p=Person(**FENCER); s=Suit(p)
    for k in sys.argv[1:]: dress(k,s,p)
