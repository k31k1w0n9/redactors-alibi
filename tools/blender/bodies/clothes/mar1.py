"""Sterling: the jacket falls over her body while her arms go to the desk"""
from mbody import *; import sys,pickle
V,X,F,G,T,FT,Bo,names,W,D=make(); ti=tris([f for f,g in zip(F,G) if g=='helper-tights']); bo=tris([f for f,g in zip(F,G) if g=='body'])
for f_ in (ti,bo): # under a lined jacket and a blouse the chest is one calm form
    u_=np.unique(f_); m_=-np.ones(len(V),int); m_[u_]=np.arange(len(u_)); P_=V[u_]; z_=P_[:,2]; fx_=1-sm(1.08,1.16,z_)*sm(1.36,1.28,z_)*sm(.17,.13,np.abs(P_[:,0]))*sm(.0,-.03,P_[:,1]); V[u_]=smooth(P_,m_[f_],14,.6,fix=fx_)
I=names.index
at=lambda b:np.asarray(Bo[b]['h'])
XC=lambda z:np.interp(z,[1.0,1.235,1.36,1.45],[.010,.012,.020,.026])   # her middle line: she sits a little to her left
ZA,SL=1.232,.46                                                      # the jacket crosses here; how the front opens above it
def suit(level):
    F0,V0,W0=compact(ti,V,W)
    for _ in range(level): V0,F0,W0=loop(V0,F0,W0)
    return V0,F0,W0/W0.sum(1,keepdims=True)
def along(P,s): S,E,H=at('upperarm_'+s),at('lowerarm_'+s),at('hand_'+s); a=(P-S)@norm(E-S)/np.linalg.norm(E-S); b=(P-E)@norm(H-E)/np.linalg.norm(H-E); return np.where(b>0,1+b,np.minimum(a,1)),(H-P)@norm(H-E)
def neckline(X,za,sl,back): x,y,z=X.T; wv=sm(.005,.055,y); return (np.abs(x-XC(z))-sl*(z-za))*(1-wv)+(back-z)*wv
def form(P,Q,A):
    """the calm form under a lined jacket: the chest is there, but the cloth goes over it in one curve"""
    z=P[:,2]; fx=np.clip(A*1.6+sm(1.30,1.39,z),0,1); body=smooth(P,Q,45,.6,fix=fx); L_=lap(Q,len(P)); N=normals(body,Q); e_=np.maximum(0,((P-body)*N).sum(1))*(A<.5)
    for _ in range(40): e_=e_+(L_@e_-e_)*.5
    body=body+N*(e_*1.7+.0010*(A<.5))[:,None]; return body,normals(body*(A<.5)[:,None]+P*(A>=.5)[:,None],Q)
def quiet():
    """what nobody sees under the jacket must not push through it"""
    from parts import Ground
    P,Q,w=suit(1); A=sum(w[:,i] for i,n in enumerate(names) if n.split('_')[0] in('upperarm','lowerarm','hand')); g=Ground((form(P,Q,A)[0],Q)); u=np.unique(bo); p=V[u]; m=(p[:,2]>1.02)&(p[:,2]<1.335)&(np.abs(p[:,0])<.165)&(p[:,1]<.03); u=u[m]; o,n,d=g.near(V[u]); k=d>-.003; V[u[k]]=o[k]-n[k]*.003
quiet()
def jacket(level=1):
    P,Q,w=suit(level); arm={s:sum(w[:,i] for i,n in enumerate(names) if n.endswith('_'+s) and n.split('_')[0] in('upperarm','lowerarm','hand')) for s in 'lr'}; A=arm['l']+arm['r']; x,y,z=P.T; t=np.zeros(len(P)); d=np.zeros(len(P))
    for s in 'lr': a,b=along(P,s); m=(x>0)==(s=='l'); t[m]=a[m]; d[m]=b[m]
    body,N=form(P,Q,A)
    ease=np.where(A>.5,.0045+.0030*sm(.2,.9,t)+.0045*sm(1.3,1.9,t),.0095+.0040*sm(1.12,1.0,z)); pad=np.exp(-((np.abs(x)-.150)/.040)**2)*sm(1.27,1.34,z)*sm(.25,.05,t); C=body+N*ease[:,None]+np.array([0,0,1.])*(.0070*pad)[:,None]; XP=skin(C,w,names,D)
    nk=neckline(XP,ZA,SL,1.437); ne=np.where((z>1.10)&(np.abs(x)<.17),nk,.2); hem=z-.93; h=np.where(A>.5,d+.020,np.minimum(hem+.05,ne+.020)); Q2,C2,w2,d2,A2,ne2,t2,hem2,P2=cut(C,Q,h,w,d,A,ne,t,hem,P); return C2,Q2,w2/w2.sum(1,keepdims=True),dict(d=d2,A=A2,neck=ne2,t=t2,hem=hem2,P=P2)
if __name__=='__main__':
    move,rest=34,16; ts=[min(1.,i/move) for i in range(move+rest)]; ease=[t*t*(3-2*t) for t in ts]; DS=[between(Bo,D,t) for t in ease]; C,Q,w,k=jacket(1); x,y,z=C.T; R=C.copy()
    for s in 'lr': S,E,H=at('upperarm_'+s),at('lowerarm_'+s),at('hand_'+s); m=(k['A']>.5)&((x>0)==(s=='l')); u=norm(H-S); R[m]+=np.maximum((C[m]-S)@u,0)[:,None]*u*.030
    pin=np.maximum.reduce([.6*sm(.015,-.008,k['neck'])*(k['A']<.5),.9*sm(.030,.010,k['d'])*(k['A']>.5),.72*sm(.62,.30,k['A']),.55*sm(1.30,1.36,z),.10*sm(.9,.5,k['t'])*(k['A']>.3),.05*(k['A']>.5)]); bf,bc=compact(bo,np.arange(len(V)))[0],np.unique(bo); body=[skin(V[bc],W[bc],names,d) for d in DS]
    a=.9; top=[DESK-.25*(1-sm(.5,1.,t)) for t in ts]; dk=np.array([[-a,-1.2,0],[a,-1.2,0],[a,-.215,0],[-a,-.215,0],[-a,-1.2,-.08],[a,-1.2,-.08],[a,-.215,-.08],[-a,-.215,-.08]]); dkf=np.array([[0,1,2],[0,2,3],[3,2,6],[3,6,7],[4,6,5],[4,7,6]]); desk=[dk+[0,0,q-.001] for q in top]
    ws=w.copy(); L_=lap(Q,len(C)); g_=(np.exp(-((k['A']-.5)/.35)**2)*.5)[:,None]
    for _ in range(25): ws=ws+(L_@ws-ws)*g_
    out=fall([skin(C,ws,names,d) for d in DS],Q,pin,[(body,bf),(desk,dkf)],rest=R,label='jacket',bend=30.,stiff=45.,shear=20.,mass=.4,gap=.002,own=.003,quality=6); pickle.dump(dict(rest=C,V=out,F=Q,W=w,k=k,body=body[-1],bf=bf),open('mar_jacket.pkl','wb'))
    if os.environ.get('LOOK'): import look; look.clear(); look.light(); look.mesh('b',body[-1],bf,(.6,.45,.35)); look.mesh('j',out,Q,(.20,.21,.24)); look.mesh('h',*OLD['MarshHead'],(.55,.38,.29)); c=(0,-.1,1.2); look.shot([((0,-4,1.45),c,-.80),((-3,-2.6,1.5),c,-.80),((3,-.3,1.3),c,-.80)],'/tmp/p.jpg',(640,640),12)
