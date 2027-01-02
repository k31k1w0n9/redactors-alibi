"""Reyes: the jacket falls over his body while his arms go to the desk"""
from rbody import *; import sys,pickle
V,X,F,G,T,FT,Bo,names,W,D=make(); ti=tris([f for f,g in zip(F,G) if g=='helper-tights']); bo=tris([f for f,g in zip(F,G) if g=='body']); I=names.index; at=lambda b:np.asarray(Bo[b]['h'])
ZB,SL=1.085,.205                      # the jacket closes here; how the front opens above it
VE=lambda z:SL*(z-ZB)
def suit(level):
    F0,V0,W0=compact(ti,V,W)
    for _ in range(level): V0,F0,W0=loop(V0,F0,W0)
    return V0,F0,W0/W0.sum(1,keepdims=True)
def along(P,s): S,E,H=at('upperarm_'+s),at('lowerarm_'+s),at('hand_'+s); a=(P-S)@norm(E-S)/np.linalg.norm(E-S); b=(P-E)@norm(H-E)/np.linalg.norm(H-E); return np.where(b>0,1+b,np.minimum(a,1)),(H-P)@norm(H-E)
def jacket(level=1):
    P,Q,w=suit(level); arm={s:sum(w[:,i] for i,n in enumerate(names) if n.endswith('_'+s) and n.split('_')[0] in('upperarm','lowerarm','hand')) for s in 'lr'}; A=arm['l']+arm['r']; x,y,z=P.T; t=np.zeros(len(P)); d=np.zeros(len(P))
    for s in 'lr': a,b=along(P,s); m=(x>0)==(s=='l'); t[m]=a[m]; d[m]=b[m]
    body=smooth(P,Q,60,.6,fix=np.clip(A*1.6+sm(1.27,1.36,z),0,1)); N=normals(P,Q)
    ease=np.where(A>.5,.0085+.0035*sm(.2,.9,t)+.0040*sm(1.3,1.9,t),.0135+.0060*sm(1.22,1.05,z)); pad=np.exp(-((np.abs(x)-.150)/.045)**2)*sm(1.25,1.32,z)*sm(.25,.05,t)   # the pad on the shoulder: squarer
    C=body+N*ease[:,None]+np.array([0,0,1.])*(.0085*pad)[:,None]; wv=sm(-.022,.022,y); neck=(np.abs(x)-VE(z))*(1-wv)+(1.412-z)*wv; hem=z-.90; ne=np.where((z>1.04)&(np.abs(x)<.16),neck,.2); h=np.where(A>.5,d+.020,np.minimum(hem+.05,ne+.020))
    Q2,C2,w2,d2,A2,ne2,t2,hem2,P2=cut(C,Q,h,w,d,A,ne,t,hem,P); return C2,Q2,w2/w2.sum(1,keepdims=True),dict(d=d2,A=A2,neck=ne2,t=t2,hem=hem2,P=P2)
if __name__=='__main__':
    move,rest=34,16; ts=[min(1.,i/move) for i in range(move+rest)]; ease=[t*t*(3-2*t) for t in ts]; DS=[between(Bo,D,t) for t in ease]; C,Q,w,k=jacket(int(sys.argv[1]) if len(sys.argv)>1 else 1); x,y,z=C.T; print('jacket',len(C),len(Q)); R=C.copy()
    for s in 'lr': S,E,H=at('upperarm_'+s),at('lowerarm_'+s),at('hand_'+s); m=(k['A']>.5)&((x>0)==(s=='l')); u=norm(H-S); R[m]+=np.maximum((C[m]-S)@u,0)[:,None]*u*.030
    pin=np.maximum.reduce([.6*sm(.015,-.008,k['neck'])*(k['A']<.5),.9*sm(.030,.010,k['d'])*(k['A']>.5),.72*sm(.62,.30,k['A']),.55*sm(1.27,1.33,z),.10*sm(.9,.5,k['t'])*(k['A']>.3),.05*(k['A']>.5)]); bf,bc=compact(bo,np.arange(len(V)))[0],np.unique(bo); body=[skin(V[bc],W[bc],names,d) for d in DS]
    a=.9; top=[DESK-.25*(1-sm(.5,1.,t)) for t in ts]; dk=np.array([[-a,-1.2,0],[a,-1.2,0],[a,-.215,0],[-a,-.215,0],[-a,-1.2,-.08],[a,-1.2,-.08],[a,-.215,-.08],[-a,-.215,-.08]]); dkf=np.array([[0,1,2],[0,2,3],[3,2,6],[3,6,7],[4,6,5],[4,7,6]]); desk=[dk+[0,0,q-.001] for q in top]
    ws=w.copy(); L_=lap(Q,len(C)); g_=(np.exp(-((k['A']-.5)/.35)**2)*.5)[:,None]
    for _ in range(25): ws=ws+(L_@ws-ws)*g_ # the chest and the sleeve share the pull at the seam
    out=fall([skin(C,ws,names,d) for d in DS],Q,pin,[(body,bf),(desk,dkf)],rest=R,label='jacket',bend=34.,stiff=45.,shear=20.,mass=.4,gap=.002,own=.003,quality=6); pickle.dump(dict(rest=C,V=out,F=Q,W=w,k=k,body=body[-1],bf=bf),open('rey_jacket.pkl','wb'))
    if os.environ.get('LOOK'): import look; look.clear(); look.light(); look.mesh('b',body[-1],bf,(.6,.45,.35)); look.mesh('j',out,Q,(.20,.21,.24)); c=(0,-.1,1.2); look.shot([((0,-4,1.45),c,-.80),((-3,-2.6,1.5),c,-.80),((3,-.3,1.3),c,-.80)],'/tmp/p.jpg',(640,640),12)
