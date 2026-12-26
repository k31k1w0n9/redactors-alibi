"""Mr. Varga's clothes: shirt, knitted vest, trousers. build_teacher.py <poses.json> <out.bin>"""
from build import *; from teacher import *; from cloth import *; from drape import soft,PartOf,neat,calm,outside,around
P2=('sit','stand')
class Wear:
    def __init__(s,p):
        s.p=p; s.R=rest(p); V,F,W=subdiv(p.V,p.faces('helper-tights'),p.W,2); s.V,s.F,s.W=V,F,W; J=p.J; b=ix; x,y,z=V.T; N=normals(V,F); r=x>0
        arm=sum(W[:,b(k+q)] for k in ('upperarm','lowerarm','hand') for q in ('_r','_l')); isarm=arm>.5; limb=lambda n:np.where(r[:,None],(V-J[n+'_r'])@s.R[n+'_r'][:3,:3],(V-J[n+'_l'])@s.R[n+'_l'][:3,:3])
        ua,fa,th,ca=limb('upperarm'),limb('lowerarm'),limb('thigh'),limb('calf'); Lf=np.linalg.norm(J['hand_r']-J['lowerarm_r']); Lc=np.linalg.norm(J['foot_r']-J['calf_r']); ny=J['neck_01'][1]; a=np.arctan2(x/.14,-(z-.0)/.11); front=np.cos(a)
        # shirt
        h=np.where(isarm,np.where(fa[:,1]>.02,Lf-.004-fa[:,1],1.),np.minimum(y-(J['pelvis'][1]+.045),np.where(np.abs(x)<.12,ny+.004+.020*front*-1-y,1.))); d=np.where(isarm,.0125,.0105)+.003*sm(.03,.0,np.abs(fa[:,1])); Vs=smooth(V,F,14,.5,fix=arm*.4); W0=W; W=W.copy(); W[:,b('pelvis')]+=W[:,b('thigh_r')]+W[:,b('thigh_l')]; W[:,[b('thigh_r'),b('thigh_l')]]=0     # shirt and vest follow the hip, not the legs
        s.shirt=clip(Vs+N*d[:,None],F,h,[W,h[:,None],np.where(isarm,fa[:,1]-(Lf-.055),-.06)[:,None],np.where(isarm&(fa[:,1]<=.02),ua[:,1]-.035,np.where(isarm,.06,-.06))[:,None]])
        # vest: no sleeves, a deep V in front
        yv=ny-.235; vee=np.where(front>.0,(y-yv)*.62,-1.); vee=np.where((front>0)&(y>yv),np.abs(x)-vee,1.); hole=(.30-arm)*.16; hole=np.where(isarm,-1.,np.minimum(hole,np.where(y>J['upperarm_r'][1]-.16,.158-np.abs(x)+.35*np.clip(y-J['upperarm_r'][1],0,.1),1.))); hem=y-(J['pelvis'][1]+.034); h=np.minimum(np.minimum(vee,hole),np.minimum(hem,np.where(np.abs(x)<.12,ny-.004-y+.02*np.clip(-front,0,1),1.))); Vv=smooth(V,F,22,.5); s.vest=clip(Vv+N*(.0185+.008*sm(1.10,1.0,y))[:,None],F,h,[W,h[:,None],hem[:,None]])
        # trousers
        top=J['pelvis'][1]+.090-y; h=np.where(isarm,-1.,np.minimum(top,np.where(y<.6,Lc-.018-ca[:,1],1.))); d=.010+.011*sm(.95,.75,y)+.013*sm(.60,.40,y)+.010*sm(.30,.10,y); Vt=smooth(V,F,20,.5); s.trousers=clip(Vt+N*d[:,None],F,h,[W0,h[:,None],np.where(y<.8,np.where(th[:,2]*0+ca[:,1]>0,ca[:,0],th[:,0]),.06)[:,None]*0+.06])
def settle_all(w,P):
    B=move(w.V,w.W,w.R,P); B=soft(B,w,P); BN=normals(B,w.F); out={}; col=[B]; cn=[BN]; cr=[w.V]
    for n,gap,base,slack,g in (('trousers',.0050,.014,1.03,.0007),('shirt',.0042,.014,1.03,.0005),('vest',.0080,.03,1.0,.0003)):
        V,F,X=getattr(w,n); h=X[1][:,0]; pin=np.maximum(base,.5*sm(.012,0,h)); 
        if n=='trousers': pin=np.maximum(base,np.where(V[:,1]>.8,.8*sm(.03,.0,h),.18*sm(.03,0,h)))
        T=move(V,X[0],w.R,P); T=soft(T,PartOf(V,F),P); q=settle(V,T,F,pin,T,np.concatenate(col),np.concatenate(cn),gap,90,extra_len=lambda E,r:slack,quiet=True); A=around(F,len(q)); more=.009*sm(.12,.01,V[:,1]-(w.p.J['pelvis'][1]+.034)) if n=='vest' else 0.; q=neat(q,F,h,.05 if n=='vest' else .03,20 if n=='vest' else 8); q=calm(q,F,V,np.concatenate(col),np.concatenate(cn),np.concatenate(cr),gap+.0015+more,14); q=neat(q,F,h,.03 if n=='vest' else .02,12 if n=='vest' else 5); q=outside(q,V,np.concatenate(col),np.concatenate(cn),np.concatenate(cr),gap+more,A,4); out[n]=q
        if n!='vest': hold=V[:,1]>.80; col.append(q[hold]); cn.append(normals(q,F)[hold]); cr.append(V[hold])
    return out
def collar(w):
    """a soft shirt collar that lies down, with two points in front"""
    ny=w.p.J['neck_01'][1]; an=rad(np.linspace(14,346,64)); A=np.degrees(np.minimum(an,2*np.pi-an)); f=np.cos(an); rx=.0665; rz=.0720; c=np.array([0,ny,-.018]); rows=[]; lo=smoothip(A,[14,40,90,180],[-.060,-.048,-.030,-.016]); base=smoothip(A,[14,60,120,180],[-.040,-.022,.002,.014]); hi=smoothip(A,[14,60,120,180],[-.016,.004,.026,.036])
    ring=lambda y,o:np.stack([np.sin(an)*(rx+o),c[1]+y,c[2]-np.cos(an)*(rz+o+.012*np.clip(f,0,1))],1)
    for y,o in ((base-.012,.006),(base,.001),(hi*.6+base*.4,-.002),(hi,-.001),(hi+.0025,.0025),(hi-.001,.0065),(hi*.5+lo*.5,.0125),(lo,.0200),(lo-.0005,.0215),(lo*.6+hi*.4,.0150)): rows.append(ring(y,o))
    return grid(np.array(rows))
def main(poses_file,path):
    import look; look.clear(); p=Person(**VARGA); w=Wear(p); R=w.R; Q=poses(poses_file); o=Out(path); H=Head(p); D={k:{n:np.load(f'/tmp/tsim_{k}_{n}.npy') for n in ('trousers','shirt','vest')} for k in P2}; big=[]
    for n in ('trousers','shirt','vest'):
        V,F,X=getattr(w,n); W=four(X[0])[2]; F2,e=thick(F,len(V)); big.append((n,V,F,F2,e,W,X))
    ao=[shade([(D[k][n],F,normals(D[k][n],F)) for n,V,F,F2,e,W,X in big],20) for k in P2]
    def put(n,V,F,F2,e,W,S,posed,a,uv,deep=.0036):
        ex=lambda A:np.concatenate([A,A[e]]); N0=normals(V,F); rim=lambda v,m:np.concatenate([v,v[e]-m[e]*deep]); V0=rim(V,N0); sh={}
        for k in P2: v=posed[k]; m=normals(v,F); vr,nr=back(rim(v,m),ex(m),ex(W),Q[k],R); sh[k]=(vr-V0,nr-ex(N0))
        o.put(n,V0,F2,ex(N0),ex(W),ex(S),ex(a),ex(uv),None,sh)
    for i,(n,V,F,F2,e,W,X) in enumerate(big):
        x,y,z=V.T; an=np.arctan2(x/.14,-(z)/.11); S=np.full((len(V),8),.06); a=np.minimum(ao[0][i],ao[1][i])*.4+(ao[0][i]+ao[1][i])*.3; uv=np.stack([x,y],1)
        if n=='shirt': S[:,0]=X[1][:,0]-.010; S[:,2]=X[2][:,0]; S[:,3]=X[3][:,0]
        if n=='vest': uv=np.stack([an*.125,y],1); S[:,0]=X[1][:,0]-.020; S[:,1]=X[2][:,0]-.055
        if n=='trousers': S[:,0]=X[1][:,0]-.030
        put(n,V,F,F2,e,W,S,{k:D[k][n] for k in P2},a,uv,.0030 if n=='vest' else .0036)
    Vc,Fc=collar(w); t=Stick(w.shirt[0],w.shirt[1],normals(w.shirt[0],w.shirt[1]),Vc,0.); W=np.zeros((len(Vc),len(BODY))); W[:,ix('spine_03')]=.65; W[:,ix('neck_01')]=.35; o.put('collar',Vc,Fc,None,W,np.full((len(Vc),8),.06),np.full(len(Vc),.9))
    V,F,W=subdiv(p.V,p.faces('helper-tights'),p.W,1); V=smooth(V,F,6,.5); o.put('shadow',V-normals(V,F)*.013,F,None,four(W)[2])
    # skin: the head turns stiffly, the neck bends
    c=H.paint(); y=H.V[:,1]; a=.5+.5*shade([(H.V,H.F,H.N)],24,.05)[0]; up=np.all(y[H.F]>-.062,1); 
    def part(name,m,W=None,off=0.): u=np.unique(H.F[m]); new=-np.ones(len(H.V),int); new[u]=np.arange(len(u)); o.put(name,H.V[u]+(p.J['head'] if W is not None else 0)-H.N[u]*off,new[H.F[m]],H.N[u],None if W is None else four(W[u])[2],np.full((len(u),8),.06),a[u],None,c[u])
    part('head',up); part('neck',np.all(H.V[:,1][H.F]<-.030,1),H.W,.0008)
    for q in ('_r','_l'):
        h=Hand(p,q); V=h.pose(LOOSE,3,(6,0,8,6)); W=np.zeros((len(V),len(BODY))); W[:,ix('lowerarm'+q)]=h.W[:,-1]; W[:,ix('hand'+q)]=1-h.W[:,-1]; N=normals(V,h.F); o.put('hand'+q,V,h.F,N,four(W)[2],np.full((len(V),8),.06),shade([(V,h.F,N)],24,.05)[0],None,np.tile([.50,.285,.195],(len(V),1)))
    (v,f,k),(bv,bf)=H.strands(); o.put('hair',v,f,None,None,None,None,None,k); o.put('hair_base',bv,bf,None,None,None,None,None,np.tile([.36,.37,.39],(len(bv),1))); v,f=H.brows(); o.put('brows',v,f,None,None,None,None,None,np.tile([.60,.60,.61],(len(v),1))); v,f=H.glasses(); o.put('glasses',v,f)
    for (e,V,F,k),q in zip(H.eyeballs(),('_r','_l')): o.put('eye'+q,V,F,None,None,None,None,None,k)
    fl=p.J['foot_r'][1]
    for q,sg in (('_r',1),('_l',-1)):
        S=dict(shoe(fl,sg,-.066,.214)); V,F=join(S['upper'],S['laces'],S['rim']); N=normals(V,F); vs,fs=S['sole']; aa=shade([(V,F,N),(vs,fs,normals(vs,fs))],20,.05); o.put('shoe'+q,V,F,N,None,np.full((len(V),8),.06),aa[0]); o.put('sole'+q,vs,fs,None,None,None,aa[1])
    print(o.sum)
if __name__=='__main__':
    if sys.argv[1]=='settle': # one pose at a time, so that both can run beside each other
        import look; look.clear(); w=Wear(Person(**VARGA)); k=sys.argv[3]
        for n,v in settle_all(w,poses(sys.argv[2])[k]).items(): np.save(f'/tmp/tsim_{k}_{n}.npy',v)
    else: main(sys.argv[1],sys.argv[2])
