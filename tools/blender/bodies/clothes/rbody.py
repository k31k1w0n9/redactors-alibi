"""Reyes's body: found again from his visible skin (MakeHuman's own uv), 1.2 mm exact on head and neck. He sits with both hands on the desk, as in the game. Faces -y, his measure"""
from mh import *; from base import *; import os
HERE=os.path.dirname(os.path.abspath(__file__)); DESK=1.10
S_,E_,H_={},{},{}
for s,g in (('l',1),('r',-1)): S_[s],E_[s],H_[s]=np.array([g*.170,-.003,1.310]),np.array([g*.237,-.052,1.088]),np.array([g*.189,-.322,1.126])
def turnto(a,b):
    a,b=norm(a),norm(b); c=np.cross(a,b); q=np.linalg.norm(c); return np.eye(3) if q<1e-9 else Ro.from_rotvec(c/q*np.arctan2(q,a@b)).as_matrix()
def make():
    V,F,G,T,FT=base(); z=np.load(os.path.join(HERE,'reyes_shape.npz'),allow_pickle=True); k=z['k']; V=V*k[0]
    for w,l in zip(k[1:],z['L']):
        if w>1e-6: V=V+tgt(str(l))*w
    n=len(z['L'])+1; V=V+np.array([k[n]-k[n+1],k[n+2]-k[n+3],k[n+4]-k[n+5]]); B,names,W=rig(V); V=V.copy()
    for s in 'lr': # his arms in the game are as long as this
        for a,b,L in (('upperarm_','lowerarm_',np.linalg.norm(E_[s]-S_[s])),('lowerarm_','hand_',np.linalg.norm(H_[s]-E_[s]))):
            A,Z=np.array(B[a+s]['h']),np.array(B[b+s]['h']); l=np.linalg.norm(Z-A); u=(Z-A)/l; arm=sum(W[:,i] for i,n_ in enumerate(names) if n_.endswith('_'+s) and n_.split('_')[0] in('upperarm','lowerarm','hand','index','middle','ring','pinky','thumb')); t=np.clip((V-A)@u/l,0,1); V+=(u*(L-l))*(t*arm)[:,None]; print(a+s,'was',l.round(3),'is',L.round(3)) if s=='l' else 0
            for n_ in names:
                if n_.endswith('_'+s) and (n_.split('_')[0] in('hand','index','middle','ring','pinky','thumb') or (n_==b+s)):
                    for e in 'ht': B[n_][e]=np.array(B[n_][e])+u*(L-l)
    D={b:np.eye(4) for b in B}; at=lambda b:(D[b]@np.append(B[b]['h'],1))[:3]
    def go(root,R,piv,to):
        M=np.eye(4); M[:3,:3]=R; M[:3,3]=to-R@piv
        for b in D:
            q=b
            while q and q!=root: q=B[q]['p']
            if q: D[b]=M@D[b]
    for s in 'lr':
        c=at('clavicle_'+s); sh=at('upperarm_'+s); go('clavicle_'+s,turnto(sh-c,S_[s]-c),c,c); d=S_[s]-at('upperarm_'+s); go('upperarm_'+s,np.eye(3),c,c+d)
        go('upperarm_'+s,turnto(at('lowerarm_'+s)-S_[s],E_[s]-S_[s]),S_[s],S_[s]); go('lowerarm_'+s,turnto(at('hand_'+s)-E_[s],H_[s]-E_[s]),E_[s],E_[s])
    return V,skin(V,W,names,D),F,G,T,FT,B,names,W,D
if __name__=='__main__':
    V,X,F,G,T,FT,B,names,W,D=make(); body=np.unique([i for f,g in zip(F,G) if g=='body' for i in f]); print('height',V[body].min(0),V[body].max(0)); [print(b,np.round(B[b]['h'],3)) for b in names if b.split('_')[0] in('clavicle','upperarm','lowerarm','hand','neck','head','pelvis')]
    import look; look.clear(); look.light(); f=tris([f for f,g in zip(F,G) if g=='helper-tights']); look.mesh('b',X,tris([f for f,g in zip(F,G) if g=='helper-tights' or (g=='body' and X[f,2].min()>1.34)]),(.5,.5,.52)); c=(0,-.1,1.2); look.shot([((0,-4,1.25),c,-.95),((-3,-2.6,1.5),c,-.95),((3,-.3,1.3),c,-.95)],'/tmp/p.jpg',(640,640),12)
