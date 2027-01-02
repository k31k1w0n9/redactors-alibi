"""Reyes's clothes, every piece on its own: shirt with collar and cuffs, tie with a knot, jacket with real lapels, pocket and buttons"""
from rey1 import *; from parts import *; sys.path.insert(0,os.path.join(os.path.dirname(os.path.abspath(__file__)),'..')); from glb_read import Glb
d=pickle.load(open('rey_jacket.pkl','rb')); k=d['k']; bodyV=skin(V,W,names,D); BF,Bi=compact(bo,np.arange(len(V))); body=Ground((bodyV[Bi],BF)); PARTS=[]
SRC=os.path.join(os.environ.get('CHARACTERS',os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../../../assets/characters')),'char_reyes_1968_v3.glb'); OLD={a:(np.stack([v[:,0],-v[:,2],v[:,1]],1).astype(float),np.asarray(t)) for a,v,t in Glb(SRC).meshes()}; head=OLD['ReyesHead']; hands=OLD['ReyesHands']
def put(name,P,Q,uv,w,kind,N=None,**x): PARTS.append(dict(name=name,V=P,F=Q,N=normals(P,Q) if N is None else N,uv=uv,W=w,kind=kind,**x))
def like(P,gV,gW,k=4): dd,i=cKDTree(gV).query(P,k=k); q=1/(dd+1e-3)**2; q/=q.sum(1,keepdims=True); return (gW[i]*q[...,None]).sum(1)
def calm(w,keep): # the collar does not turn with the neck
    w=w.copy(); g=sum(w[:,I(b)] for b in('neck_01','head')); 
    for b in('neck_01','head'): w[:,I(b)]*=keep
    w[:,I('spine_03')]+=g*(1-keep); return w
def smooth_line(p,k):
    p=p.copy()
    for _ in range(k): p[1:-1]=(p[:-2]+2*p[1:-1]+p[2:])/4
    return p
ray=lambda x,z,g:np.array(g.t.ray_cast(Vector((x,-.8,z)),Vector((0,1,0)))[0] or (np.nan,)*3)
def fill(a):
    i=np.arange(len(a)); k_=np.isfinite(a); return np.interp(i,i[k_],a[k_])
# --- the shirt: close to the body, only as big as you can see it
P,Q,w=suit(2); S=skin(smooth(P,Q,24,.55,fix=sm(1.33,1.37,P[:,2])),w,names,D); x,y,z=P.T; wv=sm(-.022,.022,y); ne=(np.abs(x)-VE(z))*(1-wv)+(1.412-z)*wv; top=np.interp(y,[-.075,.045],[1.366,1.404]); h=np.minimum.reduce([.026-ne,top-z,z-1.02]); h=np.where(np.abs(x)>.15,-.1,h); S=S+normals(S,Q)*.0045; F2,B,wB=cut(S,Q,h,w); B=body.out(B,.0030); wB=calm(wB,.3); put('shirt',B,F2,np.c_[B[:,0],B[:,2]],wB,'cotton'); shirt=Ground((B,F2))
# --- the jacket
h2=k['A']; CV,CF,*a=loop(d['V'],d['F'],d['W'],k['A'],k['d'],k['neck'],k['hem'],k['t'],k['P']); A,dd_,nn,hem,t,RP=a[1:]; cW=a[0]; low=Ground((bodyV[Bi],BF),(B,F2)); CV=low.out(CV,.0045); bk_=sm(.02,.05,CV[:,1])*sm(1.28,1.22,CV[:,2])*(A<.3); CV=CV+(smooth(CV,CF,30,.5)-CV)*bk_[:,None]; CV=low.out(CV,.0045); CV=CV+(smooth(CV,CF,3,.5)-CV)*(A<.5)[:,None]
px=np.abs(CV[:,0]); CV[:,2]+=.013*np.exp(-((px-.168)/.034)**2)*sm(1.25,1.33,CV[:,2]); CV[:,0]+=np.sign(CV[:,0])*.007*np.exp(-((px-.180)/.05)**2)*sm(1.22,1.31,CV[:,2]) # the pad: a squarer shoulder
S0,E0,H0=S_,E_,H_; ends={}
for s in 'lr':
    ends[s]=sleeve_end(H_[s],E_[s],body,-.007,.075,.0100); m=(A>.5)&(np.linalg.norm(CV-H_[s],axis=1)<.15); q_,r_,l_,b_=ends[s][3](CV[m]); g_=sm(.080,.030,q_); CV[m]+=r_*((b_+.0115-l_)*g_)[:,None]; dd_[m]=q_
on=(CV[:,1]<-.215)&(A>.5); CV[on,2]=np.maximum(CV[on,2],DESK+.0015) # the sleeves lie on the desk, not in it
h2=np.where(A>.5,dd_+.007,np.minimum(CV[:,2]-.93,nn)); CF,CV,cW,A,dd_,nn,hem,t,RP=cut(CV,CF,h2,cW,A,dd_,nn,hem,t,RP); CV,CF,cW,A,dd_,nn,hem,t,RP=thin(CV,CF,.60,cW,A,dd_,nn,hem,t,RP); cW/=cW.sum(1,keepdims=True)
CN=normals(CV,CF); up=(nn>.02)*sm(1.16,1.22,CV[:,2]); seam=np.exp(-((A-.5)/.13)**2)*up; rope=np.exp(-((A-.70)/.12)**2)*up; CV=CV+CN*(.0022*rope-.0016*seam)[:,None]; CN=normals(CV,CF); card=Ground((CV,CF))
def lip(v,f,w,pick,deep): # an edge has thickness
    out=[]
    for c,cl in chains(v,f):
        if not pick(v[c]): continue
        p=v[c]; n_=normals(v,f)[c]; q=np.concatenate([p,p-n_*.0022,p-n_*.0022-deep(p)]); m=len(c); i=np.arange(3*m).reshape(3,m); j=np.roll(i,-1,1); g=np.concatenate([np.c_[j[:-1].ravel(),i[:-1].ravel(),i[1:].ravel()],np.c_[j[:-1].ravel(),i[1:].ravel(),j[1:].ravel()]]); out.append((q,g,np.tile(w[c],(3,1))))
    return out
half=lambda z:np.interp(z,[.90,1.00,1.10,1.20,1.5],[.160,.155,.165,.175,.175])
for nm,hh in (('coat',np.minimum(.5-A,np.where(nn<.05,nn-.005,1))),('sleeve_l',np.where(CV[:,0]>0,A-.5,-1)),('sleeve_r',np.where(CV[:,0]<0,A-.5,-1))):
    f,v,n_,w_,r_,t_,d_,s_=cut(CV,CF,hh,CN,cW,RP,t,dd_,seam)
    if nm=='coat': uv=np.c_[.165*np.abs(np.arctan2(r_[:,0],-(r_[:,1]-.0)*1.3)),r_[:,2]]
    else:
        s=nm[-1]; a0,b0,c0=at('upperarm_'+s),at('lowerarm_'+s),at('hand_'+s); ax=np.where((t_<1)[:,None],norm(b0-a0),norm(c0-b0)); q=r_-np.where((t_<1)[:,None],a0,b0); q=q-ax*(q*ax).sum(1,keepdims=True); u0=norm(np.cross(ax,(0,1.,0))); w0=np.cross(ax,u0); uv=np.c_[.055*np.abs(np.arctan2((q*w0).sum(1),(q*u0).sum(1))),d_]
        for q,g,wq in lip(v,f,w_,lambda p:np.linalg.norm(p.mean(0)-H_[s])<.05,lambda p:-norm(E_[s]-H_[s])*.018): put('end_'+s,q,g,np.zeros((len(q),2)),wq,'suit')
    put(nm,v,f,uv,w_,'suit',norm(n_),seam=s_)
# --- the edge of the jacket, from the middle of the back to the button: here the collar and the lapels fold over
c,cl=max((l for l in chains(CV,CF) if CV[l[0]][:,2].mean()>1.15),key=lambda l:len(l[0])); line,_=even(CV[c],.004,cl,90); line=line[:-1]; i=np.argmax(line[:,1]-1e3*(np.abs(line[:,0])>.03)); line=np.roll(line,-i,0); line=line if line[10,0]>0 else np.roll(line[::-1],1,0); e_=np.argmin(line[:,2]); line=line[:e_+1]; line[0,0]=0; n_=card.near(line)[1]; T=norm(np.gradient(line,axis=0)); inn=np.cross(T,n_); inn=inn if (inn[:5,2]).mean()<0 else -inn
ZG=1.350; gi=np.nonzero((line[:,1]<-.02)&(line[:,2]<ZG))[0][0]; G0=line[gi]; print('gorge starts',G0.round(3),'edge ends',line[-1].round(3),len(line),gi)
L2,G1,C2=np.array([.114,1.268]),None,None; g0=G0[[0,2]]; G1=g0+(L2-g0)*.60; nt=norm(L2-g0); C2=G1+np.array([-nt[1],nt[0]])*.031+nt*.003; on_=lambda p:np.array([ray(q[0],q[1],card) for q in p])
# the closed front, as one smooth piece of cloth: here the left side lies over the right side
card0=card; zc=np.linspace(1.175,.930,40); xc=np.linspace(-.055,.055,23); yl=fill(np.array([ray(-.056,z_,card0)[1] for z_ in zc])); yr=fill(np.array([ray(.056,z_,card0)[1] for z_ in zc])); yl,yr=(smooth_line(np.c_[q,q,q],12)[:,0] for q in (yl,yr)); pv=np.array([[x_,a*(1-(x_+.055)/.11)+b*(x_+.055)/.11-.0075*(1-(x_/.056)**2),z_] for z_,a,b in zip(zc,yl,yr) for x_ in xc]); pf=grid(40,23); pf=pf if normals(pv,pf)[:,1].mean()<0 else pf[:,::-1]; card=Ground((CV,CF),(pv,pf))
def piece(R,E,mid=None,low=None,g0_=.0062,g1=.0034,lf=11,th=.0024,it=16,fixends=False):
    s=np.linspace(0,1,lf)[:,None,None]; P=R[None]*(1-s)+E[None]*s; P=P if mid is None else mid(P,s[:,0,0]); r,c=P.shape[:2]; roll=np.linspace(0,1,r); g=np.where(roll<.01,-.0015,g1+(g0_-g1)*np.sin(np.pi*np.clip(roll/.5,0,1))**.7*(roll<.5)); G_=Ground((CV,CF),(B,F2))
    g=np.repeat(g[:,None],c,1)*(1 if low is None else low)[None] if low is not None else np.repeat(g[:,None],c,1)
    for i in range(it):
        q=P.copy(); q[1:-1]=(P[:-2]+P[2:])/2; q[:,1:-1]=q[:,1:-1]*.6+(P[:,:-2]+P[:,2:])/2*.4
        if i<it-4: P[1:-1,1:-1]+=((q-P)*.5)[1:-1,1:-1]
        o,m,e=card.near(P[1:].reshape(-1,3)); want=g[1:].ravel(); off=np.clip(want-e,-.004,.02)*.8; P[1:]+=(m*off[:,None]).reshape(r-1,c,3)
    f=grid(r,c); v=P.reshape(-1,3); N=normals(v,f); m=card.near(v)[1]; f=f if (N*m).sum(1)[c:].mean()>0 else f[:,::-1]; return v,f,(r,c)
def bez(a,b,c_,t): t=t[:,None]; return a*(1-t)**2+2*b*t*(1-t)+c_*t*t
# the lapel
tt=np.linspace(0,1,34); fr=line[gi:][::-1]; q=np.r_[0,np.cumsum(np.linalg.norm(np.diff(fr,axis=0),axis=1))]; R=np.stack([np.interp(tt*q[-1],q,fr[:,i]) for i in range(3)],1); E2=bez(R[0][[0,2]]+[.004,0],np.array([.092,1.150]),L2,tt); E3=on_(E2); E3=np.stack([fill(E3[:,i]) for i in range(3)],1); LOW=.25+.75*sm(0,.16,tt); lv,lf_,ls=piece(R,E3,low=LOW); R_l=R.copy()
# the collar
cc=np.linspace(0,1,36); bk=line[:gi+1]; q=np.r_[0,np.cumsum(np.linalg.norm(np.diff(bk,axis=0),axis=1))]; R=np.stack([np.interp(cc*q[-1],q,bk[:,i]) for i in range(3)],1); In=np.stack([np.interp(cc*q[-1],q,inn[:gi+1,i]) for i in range(3)],1); wide=PchipInterpolator([0,.35,.7,1],[.044,.047,.050,.052])(cc); C3,G3=on_([C2,G1]); kn=np.array([0,8,15,21]); far_=card.near(R[kn]+In[kn]*wide[kn,None])[0]; E3=CubicSpline(np.r_[cc[kn],1.],np.vstack([far_,C3]),bc_type=((1,(far_[1]-far_[0])*[1,0,0]/(cc[8]-cc[0])),(2,(0,0,0))))(cc); E3=card.near(E3)[0]; E3[-1]=C3
In=norm(smooth_line(In,20))
def bent(P,s):
    a=np.linalg.norm(G3-R[-1]); b=np.linalg.norm(C3-G3); m=a/(a+b); p=np.where((s<m)[:,None],R[-1]+(G3-R[-1])*(s/m)[:,None],G3+(C3-G3)*((s-m)/(1-m))[:,None]); k_=sm(.62,1.,cc)[None,:,None]; straight=R[-1]+(C3-R[-1])*s[:,None]; return P+(p-straight)[:,None]*k_
cv_,cf_,cs=piece(R,E3,bent,g0_=.0070,g1=.0046)
g_=(1-sm(0,.36,tt))**1.3; RL=R_l.copy(); RL[:,0]-=.0165*g_; RL[:,2]-=.008*g_; Y_=on_(RL[:,[0,2]])[:,1]; Y_=np.where(np.isfinite(Y_)&(np.abs(Y_-R_l[:,1])<.012)&(RL[:,2]<1.172),Y_,R_l[:,1]); RL[:,1]=Y_; RL=smooth_line(RL,6); EL=E2.copy(); EL[:,0]-=.012*g_; EL[:,1]-=.008*g_; E4=on_(EL); E4=np.stack([fill(E4[:,i]) for i in range(3)],1); lvL,lfL,_=piece(RL,E4,low=LOW); up_=np.tile(.0032*g_,11); lvL=lvL-np.array([0,1.,0])*up_[:,None]
zf=np.linspace(RL[0,2]+.003,.932,30); uf=np.array([-.0160,-.0166,-.0163,-.0135,-.004,.010,.028,.050]); hf=np.array([-.0005,.0012,.0034,.0042,.0042,.0034,.0016,-.0006]); rows=[np.array([ray(q,z_,card)+[0,-h_,0] for q,h_ in zip(uf,hf)]) for z_ in zf]; v=np.concatenate(rows); f=grid(30,8); f=f if normals(v,f)[:,1].mean()<0 else f[:,::-1]; put('front',v,f,np.c_[v[:,0],v[:,2]],like(v,CV,cW),'suit')
u_=(pv[pf][:,:,2].max(1)<RL[0,2]+.004); qf,qv=compact(pf[u_],pv); put('front_under',qv,qf,np.c_[qv[:,0],qv[:,2]],like(qv,CV,cW),'suit')
for s,sg in (('l',1),('r',-1)):
    for nm,v,f in (('lapel_',lvL if sg>0 else lv,lfL if sg>0 else lf_),('collar_',cv_,cf_)):
        v=v*[sg,1,1]; f=f if sg>0 else f[:,::-1]; v2,f2=solid(v,f,.0024); put(nm+s,v2,f2,np.c_[np.abs(v2[:,0]),v2[:,2]],calm(like(v2,CV,cW),.3),'suit')
# --- pocket and buttons
u=np.linspace(0,1,14); R=[]
for j in range(5): R.append(on_(np.c_[.052+.100*u,1.192+.010*u+.022*j/4]))
R=np.stack(R); v=R.reshape(-1,3); v=v+card.near(v)[1]*.0024; f=grid(5,14); f=f if (normals(v,f)[:,1]).mean()<0 else f[:,::-1]; v2,f2=solid(v,f,.0030); put('pocket',v2,f2,np.c_[v2[:,0],v2[:,2]],like(v2,CV,cW),'suit')
p=ray(.0,ZB-.012,card); nb_=card.near(p[None])[1][0]; v,f=button(p,nb_,.0095,.0030); put('button_0',v,f,np.zeros((len(v),2)),np.repeat(like(p[None],CV,cW,8),len(v),0),'button')
for s,sg in (('l',1),('r',-1)):
    ax=norm(E_[s]-H_[s]); out_=norm(np.cross(ax,(0,0,1.))*(1 if np.cross(ax,(0,0,1.))[0]*sg>0 else -1)); dr=norm(out_*.9+np.array([0,0,.12]))
    for j in range(3):
        o=H_[s]+ax*(.018+.017*j); h_=card.t.ray_cast(Vector(o),Vector(dr),.12); 
        if h_[0]: p=np.array(h_[0]); v,f=button(p,norm(card.near(p[None])[1][0]),.0062,.0022); put(f'cuffbutton_{s}{j}',v,f,np.zeros((len(v),2)),np.repeat(like(p[None],CV,cW,8),len(v),0),'button')
# --- the cuffs of the shirt: 1.3 cm longer than the jacket
for s in 'lr':
    v,f,uv,pos,u_=sleeve_end(H_[s],E_[s],Ground((bodyV[Bi],BF),hands),-.0200,.030,.0042); w_=np.zeros((len(v),len(names))); g_=sm(.03,-.02,pos(v)[0]); w_[:,I('lowerarm_'+s)]=1-.55*g_; w_[:,I('hand_'+s)]=.55*g_; on=v[:,2]<DESK+.001; v[on,2]=DESK+.001; put('cuff_'+s,v,f,uv,w_,'cotton')
# --- the collar of the shirt
skinN=Ground((bodyV[Bi],BF),head); nb=np.array(Bo['neck_01']['h']); ax=norm(np.array(Bo['head']['h'])-nb); under=Ground((B,F2),(bodyV[Bi],BF)); m=48
def ring(front,back,gap):
    o=[]
    for a in np.linspace(np.pi,0,m):
        z0=front+(back-front)*(.5-.5*np.cos(a)); c=nb+ax*((z0-nb[2])/ax[2]); u=np.array([np.sin(a),-np.cos(a),0]); best=0
        for g in (Ground.__new__(Ground),): pass
        h=skinN.t.ray_cast(Vector(c+u*.16),Vector(-u),.16); r=np.linalg.norm(np.array(h[0])-c) if h[0] else .06; o.append(c+u*(r+gap))
    o=np.array(o)
    for _ in range(8): o[1:-1]=(o[:-2]+2*o[1:-1]+o[2:])/4
    return o
base_,roll=ring(1.366,1.404,.0034),ring(1.394,1.440,.0066); aa=np.linspace(np.pi,0,m); roll[:,0]=np.maximum(roll[:,0],.0045*sm(np.pi*.5,0,aa)); base_[:,0]=np.maximum(base_[:,0],0); out=np.c_[np.sin(aa),-np.cos(aa),0*aa]
far=PchipInterpolator([0,.35,.9,1.6,2.4,np.pi],[.0,.022,.034,.030,.022,.018])(aa); down=PchipInterpolator([0,.35,.9,1.6,2.4,np.pi],[.066,.061,.050,.044,.040,.042])(aa); edge=roll+out*far[:,None]-np.array([0,0,1.])*down[:,None]; edge[-1]=roll[-1]+[.037,-.012,-.071]; j=np.arange(m-9,m-1); t_=((j-(m-10))/9.)[:,None]; edge[j]=edge[m-10]*(1-t_)+edge[-1]*t_+np.array([0,0,-.003])*np.sin(np.pi*t_)
rows=[]; st=5; lf=13
for i in range(st): q=i/(st-1); rows.append(base_*(1-q)+roll*q)
for i in range(1,lf+1): q=i/lf; p=roll*(1-q)+edge*q; p=p+norm(out+[0,0,.35])*(.0050*np.sin(np.pi*min(1,q*1.15))*(1-q*.5)); rows.append(p)
R_=np.stack(rows); r,c=R_.shape[:2]; sf=grid(st,c); sv=R_[:st].reshape(-1,3); sf=sf if (normals(sv,sf)*out[np.tile(np.arange(c),st)]).sum()>0 else sf[:,::-1]; under=Ground((B,F2),(bodyV[Bi],BF),(sv,sf))
for it in range(14):
    f_=R_[st+1:].reshape(-1,3); g_=np.repeat(.0040-.0014*np.linspace(0,1,lf-1),c); R_[st+1:]=under.out(f_,g_[:len(f_)]).reshape(-1,c,3)
    if it<12: q=R_.copy(); q[st:-1,1:-1]=(R_[st-1:-2,1:-1]+R_[st+1:,1:-1]+R_[st:-1,:-2]+R_[st:-1,2:])/4; R_[st:-1,1:-1]+=(q-R_)[st:-1,1:-1]*.5; mid=R_[st:-1,0]*.5+R_[st-1:-2,0]*.25+R_[st+1:,0]*.25; mid=mid*.5+R_[st:-1,1]*.5; mid[:,0]=0; R_[st:-1,0]=mid
hv=R_.reshape(-1,3); fl=grid(r,c); N=normals(hv,fl); fl=fl if (N[(st+6)*c:]*out[np.tile(np.arange(c),r-st-6)]).sum()>0 else fl[:,::-1]; cu=np.r_[0,np.cumsum(np.linalg.norm(np.diff(roll,axis=0),axis=1))]; shirtcollar=[]
rl=line[line[:,1]<-.030]; rl=rl[np.argsort(rl[:,2])]; uv_=np.c_[np.tile(cu,r),np.repeat(np.linspace(0,.07,r),c)]; print('roll line up to',rl[-1].round(3))
fr_=(hv[:,1]<-.034)&(hv[:,2]<rl[-1,2]); room=np.where(fr_,np.interp(hv[:,2],rl[:,2],rl[:,0])+.0075-hv[:,0],.03) # where the jacket folds over the collar, the collar goes under it and ends there
leaf_=np.repeat(np.arange(r)>=st+1,c); hv=hv.copy(); lim=np.interp(hv[:,2],rl[:,2],rl[:,1])+.0030; hv[:,1]+=np.maximum(0,lim-hv[:,1])*sm(.024,.009,room)*fr_*leaf_*sm(1.394,1.374,hv[:,2]); room=room+.03*sm(1.376,1.390,hv[:,2]); fl,hv,uv_=cut(hv,fl,room,uv_)
for s,sg in (('l',1),('r',-1)): v=hv*[sg,1,1]; f=fl if sg>0 else fl[:,::-1]; v2,f2=solid(v,f,.0016); shirtcollar.append((v2,f2)); put('neckband_'+s,v2,f2,np.tile(uv_,(2,1)),calm(like(v2,B,wB),.3),'cotton')
# --- the tie: a knot, and the blade that hangs from it
shc=Ground((B,F2),*shirtcollar); kt,kb=1.392,1.352; front=min(ray(0,z_,shc)[1] for z_ in np.linspace(1.356,1.388,7) if np.isfinite(ray(0,z_,shc)[1])); zs=np.linspace(kt,kb,9); q=np.linspace(0,1,9); hw=np.interp(q,[0,.12,.5,1],[.0165,.0215,.0190,.0125]); dp=np.interp(q,[0,.15,.5,1],[.0080,.0115,.0120,.0085]); th=np.linspace(0,2*np.pi,22,endpoint=False); V_=[]; lean=np.interp(q,[0,1],[.006,-.0045])
for z_,a_,b_,y_ in zip(zs,hw,dp,lean): V_.append(np.c_[np.sign(np.sin(th))*np.abs(np.sin(th))**.8*a_,front+.0040+y_-np.cos(th)*b_,z_+.004*(np.abs(np.sin(th))**2)*(z_>1.385)])
V_=np.concatenate([np.array([[0,front+.007,kt-.002]])]+V_+[np.array([[0,front-.001,kb+.001]])]); n=22; i=1+np.arange(9*n).reshape(9,n); j=np.roll(i,-1,1); f=np.concatenate([np.c_[i[:-1].ravel(),j[:-1].ravel(),j[1:].ravel()],np.c_[i[:-1].ravel(),j[1:].ravel(),i[1:].ravel()],np.c_[np.zeros(n,int),j[0],i[0]],np.c_[np.full(n,len(V_)-1),i[-1],j[-1]]]); f=f if (normals(V_,f)[:,1]*(front+.004-V_[:,1])).sum()<0 else f[:,::-1]; wt=calm(like(V_,B,wB,8),.15); put('tie_knot',V_,f,np.c_[V_[:,0]*.92+V_[:,2]*.38,V_[:,2]*.92-V_[:,0]*.38],wt,'tie')
zb=np.linspace(kb+.010,1.095,40); hb=np.interp(zb,[1.02,1.10,1.22,1.33,1.355],[.0410,.0385,.0300,.0190,.0125]); us=np.linspace(-1,1,13); yc=fill(np.array([np.nanmin([ray(q*h_*.8,z_,shc)[1] for q in(-1,-.5,0,.5,1)]) for z_,h_ in zip(zb,hb)])); yc=np.minimum(yc,np.interp(zb,[1.30,kb],[9,front-.002])) if False else yc
yc[0]=front-.0045; yc=np.array([max(y_,ray(0,z_,card)[1]+.0085) if z_<1.17 else y_ for y_,z_ in zip(yc,zb)])
for _ in range(30): yc[1:-1]=np.minimum(yc[1:-1],(yc[:-2]+yc[2:])/2) if _<12 and 0 else (yc[:-2]+2*yc[1:-1]+yc[2:])/4
rows=[]
for z_,h_,y_ in zip(zb,hb,yc): dim=np.exp(-((z_-1.338)/.022)**2); rows.append(np.c_[us*h_,y_-.0012-.0062*(1-np.abs(us)**2.6)+.0034*dim*np.exp(-(us/.30)**2),np.full(13,z_)])
v=np.concatenate(rows); f=grid(40,13); f=f if normals(v,f)[:,1].mean()<0 else f[:,::-1]; v2,f2=solid(v,f,.0020); put('tie_blade',v2,f2,np.c_[v2[:,0],v2[:,2]],calm(like(v2,B,wB,8),.3),'tie')
# the clip sits on the tie
tie=Ground((v,f)); cl=OLD['ReyesTieClip'][0]; z0=cl[:,2].mean(); CLIPZ=1.196; new=cl.copy(); new[:,2]+=CLIPZ-z0; new[:,1]+=np.array([ray(0.,CLIPZ,tie)[1]-.0006-np.percentile(cl[:,1],70)]); rel=cl[:,1]-np.array([np.percentile(cl[np.abs(cl[:,0]-q)<.004,1],70) for q in cl[:,0]]); new[:,1]=np.array([ray(np.clip(q,-.030,.030),CLIPZ,tie)[1] for q in cl[:,0]])-.0008+rel
pickle.dump(dict(parts=PARTS,body=(bodyV[Bi],BF),names=names,clip=new),open('rey_parts.pkl','wb')); print({p['name']:len(p['F']) for p in PARTS},sum(len(p['F']) for p in PARTS))
