"""Mr. Varga's clothes: shirt, knitted vest, trousers. build_teacher.py <poses.json> <out.bin>"""
from build import *; from teacher import *; from cloth import *; from drape import neat,outside,around,untangle
from old_head import old_man as varga, OldHead as Head
P2=('sit','stand'); OPEN=25. # the shirt is open in front: here the collar starts, in degrees
class Wear:
    def __init__(s,p):
        s.p=p; s.R=rest(p); V,F,W=subdiv(p.V,p.faces('helper-tights'),p.W,1); s.V,s.F,s.W=V,F,W; J=p.J; b=ix; x,y,z=V.T; N=normals(V,F); r=x>0; s.skin=smooth(V,F,1,.5)-N*.0060
        arm=sum(W[:,b(k+q)] for k in ('upperarm','lowerarm','hand') for q in ('_r','_l')); isarm=arm>.5; limb=lambda n:np.where(r[:,None],(V-J[n+'_r'])@s.R[n+'_r'][:3,:3],(V-J[n+'_l'])@s.R[n+'_l'][:3,:3])
        ua,fa,th,ca=limb('upperarm'),limb('lowerarm'),limb('thigh'),limb('calf'); Lf=np.linalg.norm(J['hand_r']-J['lowerarm_r']); Lc=np.linalg.norm(J['foot_r']-J['calf_r']); ny=J['neck_01'][1]; a=np.arctan2(x/.14,-(z-.0)/.11); front=np.cos(a)
        # shirt: a little wide, narrow at the wrist
        h=np.where(isarm,np.where(fa[:,1]>.02,Lf-.002-fa[:,1],1.),np.minimum(y-(J['pelvis'][1]+.082),np.where(np.abs(x)<.12,np.where(front>0,np.minimum(ny+.004-.006*front-y,(ny-.105+np.abs(x)*1.9-y)*.47),ny+.004-.006*front-y),1.))); d=np.where(isarm,.0085+.0150*sm(-.22,-.05,fa[:,1])*sm(Lf+.01,.15,fa[:,1])-.0070*sm(Lf-.060,Lf-.030,fa[:,1]),.0045+.0040*sm(ny-.02,ny-.16,y)); Vs=smooth(V,F,4,.5,fix=arm*.4); W0=W; W=W.copy(); W[:,b('pelvis')]+=W[:,b('thigh_r')]+W[:,b('thigh_l')]; W[:,[b('thigh_r'),b('thigh_l')]]=0     # shirt and vest follow the hip, not the legs
        k_=sm(.156,.208,np.abs(x))[:,None]*np.ones(2)
        for q in ('_r','_l'): j=[b('upperarm'+q),b('lowerarm'+q)]; lost=(W[:,j]*(1-k_)).sum(1); W[:,j]*=k_; W[:,b('clavicle'+q)]+=lost*.35; W[:,b('spine_03')]+=lost*.65     # what lies under the vest stays there when an arm goes up
        s.shirt=clip(Vs+N*d[:,None],F,h,[W,h[:,None],np.where(isarm,fa[:,1]-(Lf-.055),-.06)[:,None],np.where(isarm&(fa[:,1]<=.02),ua[:,1]-.025,np.where(isarm,.06,-.06))[:,None]],.007)
        # vest: no sleeves, a deep V in front
        yv=ny-.215; turn=sm(.35,-.35,front); wide=(y-yv)*.345*(1-turn)+.090*turn; wide=wide-.010*np.logaddexp(0,(wide-.074)/.010); vee=np.where(((front>-.35)&(y>yv-.03))|(y>ny-.10),np.hypot(x,(z+.018)*turn)-wide,1.); hole=(.42-arm)*.16; hole=np.where(isarm,-1.,np.minimum(hole,np.where(y>J['upperarm_r'][1]-.16,.171-np.abs(x)+.35*np.clip(y-J['upperarm_r'][1],0,.1),1.))); hem=y-(J['pelvis'][1]+np.interp(front,[-1,-.2,.6,1],[-.034,-.046,-.012,.008])); h=np.minimum(np.minimum(vee,hole),hem); Vv=smooth(V,F,7,.5); s.vest=clip(Vv+N*(.0095+.004*sm(.128,.028,y-J['pelvis'][1]))[:,None],F,h,[W,h[:,None],hem[:,None]],.007)
        # trousers: straight legs
        top=J['pelvis'][1]+.090-y; h=np.where(isarm,-1.,np.minimum(top,np.where(y<J['calf_r'][1]+.07,Lc-.020-ca[:,1],1.))); d=.0030+.0085*sm(.33,.09,y-J['calf_r'][1])+.0070*sm(-.05,-.20,y-J['calf_r'][1])+.0110*sm(.24,.08,y); Vt=smooth(V,F,6,.5); s.trousers=clip(Vt+N*d[:,None],F,h,[W0,h[:,None]],.007)
def settle_all(w,P,sits):
    from bcloth import fall,longer,soft as calmer
    B=calmer(move(w.skin,w.W,w.R,P),w.F,P); col=[(B,w.F)]; out={}
    if sits: z=np.array([[-.6,.5005,-.163],[.6,.5005,-.163],[.6,.5005,.437],[-.6,.5005,.437]]); col.append((z,np.array([[0,2,1],[0,3,2]])))
    for n,bend,cut,grav in (('trousers',6.,dict(arm=0.,leg=.055,body=0.),.7),('shirt',1.8,dict(arm=.150,leg=0.,body=.05),.8),('vest',30.,dict(arm=0.,leg=0.,body=.0),.4)):
        V,F,X=getattr(w,n); h=X[1][:,0]; low=V[:,1]<w.p.J['calf_r'][1]+.02
        pin=np.where(low,0,sm(.03,.008,h)) if n=='trousers' else sm(.022,.006,h) if n=='shirt' else sm(.010,.0,h)*np.where(V[:,1]>w.p.J['neck_01'][1]-.22,.5,.12)
        out[n]=fall(n,V,F,X[0],pin,col,w.R,P,cut=longer(w,V,X[0],**cut),bend=bend,gravity=grav,steps=46,shrink=.0); col.append((out[n],F))
    return out
def collar(w):
    """a soft shirt collar that lies down, with two points in front"""
    ny=w.p.J['neck_01'][1]; an=rad(np.linspace(OPEN,360-OPEN,64)); A=np.degrees(np.minimum(an,2*np.pi-an)); f=np.cos(an); c=np.array([0,ny,-.018]); rows=[]; lo=smoothip(A,[OPEN,48,90,135,180],[-.118,-.086,-.054,-.040,-.036]); base=smoothip(A,[OPEN,62,120,180],[-.072,-.030,-.002,.006]); hi=smoothip(A,[OPEN,62,110,150,180],[-.052,.000,.022,.018,.018]); near=1-.62*sm(105,145,A)
    # as wide as the neck, so that it lies flat
    fb=np.unique([i for q in w.p.faces('body') for i in q]); B=w.p.V[fb]; B=B[(np.abs(B[:,1]-ny-.004)<.024)&(np.abs(B[:,0])<.085)&(np.abs(B[:,2]-c[2])<.095)]; ba=np.arctan2(B[:,0],-(B[:,2]-c[2]))%(2*np.pi); br=np.hypot(B[:,0],B[:,2]-c[2]); R_=[]
    for q in an: m=np.abs(np.arctan2(np.sin(ba-q),np.cos(ba-q)))<.30; R_.append(np.percentile(br[m],70))
    R_=np.convolve(np.r_[[R_[0]]*5,R_,[R_[-1]]*5],np.ones(11)/11,'valid'); print('neck',R_.min().round(4),R_.max().round(4))
    def ring(y,o,k=1.): a_=np.pi+(an-np.pi)*k; q=np.interp(a_,an,R_)+o*near; return np.stack([np.sin(a_)*q,c[1]+y,c[2]-np.cos(a_)*(q+.006*np.clip(np.cos(a_),0,1))],1)      # k: the points of the collar go to the sides, not down in the middle
    for y,o,k in ((base-.012,.0065,1.),(base,.0040,1.),(hi*.6+base*.4,.0025,1.),(hi,.0025,1.),(hi+.0022,.0048,.995),(hi-.001,.0078,.985),(hi*.5+lo*.5,.0112,.930),(lo,.0150,.870),(lo-.0005,.0160,.872),(lo*.6+hi*.4,.0125,.915)): rows.append(ring(y,o,k))
    return grid(np.array(rows))
def one(a): want,block=a; return [(bake_open if thin else bake)(V,N,block,n=n) for V,N,n,thin in want]
def main(poses_file,path):
    import look,multiprocessing as mp; look.clear(); import pickle; p=varga(); hip=p.J['pelvis'][1]; w=Wear(p); w.__dict__.update(pickle.load(open('/tmp/tcut_sit.pkl','rb'))); R=w.R;       # the cut of the clothes that fell: the face can change later
    for n in ('shirt','vest'): # cloth on the shoulders doesn't follow the neck, so the shirt stays under the vest when he looks down
        W_=getattr(w,n)[2][0]; j=[ix('neck_01'),ix('head')]; print(n,'neck',W_[:,j].max(0)); lost=.75*W_[:,j].sum(1); W_[:,j]*=.25; W_[:,ix('spine_03')]+=lost
    Q=poses(poses_file); o=Out(path); H=Head(p); big=[]; N3=('trousers','shirt','vest'); Sm={n:loop(getattr(w,n)[1],len(getattr(w,n)[0])) for n in N3}; D={}
    for k in P2:
        r=np.load(f'/tmp/traw_{k}.npz'); d={}
        for n in N3:
            V,F,X=getattr(w,n); q=tau(r[n],F,2 if n!='vest' else 4); q=neat(q,F,X[1][:,0],.03,6 if n!='vest' else 12); S,F1=Sm[n]; d[n],bad=untangle(even(S@q,F1,8),F1); print(k,n,'turned over',bad)
            if n!='vest': d[n]=folds.draw(d[n],F1,Q[k],folds.teacher(n,k,Q[k]),sm(.004,.02,rim_far(d[n],F1)))
            if n=='shirt' and k=='stand': from drape import crook; d[n]=untangle(even(crook(d[n],F1,Q[k],60),F1,8),F1)[0]
        for n,under in (('vest',('shirt','trousers')),):
            S,F1=Sm[n]; q=d[n]; V0=S@getattr(w,n)[0]; A=around(F1,len(q))
            y0=V0[:,1]; wl=(sm(.158,.068,y0-hip)*.6)[:,None]; bd=border(F1,len(q)); L_=around(np.array([]).reshape(0,3).astype(int),1) if False else None
            for _ in range(32): q=q+(A@q-q)*wl*np.where(bd,.0,1.)[:,None]
            q=even(q,F1,14)
            for u in under: Su,Fu=Sm[u]; q=outside(q,V0,d[u],normals(d[u],Fu),Su@getattr(w,u)[0],.0050,A,4)
            if k=='sit': # at the back the edge of the vest lies close to him, it doesn't stand away like a tail
                from scipy.spatial import cKDTree; P_=np.concatenate([d[u] for u in under]); N_=np.concatenate([normals(d[u],Sm[u][1]) for u in under]); T_=cKDTree(P_); pull=(.9*sm(.158,.058,y0-hip)*sm(-.03,.05,V0[:,2]))
                for _ in range(3):
                    dd,ii=T_.query(q,k=40); ww=1/(dd+.004)**2; ww/=ww.sum(1,keepdims=True); p_=(P_[ii]*ww[...,None]).sum(1); n_=norm3((N_[ii]*ww[...,None]).sum(1)); off=np.maximum(((q-p_)*n_).sum(1)-.0085,0)*pull; q=q-n_*off[:,None]
            q,bad=untangle(even(q,F1,10),F1); print(k,'vest at the end',bad); er=rim_far(V0,F1)
            for u in under: Su,Fu=Sm[u]; q=folds.lie(q,V0,np.where(y0>hip+.088,1.,er),d[u],normals(d[u],Fu),Su@getattr(w,u)[0],.0055,.05) if u=='trousers' else q
            d[n]=even(q,F1,10)
            from scipy.spatial import cKDTree; vn=normals(d[n],F1); rimv=rim_far(d[n],F1); Tv=cKDTree(d[n])
            for u in under:
                g=d[u]; dd,ii=Tv.query(g,k=8); wt=1/(dd+2e-3)**2; wt/=wt.sum(1,keepdims=True); q0=(d[n][ii]*wt[...,None]).sum(1); m0=norm3((vn[ii]*wt[...,None]).sum(1)); hh=((g-q0)*m0).sum(1); in_=sm(.004,.020,rimv[ii[:,0]])*(dd[:,0]<.035)*((m0*normals(g,Sm[u][1])).sum(1)>.2); push=np.clip(hh+.0085,0,.04)*in_; Au=around(Sm[u][1],len(g))
                for _ in range(3): push=np.maximum(push,Au@push*.98)
                d[u]=g-m0*push[:,None]
                hemp=d[n][(rimv<.004)&(y0<hip+.088)]; g=d[u]; wh=sm(.075,.030,cKDTree(hemp).query(g)[0])[:,None]*(.6 if u=='trousers' else 0.)
                for _ in range(24): g=g+(Au@g-g)*wh
                d[u]=untangle(g,Sm[u][1])[0]
        D[k]=d
    for n in N3:
        V,F,X=getattr(w,n); S,F1=Sm[n]; V=S@V; W=four(S@X[0])[2]; F1=F1[~np.all((V[F1][:,:,1]<p.J['pelvis'][1]+.140)&(np.abs(V[F1][:,:,0])<.24),1)] if n=='shirt' else F1; F2,e=thick(F1,len(V)); big.append((n,V,F1,F2,e,W,[S@q for q in X]))
    Vc,Fc=collar(w); Wc=np.zeros((len(Vc),len(BODY))); kc=sm(.012,-.050,Vc[:,1]-p.J['neck_01'][1])*sm(.02,-.06,Vc[:,2]+.018); Wc[:,ix('spine_03')]=.72+.24*kc; Wc[:,ix('neck_01')]=.28-.24*kc
    def lie(v,k):
        """the points of the collar lie on the shirt and the vest, also when he leans forward"""
        from scipy.spatial import cKDTree; sh_,ve_=D[k]['shirt'],D[k]['vest']; ns_,nv_=normals(sh_,Sm['shirt'][1]),normals(ve_,Sm['vest'][1]); dv_,iv_=cKDTree(ve_).query(sh_); free=~((dv_<.012)&(((ve_[iv_]-sh_)*ns_).sum(1)>.55*dv_)); q0=np.concatenate([sh_[free],ve_]); m0=np.concatenate([ns_[free],nv_]); nn=normals(v,Fc); T=cKDTree(q0); nm=np.all((np.abs(H.V[H.F][:,:,1]+.075)<.115)&(np.abs(H.V[H.F][:,:,0])<.095)&(H.V[H.F][:,:,2]>-.075),1); u_=np.unique(H.F[nm]); w_n=-np.ones(len(H.V),int); w_n[u_]=np.arange(len(u_)); sv,sf,sw=H.V[u_]+p.J['head'],w_n[H.F[nm]],H.W[u_]; sv=move(sv,sw,R,Q[k]); sn=normals(sv,sf); Tn=cKDTree(sv); na_=len(v)//10; deg=np.degrees(np.minimum(rad(np.linspace(OPEN,360-OPEN,64)),2*np.pi-rad(np.linspace(OPEN,360-OPEN,64)))); hug=np.repeat([.6,1,1,1,1,1,.45,.1,.1,.2],na_)*np.tile(.75+.25*sm(150,70,deg),10); gn=np.repeat([.004,.0035,.003,.003,.0050,.0085,.013,.02,.02,.016],na_)
        for _ in range(6):
            d,i=Tn.query(v,k=12); w_=1/(d+3e-3)**2; w_/=w_.sum(1,keepdims=True); q=(sv[i]*w_[...,None]).sum(1); m=norm3((sn[i]*w_[...,None]).sum(1)); h=((v-q)*m).sum(1); st_=(m*(np.clip(gn-h,-.02,.01)*hug*(d[:,0]<.060))[:,None]).reshape(10,na_,3)
            for _ in range(6): st_[:,1:-1]=.5*st_[:,1:-1]+.25*(st_[:,2:]+st_[:,:-2])
            v=v+st_.reshape(-1,3)
        g3=v.reshape(10,na_,3); g3[5]=.35*g3[5]+.65*(.5*(g3[4]+g3[6])); v=g3.reshape(-1,3)
        d,i=Tn.query(v); print(k,'collar to the neck, front half, rows 2 to 4, mm',[(d.reshape(10,na_)[r,:16:3]*1000).round(1).tolist() for r in (2,3,4)]); nr=10; na=len(v)//nr; low=np.repeat([0,0,0,0,0,.20,.75,1,1,.8],na)*kc_f; gap=np.repeat([0,0,0,0,0,.008,.0068,.0058,.0046,.0022],na)
        for _ in range(6):
            d,i=T.query(v,k=16); w=1/(d+4e-3)**2; w/=w.sum(1,keepdims=True); q=(q0[i]*w[...,None]).sum(1); m=norm3((m0[i]*w[...,None]).sum(1)); h=((v-q)*m).sum(1); step=(m*((gap-h)*low)[:,None]).reshape(nr,na,3)
            for _ in range(3): step[:,1:-1]=.5*step[:,1:-1]+.25*(step[:,2:]+step[:,:-2])
            v=v+step.reshape(-1,3)
        d,i=T.query(v,k=16); w=1/(d+4e-3)**2; w/=w.sum(1,keepdims=True); q=(q0[i]*w[...,None]).sum(1); print(k,'collar over the shirt, front half, rows 5 to 9, mm',[(np.linalg.norm(v-q,axis=1).reshape(nr,na)[r,:12]*1000).round(1).tolist() for r in range(5,10)])
        return v
    kc_f=np.tile(.65+.35*sm(120,70,np.degrees(np.minimum(rad(np.linspace(OPEN,360-OPEN,64)),2*np.pi-rad(np.linspace(OPEN,360-OPEN,64))))),10); Cp={k:lie(move(Vc,Wc,R,Q[k]),k) for k in P2}
    hands={}
    for q in ('_r','_l'): h=Hand(p,q); V=h.pose(((30,38,22),(36,42,24),(40,44,26),(44,46,26)),1.,(18,0,16,10)); W=np.zeros((len(V),len(BODY))); W[:,ix('lowerarm'+q)]=h.W[:,-1]; W[:,ix('hand'+q)]=1-h.W[:,-1]; hands['hand'+q]=(V,h.F,four(W)[2])
    fl=p.J['foot_r'][1]; sk=(w.trousers[0]-p.J['foot_r'])[w.trousers[0][:,0]>0]; shoes={q:dict(shoe(fl,sg,-.066,.214)) for q,sg in (('_r',1),('_l',-1))}; nk=np.all(H.V[:,1][H.F]<-.030,1)&~np.all((H.V[:,1][H.F]<-.098)&((np.abs(H.V[:,0][H.F])>.050)|(H.V[:,2][H.F]>.025)),1); up=np.all(H.V[:,1][H.F]>-.062,1); (bv,bf),(hv,hf,hn,hu,hc)=HR.swept(H)
    jobs=[]; seat=(np.array([[-.95,.499,-.163],[.62,.499,-.163],[.62,.499,.297],[-.95,.499,.297]]),np.array([[0,2,1],[0,3,2]]))
    for k in P2:
        P=Q[k]; block=[(D[k][n],Sm[n][1]) for n in N3]+[(Cp[k],Fc)]+[(move(v,W,R,P),f) for v,f,W in hands.values()]+[(at(P,'head',H.V),H.F[up]),(at(P,'head',bv),bf)]+[(at(P,'foot'+q,v),f) for q in shoes for v,f in (shoes[q]['upper'],shoes[q]['sole'])]+([seat] if k=='sit' else [])
        want=[]
        for n in N3: c=Sm[n][0].shape[1]; want.append((D[k][n][:c],normals(D[k][n],Sm[n][1])[:c],72,False))
        v=Cp[k]; want.append((v,normals(v,Fc),40,True))
        for v,f,W in hands.values(): v=move(v,W,R,P); want.append((v,normals(v,f),40,False))
        v=move(H.V+p.J['head'],H.W,R,P); want.append((v+normals(v,H.F)*.004,normals(v,H.F),40,False)); M=P['head']; want.append((at(P,'head',H.V),H.N@M[:3,:3].T,56,False)); want.append((at(P,'head',bv),normals(at(P,'head',bv),bf),40,False)); jobs.append((want,block))
    with mp.get_context('fork').Pool(4) as pool: g_=pool.map(one,[(want[a::3],block) for want,block in jobs for a in range(3)],chunksize=1)
    got=[[g_[k*3+i%3][i//3] for i in range(len(jobs[k][0]))] for k in range(len(jobs))]
    An=around(H.F,len(H.V)); lid=np.max([sm(k*1.55,k*1.15,np.linalg.norm(H.V-e,axis=1)) for e,k in H.eye],0)
    from scipy.spatial import cKDTree; eo=np.min([np.linalg.norm(H.V-e,axis=1)/k for e,k in H.eye],0); eu=np.max([((H.V-e)*H.N).sum(1)/np.maximum(np.linalg.norm(H.V-e,axis=1),1e-9)*(np.linalg.norm(H.V-e,axis=1)<k*1.5) for e,k in H.eye],0)
    rim_=np.nonzero((eo<1.05)&(eu<.60))[0]; good_=np.nonzero((eo<1.5)&(eu>.62))[0]; ig=cKDTree(H.V[good_]).query(H.V[rim_],k=6)[1]     # the thin edge of the eyelids and what is behind it takes the light of the lid beside it
    for g_ in got: # the skin under the collar gets a soft edge of shadow, and the corners of the eyes are no holes
        for _ in range(10): g_[6]=.4*g_[6]+.6*(An@g_[6])
        g_[7][:,0]=np.maximum(g_[7][:,0],np.maximum(.62*lid,.44)); g_[6][:,0]=np.maximum(g_[6][:,0],.34); kn_=sm(-.092,-.062,H.V[:,1])[:,None]; both_=g_[6]*(1-kn_)+np.asarray(g_[7])*kn_
        for _ in range(8): both_=.4*both_+.6*(An@both_)
        kb_=sm(-.030,-.055,H.V[:,1])[:,None]; g_[6]=both_; g_[7]=np.asarray(g_[7])*(1-kb_)+both_*kb_     # under the ears and the chin it is dark, but never a spot, and the neck starts with the light of the head
        g_[1][:,0]=np.maximum(g_[1][:,0],.34); g_[2][:,0]=np.maximum(g_[2][:,0],.16)     # a white shirt beside the collar is never black
        for a_ in (6,7): v_=np.asarray(g_[a_]); v_[rim_]=(v_[good_[ig]]*.80).mean(1) if v_.ndim>1 else (v_[good_[ig]]*.80).mean(1); g_[a_]=v_
    def lamp(i,S=None,turn=None,arm=None):
        q=[got[a][i] for a in (0,1)]
        if turn is not None: q=[np.concatenate([a[:,:1],a[:,1:]@Q[k][turn][:3,:3]],1) for a,k in zip(q,P2)]     # stiff things carry their light in their own frame
        q=[S@a if S is not None else a for a in q]; far=q[1].copy()
        if arm is not None: far[:,0]=1-(1-far[:,0])*(1-.80*arm); far[:,1:]*=(1-.65*arm)[:,None]      # when he holds an arm out, more light comes to it
        return pack([q[0],q[1],far])
    def arms(V,W):
        """how much a point goes with the arms, also at the arm hole"""
        k=np.zeros(len(V)) if W is None else sm(.15,.75,sum(W[:,ix(b+q)] for b in ('upperarm','lowerarm','hand') for q in ('_r','_l')))
        for q in ('_r','_l'): k=np.maximum(k,sm(.170,.085,np.linalg.norm(V-p.J['upperarm'+q]-np.array([0,-.05,0]),axis=1)))
        return k
    def put(n,V,F,F2,e,W,S,posed,a,uv,deep=.0036):
        ex=lambda A:np.concatenate([A,A[e]]); N0=normals(V,F); rim=lambda v,m:np.concatenate([v,v[e]-m[e]*deep]); V0=rim(V,N0); sh={}
        for k in P2: v=posed[k]; m=normals(v,F); vr,nr=back(rim(v,m),ex(m),ex(W),Q[k],R); sh[k]=(vr-V0,nr-ex(N0))
        if n=='shirt': # when he sits and holds an arm out, the sleeve is the one from standing
            k=ex(sm(.25,.85,sum(W[:,ix(b+q)] for b in ('upperarm','lowerarm','hand') for q in ('_r','_l'))))[:,None]; sh['free']=tuple(sh['sit'][j]*(1-k)+sh['stand'][j]*k for j in (0,1))
        o.put(n,V0,F2,ex(N0),ex(W),ex(S),None,ex(uv),None,sh,ex(a),ex(arms(V,W)) if n!='trousers' else None)
    for i,(n,V,F,F2,e,W,X) in enumerate(big):
        x,y,z=V.T; an=np.arctan2(x/.14,-(z)/.11); S=np.full((len(V),8),.06); uv=np.stack([x,y],1); q=rim_far(V,F)
        if n=='shirt': S[:,0]=np.where(y<p.J['neck_01'][1]-.30,q-.010,.06); S[:,2]=X[2][:,0]; S[:,1]=np.where((z<0)&(y>hip+.108)&(np.abs(x)<.08),np.abs(x-.004)-.015,.06)
        if n=='vest': uv=np.stack([an*.125,y],1); S[:,0]=np.where(y<hip+.048,q-.044,q-.018)
        if n=='trousers': S[:,0]=np.where(y<.4,q-.028,.06)
        put(n,V,F,F2,e,W,S,{k:D[k][n] for k in P2},lamp(i,Sm[n][0],arm=arms(V,W) if n!='trousers' else None),uv,.0030)
    N0=normals(Vc,Fc); Wc4=four(Wc)[2]; sh={}
    for k in P2: vr,nr=back(Cp[k],normals(Cp[k],Fc),Wc4,Q[k],R); sh[k]=(vr-Vc,nr-N0)
    o.put('collar',Vc,Fc,N0,Wc4,None,None,None,None,sh,lamp(3))
    V,F,W=w.V,w.F,w.W; V=smooth(V,F,3,.5); o.put('shadow',V-normals(V,F)*.008,F,None,four(W)[2])
    # skin: the head turns stiffly, the neck bends
    H.paint(); from PIL import Image; Image.fromarray(H.img).save(path.replace('.bin','_skin.png')); vs,us,fs_=H.split()
    def part(name,m,W=None,off=0.,a=None): u=np.unique(fs_[m]); new=-np.ones(len(vs),int); new[u]=np.arange(len(u)); i=vs[u]; o.put(name,H.V[i]+(p.J['head'] if W is not None else 0)-H.N[i]*(off[i] if np.ndim(off) else off),new[fs_[m]],H.N[i],None if W is None else four(W[i])[2],None,None,us[u]*[1,-1]+[0,1],np.ones((len(u),3)),None,a[i])
    part('head',up,a=lamp(7,None,'head')); part('neck',nk,H.W,(.0008+.0050*sm(-.098,-.122,H.V[:,1])*sm(.0,-.03,H.V[:,2]))[:,None],lamp(6))
    for i,(n,(V,F,W)) in enumerate(hands.items()): o.put(n,V,F,None,W,None,col=np.tile([.60,.385,.290],(len(V),1)),light=lamp(4+i,arm=np.ones(len(V))),arm=np.ones(len(V)))
    from scipy.spatial import cKDTree; la=lamp(8,None,'head'); o.put('hair_base',bv,bf,col=np.tile([.50,.475,.44],(len(bv),1)),light=la); o.put('hair',hv,hf,hn,uv=hu,col=hc,light=la[cKDTree(bv).query(hv)[1]]); lh=lamp(7,None,'head'); v,f,t_=H.brows(); o.put('brows',v,f,col=np.clip(t_[:,None]*[.300,.272,.250],0,1),light=lh[cKDTree(H.V).query(v)[1]]); v,f,n,u=H.glasses(); o.put('glasses',v,f,n,uv=u)
    for (e,V,F,k),q in zip(H.eyeballs(),('_r','_l')): o.put('eye'+q,V,F,None,None,None,None,None,k*.8)
    own=lambda L,far=.10:[pack([q]*3) for q in [bake_open(V,normals(V,F),L,far=far,n=48,eps=.002) for V,F in L]]
    for q,sg in (('_r',1),('_l',-1)): S=shoes[q]; V,F=join(S['upper'],S['laces']); vs,fs=S['sole']; aa=own([(V,F),(vs,fs)],.06); o.put('shoe'+q,V,F,light=aa[0]); o.put('sole'+q,vs,fs,light=aa[1])
    print(o.sum)
if __name__=='__main__':
    if sys.argv[1]=='settle': # one pose at a time, so that both can run beside each other
        w=Wear(varga()); k=sys.argv[3]; import pickle; pickle.dump({n:getattr(w,n) for n in ('trousers','shirt','vest')},open(f'/tmp/tcut_{k}.pkl','wb')); np.savez(f'/tmp/traw_{k}.npz',**settle_all(w,poses(sys.argv[2])[k],k=='sit'))
    else: main(sys.argv[1],sys.argv[2])
