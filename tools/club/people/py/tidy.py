"""cleans what the fall of the cloth leaves behind at the open edges: a cuff is sewn double and ends flat and even, and the open collar is one clean line from the zip to its corner"""
from hang import *
from scipy.sparse import coo_matrix,diags
from scipy.sparse.linalg import spsolve
def line(P,w,stiff):
    """a clean line: near the old points where w is big, and without corners"""
    n=len(P); D=np.diff(np.eye(n),3,axis=0); return np.linalg.solve(np.diag(w)+stiff*D.T@D,w[:,None]*P)
e_=lambda n,d: float(os.environ.get(n,d))
def cuffs(j,V,W,p,end=.062,start=.125,flat=.50,wide_=.92):
    """the last centimetres of each sleeve: the same smooth shape, flatter and flatter, down to an even hem"""
    j=j.copy(); arm=W[:,[ix(b+k) for b in ('upperarm','lowerarm','hand') for k in ('_r','_l')]].sum(1)
    for k in ('_r','_l'):
        sg=np.sign(p.J['hand'+k][0]); on=(arm>.5)&(np.sign(V[:,0])==sg); rim=on&RIM; c=V[rim].mean(0); up=norm(p.J['lowerarm'+k]-c); d=(V-c)@up; e1=norm(np.cross(up,[0,0,1.])); e2=np.cross(up,e1); th=np.arctan2((V-c)@e2,(V-c)@e1)
        s=np.where(rim,0,d); base=lambda s,t:np.stack([np.ones_like(s),s]+[f(h*t) for h in (1,2,3) for f in (np.cos,np.sin)],1); m=on&(s>.035)&(s<.125); X=np.linalg.lstsq(base(s[m],th[m]),j[m],rcond=None)[0]; way=norm(X[1]); X[1]=way*max(np.linalg.norm(X[1]),.97)
        H=X[2:]-np.outer(X[2:]@way,way); t=np.linspace(0,2*np.pi,200); ring=base(0*t,t)[:,2:]@H; u,sv,vt=np.linalg.svd(ring,full_matrices=False); a,b=vt[0],vt[1]; b2=norm(b*np.array([1,0,1])) # the front and the back of the cuff end at the same height
        q=on&(s<start+.02); f=sm(start,.0,s[q]); R_=base(0*s[q],th[q])[:,2:]@H; long_=np.linalg.norm(np.diff(ring,axis=0),axis=1).sum(); thin=1+(flat*sv[0]/sv[1]-1)*f if flat*sv[0]<sv[1] else 1+0*f
        rr=np.outer(ring@a,a)+np.outer(ring@b,b)*(flat*sv[0]/sv[1] if flat*sv[0]<sv[1] else 1); L0=np.linalg.norm(np.diff(V[rim][np.argsort(th[rim])],axis=0),axis=1).sum()*wide_; wide=1+(L0/np.linalg.norm(np.diff(rr,axis=0),axis=1).sum()-1)*f
        new=X[0]+s[q][:,None]*X[1]+np.outer(R_@a,a)*wide[:,None]+(R_@b*thin*wide)[:,None]*norm3(b*(1-f[:,None])+b2*f[:,None]); w=sm(start,end,s[q])[:,None]; j[q]=j[q]*(1-w)+new*w; print('cuff',k,'flat',np.round(sv[:2],2),'round it',round(long_,3),'sewn',round(L0,3))
    return j
def lapels(j,V,F,way,n0,far=.055,keep=5,stiff=40.):
    n=len(V); A=way; B=np.concatenate([way[:1],np.arange(n0,n)]); E=np.sort(np.concatenate([F[:,[0,1]],F[:,[1,2]],F[:,[2,0]]]),1); u,c=np.unique(E,axis=0,return_counts=True); g={}
    for a,b in u[c==1]: g.setdefault(a,[]).append(b); g.setdefault(b,[]).append(a)
    new=j.copy(); fixed={}
    for edge in (A,B):
        P=j[edge]; w=np.full(len(P),.0); w[:keep]=1e4; w[-1]=e_('CORNER',.4); Q=line(P,w,stiff); 
        rim=[edge[-1]]; last=edge[-2]
        for _ in range(11): nx=[q for q in g[rim[-1]] if q!=last][0]; last=rim[-1]; rim.append(nx)
        rim=np.array(rim); P2=j[rim].copy(); P2[0]=Q[-1]; w2=np.zeros(len(rim)); w2[0]=1e4; w2[-4:]=1e4; w2[1:-4]=.3; Q2=line(P2,w2,stiff*.5); fixed.update({int(a):q for a,q in zip(edge,Q)}); fixed.update({int(a):q for a,q in zip(rim[1:],Q2[1:])})
    idx=np.array(list(fixed)); val=np.array(list(fixed.values())); from scipy.spatial import cKDTree
    moved=idx[np.linalg.norm(val-j[idx],axis=1)>.0015]; side=np.zeros(n); dist=cKDTree(V[moved]).query(V)[0]; free=(dist<far); free[idx]=False; free&=~RIM
    for a,q in fixed.items(): new[a]=q
    k=np.concatenate([u,u[:,::-1]]); A_=coo_matrix((np.ones(len(k)),(k[:,0],k[:,1])),(n,n)).tocsr(); L=diags(1/np.maximum(np.asarray(A_.sum(1)).ravel(),1))@A_-diags(np.ones(n)); L=L.tocsr()[~RIM]; U=np.nonzero(free)[0]; K=np.nonzero(~free)[0]
    M=L[:,U]; r=-(L[:,K]@new[K]); new[U]=np.stack([spsolve((M.T@M).tocsc(),M.T@r[:,d]) for d in range(3)],1); print('collar: points',len(U),'moved mm',np.round(np.linalg.norm(new-j,axis=1)[U].mean()*1000,1),'most',np.round(np.linalg.norm(new-j,axis=1).max()*1000,1)); return new
def hem(j,V,F,stiff=6.,far=.045):
    """the lower edge is double cloth: it keeps its big waves, but no small crumples"""
    n=len(V); E=np.sort(np.concatenate([F[:,[0,1]],F[:,[1,2]],F[:,[2,0]]]),1); u,c=np.unique(E,axis=0,return_counts=True); g={}
    for a,b in u[c==1]: g.setdefault(a,[]).append(b); g.setdefault(b,[]).append(a)
    on=np.nonzero(RIM&(np.abs(V[:,0])<.3)&(V[:,1]<1.15))[0]; L=[on[0],g[on[0]][0]]
    while True:
        nx=[q for q in g[L[-1]] if q!=L[-2]][0]
        if nx==L[0]: break
        L.append(nx)
    L=np.array(L); m=len(L); I=np.eye(m); D=-I+3*np.roll(I,1,1)-3*np.roll(I,2,1)+np.roll(I,3,1); Q=np.linalg.solve(I+stiff*D.T@D,j[L]); new=j.copy(); new[L]=Q
    from scipy.spatial import cKDTree
    free=(cKDTree(V[L]).query(V)[0]<far)&~RIM; k=np.concatenate([u,u[:,::-1]]); A_=coo_matrix((np.ones(len(k)),(k[:,0],k[:,1])),(n,n)).tocsr(); LA=(diags(1/np.maximum(np.asarray(A_.sum(1)).ravel(),1))@A_-diags(np.ones(n))).tocsr()[~RIM]
    d=np.zeros_like(j); d[L]=Q-j[L]; U=np.nonzero(free)[0]; K=np.nonzero(~free)[0]; M=LA[:,U]; r=-(LA[:,K]@d[K]); d[U]=np.stack([spsolve((M.T@M).tocsc(),M.T@r[:,i]) for i in range(3)],1); print('hem moved mm',np.round(np.linalg.norm(d[L],axis=1).mean()*1000,1),'most',np.round(np.linalg.norm(d[L],axis=1).max()*1000,1)); return j+d
def off(q,z,gap=.0035):
    """no point of the cloth inside the hanger"""
    from scipy.spatial import cKDTree
    HV,HF=z['HV'],z['HF']; N=normals(HV,HF); d,i=cKDTree(HV).query(q); h=((q-HV[i])*N[i]).sum(1); m=(d<.02)&(h<gap); q=q.copy(); q[m]+=N[i[m]]*(gap-h[m])[:,None]; print('pushed out of the hanger',m.sum()); return q
def tidy(z,W,p):
    global RIM
    j,V,F,of,way=z['j'],z['V'],z['F'],z['of'],z['way']; RIM=border(F,len(V)); n0=int(of.max())+1; q=lapels(j,V,F,way,n0); q=off(q,z); q=cuffs(q,V,W,p); q=hem(q,V,F,e_('HEMS',6.))
    E=np.sort(np.concatenate([F[:,[0,1]],F[:,[1,2]],F[:,[2,0]]]),1); r=lambda a:np.linalg.norm(a[E[:,0]]-a[E[:,1]],axis=1)/np.linalg.norm(V[E[:,0]]-V[E[:,1]],axis=1); print('stretch 1, 50, 99 %: before',np.round(np.percentile(r(j),[1,50,99]),2),'now',np.round(np.percentile(r(q),[1,50,99]),2)); return q
