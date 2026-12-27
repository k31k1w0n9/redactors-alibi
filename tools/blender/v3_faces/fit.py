"""finds the sliders that give the OLD face again, but with the real bones of the body data under it. python3 fit.py reyes -> fit_reyes.npz"""
from people import *; from scipy.optimize import nnls; from scipy.spatial import cKDTree
PAIR=['cheek/*-cheek-bones-incr','cheek/*-cheek-bones-decr','cheek/*-cheek-inner-incr','cheek/*-cheek-inner-decr','cheek/*-cheek-volume-incr','cheek/*-cheek-volume-decr','cheek/*-cheek-trans-up','cheek/*-cheek-trans-down','eyes/*-eye-push1-in','eyes/*-eye-push1-out','eyes/*-eye-height2-incr','eyes/*-eye-height2-decr']
ONE=['head/head-'+k for k in ('oval','round','rectangular','square','triangular','invertedtriangular','diamond','scale-depth-incr','scale-depth-decr','scale-horiz-incr','scale-horiz-decr','scale-vert-incr','scale-vert-decr','fat-incr','fat-decr','back-scale-depth-incr','back-scale-depth-decr')]+['chin/chin-'+k for k in ('width-incr','width-decr','height-incr','height-decr','bones-incr','bones-decr','prominent-incr','prominent-decr','jaw-drop-incr','jaw-drop-decr','prognathism-incr','prognathism-decr','triangle')]+['nose/nose-'+k for k in ('scale-vert-incr','scale-vert-decr','scale-horiz-incr','scale-horiz-decr','scale-depth-incr','scale-depth-decr','trans-up','trans-down','trans-forward','trans-backward','greek-incr','greek-decr','hump-incr','hump-decr','width1-incr','width1-decr','width2-incr','width2-decr','width3-incr','width3-decr','point-up','point-down','point-width-incr','point-width-decr','base-up','base-down','volume-incr','volume-decr','curve-convex','curve-concave')]+['mouth/mouth-'+k for k in ('trans-up','trans-down','trans-forward','trans-backward','scale-horiz-incr','scale-horiz-decr','scale-vert-incr','scale-vert-decr','scale-depth-incr','scale-depth-decr','upperlip-volume-incr','upperlip-volume-decr','lowerlip-volume-incr','lowerlip-volume-decr')]+['forehead/forehead-'+k for k in ('nubian-incr','nubian-decr','scale-vert-incr','scale-vert-decr','temple-incr','temple-decr','trans-forward','trans-backward')]+['eyebrows/eyebrows-trans-'+k for k in ('up','down','forward','backward')]+['neck/measure-neck-circ-incr','neck/measure-neck-circ-decr']
def headV(p):
    h=p.J['head']; V,F,_=subdiv(p.V,FQ,np.ones((len(p.V),1)),2); return V-h
def basis(old=.05,thin=.7):
    f=f'/root/work/faces/basis_{old}_{thin}.npz'
    if not os.path.exists(f):
        b,_,e=head(make(old=old,thin=thin)); D=[]; N=[]
        for n in PAIR+ONE: s=two(n,1.) if '*' in n else [(n,1.)]; v=headV(make(old=old,thin=thin,shape=s)); D.append((v-b).astype(np.float32)); N.append(n)
        np.savez(f,b=b,D=np.array(D),N=N,e0=e[0][0],r=e[0][1])
    return np.load(f)
def surf(V,F):
    T=BVHTree.FromPolygons(V.tolist(),F.tolist()); return lambda P:[(lambda h:(h[0],h[1]))(T.find_nearest(Vector(p))) for p in P.tolist()]
def fit(who,eo,use,rounds=10,lam=.012,known=()):
    """use(V) -> weight per point: where the old face counts"""
    O,_=old_parts(who); oh=next(v for k,v in O.items() if k.endswith('Head')); near=surf(oh['V'],oh['F']); Z=basis(); b,D,N=Z['b'].astype(float),Z['D'],list(Z['N']); d=eo-Z['e0']; b=b+d; w=np.zeros(len(N)); T=Topo(PL['F'],len(b)); r=np.random.default_rng(1); W0=use(b); idx=np.nonzero(W0>.02)[0]; idx=r.choice(idx,min(5000,len(idx)),False)
    kp=[(int(i),np.array(p),k) for i,p,k in known]
    for it in range(rounds):
        V=b+np.tensordot(w,D,1); n=T.vn(V); H=near(V[idx]); q=np.array([h[0] for h in H]); m=np.array([h[1] for h in H]); m*=np.sign((m*n[idx]).sum(1))[:,None]; ok=((m*n[idx]).sum(1)>.5)&(np.linalg.norm(q-V[idx],axis=1)<.02); g=W0[idx]*ok
        A=np.einsum('kij,ij->ik',D[:,idx],m)*g[:,None]; y=((q-b[idx])*m).sum(1)*g; A2=np.einsum('kij->ijk',D[:,idx]).reshape(-1,len(N))*.12*np.repeat(g,3)[:,None]; y2=((q-b[idx])*.12*g[:,None]).reshape(-1); R=[A,A2,np.eye(len(N))*lam]; Y=[y,y2,np.zeros(len(N))]
        for i,p,k in kp: R.append(D[:,i].T*k); Y.append((p-b[i])*k)
        w=nnls(np.concatenate(R),np.concatenate(Y))[0].clip(0,1.3); print(it,'mean miss mm',round(float(np.abs(((q-V[idx])*m).sum(1)*g).sum()/g.sum()*1e3),3))
    return b+np.tensordot(w,D,1),w,N,oh,near,T
if __name__=='__main__':
    who=sys.argv[1]; eo=np.array([.0288,.0408,-.0773]); M_=masks()
    def use(V): z=V[:,2]; y=V[:,1]; return sm(.035,-.03,z)*sm(-.085,-.070,y)*sm(.125,.10,y)*(1-M_['ear']).clip(0,1)*sm(1.0,1.25,np.min([np.linalg.norm(V-eo*[s,1,1],axis=1) for s in (1,-1)],0)/.0157)
    O,_=old_parts(who); oh=O['ReyesHead']; V=oh['V']; f=np.abs(V[:,0])<.004
    prof=[(y,V[f&(np.abs(V[:,1]-y)<.0015)][:,2].min()) for y in np.arange(-.075,.10,.003) if (f&(np.abs(V[:,1]-y)<.0015)).any()]; print('old profile',[(round(a*1e3),round(b*1e3,1)) for a,b in prof])
    V,w,N,oh,near,T=fit(who,eo,use); print([(n.split('/')[1],round(float(a),2)) for a,n in sorted(zip(w,N),reverse=True) if a>.03]); np.savez(f'/root/work/faces/fit_{who}.npz',V=V,w=w,N=N)
    f=np.abs(V[:,0])<.004; print('new profile',[(round(y*1e3),round(V[f&(np.abs(V[:,1]-y)<.0015)][:,2].min()*1e3,1)) for y,_ in prof if (f&(np.abs(V[:,1]-y)<.0015)).any()])
