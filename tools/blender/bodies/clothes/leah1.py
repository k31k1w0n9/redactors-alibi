"""Leah: the cardigan falls over her body, round the book"""
from body import *; from base import *; import look,sys,pickle
V,X,F,G,T,FT,Bo,names,W,D=make(); ti=tris([f for f,g in zip(F,G) if g=='helper-tights']); bo=tris([f for f,g in zip(F,G) if g=='body'])
I=names.index; ARM={s:sum(W[:,i] for i,n in enumerate(names) if n.endswith('_'+s) and n.split('_')[0] in('upperarm','lowerarm','hand','index','middle','ring','pinky','thumb')) for s in 'lr'}
at=lambda b:np.asarray(Bo[b]['h'])
VE=lambda z:.44*(z-1.200)
def suit(level):
    F0,V0,W0=compact(ti,V,W); 
    for _ in range(level): V0,F0,W0=loop(V0,F0,W0)
    return V0,F0,W0/W0.sum(1,keepdims=True)
def along(P,s):
    """how far down the arm: 0 shoulder, 1 elbow, 2 wrist; and metres to the wrist"""
    S,E,H=at('upperarm_'+s),at('lowerarm_'+s),at('hand_'+s); a=(P-S)@norm(E-S)/np.linalg.norm(E-S); b=(P-E)@norm(H-E)/np.linalg.norm(H-E); return np.where(b>0,1+b,np.minimum(a,1)),(H-P)@norm(H-E)
def cardigan(level=2):
    P,Q,w=suit(level); arm={s:sum(w[:,i] for i,n in enumerate(names) if n.endswith('_'+s) and n.split('_')[0] in('upperarm','lowerarm','hand')) for s in 'lr'}; A=arm['l']+arm['r']; side=np.where(P[:,0]>0,'l','r'); x,y,z=P.T
    t=np.zeros(len(P)); d=np.zeros(len(P))
    for s in 'lr': a,b=along(P,s); m=(P[:,0]>0)==(s=='l'); t[m]=a[m]; d[m]=b[m]
    N=normals(P,Q); body=smooth(P,Q,40,.6,fix=np.clip(A*1.6+sm(1.24,1.33,z),0,1)); body=body+(smooth(body,Q,6,.5)-body)
    ease=np.where(A>.5,.0052+.0045*sm(.25,.9,t)*sm(1.95,1.55,t)+.0035*sm(.078,.060,d)*sm(.030,.055,d)-.0062*sm(.050,.040,d),.0085+.0075*sm(1.22,1.02,z))
    C=body+N*ease[:,None]; 
    wv=sm(-.022,.022,y); neck=(np.abs(x)-VE(z))*(1-wv)+(1.396-z)*wv; cf=d-.012; hem=z-.822; ne=np.where((z>1.10)&(np.abs(x)<.16),neck,.2); h=np.where(A>.5,cf+.007,np.minimum(hem+.062+.055*sm(-.03,.06,y),ne+.024)) # a little more cloth than we keep: the edges are cut after the fall
    Q2,C2,w2,d2,A2,ne2,t2,hem2,P2=cut(C,Q,h,w,d,A,ne,t,hem,P); return C2,Q2,w2/w2.sum(1,keepdims=True),dict(d=d2,A=A2,neck=ne2,t=t2,hem=hem2,P=P2)
def book(frames):
    b=BOOK; R=Ro.from_euler('x',b['tilt'],degrees=True).as_matrix(); s=np.array(b['size'])/2; c=np.array([[i,j,k] for i in(-1,1) for j in(-1,1) for k in(-1,1)],float)*s
    import itertools; f=np.array([[0,1,3],[0,3,2],[4,6,7],[4,7,5],[0,4,5],[0,5,1],[2,3,7],[2,7,6],[0,2,6],[0,6,4],[1,5,7],[1,7,3]]); return [c@R.T+b['c']+np.array([0,-.30*(1-sm(0,.42,t)),0]) for t in frames],f
if __name__=='__main__':
    move,rest=34,16; ts=[min(1.,i/move) for i in range(move+rest)]; ease=[t*t*(3-2*t) for t in ts]; DS=[between(Bo,D,t) for t in ease]
    C,Q,w,k=cardigan(int(sys.argv[1]) if len(sys.argv)>1 else 2); x,y,z=C.T; print('cardigan',len(C),len(Q)); R=C.copy()
    # the sleeves are cut a little longer than the arm: this cloth makes the folds over the cuff and in the elbow
    for s in 'lr': S,E,H=at('upperarm_'+s),at('lowerarm_'+s),at('hand_'+s); m=(k['A']>.5)&((x>0)==(s=='l')); u=norm(H-S); R[m]+=np.maximum((C[m]-S)@u,0)[:,None]*u*.055
    pin=np.maximum.reduce([.35*sm(.010,-.006,k['neck'])*(k['A']<.5),.9*sm(.052,.040,k['d'])*(k['A']>.5),.03*(z>1.33)])
    bf,bc=compact(bo,np.arange(len(V)))[0],np.unique(bo); body=[skin(V[bc],W[bc],names,d) for d in DS]; bk,bkf=book(ts)
    k['hem']=k['hem']; out=fall([skin(C,w,names,d) for d in DS],Q,pin,[(body,bf),(bk,bkf)],rest=R,label='cardigan',bend=6.,stiff=30.,shear=12.,mass=.3,gap=.002,own=.003,quality=6); pickle.dump(dict(rest=C,V=out,F=Q,W=w,k=k,body=body[-1],bf=bf,book=(bk[-1],bkf)),open('leah_card.pkl','wb'))
