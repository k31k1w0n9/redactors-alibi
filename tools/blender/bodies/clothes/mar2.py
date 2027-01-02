"""Sterling's clothes, every piece on its own: white shirt with an open collar over the jacket, jacket with folded lapels and a black satin edge, cuffs, buttons"""
from mar1 import *; from parts import *
d=pickle.load(open('mar_jacket.pkl','rb')); k=d['k']; bodyV=skin(V,W,names,D); BF,Bi=compact(bo,np.arange(len(V))); body=Ground((bodyV[Bi],BF)); PARTS=[]; head=OLD['MarshHead']; hands=(OLD['MarshHand_l'],OLD['MarshHand_r'])
def put(name,P,Q,uv,w,kind,N=None,**x): PARTS.append(dict(name=name,V=P,F=Q,N=normals(P,Q) if N is None else N,uv=uv,W=w,kind=kind,**x))
def like(P,gV,gW,k=4): dd,i=cKDTree(gV).query(P,k=k); q=1/(dd+1e-3)**2; q/=q.sum(1,keepdims=True); return (gW[i]*q[...,None]).sum(1)
def calm(w,keep):
    w=w.copy(); g=sum(w[:,I(b)] for b in('neck_01','head'))
    for b in('neck_01','head'): w[:,I(b)]*=keep
    w[:,I('spine_03')]+=g*(1-keep); return w
def soft_line(p,k_):
    p=p.copy()
    for _ in range(k_): p[1:-1]=(p[:-2]+2*p[1:-1]+p[2:])/4
    return p
ray=lambda x,z,g:np.array(g.t.ray_cast(Vector((x,-.8,z)),Vector((0,1,0)))[0] or (np.nan,)*3)
def fill(a): i=np.arange(len(a)); k_=np.isfinite(a); return np.interp(i,i[k_],a[k_])
def on(p,g): q=np.array([ray(a[0],a[1],g) for a in p]); q=np.where(np.isfinite(q)&(np.abs(q[:,1:2]+.06)<.14),q,np.nan); q=np.stack([fill(q[:,i]) for i in range(3)],1); q[:,0]=p[:,0]; q[:,2]=p[:,1]; return q
def bez(a,b,c_,t): t=t[:,None]; return a*(1-t)**2+2*b*t*(1-t)+c_*t*t
# --- the shirt
P,Q,w=suit(2); A_=sum(w[:,i] for i,n in enumerate(names) if n.split('_')[0] in('upperarm','lowerarm','hand')); fm=form(P,Q,A_)[0]; S=skin(smooth(np.where((A_<.5)[:,None],np.where((P[:,2]>1.33)[:,None],P,fm),P),Q,12,.55,fix=sm(1.34,1.38,P[:,2])),w,names,D); S=S+normals(S,Q)*.0035; x,y,z=S.T; ZS,SS=1.274,.47
ns=neckline(S,ZS,SS,1.452); h=np.minimum.reduce([ns,.030-neckline(S,ZA,SL,1.437),z-1.12]); h=np.where(np.abs(x-.01)>.16,-.1,h); F2,B,wB=cut(S,Q,h,w); skinG=Ground((bodyV[Bi],BF),head); B=skinG.out(B,.0026); wB=calm(wB,.3); put('shirt',B,F2,np.c_[B[:,0],B[:,2]],wB,'cotton'); shirt=Ground((B,F2))
# --- a little skin at the bottom of the opening, where the old skin of the head stops
q_=bodyV[Bi]; fs,vs,ws_=cut(q_,BF,np.minimum.reduce([1.338-q_[:,2],q_[:,2]-1.215,.050-np.abs(q_[:,0]-.014),-.02-q_[:,1]]),W[Bi]); vs=vs-normals(vs,fs)*.0008; put('chest',vs,fs,np.zeros((len(vs),2)),calm(ws_,.3),'skin')
# --- the jacket
CV,CF,*a=loop(d['V'],d['F'],d['W'],k['A'],k['d'],k['neck'],k['hem'],k['t'],k['P']); A,dd_,nn,hem,t,RP=a[1:]; cW=a[0]; low=Ground((bodyV[Bi],BF),(B,F2)); CV=low.out(CV,.0040); CV=CV+(smooth(CV,CF,4,.5)-CV)*(A<.5)[:,None]
px=np.abs(CV[:,0]-.004); CV[:,2]+=.008*np.exp(-((px-.156)/.030)**2)*sm(1.28,1.35,CV[:,2])
for s in 'lr':
    e_=sleeve_end(H_[s],E_[s],body,.000,.075,.0100); m=(A>.5)&(np.linalg.norm(CV-H_[s],axis=1)<.15); q_,r_,l_,b_=e_[3](CV[m]); g_=sm(.080,.030,q_); CV[m]+=r_*((b_+.0100-l_)*g_)[:,None]; dd_[m]=q_
lo=(CV[:,1]<-.215)&(A>.5); CV[lo,2]=np.maximum(CV[lo,2],DESK+.0015)
nn=np.where((CV[:,2]>1.10)&(np.abs(CV[:,0]-.01)<.17)&(A<.5),neckline(CV,ZA,SL,1.437),.2); h2=np.where(A>.5,dd_-.002,np.minimum(CV[:,2]-.955,nn)); CF,CV,cW,A,dd_,nn,hem,t,RP=cut(CV,CF,h2,cW,A,dd_,nn,hem,t,RP); CV,CF,cW,A,dd_,nn,hem,t,RP=thin(CV,CF,.60,cW,A,dd_,nn,hem,t,RP); cW/=cW.sum(1,keepdims=True)
CN=normals(CV,CF); up=(nn>.02)*sm(1.16,1.22,CV[:,2]); seam=np.exp(-((A-.5)/.13)**2)*up; rope=np.exp(-((A-.70)/.12)**2)*up; CV=CV+CN*(.0020*rope-.0015*seam)[:,None]; CN=normals(CV,CF); card=Ground((CV,CF))
for nm,hh in (('coat',np.minimum(.5-A,np.where(nn<.05,nn-.004,1))),('sleeve_l',np.where(CV[:,0]>0,A-.5,-1)),('sleeve_r',np.where(CV[:,0]<0,A-.5,-1))):
    f,v,n_,w_,r_,t_,d_,s_=cut(CV,CF,hh,CN,cW,RP,t,dd_,seam)
    if nm=='coat': uv=np.c_[.155*np.abs(np.arctan2(r_[:,0],-(r_[:,1]-.0)*1.3)),r_[:,2]]
    else:
        s=nm[-1]; a0,b0,c0=at('upperarm_'+s),at('lowerarm_'+s),at('hand_'+s); ax=np.where((t_<1)[:,None],norm(b0-a0),norm(c0-b0)); q=r_-np.where((t_<1)[:,None],a0,b0); q=q-ax*(q*ax).sum(1,keepdims=True); u0=norm(np.cross(ax,(0,1.,0))); w0=np.cross(ax,u0); uv=np.c_[.050*np.abs(np.arctan2((q*w0).sum(1),(q*u0).sum(1))),d_]
    put(nm,v,f,uv,w_,'suit',norm(n_),seam=s_)
# --- the edge of the opening, as one line for each side: from the middle of the back to the point where the jacket crosses
c,cl=max((l for l in chains(CV,CF) if CV[l[0]][:,2].mean()>1.15),key=lambda l:len(l[0])); ln,_=even(CV[c],.004,cl,90); ln=ln[:-1]; b0=np.argmin(np.abs(ln[:,0]-.024)+10*(ln[:,1]<.02)); ln=np.roll(ln,-b0,0); low_=np.argmin(ln[:,2]); EDGE={}
one=ln[:low_+1]; two=np.vstack([ln[:1],ln[low_:][::-1]]); one,two=(one,two) if one[len(one)//3,0]>two[len(two)//3,0] else (two,one); EDGE={1:one,-1:two}; print('edge ends',ln[low_].round(3),len(one),len(two))
def piece(R,E,g,mid=None,low=None,g0_=.0060,g1=.0034,lf=12,it=16):
    s=np.linspace(0,1,lf)[:,None,None]; P=R[None]*(1-s)+E[None]*s; P=P if mid is None else mid(P,s[:,0,0]); r,c=P.shape[:2]; roll=np.linspace(0,1,r); h=np.where(roll<.01,-.0010,g1+(g0_-g1)*np.sin(np.pi*np.clip(roll/.5,0,1))**.7*(roll<.5)); h=np.repeat(h[:,None],c,1)*(1 if low is None else low[None])
    for i in range(it):
        q=P.copy(); q[1:-1]=(P[:-2]+P[2:])/2; q[:,1:-1]=q[:,1:-1]*.6+(P[:,:-2]+P[:,2:])/2*.4
        if i<it-4: P[1:-1,1:-1]+=((q-P)*.5)[1:-1,1:-1]
        o,m,e=g.near(P[1:].reshape(-1,3)); off=np.clip(h[1:].ravel()-e,-.004,.02)*.8; P[1:]+=(m*off[:,None]).reshape(r-1,c,3)
    f=grid(r,c); v=P.reshape(-1,3); N=normals(v,f); m=g.near(v)[1]; f=f if (N*m).sum(1)[c:].mean()>0 else f[:,::-1]; return v,f,P
def cord(line,width,g,inn,name,w_from,high=.0011):
    """the black satin edge"""
    l,t_=even(line,.0045,False,2); v,f,uv=band(l,t_,np.stack([np.interp(t_,np.linspace(0,t_[-1],len(inn)),inn[:,i]) for i in range(3)],1),g,width,high,over=.0012,tuck=.0022); put(name,v,f,uv,calm(like(v,*w_from),.3),'trim')
tt=np.linspace(0,1,36); ZG=1.358; LAP={}; G0_={}
def gorge(sg): e=EDGE[sg]; gi=np.nonzero((e[:,1]<.0)&(e[:,2]<ZG))[0][0]; return e,gi
def sample(p,u): q=np.r_[0,np.cumsum(np.linalg.norm(np.diff(p,axis=0),axis=1))]; return np.stack([np.interp(u*q[-1],q,p[:,i]) for i in range(3)],1)
# her left lapel lies below, her right one goes over it down to the button
BN=np.array([.064,1.132]); TIP={1:np.array([.122,1.292]),-1:np.array([-.108,1.284])}; grounds=(CV,CF)
for sg in (1,-1):
    e,gi=gorge(sg); fr=e[gi:][::-1]; ap=e[-1]; end=np.array([-.020,1.178]) if sg>0 else BN; ext=on(np.linspace(end,ap[[0,2]],14)[:-1],card); R=sample(soft_line(np.vstack([ext,fr]),14),tt); G0_[sg]=R[-1]; E2=bez(end+np.array([.004*sg,-.002]),np.array([.085,1.190]) if sg>0 else np.array([-.040,1.158]),TIP[sg],tt); g=Ground(grounds) if sg>0 else Ground(grounds,LAP[1][:2]); E3=on(E2,g); v,f,Pg=piece(R,E3,g,low=.35+.65*sm(0,.16,tt)); LAP[sg]=(v,f,Pg)
    v2,f2=solid(v,f,.0024); put('lapel_'+('l' if sg>0 else 'r'),v2,f2,np.c_[v2[:,0],v2[:,2]],calm(like(v2,CV,cW),.3),'suit')
    edge_=np.vstack([Pg[-1],Pg[::-1,-1][1:]]); edge_=Pg[-1]; inn=norm(Pg[-3]-Pg[-1]); cord(edge_,.0075,Ground((v,f)),inn,'trim_a'+str(sg),(CV,cW)); top_=Pg[1:,-1]; cord(top_,.0075,Ground((v,f)),norm(Pg[1:,-4]-Pg[1:,-1]),'trim_b'+str(sg),(CV,cW))
# the collar of the jacket
cc=np.linspace(0,1,38); COLL={}
for sg in (1,-1):
    e,gi=gorge(sg); R=sample(np.vstack([e[:gi],G0_[sg][None]]),cc); T=norm(np.gradient(R,axis=0)); n_=card.near(R)[1]; In=np.cross(T,n_); In=In if In[:5,2].mean()<0 else -In; In=norm(soft_line(In,20)); wide=np.interp(cc,[0,.35,.7,1],[.046,.050,.055,.058]); g0=G0_[sg][[0,2]]; L2=TIP[sg]; nt=norm(L2-g0); G1=g0+(L2-g0)*.62; C2=G1+np.array([-nt[1],nt[0]])*sg*.030+nt*.006; G3,C3=on(np.array([G1,C2]),card); kn=np.array([0,8,16,23]); far_=card.near(R[kn]+In[kn]*wide[kn,None])[0]; E3=CubicSpline(np.r_[cc[kn],1.],np.vstack([far_,C3]),bc_type=((1,(far_[1]-far_[0])*[1,0,0]/(cc[8]-cc[0])),(2,(0,0,0))))(cc); E3=card.near(E3)[0]; E3[-1]=C3
    def bent(P,s,R=R,G3=G3,C3=C3):
        a=np.linalg.norm(G3-R[-1]); b=np.linalg.norm(C3-G3); m=a/(a+b); p=np.where((s<m)[:,None],R[-1]+(G3-R[-1])*(s/m)[:,None],G3+(C3-G3)*((s-m)/(1-m))[:,None]); k_=sm(.62,1.,cc)[None,:,None]; return P+(p-(R[-1]+(C3-R[-1])*s[:,None]))[:,None]*k_
    v,f,Pg=piece(R,E3,card,bent,g0_=.0066,g1=.0044); COLL[sg]=(v,f,Pg); v2,f2=solid(v,f,.0024); nm='l' if sg>0 else 'r'; put('collar_'+nm,v2,f2,np.c_[v2[:,0],v2[:,2]],calm(like(v2,CV,cW),.3),'suit'); g=Ground((v,f)); cord(Pg[-1],.0075,g,norm(Pg[-3]-Pg[-1]),'trim_c'+str(sg),(CV,cW)); q=Pg[7:,-1]; cord(q,.0075,g,norm(Pg[7:,-4]-Pg[7:,-1]),'trim_d'+str(sg),(CV,cW))
# --- the front edge below the button side, right over left, and the buttons
zf=np.linspace(BN[1]-.001,.957,26); uf=np.array([.0005,.0012,-.0005,-.005,-.016,-.032,-.055]); hf=np.array([-.0005,.0012,.0034,.0042,.0040,.0022,-.0006]); xe=BN[0]+(BN[1]-zf)*.085; rows=[np.array([ray(e+u,z_,card)+[0,-h_,0] for u,h_ in zip(uf,hf)]) for z_,e in zip(zf,xe)]; v=np.concatenate(rows); f=grid(26,7); f=f if normals(v,f)[:,1].mean()<0 else f[:,::-1]; put('front',v,f,np.c_[v[:,0],v[:,2]],like(v,CV,cW),'suit'); fg=Ground((v,f),(CV,CF))
def knob(p,g,r,name,h=.0028): n_=g.near(p[None])[1][0]; v,f=button(p,n_,r,h); put(name,v,f,np.zeros((len(v),2)),np.repeat(like(p[None],CV,cW,8),len(v),0),'button')
for i,z_ in enumerate((1.113,1.052)): knob(ray(BN[0]+(BN[1]-z_)*.085-.0155,z_,fg),fg,.0102,f'button_{i}')
# a dart, a thin dark line that shapes the front
for sg,x0,x1 in ((-1,-.066,-.078),(1,.108,.112)):
    q=np.linspace(0,1,24); l=on(np.c_[x0+(x1-x0)*q,1.222-.150*q],card); wd=.0009*np.sin(np.pi*np.clip(q,.02,.98))**.4; m=card.near(l)[1]; side=norm(np.cross(norm(np.gradient(l,axis=0)),m)); v=np.vstack([l-side*wd[:,None]+m*.0003,l+side*wd[:,None]+m*.0003]); f=grid(2,24); f=f if (normals(v,f)*np.tile(m,(2,1))).sum()>0 else f[:,::-1]; put('dart'+str(sg),v,f,np.zeros((len(v),2)),like(v,CV,cW),'trim')
# --- the ends of the sleeves: a turned cuff, and the white cuff of the shirt
for s,sg in (('l',1),('r',-1)):
    v,f,uv,pos,u_=sleeve_end(H_[s],E_[s],body,-.004,.047,.0128); v[:,2]=np.maximum(v[:,2],DESK+.0008); w_=np.zeros((len(v),len(names))); w_[:,I('lowerarm_'+s)]=.85; w_[:,I('hand_'+s)]=.15; put('band_'+s,v,f,uv*[1.6,1],w_,'suit'); bg=Ground((v,f))
    v,f,uv,pos,u_=sleeve_end(H_[s],E_[s],Ground((bodyV[Bi],BF),*hands),-.0175,.030,.0042); g_=sm(.03,-.02,pos(v)[0]); w_=np.zeros((len(v),len(names))); w_[:,I('lowerarm_'+s)]=1-.55*g_; w_[:,I('hand_'+s)]=.55*g_; v[:,2]=np.maximum(v[:,2],DESK+.0005); put('cuff_'+s,v,f,uv,w_,'cotton')
    ax=norm(E_[s]-H_[s]); o_=np.cross(ax,(0,0,1.)); o_=norm(o_*(1 if o_[0]*sg>0 else -1)); dr=norm(o_*.85+np.array([0,-.2,.35]))
    for j in range(3):
        h_=bg.t.ray_cast(Vector(H_[s]+ax*(.008+.0135*j)),Vector(dr),.12)
        if h_[0]: p=np.array(h_[0]); v,f=button(p,norm(bg.near(p[None])[1][0]),.0052,.0020); put(f'cuffbutton_{s}{j}',v,f,np.zeros((len(v),2)),np.repeat(np.eye(len(names))[I('lowerarm_'+s)][None],len(v),0),'button')
# --- the collar of the shirt: open, it lies over the collar of the jacket
from scipy.interpolate import RegularGridInterpolator as RGI
ew=Ground((B,F2))
for sg in (1,-1):
    Pg=COLL[sg][2]; r0,c0=Pg.shape[:2]; f=COLL[sg][1]; Nn=normals(Pg.reshape(-1,3),f).reshape(r0,c0,3); gr=(np.linspace(0,1,r0),cc); IP,IN=RGI(gr,Pg),RGI(gr,Nn); m,n=46,15; u=np.linspace(0,1,m); t=np.linspace(0,1,n); U,T_=np.meshgrid(u,t); smax=np.interp(u,[0,.4,.8,1],[.60,.64,.80,.93]); s_=T_*smax[None]; c_=U*(1-.045*T_*sm(.55,1,U)); q=np.stack([s_,c_.clip(0,1)],-1); L=IP(q)+IN(q)*.0046
    zk=1.372; K=ray(XC(zk)+sg*(SS*(zk-ZS)+.004),zk,ew); K=K if np.isfinite(K).all() else Pg[0,-1]-[sg*.012,0,0]; K=K+[0,-.0035,0]; b_=sm(.50,1.,u)[:,None]; R0=Pg[0]; R0=np.stack([np.interp(u,cc,R0[:,i]) for i in range(3)],1); outw=norm(R0-np.array([NECK[0],NECK[1],0])-R0*[0,0,1]); RS=R0+(np.array([0,0,.0165])-outw*.0035)*(1-b_)+b_*(K-Pg[0,-1]); RS=soft_line(RS,6)
    g_=sm(0,.34,T_)[...,None]; L=RS[None]*(1-g_)+L*g_+norm(outw+[0,0,.6])[None]*(.0040*np.sin(np.pi*np.clip(T_/.40,0,1))*(1-.4*U))[...,None]
    st_=RS[None]*(1-T_[...,None])+L[-1][None]*T_[...,None]; k_=(sm(.70,1,U))[...,None]; L=L*(1-k_)+st_*k_; top_=Ground(COLL[sg][:2],LAP[sg][:2]); L[2:]=top_.out(L[2:].reshape(-1,3),.0046).reshape(n-2,m,3)
    for _ in range(5): q=L.copy(); q[1:-1,1:-1]=(L[:-2,1:-1]+L[2:,1:-1]+L[1:-1,:-2]+L[1:-1,2:])/4; L=L+(q-L)*.5*np.where((T_>0)[...,None],1,0)
    inner=RS-np.array([0,0,1.])*(.014*(1-b_)+.001)-outw*.0015; R_=np.concatenate([inner[None],(inner*.4+RS*.6)[None],L]); R_[:,0,0]=NECK[0]; r,c=R_.shape[:2]; hv=R_.reshape(-1,3); fl=grid(r,c); N=normals(hv,fl); fl=fl if (N[8*c:]*np.tile(outw,(r-8,1))).sum()>0 else fl[:,::-1]; cu=np.r_[0,np.cumsum(np.linalg.norm(np.diff(RS,axis=0),axis=1))]; v2,f2=solid(hv,fl,.0016); put('neckband_'+('l' if sg>0 else 'r'),v2,f2,np.c_[np.tile(np.tile(cu,r),2),np.tile(np.repeat(np.linspace(0,.07,r),c),2)],calm(like(v2,B,wB),.3),'cotton')
# the gold pin sits on her left lapel
pg=Ground(LAP[1][:2],(CV,CF)); pc=np.array([.071,0,1.290]); h_=ray(pc[0],pc[2],pg); n_=pg.near(h_[None])[1][0]; pins={}; a0=np.concatenate([OLD['MarshPin'][0],OLD['MarshPinDome'][0]]); c0=a0.mean(0); old_n=norm(np.cross(a0[10]-c0,a0[60]-c0)); un,si,vt=np.linalg.svd(OLD['MarshPin'][0]-OLD['MarshPin'][0].mean(0)); old_n=vt[2]*(1 if vt[2][1]<0 else -1); Rn=turnto(old_n,n_); back_=((OLD['MarshPin'][0]-c0)@old_n).min()
for nm in ('MarshPin','MarshPinDome'): pins[nm]=(OLD[nm][0]-c0)@Rn.T+h_+n_*(-back_+.0002)
pickle.dump(dict(parts=PARTS,body=(bodyV[Bi],BF),names=names,pins=pins),open('mar_parts.pkl','wb')); print({p['name']:len(p['F']) for p in PARTS},sum(len(p['F']) for p in PARTS))
