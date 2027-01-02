"""Sterling's body: MakeHuman woman, a little broader than Leah, set into the place of her old coat and with her arms on the desk. Faces -y, her measure"""
from mh import *; from base import *; import os
from scipy.optimize import least_squares
sys.path.insert(0,os.path.join(os.path.dirname(os.path.abspath(__file__)),'..')); from glb_read import Glb
SRC=os.path.join(os.environ.get('CHARACTERS',os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../../../assets/characters')),'char_marsh_office_v2.glb'); DESK=1.004; HERE=os.path.dirname(os.path.abspath(__file__))
OLD={a:(np.stack([v[:,0],-v[:,2],v[:,1]],1).astype(float),np.asarray(t)) for a,v,t in Glb(SRC).meshes()}
S_=dict(l=np.array([.172,.028,1.322]),r=np.array([-.172,.018,1.322])); E_=dict(l=np.array([.210,-.085,1.095]),r=np.array([-.250,-.072,1.088])); H_=dict(l=np.array([.157,-.300,1.066]),r=np.array([-.165,-.262,1.046])); NECK=np.array([.026,.028,1.420]); HEAD=np.array([.025,-.019,1.524])
def turnto(a,b):
    a,b=norm(a),norm(b); c=np.cross(a,b); q=np.linalg.norm(c); return np.eye(3) if q<1e-9 else Ro.from_rotvec(c/q*np.arctan2(q,a@b)).as_matrix()
MIX=[('macrodetails/caucasian-female-young',.7),('macrodetails/caucasian-female-old',.3),('macrodetails/universal-female-young-averagemuscle-averageweight',.45),('macrodetails/universal-female-young-averagemuscle-minweight',.35),('macrodetails/universal-female-old-averagemuscle-averageweight',.20)]
def make(fit=True):
    V,F,G,T,FT=base()
    for l,w in MIX: V=V+tgt(l)*w
    B,names,W=rig(V); k=(1.420-.0)/(B['neck_01']['h'][2]-V[:13380,2].min()); V=V*k; V[:,2]-=V[:13380,2].min(); B,names,W=rig(V); V=V.copy(); I=names.index
    armsum=lambda s,bs:sum(W[:,i] for i,n_ in enumerate(names) if n_.endswith('_'+s) and n_.split('_')[0] in bs); AR=('upperarm','lowerarm','hand','index','middle','ring','pinky','thumb')
    for s in 'lr':
        for a,b,L in (('upperarm_','lowerarm_',np.linalg.norm(E_[s]-S_[s])),('lowerarm_','hand_',np.linalg.norm(H_[s]-E_[s]))):
            A,Z=np.array(B[a+s]['h']),np.array(B[b+s]['h']); l=np.linalg.norm(Z-A); u=(Z-A)/l; t=np.clip((V-A)@u/l,0,1); V+=(u*(L-l))*(t*armsum(s,AR))[:,None]; print(a+s,'was',l.round(3),'is',L.round(3))
            for n_ in names:
                if n_.endswith('_'+s) and (n_.split('_')[0] in AR[2:] or n_==b+s):
                    for e in 'ht': B[n_][e]=np.array(B[n_][e])+u*(L-l)
    tor=np.array(sorted({i for f,g in zip(F,G) if g=='helper-tights' for i in f})); tf=tris([f for f,g in zip(F,G) if g=='helper-tights']); A_=armsum('l',AR)+armsum('r',AR)
    C=OLD['MarshCoat'][0]; C=C[(C[:,2]>1.02)&(C[:,2]<1.36)&(np.abs(C[:,0]-.01)<.135)][::3]; from scipy.spatial import cKDTree as KD
    def D0(p): # p: turn of the whole upper body round the belly, and a shift
        M=np.eye(4); R=Ro.from_rotvec(p[:3]).as_matrix(); c=np.array([0,0,1.0]); M[:3,:3]=R; M[:3,3]=c-R@c+p[3:6]; return M
    sel=(A_[tor]<.2)&(V[tor,2]>.95)&(V[tor,2]<1.42); mm=-np.ones(len(V),int); mm[tor]=np.arange(len(tor)); nn=normals(V[tor],mm[tf]); P0=V[tor][sel]; N0=nn[sel]
    def err(p,ease=.011): M=D0(p); X=P0@M[:3,:3].T+M[:3,3]; N=N0@M[:3,:3].T; t=KD(X+N*ease); d,i=t.query(C); return np.r_[((C-(X+N*ease)[i])*N[i]).sum(1).clip(-.03,.03),((M[:3,:3]@np.array(B['neck_01']['h'])+M[:3,3])-NECK)*12]
    p=least_squares(err,np.zeros(6),diff_step=1e-3,x_scale=[.1,.1,.1,.02,.02,.02]).x if fit else np.zeros(6); r=err(p); print('turn',np.degrees(p[:3]).round(1),'shift',p[3:].round(3),'mm off',1000*np.abs(r[:-3]).mean().round(4),'neck',(r[-3:]/12).round(3))
    D={b:np.eye(4) for b in B}; M=D0(p); at=lambda b:(D[b]@np.append(B[b]['h'],1))[:3]
    def go(root,R,piv,to):
        m=np.eye(4); m[:3,:3]=R; m[:3,3]=to-R@piv
        for b in D:
            q=b
            while q and q!=root: q=B[q]['p']
            if q: D[b]=m@D[b]
    def under(b,root):
        while b and b!=root: b=B[b]['p']
        return bool(b)
    half=Ro.from_matrix(M[:3,:3]).as_rotvec()
    for b in D: D[b]=M.copy() if under(b,'spine_01') else D[b]
    c=at('neck_01'); go('neck_01',turnto(at('head')-c,HEAD-NECK),c,NECK)
    for s in 'lr':
        c=at('clavicle_'+s); sh=at('upperarm_'+s); go('clavicle_'+s,turnto(sh-c,S_[s]-c),c,c); go('upperarm_'+s,np.eye(3),c,c+S_[s]-at('upperarm_'+s))
        go('upperarm_'+s,turnto(at('lowerarm_'+s)-S_[s],E_[s]-S_[s]),S_[s],S_[s]); go('lowerarm_'+s,turnto(at('hand_'+s)-E_[s],H_[s]-E_[s]),E_[s],E_[s])
    return V,skin(V,W,names,D),F,G,T,FT,B,names,W,D
if __name__=='__main__':
    V,X,F,G,T,FT,B,names,W,D=make(); import look; look.clear(); look.light(); look.mesh('b',X,tris([f for f,g in zip(F,G) if g=='helper-tights']),(.5,.5,.52)); look.mesh('h',*OLD['MarshHead'],(.55,.38,.29)); [look.mesh(a,*OLD[a],(.55,.38,.29)) for a in ('MarshHand_l','MarshHand_r')]; c=(0,-.05,1.25)
    look.shot([((-1.6,-4,1.5),c,-.85),((4,-.3,1.3),c,-.85),((0,0,5),(0,-.1,1.2),-.85)],'/tmp/p.jpg',(640,640),12)
