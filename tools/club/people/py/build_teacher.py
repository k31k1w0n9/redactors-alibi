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
        h=np.where(isarm,np.where(fa[:,1]>.02,Lf-.002-fa[:,1],1.),np.minimum(y-(J['pelvis'][1]+.082),np.where(np.abs(x)<.12,np.where(front>0,np.minimum(ny+.004-.006*front-y,(ny-.062+np.abs(x)*1.5-y)*.55),ny+.004-.006*front-y),1.))); d=np.where(isarm,.0055+.0062*sm(-.22,-.05,fa[:,1])*sm(Lf+.01,.15,fa[:,1])-.0045*sm(Lf-.060,Lf-.030,fa[:,1]),.0045+.0040*sm(ny-.02,ny-.16,y)); Vs=smooth(V,F,4,.5,fix=arm*.4); W0=W; W=W.copy(); W[:,b('pelvis')]+=W[:,b('thigh_r')]+W[:,b('thigh_l')]; W[:,[b('thigh_r'),b('thigh_l')]]=0     # shirt and vest follow the hip, not the legs
        k_=sm(.156,.208,np.abs(x))[:,None]*np.ones(2)
        for q in ('_r','_l'): j=[b('upperarm'+q),b('lowerarm'+q)]; lost=(W[:,j]*(1-k_)).sum(1); W[:,j]*=k_; W[:,b('clavicle'+q)]+=lost*.35; W[:,b('spine_03')]+=lost*.65     # what lies under the vest stays there when an arm goes up
        s.shirt=clip(Vs+N*d[:,None],F,h,[W,h[:,None],np.where(isarm,fa[:,1]-(Lf-.055),-.06)[:,None],np.where(isarm&(fa[:,1]<=.02),ua[:,1]-.025,np.where(isarm,.06,-.06))[:,None]],.007)
        # vest: no sleeves, a deep V in front
        yv=ny-.215; turn=sm(.35,-.35,front); wide=(y-yv)*.345*(1-turn)+.068*turn; wide=wide-.010*np.logaddexp(0,(wide-.074)/.010); vee=np.where(((front>-.35)&(y>yv-.03))|(y>ny-.10),np.hypot(x,(z+.018)*turn)-wide,1.); hole=(.42-arm)*.16; hole=np.where(isarm,-1.,np.minimum(hole,np.where(y>J['upperarm_r'][1]-.16,.171-np.abs(x)+.35*np.clip(y-J['upperarm_r'][1],0,.1),1.))); hem=y-(J['pelvis'][1]+np.interp(front,[-1,-.2,.6,1],[-.034,-.046,-.012,.008])); h=np.minimum(np.minimum(vee,hole),hem); Vv=smooth(V,F,7,.5); s.vest=clip(Vv+N*(.0095+.004*sm(.128,.028,y-J['pelvis'][1]))[:,None],F,h,[W,h[:,None],hem[:,None]],.007)
        # trousers: straight legs
        top=J['pelvis'][1]+.090-y; h=np.where(isarm,-1.,np.minimum(top,np.where(y<J['calf_r'][1]+.07,Lc-.020-ca[:,1],1.))); d=.0030+.0085*sm(.33,.09,y-J['calf_r'][1])+.0070*sm(-.05,-.20,y-J['calf_r'][1])+.0110*sm(.24,.08,y); Vt=smooth(V,F,6,.5); s.trousers=clip(Vt+N*d[:,None],F,h,[W0,h[:,None]],.007)
class Turns(Out):
    """an arm turns along its whole length, not only at the wrist and the shoulder: "twist" takes over from the elbow to the middle of the lower arm, "sleeve" is the upper arm near the shoulder"""
    def __init__(s,path,p): super().__init__(path); s.p=p
    def put(s,name,V,F,N=None,W=None,*a,**k):
        if W is not None and name in ('shirt','shadow','hand_r','hand_l'):
            W=np.concatenate([W,np.zeros((len(W),4))],1)
            for j,q in enumerate(('_r','_l')):
                A,B=s.p.J['lowerarm'+q],s.p.J['hand'+q]; t=(V-A)@(B-A)/((B-A)@(B-A)); g=sm(.08,.62,t); l=ix('lowerarm'+q); W[:,len(BODY)+j]=W[:,l]*g; W[:,l]*=1-g
                A,B=s.p.J['upperarm'+q],s.p.J['lowerarm'+q]; t=(V-A)@(B-A)/((B-A)@(B-A)); g=sm(.80,.22,t); l=ix('upperarm'+q); W[:,len(BODY)+2+j]=W[:,l]*g; W[:,l]*=1-g
        super().put(name,V,F,N,W,*a,**k)
def settle_all(w,P,sits):
    from bcloth import fall,longer,soft as calmer
    B=calmer(move(w.skin,w.W,w.R,P),w.F,P); col=[(B,w.F)]; out={}
    if sits: z=np.array([[-.6,.5005,-.163],[.6,.5005,-.163],[.6,.5005,.437],[-.6,.5005,.437]]); col.append((z,np.array([[0,2,1],[0,3,2]])))
    for n,bend,cut,grav in (('trousers',6.,dict(arm=0.,leg=.055,body=0.),.7),('shirt',1.8,dict(arm=.085,leg=0.,body=.05),.8),('vest',30.,dict(arm=0.,leg=0.,body=.0),.4)):
        V,F,X=getattr(w,n); h=X[1][:,0]; low=V[:,1]<w.p.J['calf_r'][1]+.02
        pin=np.where(low,0,sm(.03,.008,h)) if n=='trousers' else sm(.022,.006,h) if n=='shirt' else sm(.010,.0,h)*np.where(V[:,1]>w.p.J['neck_01'][1]-.22,.5,.12)
        out[n]=fall(n,V,F,X[0],pin,col,w.R,P,cut=longer(w,V,X[0],**cut),bend=bend,gravity=grav,steps=46,shrink=.0); col.append((out[n],F))
    return out
def one(a): want,block=a; return [(bake_open if thin else bake)(V,N,block,n=n) for V,N,n,thin in want]
def main(poses_file,path):
    import look,multiprocessing as mp; look.clear(); import pickle; p=varga(); hip=p.J['pelvis'][1]; w=Wear(p); w.__dict__.update(pickle.load(open('/tmp/tcut_sit.pkl','rb'))); R=w.R;       # the cut of the clothes that fell: the face can change later
    for n in ('shirt','vest'): # cloth on the shoulders doesn't follow the neck, so the shirt stays under the vest when he looks down
        W_=getattr(w,n)[2][0]; j=[ix('neck_01'),ix('head')]; print(n,'neck',W_[:,j].max(0)); lost=.75*W_[:,j].sum(1); W_[:,j]*=.25; W_[:,ix('spine_03')]+=lost
    from scipy.spatial import cKDTree; dv,iv=cKDTree(w.vest[0]).query(w.shirt[0],k=6); wv=1/(dv+.004)**2; wv/=wv.sum(1,keepdims=True); W_=w.shirt[2][0]; own_=sm(.016,.070,dv[:,0])[:,None]; w.shirt[2][0]=W_*own_+(w.vest[2][0][iv]*wv[...,None]).sum(1)*(1-own_)     # so no shirt comes through at the arm holes
    Q=poses(poses_file); o=Turns(path,p); H=Head(p); big=[]; N3=('trousers','shirt','vest'); Sm={n:loop(getattr(w,n)[1],len(getattr(w,n)[0])) for n in N3}; D={}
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
            g=d['shirt']; gn=normals(g,Sm['shirt'][1]); Ts=cKDTree(g); Av=around(F1,len(d[n])); nw=sm(.030,.012,rimv)*(y0>hip+.10) # the edge of the vest lies on the shirt, never in it
            for _ in range(3):
                q=d[n]; dd,ii=Ts.query(q,k=10); wt=1/(dd+2e-3)**2; wt/=wt.sum(1,keepdims=True); q0=(g[ii]*wt[...,None]).sum(1); m0=norm3((gn[ii]*wt[...,None]).sum(1)); up_=np.clip(.0052-((q-q0)*m0).sum(1),0,.012)*nw*(dd[:,0]<.03)
                for _ in range(4): up_=np.maximum(up_,Av@up_*.97)
                d[n]=q+m0*up_[:,None]
            d[n]=hemline(d[n],F1,rimv,26)     # one even line around each arm hole and the neck
            g=d['shirt']; Au=around(Sm['shirt'][1],len(g)); up0=(Sm['shirt'][0]@w.shirt[0])[:,1]>hip+.10 # the sleeve comes out from under the edge of the vest, never through it
            for _ in range(2):
                vn=normals(d[n],F1); gn=normals(g,Sm['shirt'][1]); dd,ii=cKDTree(d[n]).query(g,k=8); wt=1/(dd+1e-3)**2; wt/=wt.sum(1,keepdims=True); q0=(d[n][ii]*wt[...,None]).sum(1); m0=norm3((vn[ii]*wt[...,None]).sum(1)); hh=((g-q0)*m0).sum(1); tt=np.sqrt(np.maximum(((g-q0)**2).sum(1)-hh**2,0)); push=np.clip(hh+.0065-1.1*np.maximum(tt-.002,0),0,.022)*(dd[:,0]<.035)*((m0*gn).sum(1)>.15)*up0
                for _ in range(5): push=np.maximum(push,Au@push*.97)
                g=g-m0*push[:,None]
            d['shirt']=even(untangle(g,Sm['shirt'][1])[0],Sm['shirt'][1],3); print(k,'sleeve: in by up to, mm',round(float(push.max()*1e3),1))
        D[k]=d
    pickle.dump(D,open('/tmp/varga_D.pkl','wb'))
    for n in N3:
        V,F,X=getattr(w,n); S,F1=Sm[n]; V=S@V; W=four(S@X[0])[2]; F1=F1[~np.all((V[F1][:,:,1]<p.J['pelvis'][1]+.140)&(np.abs(V[F1][:,:,0])<.24),1)] if n=='shirt' else F1; F2,e=thick(F1,len(V)); big.append((n,V,F1,F2,e,W,[S@q for q in X]))
    import collar as CO; Cp={}; V0_=Sm['shirt'][0]@w.shirt[0]; nm=np.all((H.V[H.F][:,:,1]<.02)&(np.abs(H.V[H.F][:,:,0])<.11)&(H.V[H.F][:,:,1]>-.20),1); u_=np.unique(H.F[nm]); w_n=-np.ones(len(H.V),int); w_n[u_]=np.arange(len(u_)); nf_=w_n[H.F[nm]]
    for k in P2: # the collar is built on his neck in both poses
        nv_=move(H.V[u_]+p.J['head'],H.W[u_],R,Q[k]); f_=Sm['shirt'][1]; S_=CO.build((D[k]['shirt'],V0_,f_,normals(D[k]['shirt'],f_),p.J['neck_01'][1]),(D[k]['vest'],normals(D[k]['vest'],Sm['vest'][1])),(nv_,normals(nv_,nf_)),Q[k]['head'][:3,3],Q[k]['spine_03'][:3,0],high=H.V[u_][:,1]>-.066)[0]; Cp[k],Fc=grid(S_); out_=((S_[8]-S_[2])*normals(Cp[k],Fc).reshape(S_.shape)[8]).sum(); Fc=Fc if out_>0 else Fc[:,::-1]     # the leaf looks away from his neck
    nr_,nc_=S_.shape[:2]; ang=np.linspace(OPEN,360-OPEN,nc_); ang=np.minimum(ang,360-ang); kn=(np.array([.10,.16,.26,.36,.40,.40,.38,.32,.24,.18,.15,.15,.16])[:,None]*(.25+.75*sm(45,110,ang))[None]).ravel(); Wc=np.zeros((nr_*nc_,len(BODY))); Wc[:,ix('neck_01')]=kn; Wc[:,ix('spine_03')]=1-kn; Wc4=four(Wc)[2]; Vc=back(Cp['stand'],normals(Cp['stand'],Fc),Wc4,Q['stand'],R)[0]
    import hands as HD_; hands={}; opens={}
    for q in ('_r','_l'): h=Hand(p,q); V=h.pose(((30,38,22),(36,42,24),(40,44,26),(44,46,26)),1.,(18,0,16,10)); W=np.zeros((len(V),len(BODY))); W[:,ix('lowerarm'+q)]=h.W[:,-1]; W[:,ix('hand'+q)]=1-h.W[:,-1]; hands['hand'+q]=(V,h.F,four(W)[2]); O_=h.pose(HD_.OPEN,HD_.OPEN_SIDE,HD_.OPEN_THUMB); opens['hand'+q]={'open':(O_-V,normals(O_,h.F)-normals(V,h.F))}
    fl=p.J['foot_r'][1]; sk=(w.trousers[0]-p.J['foot_r'])[w.trousers[0][:,0]>0]; shoes={q:dict(shoe(fl,sg,-.066,.214)) for q,sg in (('_r',1),('_l',-1))}; nk=np.all(H.V[:,1][H.F]<-.030,1)&~np.all((H.V[:,1][H.F]<-.098)&((np.abs(H.V[:,0][H.F])>.050)|(H.V[:,2][H.F]>.025)),1); up=np.all(H.V[:,1][H.F]>-.062,1); (bv,bf),(hv,hf,hn,hu,hc)=HR.swept(H)
    jobs=[]; seat=(np.array([[-.95,.499,-.163],[.62,.499,-.163],[.62,.499,.297],[-.95,.499,.297]]),np.array([[0,2,1],[0,3,2]]))
    for k in P2:
        P=Q[k]; block=[(D[k][n],Sm[n][1]) for n in N3]+[(Cp[k],Fc)]+[(move(v,W,R,P),f) for v,f,W in hands.values()]+[(at(P,'head',H.V),H.F[up]),(at(P,'head',bv),bf)]+[(at(P,'foot'+q,v),f) for q in shoes for v,f in (shoes[q]['upper'],shoes[q]['sole'])]+([seat] if k=='sit' else [])
        want=[]
        for n in N3: c=Sm[n][0].shape[1]; want.append((D[k][n][:c],normals(D[k][n],Sm[n][1])[:c],72,False))
        v=Cp[k]; want.append((v,normals(v,Fc),48,False))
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
    from build import border as bo_
    for g_,k in zip(got,P2): # where the sleeve goes in under the edge of the vest it is dark: one clean edge
        vv=D[k]['vest']; e_=np.nonzero(bo_(Sm['vest'][1],len(vv)))[0]; ar_=np.min([np.linalg.norm(vv[e_]-Q[k]['upperarm'+q][:3,3],axis=1) for q in ('_r','_l')],0)<.16; n_=len(g_[1]); d_=cKDTree(vv[e_[ar_]]).query(D[k]['shirt'][:n_])[0]; g_[1]=np.asarray(g_[1])*(1-.80*np.exp(-(d_/.0135)**2))[:,None]
        for a_ in (6,7): v_=np.asarray(g_[a_]); v_[rim_]=(v_[good_[ig]]*.80).mean(1) if v_.ndim>1 else (v_[good_[ig]]*.80).mean(1); g_[a_]=v_
    from scipy.ndimage import gaussian_filter as gf_
    for g_ in got: # the collar: soft light, and never a black smear on the side that people see
        c_=np.asarray(g_[3]).reshape(nr_,nc_,-1).copy(); lo_=np.array([.10,.10,.12,.20,.34]+[.46]*(nr_-7)+[.30,.12])[:,None]; c_[...,0]=np.maximum(c_[...,0],lo_)
        for q_ in range(c_.shape[2]): c_[4:nr_-2,:,q_]=gf_(c_[4:nr_-2,:,q_],(1.2,4.),mode='nearest')
        g_[3]=c_.reshape(nr_*nc_,-1)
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
        ex=lambda A:np.concatenate([A,A[e]]); N0=normals(V,F); rim=lambda v,m:np.concatenate([v,v[e]-calm_rim(m,F,e)*deep]); V0=rim(V,N0); sh={}
        for k in P2: v=posed[k]; m=normals(v,F); vr,nr=back(rim(v,m),ex(m),ex(W),Q[k],R); sh[k]=(vr-V0,nr-ex(N0))
        if n=='shirt': # when he sits and holds an arm out, the sleeve is the one from standing
            k=ex(sm(.25,.85,sum(W[:,ix(b+q)] for b in ('upperarm','lowerarm','hand') for q in ('_r','_l'))))[:,None]; sh['free']=tuple(sh['sit'][j]*(1-k)+sh['stand'][j]*k for j in (0,1))
        o.put(n,V0,F2,ex(N0),ex(W),ex(S),None,ex(uv),None,sh,ex(a),ex(arms(V,W)) if n!='trousers' else None)
    for i,(n,V,F,F2,e,W,X) in enumerate(big):
        x,y,z=V.T; an=np.arctan2(x/.14,-(z)/.11); S=np.full((len(V),8),.06); uv=np.stack([x,y],1); q=rim_far(V,F)
        if n=='shirt': S[:,0]=np.where(y<p.J['neck_01'][1]-.30,q-.010,.06); S[:,2]=X[2][:,0]; S[:,1]=np.where((z<0)&(y>hip+.108)&(np.abs(x)<.08),np.abs(x-.004)-.015,.06)
        if n=='vest': uv=np.stack([an*.125,y],1); S[:,7]=.2+(an%(2*np.pi))*.125; S[:,0]=np.where(y<hip+.048,q-.044,q-.018)
        if n=='trousers': S[:,0]=np.where(y<.4,q-.028,.06)
        put(n,V,F,F2,e,W,S,{k:D[k][n] for k in P2},lamp(i,Sm[n][0],arm=arms(V,W) if n!='trousers' else None),uv,.0030)
    N0=normals(Vc,Fc); sh={}
    for k in P2: vr,nr=back(Cp[k],normals(Cp[k],Fc),Wc4,Q[k],R); sh[k]=(vr-Vc,nr-N0)
    o.put('collar',Vc,Fc,N0,Wc4,None,None,None,None,sh,lamp(3))
    V,F,W=w.V,w.F,w.W; V=smooth(V,F,3,.5); o.put('shadow',V-normals(V,F)*.008,F,None,four(W)[2])
    # skin: the head turns stiffly, the neck bends
    H.paint(); from PIL import Image; Image.fromarray(H.img).save(path.replace('.bin','_skin.png')); vs,us,fs_=H.split()
    def part(name,m,W=None,off=0.,a=None): u=np.unique(fs_[m]); new=-np.ones(len(vs),int); new[u]=np.arange(len(u)); i=vs[u]; o.put(name,H.V[i]+(p.J['head'] if W is not None else 0)-H.N[i]*(off[i] if np.ndim(off) else off),new[fs_[m]],H.N[i],None if W is None else four(W[i])[2],None,None,us[u]*[1,-1]+[0,1],np.ones((len(u),3)),None,a[i])
    part('head',up,a=lamp(7,None,'head')); part('neck',nk,H.W,(.0008+.0050*sm(-.098,-.122,H.V[:,1])*sm(.0,-.03,H.V[:,2])+.0110*sm(-.126,-.146,H.V[:,1]))[:,None],lamp(6))
    for i,(n,(V,F,W)) in enumerate(hands.items()): o.put(n,V,F,None,W,None,col=np.tile([.60,.385,.290],(len(V),1)),light=lamp(4+i,arm=np.ones(len(V))),arm=np.ones(len(V)),shapes=opens[n])
    from scipy.spatial import cKDTree; la=lamp(8,None,'head'); o.put('hair_base',bv,bf,col=np.tile([.50,.475,.44],(len(bv),1)),light=la); o.put('hair',hv,hf,hn,uv=hu,col=hc,light=la[cKDTree(bv).query(hv)[1]]); lh=lamp(7,None,'head'); v,f,t_=H.brows(); o.put('brows',v,f,col=np.clip(t_[:,None]*[.300,.272,.250],0,1),light=lh[cKDTree(H.V).query(v)[1]]); v,f,n,u=H.glasses(); o.put('glasses',v,f,n,uv=u)
    for (e,V,F,k),q in zip(H.eyeballs(),('_r','_l')): o.put('eye'+q,V,F,None,None,None,None,None,k*.8)
    own=lambda L,far=.10:[pack([q]*3) for q in [bake_open(V,normals(V,F),L,far=far,n=48,eps=.002) for V,F in L]]
    for q,sg in (('_r',1),('_l',-1)): S=shoes[q]; V,F=join(S['upper'],S['laces']); vs,fs=S['sole']; aa=own([(V,F),(vs,fs)],.06); o.put('shoe'+q,V,F,light=aa[0]); o.put('sole'+q,vs,fs,light=aa[1])
    print(o.sum)
if __name__=='__main__':
    if sys.argv[1]=='settle': # one pose at a time, so that both can run beside each other
        w=Wear(varga()); k=sys.argv[3]; import pickle; pickle.dump({n:getattr(w,n) for n in ('trousers','shirt','vest')},open(f'/tmp/tcut_{k}.pkl','wb')); np.savez(f'/tmp/traw_{k}.npz',**settle_all(w,poses(sys.argv[2])[k],k=='sit'))
    else: main(sys.argv[1],sys.argv[2])
