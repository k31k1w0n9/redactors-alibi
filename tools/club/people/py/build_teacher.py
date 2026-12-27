"""Mr. Varga's clothes: shirt, knitted vest, trousers. build_teacher.py <poses.json> <out.bin>"""
from build import *; from teacher import *; from cloth import *; from drape import neat,outside,around
P2=('sit','stand')
class Wear:
    def __init__(s,p):
        s.p=p; s.R=rest(p); V,F,W=subdiv(p.V,p.faces('helper-tights'),p.W,1); s.V,s.F,s.W=V,F,W; J=p.J; b=ix; x,y,z=V.T; N=normals(V,F); r=x>0; s.skin=smooth(V,F,1,.5)-N*.0060
        arm=sum(W[:,b(k+q)] for k in ('upperarm','lowerarm','hand') for q in ('_r','_l')); isarm=arm>.5; limb=lambda n:np.where(r[:,None],(V-J[n+'_r'])@s.R[n+'_r'][:3,:3],(V-J[n+'_l'])@s.R[n+'_l'][:3,:3])
        ua,fa,th,ca=limb('upperarm'),limb('lowerarm'),limb('thigh'),limb('calf'); Lf=np.linalg.norm(J['hand_r']-J['lowerarm_r']); Lc=np.linalg.norm(J['foot_r']-J['calf_r']); ny=J['neck_01'][1]; a=np.arctan2(x/.14,-(z-.0)/.11); front=np.cos(a)
        # shirt: a little wide, narrow at the wrist
        h=np.where(isarm,np.where(fa[:,1]>.02,Lf-.002-fa[:,1],1.),np.minimum(y-(J['pelvis'][1]+.082),np.where(np.abs(x)<.12,ny+.004+.020*front*-1-y,1.))); d=np.where(isarm,.0045+.0045*sm(-.20,-.04,fa[:,1])*sm(Lf,.12,fa[:,1])-.0045*sm(Lf-.05,Lf-.02,fa[:,1]),.0030); Vs=smooth(V,F,4,.5,fix=arm*.4); W0=W; W=W.copy(); W[:,b('pelvis')]+=W[:,b('thigh_r')]+W[:,b('thigh_l')]; W[:,[b('thigh_r'),b('thigh_l')]]=0     # shirt and vest follow the hip, not the legs
        s.shirt=clip(Vs+N*d[:,None],F,h,[W,h[:,None],np.where(isarm,fa[:,1]-(Lf-.055),-.06)[:,None],np.where(isarm&(fa[:,1]<=.02),ua[:,1]-.025,np.where(isarm,.06,-.06))[:,None]],.007)
        # vest: no sleeves, a deep V in front
        yv=ny-.235; vee=np.where(front>.0,(y-yv)*.42,-1.); vee=np.where((front>0)&(y>yv),np.abs(x)-vee,1.); hole=(.30-arm)*.16; hole=np.where(isarm,-1.,np.minimum(hole,np.where(y>J['upperarm_r'][1]-.16,.158-np.abs(x)+.35*np.clip(y-J['upperarm_r'][1],0,.1),1.))); hem=y-(J['pelvis'][1]+.028); h=np.minimum(np.minimum(vee,hole),np.minimum(hem,np.where(np.abs(x)<.12,ny-.004-y+.02*np.clip(-front,0,1),1.))); Vv=smooth(V,F,7,.5); s.vest=clip(Vv+N*(.0095+.004*sm(1.10,1.0,y))[:,None],F,h,[W,h[:,None],hem[:,None]],.007)
        # trousers: straight legs
        top=J['pelvis'][1]+.090-y; h=np.where(isarm,-1.,np.minimum(top,np.where(y<.6,Lc-.012-ca[:,1],1.))); d=.0015+.0075*sm(.86,.62,y)+.0060*sm(.50,.34,y)+.0100*sm(.26,.08,y); Vt=smooth(V,F,6,.5); s.trousers=clip(Vt+N*d[:,None],F,h,[W0,h[:,None]],.007)
def settle_all(w,P,sits):
    from bcloth import fall,longer,soft as calmer
    B=calmer(move(w.skin,w.W,w.R,P),w.F,P); col=[(B,w.F)]; out={}
    if sits: z=np.array([[-.6,.4635,-.13],[.6,.4635,-.13],[.6,.4635,.4],[-.6,.4635,.4]]); col.append((z,np.array([[0,2,1],[0,3,2]])))
    for n,bend,cut,grav in (('trousers',7.,dict(arm=0.,leg=.045,body=0.),.6),('shirt',3.5,dict(arm=.075,leg=0.,body=.04),.6),('vest',30.,dict(arm=0.,leg=0.,body=.0),.4)):
        V,F,X=getattr(w,n); h=X[1][:,0]; low=V[:,1]<.5
        pin=np.where(low,0,sm(.03,.008,h)) if n=='trousers' else sm(.022,.006,h) if n=='shirt' else sm(.010,.0,h)*np.where(V[:,1]>1.30,.5,.12)
        out[n]=fall(n,V,F,X[0],pin,col,w.R,P,cut=longer(w,V,X[0],**cut),bend=bend,gravity=grav,steps=46,shrink=.0); col.append((out[n],F))
    return out
def collar(w):
    """a soft shirt collar that lies down, with two points in front"""
    ny=w.p.J['neck_01'][1]; an=rad(np.linspace(14,346,64)); A=np.degrees(np.minimum(an,2*np.pi-an)); f=np.cos(an); rx=.0665; rz=.0720; c=np.array([0,ny,-.018]); rows=[]; lo=smoothip(A,[14,40,90,180],[-.066,-.054,-.040,-.030]); base=smoothip(A,[14,60,120,180],[-.044,-.028,-.010,-.002]); hi=smoothip(A,[14,60,120,180],[-.022,-.006,.010,.017])
    ring=lambda y,o:np.stack([np.sin(an)*(rx+o),c[1]+y,c[2]-np.cos(an)*(rz+o+.012*np.clip(f,0,1))],1)
    for y,o in ((base-.012,.006),(base,.001),(hi*.6+base*.4,-.002),(hi,-.001),(hi+.0025,.0025),(hi-.001,.0065),(hi*.5+lo*.5,.0105),(lo,.0150),(lo-.0005,.0163),(lo*.6+hi*.4,.0125)): rows.append(ring(y,o))
    return grid(np.array(rows))
def one(a): want,block=a; return [(bake_open if thin else bake)(V,N,block,n=n) for V,N,n,thin in want]
def main(poses_file,path):
    import look,multiprocessing as mp; look.clear(); p=Person(**VARGA); w=Wear(p); R=w.R; Q=poses(poses_file); o=Out(path); H=Head(p); big=[]; N3=('trousers','shirt','vest'); Sm={n:loop(getattr(w,n)[1],len(getattr(w,n)[0])) for n in N3}; D={}
    for k in P2:
        r=np.load(f'/tmp/traw_{k}.npz'); d={}
        for n in N3:
            V,F,X=getattr(w,n); q=tau(r[n],F,2 if n!='vest' else 4); q=neat(q,F,X[1][:,0],.03,6 if n!='vest' else 12); S,F1=Sm[n]; d[n]=even(S@q,F1,8)
            if n!='vest': d[n]=folds.draw(d[n],F1,Q[k],folds.teacher(n,k,Q[k]),sm(.004,.02,rim_far(d[n],F1)))
        for n,under in (('vest',('shirt','trousers')),):
            S,F1=Sm[n]; q=d[n]; V0=S@getattr(w,n)[0]; A=around(F1,len(q))
            for u in under: Su,Fu=Sm[u]; q=outside(q,V0,d[u],normals(d[u],Fu),Su@getattr(w,u)[0],.0050,A,4)
            d[n]=even(q,F1,10)
        D[k]=d
    for n in N3:
        V,F,X=getattr(w,n); S,F1=Sm[n]; V=S@V; W=four(S@X[0])[2]; F2,e=thick(F1,len(V)); big.append((n,V,F1,F2,e,W,[S@q for q in X]))
    Vc,Fc=collar(w); Wc=np.zeros((len(Vc),len(BODY))); Wc[:,ix('spine_03')]=.72; Wc[:,ix('neck_01')]=.28
    hands={}
    for q in ('_r','_l'): h=Hand(p,q); V=h.pose(((22,34,20),(28,40,22),(32,42,24),(36,44,24)),1.,(14,0,14,10)); W=np.zeros((len(V),len(BODY))); W[:,ix('lowerarm'+q)]=h.W[:,-1]; W[:,ix('hand'+q)]=1-h.W[:,-1]; hands['hand'+q]=(V,h.F,four(W)[2])
    fl=p.J['foot_r'][1]; sk=(w.trousers[0]-p.J['foot_r'])[w.trousers[0][:,0]>0]; shoes={q:dict(shoe(fl,sg,-.066,.214)) for q,sg in (('_r',1),('_l',-1))}; nk=np.all(H.V[:,1][H.F]<-.030,1); up=np.all(H.V[:,1][H.F]>-.062,1); (hv,hf,hc),(bv,bf,bc)=H.strands()
    jobs=[]; seat=(np.array([[-.95,.462,-.10],[.95,.462,-.10],[.95,.462,.32],[-.95,.462,.32]]),np.array([[0,2,1],[0,3,2]]))
    for k in P2:
        P=Q[k]; block=[(D[k][n],Sm[n][1]) for n in N3]+[(move(Vc,Wc,R,P),Fc)]+[(move(v,W,R,P),f) for v,f,W in hands.values()]+[(at(P,'head',H.V),H.F[up]),(at(P,'head',bv),bf)]+[(at(P,'foot'+q,v),f) for q in shoes for v,f in (shoes[q]['upper'],shoes[q]['sole'])]+([seat] if k=='sit' else [])
        want=[]
        for n in N3: c=Sm[n][0].shape[1]; want.append((D[k][n][:c],normals(D[k][n],Sm[n][1])[:c],72,False))
        v=move(Vc,Wc,R,P); want.append((v,normals(v,Fc),40,True))
        for v,f,W in hands.values(): v=move(v,W,R,P); want.append((v,normals(v,f),40,False))
        v=move(H.V+p.J['head'],H.W,R,P); want.append((v+normals(v,H.F)*.004,normals(v,H.F),40,False)); M=P['head']; want.append((at(P,'head',H.V),H.N@M[:3,:3].T,56,False)); want.append((at(P,'head',bv),normals(at(P,'head',bv),bf),40,False)); jobs.append((want,block))
    with mp.get_context('fork').Pool(2) as pool: got=pool.map(one,jobs)
    def lamp(i,S=None,turn=None):
        q=[got[a][i] for a in (0,1)]
        if turn is not None: q=[np.concatenate([a[:,:1],a[:,1:]@Q[k][turn][:3,:3]],1) for a,k in zip(q,P2)]     # stiff things carry their light in their own frame
        q=[S@a if S is not None else a for a in q]; return pack([q[0],q[1],q[1]])
    def put(n,V,F,F2,e,W,S,posed,a,uv,deep=.0036):
        ex=lambda A:np.concatenate([A,A[e]]); N0=normals(V,F); rim=lambda v,m:np.concatenate([v,v[e]-m[e]*deep]); V0=rim(V,N0); sh={}
        for k in P2: v=posed[k]; m=normals(v,F); vr,nr=back(rim(v,m),ex(m),ex(W),Q[k],R); sh[k]=(vr-V0,nr-ex(N0))
        o.put(n,V0,F2,ex(N0),ex(W),ex(S),None,ex(uv),None,sh,ex(a))
    for i,(n,V,F,F2,e,W,X) in enumerate(big):
        x,y,z=V.T; an=np.arctan2(x/.14,-(z)/.11); S=np.full((len(V),8),.06); uv=np.stack([x,y],1); q=rim_far(V,F)
        if n=='shirt': S[:,0]=np.where(y<1.25,q-.010,.06); S[:,2]=X[2][:,0]; S[:,3]=X[3][:,0]
        if n=='vest': uv=np.stack([an*.125,y],1); S[:,0]=q-.018
        if n=='trousers': S[:,0]=np.where(y<.4,q-.028,.06)
        put(n,V,F,F2,e,W,S,{k:D[k][n] for k in P2},lamp(i,Sm[n][0]),uv,.0030)
    o.put('collar',Vc,Fc,None,Wc,None,light=lamp(3))
    V,F,W=w.V,w.F,w.W; V=smooth(V,F,3,.5); o.put('shadow',V-normals(V,F)*.008,F,None,four(W)[2])
    # skin: the head turns stiffly, the neck bends
    c=H.paint()
    def part(name,m,W=None,off=0.,a=None): u=np.unique(H.F[m]); new=-np.ones(len(H.V),int); new[u]=np.arange(len(u)); o.put(name,H.V[u]+(p.J['head'] if W is not None else 0)-H.N[u]*off,new[H.F[m]],H.N[u],None if W is None else four(W[u])[2],None,None,None,c[u],None,a[u])
    part('head',up,a=lamp(7,None,'head')); part('neck',nk,H.W,.0008,lamp(6))
    for i,(n,(V,F,W)) in enumerate(hands.items()): o.put(n,V,F,None,W,None,col=np.tile([.52,.345,.262],(len(V),1)),light=lamp(4+i))
    from scipy.spatial import cKDTree; la=lamp(8,None,'head'); o.put('hair_base',bv,bf,col=bc,light=la); o.put('hair',hv,hf,col=hc,light=la[cKDTree(bv).query(hv)[1]]); lh=lamp(7,None,'head'); v,f=H.brows(); o.put('brows',v,f,col=np.tile([.60,.60,.61],(len(v),1)),light=lh[cKDTree(H.V).query(v)[1]]); v,f=H.glasses(); o.put('glasses',v,f)
    for (e,V,F,k),q in zip(H.eyeballs(),('_r','_l')): o.put('eye'+q,V,F,None,None,None,None,None,k*.8)
    own=lambda L,far=.10:[pack([q]*3) for q in [bake_open(V,normals(V,F),L,far=far,n=48,eps=.002) for V,F in L]]
    for q,sg in (('_r',1),('_l',-1)): S=shoes[q]; V,F=join(S['upper'],S['laces']); vs,fs=S['sole']; aa=own([(V,F),(vs,fs)],.06); o.put('shoe'+q,V,F,light=aa[0]); o.put('sole'+q,vs,fs,light=aa[1])
    print(o.sum)
if __name__=='__main__':
    if sys.argv[1]=='settle': # one pose at a time, so that both can run beside each other
        w=Wear(Person(**VARGA)); k=sys.argv[3]; np.savez(f'/tmp/traw_{k}.npz',**settle_all(w,poses(sys.argv[2])[k],k=='sit'))
    else: main(sys.argv[1],sys.argv[2])
