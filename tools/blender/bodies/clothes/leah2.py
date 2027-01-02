"""Leah's clothes, every piece on its own: blouse, collar, cardigan with ribs and buttons, skirt"""
from leah1 import *; from parts import *; import pickle,sys
d=pickle.load(open('leah_card.pkl','rb')); k=d['k']; bodyV=skin(V,W,names,D); BF,Bi=compact(bo,np.arange(len(V))); body=Ground((bodyV[Bi],BF)); PARTS=[]  # name, points, triangles, normals, uv, weights, kind
def put(name,P,Q,uv,w,kind,N=None,**x): PARTS.append(dict(name=name,V=P,F=Q,N=normals(P,Q) if N is None else N,uv=uv,W=w,kind=kind,**x))
def like(P,gV,gW,k=4): dd,i=cKDTree(gV).query(P,k=k); q=1/(dd+1e-3)**2; q/=q.sum(1,keepdims=True); return (gW[i]*q[...,None]).sum(1)
# --- the blouse: thin, close to the skin, only as big as you can see it
P,Q,w=suit(2); S=skin(smooth(P,Q,10,.55,fix=sm(1.345,1.375,P[:,2])),w,names,D); x,y,z=P.T; wv=sm(-.022,.022,y); ne=(np.abs(x)-VE(z))*(1-wv)+(1.396-z)*wv; top=np.interp(y,[-.07,.05],[1.388,1.424]); h=np.minimum.reduce([.020-ne,top-z,z-1.12]); h=np.where(np.abs(x)>.15,-.1,h)
S=S+normals(S,Q)*.0022; F2,B,wB=cut(S,Q,h,w); B=body.out(B,.0014); uvB=np.c_[B[:,0],B[:,2]]; blouse=Ground((B,F2)); put('blouse',B,F2,uvB,wB,'cotton')
# --- the skirt: from the waist, with flat folds that open to the hem
n,rw=180,16; th=np.linspace(0,2*np.pi,n,endpoint=False); zs=np.linspace(.862,.505,rw); a_=np.interp(zs,[.505,.80,.90,.935],[.222,.186,.150,.132]); b_=np.interp(zs,[.505,.80,.90,.935],[.172,.132,.104,.090]); pl_=18; ph=(th*pl_/(2*np.pi))%1; fold=np.where(ph<.80,ph/.80,(1-ph)/.20)
P_=np.stack([np.c_[(a+q*(.0015+.0105*sm(.90,.52,z_)))*np.sin(th),-.005-(b+q*(.0015+.0105*sm(.90,.52,z_)))*np.cos(th),0*th+z_] for z_,a,b in zip(zs,a_,b_) for q in (fold,)]); v=P_.reshape(-1,3); i=np.arange(rw*n).reshape(rw,n); j=np.roll(i,-1,1); f=np.concatenate([np.c_[i[:-1].ravel(),i[1:].ravel(),j[1:].ravel()],np.c_[i[:-1].ravel(),j[1:].ravel(),j[:-1].ravel()]]); 
if (normals(v,f)[:,0]*v[:,0]).sum()<0: f=f[:,::-1]
dirs=np.stack([np.sin(th),-np.cos(th),0*th],1); need=np.zeros((rw,n)) # how far the legs push the cloth out, carried down softly to the hem
for a_i in range(rw):
    for b_i in range(n):
        h_=body.t.ray_cast(Vector((0,-.005,zs[a_i]))+Vector(dirs[b_i])*.6,Vector(-dirs[b_i]),.6) if zs[a_i]>.66 else (None,); 
        if h_[0] is not None: need[a_i,b_i]=max(0,np.hypot(h_[0][0],h_[0][1]+.005)+.0035-np.linalg.norm(v.reshape(rw,n,3)[a_i,b_i]-[0,-.005,zs[a_i]]))
for a_i in range(1,rw): need[a_i]=np.maximum(need[a_i],need[a_i-1]*.93)
for _ in range(6): need=np.maximum(need,(need+np.roll(need,1,1)+np.roll(need,-1,1))/3)
for _ in range(4): need[1:-1]=np.maximum(need[1:-1],(need[:-2]+need[1:-1]+need[2:])/3)
v=v+np.tile(dirs,(rw,1))*need.reshape(-1,1); v=v-np.c_[v[:,:2]*[1,1]/np.maximum(np.linalg.norm(v[:,:2],axis=1),1e-6)[:,None],0*v[:,2]]*(.006*sm(.812,.835,v[:,2]))[:,None]
y=v[:,2]; ww=.94*(1-sm(.56,.79,y)); left=sm(-.085,.085,v[:,0]); sw=np.zeros((len(v),len(names))); sw[:,I('pelvis')]=1-ww; sw[:,I('thigh_l')]=ww*left; sw[:,I('thigh_r')]=ww*(1-left); put('skirt',v,f,np.c_[np.tile(th*.18,rw),y],sw,'wool',fold=np.tile(fold,rw))
skirt=(v,f)
# --- the cardigan
h2=np.where(k['A']>.5,k['d']-.012,np.minimum(k['hem'],k['neck'])); CV,CF,*a=loop(d['V'],d['F'],d['W'],k['A'],k['d'],k['neck'],k['hem'],k['t'],k['P']); A,dd_,nn,hem,t,RP=a[1:]; low=Ground((bodyV[Bi],BF),(B,F2),skirt); CV=low.out(CV,.0030); CV=CV+(smooth(CV,CF,2,.5)-CV)*(A<.5)[:,None]; CV=low.out(CV,.0026)
SK=Ground(skirt); pts=CV.copy(); z_=pts[:,2]; near_=(z_<.872)&(A<.5); rad=np.c_[pts[:,0],pts[:,1]+.005,0*z_]; r_=np.linalg.norm(rad,axis=1); rad/=np.maximum(r_,1e-6)[:,None]; push=np.zeros(len(CV))
for i_ in np.nonzero(near_)[0]: # the skirt goes in under the cardigan all the way round
    h_=SK.t.ray_cast(Vector((0,-.005,min(pts[i_,2],.858))),Vector(rad[i_]),.5)
    if h_[0] is not None: push[i_]=max(0.,h_[3]+.0034-r_[i_])
for _ in range(10): push=np.maximum(push,smooth(np.c_[push,push,push],CF,1,.5)[:,0]) # no step where the push begins
CV=CV+rad*push[:,None]; back_=sm(.0,.05,CV[:,1])*sm(.95,.90,CV[:,2])*(A<.5); CV=CV+(smooth(CV,CF,14,.5)-CV)*back_[:,None]; CV=low.out(CV,.0020)
CV,CF,a0,A,dd_,nn,hem,t,RP=thin(CV,CF,.52,a[0],A,dd_,nn,hem,t,RP); a[0]=a0; hem=CV[:,2]-.818-.006*np.cos(np.arctan2(CV[:,0],-CV[:,1]))
CU={s_:sleeve_end((D['hand_'+s_]@np.append(at('hand_'+s_),1))[:3],(D['lowerarm_'+s_]@np.append(at('lowerarm_'+s_),1))[:3],body,.012,.066,.0062) for s_ in 'lr'}
for s_ in 'lr': m_=(A>.5)&((CV[:,0]>0)==(s_=='l') if False else np.linalg.norm(CV-(D['hand_'+s_]@np.append(at('hand_'+s_),1))[:3],axis=1)<.13); q_,r_,l_,b_=CU[s_][3](CV[m_]); g_=sm(.098,.064,q_); CV[m_]+=r_*((b_+.0045-l_)*g_)[:,None]; dd_[m_]=q_
h2=np.where(A>.5,dd_-.060,np.minimum(hem,nn)); CF,CV,cW,A,dd_,nn,hem,t,RP=cut(CV,CF,h2,a[0],A,dd_,nn,hem,t,RP); CN=normals(CV,CF); cW/=cW.sum(1,keepdims=True); g_=sm(.93,.85,CV[:,2])*(A<.5); hip=np.zeros(len(names)); hip[I('pelvis')]=1; cW=cW*(1-g_)[:,None]+hip*g_[:,None]; card=Ground((CV,CF))
seam=np.exp(-((A-.5)/.16)**2)*(nn>.02); CV=CV-CN*(.0011*seam)[:,None]; card=Ground((CV,CF)); CN=card.N
def half(z): return np.interp(z,[.80,.90,1.00,1.10,1.20,1.5],[.180,.160,.140,.150,.160,.160])
for nm,hh in (('torso',.5-A),('sleeve_l',np.where(CV[:,0]>0,A-.5,-1)),('sleeve_r',np.where(CV[:,0]<0,A-.5,-1))):
    f,v,n_,w_,r_,t_,d_,s_,ne_,he_=cut(CV,CF,hh,CN,cW,RP,t,dd_,seam,nn,hem)
    if nm=='torso': uv=np.c_[.150*np.abs(np.arctan2(r_[:,0],-(r_[:,1]-.012)*1.25)),r_[:,2]]
    else:
        s=nm[-1]; S0,H0=at('upperarm_'+s),at('hand_'+s); E0=at('lowerarm_'+s); ax=np.where((t_<1)[:,None],norm(E0-S0),norm(H0-E0)); q=r_-np.where((t_<1)[:,None],S0,E0); q=q-ax*(q*ax).sum(1,keepdims=True); u0=norm(np.cross(ax,(0,1.,0))); w0=np.cross(ax,u0); ph=np.arctan2((q*w0).sum(1),(q*u0).sum(1)); uv=np.c_[.046*np.abs(ph),d_]
    put(nm,v,f,uv,w_,'knit',norm(n_),seam=s_)
def off_book(P,g=.0022):
    R=Ro.from_euler('x',BOOK['tilt'],degrees=True).as_matrix(); q=(P-BOOK['c'])@R; h=np.array(BOOK['size'])/2+g; m=(np.abs(q)<h).all(1); back=m&(q[:,1]>-h[1]*.9); q[back,1]=h[1]; fr=m&~back; q[fr,1]=-h[1]; return q@R.T+BOOK['c']
for p in PARTS:
    if p['kind']=='knit': p['V']=off_book(p['V'])
# --- its bands
L=[even(CV[c],.0045,cl,60) for c,cl in chains(CV,CF)[:4]]; L=[(l,t/t[-1]*max(1,round(t[-1]/.02))*.02) for l,t in L]
for line,tt in L:
    m=line.mean(0); T=norm(np.r_[[line[1]-line[-2]],line[2:]-line[:-2],[line[1]-line[-2]]]); n_=card.near(line)[1]; inn=np.cross(T,n_); u=line+inn*.006; c=line.mean(0)
    if m[2]>1.2: kind,wide,high='neck',.021,.0028
    elif tt[-1]<.4: continue
    else: kind,wide,high='hem',.042,.0026
    fld=lambda p:(lambda i:(nn if kind=='neck' else dd_ if kind=='cuff' else hem)[i])(cKDTree(CV).query(p)[1])
    if (fld(line+inn*.012)-fld(line-inn*.0)).mean()<0: inn=-inn
    v,f,uv=band(line,tt,inn,card,wide,high,ring=True); print(kind,len(line),round(tt[-1],3)); put('band_'+kind+('' if kind!='cuff' else '_'+('l' if m[0]>0 else 'r')),v,f,uv,like(v,CV,cW),'rib')
for s_ in 'lr': v,f,uv=CU[s_][:3]; w_=np.zeros((len(v),len(names))); g_=sm(.05,.0,CU[s_][3](v)[0]); w_[:,I('lowerarm_'+s_)]=1-.5*g_; w_[:,I('hand_'+s_)]=.5*g_; put('band_cuff_'+s_,v,f,uv,w_,'rib')
zz=np.arange(1.232,.826,-.0045); ray=lambda x,z,g:np.array(g.t.ray_cast(Vector((x,-.6,z)),Vector((0,1,0)))[0] or (np.nan,)*3); line=np.array([ray(-.013,q,card) for q in zz]); line=line[np.isfinite(line[:,0])]; line=even(line,.0045,False,8)[0]; v,f,uv=band(line,np.r_[0,np.cumsum(np.linalg.norm(np.diff(line,axis=0),axis=1))],np.tile((1.,0,0),(len(line),1)),card,.026,.0032); put('band_front',v,f,uv,like(v,CV,cW),'rib'); front=Ground((v,f),(CV,CF))
def buttons(name,zs,g,r,gV,gW,x0=0.):
    for i,q in enumerate(zs): p=ray(x0,q,g); n_=g.near(p[None])[1][0]; v,f=button(p,norm(n_+[0,-.4,0]),r); put(f'{name}_{i}',v,f,np.zeros((len(v),2)),np.repeat(like(p[None],gV,gW,8),len(v),0),'button')
buttons('button',(1.205,1.118,1.031,.944,.868),front,.0078,CV,cW)
# --- the front of the blouse: a strip with small buttons
zz=np.arange(1.386,1.15,-.005); line=np.array([ray(-.0125,q,blouse) for q in zz]); line=line[np.isfinite(line[:,0])]; line=even(line,.005,False,6)[0]; v,f,uv=band(line,zz[0]-line[:,2],np.tile((1.,0,0),(len(line),1)),blouse,.025,.0011,over=.0005); uv=np.c_[v[:,0],v[:,2]]; put('placket',v,f,uv,like(v,B,wB),'cotton'); pl=Ground((v,f),(B,F2)); buttons('small',(1.352,1.300,1.248),pl,.0050,B,wB)
# --- the collar: a stand round the neck and two leaves that fall over it
skinN=Ground((bodyV[Bi],BF)); nb=(D['neck_01']@np.append(Bo['neck_01']['h'],1))[:3]; hb=(D['head']@np.append(Bo['head']['h'],1))[:3]; ax=norm(hb-nb)
under=Ground((B,F2),(bodyV[Bi],BF)); m=48
def ring(front,back,gap):
    """a ring round the neck. front and back: its height there"""
    o=[]
    for a in np.linspace(np.pi,0,m): # from the middle of the back to the middle of the front, left half
        z0=front+(back-front)*(.5-.5*np.cos(a)); c=nb+ax*((z0-nb[2])/ax[2]); u=np.array([np.sin(a),-np.cos(a),0]); h=skinN.t.ray_cast(Vector(c+u*.14),Vector(-u),.14); r=np.linalg.norm(np.array(h[0])-c) if h[0] else .055; o.append(c+u*(r+gap))
    o=np.array(o); 
    for _ in range(6): o[1:-1]=(o[:-2]+2*o[1:-1]+o[2:])/4
    return o
base,roll=ring(1.383,1.419,.0030),ring(1.404,1.447,.0062); roll[:,0]=np.maximum(roll[:,0],.0035*sm(np.pi*.5,0,np.linspace(np.pi,0,m))); base[:,0]=np.maximum(base[:,0],0)
aa=np.linspace(np.pi,0,m); out=np.c_[np.sin(aa),-np.cos(aa),0*aa]; far=PchipInterpolator([0,.35,.9,1.6,2.4,np.pi],[.0,.018,.031,.036,.036,.036])(aa); down=PchipInterpolator([0,.35,.9,1.6,2.4,np.pi],[.060,.052,.035,.028,.030,.032])(aa); edge=roll+out*far[:,None]-np.array([0,0,1.])*down[:,None]
edge[-1]=roll[-1]+[.034,-.012,-.061]; j=np.arange(m-9,m-1); t_=((j-(m-10))/9.)[:,None]; edge[j]=edge[m-10]*(1-t_)+edge[-1]*t_+np.array([0,0,-.004])*np.sin(np.pi*t_)
rows=[]; st=5; lf=13
for i in range(st): q=i/(st-1); rows.append(base*(1-q)+roll*q)
for i in range(1,lf+1):
    q=i/lf; p=roll*(1-q)+edge*q; p+=norm(out+[0,0,.35])*(.0055*np.sin(np.pi*min(1,q*1.15))*(1-q*.5))[...,None] if np.ndim(q) else 0; rows.append(p)
R_=np.stack(rows); r,c=R_.shape[:2]
sf=grid(st,c); sv=R_[:st].reshape(-1,3); sn=normals(sv,sf); sf=sf if (sn*out[np.tile(np.arange(c),st)]).sum()>0 else sf[:,::-1]; under=Ground((B,F2),(bodyV[Bi],BF),(sv,sf)) # the leaf lies over the stand, never through it
for it in range(14):
    f_=R_[st+1:].reshape(-1,3); g_=np.repeat(.0042-.0016*np.linspace(0,1,lf-1),c); R_[st+1:]=under.out(f_,g_[:len(f_)]).reshape(-1,c,3)
    if it<12: q=R_.copy(); q[st:-1,1:-1]=(R_[st-1:-2,1:-1]+R_[st+1:,1:-1]+R_[st:-1,:-2]+R_[st:-1,2:])/4; R_[st:-1,1:-1]+=(q-R_)[st:-1,1:-1]*.5; mid=R_[st:-1,0]*.5+R_[st-1:-2,0]*.25+R_[st+1:,0]*.25; mid=mid*.5+R_[st:-1,1]*.5; mid[:,0]=0; R_[st:-1,0]=mid # the middle of the back belongs to both halves
half_=R_.reshape(-1,3); fl=grid(r,c); N=normals(half_,fl); 
if (N[(st+6)*c:]*out[np.tile(np.arange(c),r-st-6)]).sum()<0: fl=fl[:,::-1]
cu=np.r_[0,np.cumsum(np.linalg.norm(np.diff(roll,axis=0),axis=1))]
for s,sg in (('l',1),('r',-1)):
    v=half_*[sg,1,1]; f=fl if sg>0 else fl[:,::-1]; v2,f2=solid(v,f,.0016); uv=np.c_[np.tile(np.tile(cu,r),2),np.tile(np.repeat(np.linspace(0,.07,r),c),2)]; w_=like(v2,B,wB); put('collar_'+s,v2,f2,uv,w_,'cotton',top=np.r_[np.repeat(np.linspace(0,1,r),c),np.zeros(r*c)])
pickle.dump(dict(parts=PARTS,body=(bodyV[Bi],BF),book=d['book'],names=names),open('leah_parts.pkl','wb')); print({p['name']:len(p['F']) for p in PARTS},sum(len(p['F']) for p in PARTS))
