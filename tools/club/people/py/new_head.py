"""new_head.py <head.glb> <out.bin> : puts a finished head (Head, hair, Eye_r, Eye_l, and what else is no cloth) on Mr. Varga's neck.
The head stays as it is. Its neck gets the size of his neck, so that it fits into his collar, and it bends with him. The pictures go beside <out.bin>."""
import sys; from build import *; from teacher import *; from old_head import old_man as varga, OldHead as Head; import glb; from scipy.spatial import cKDTree
def neck(V,F,H):
    """how the points move, so that the neck has his size"""
    u,first,back_=np.unique(np.round(V,5),axis=0,return_index=True,return_inverse=True); back_=back_.ravel(); P=V[first]; f=back_[F]; low=H.V[:,1]<-.038; hv,hn=H.V[low],H.N[low]; d,i=cKDTree(hv).query(P,k=8); w=1/(d+.004)**2; w/=w.sum(1,keepdims=True); q=(hv[i]*w[...,None]).sum(1); n=norm3((hn[i]*w[...,None]).sum(1)); x,y,z=P.T
    k=sm(-.052,-.094,y)*np.clip(sm(-.088,-.052,z),0,1); step=-n*(((P-q)*n).sum(1)-.0004)[:,None]*k[:,None]; E=np.concatenate([f[:,[0,1]],f[:,[1,2]],f[:,[2,0]]]); E=np.concatenate([E,E[:,::-1]]); import scipy.sparse as sp; A=sp.csr_matrix((np.ones(len(E)),(E[:,0],E[:,1])),(len(P),len(P))); A=sp.diags(1/np.maximum(np.asarray(A.sum(1)).ravel(),1))@A
    for _ in range(12): step=.5*step+.5*(A@step)
    print('neck: smaller by up to, mm',round(float(np.linalg.norm(step,axis=1).max())*1e3,1)); return V+step[back_]
def main(src,path):
    G=glb.read(src); p=varga(); H=Head(p); J=p.J['head']; o=Out(path); L=G['Head']; V=neck(L['V'],L['F'],H); d,i=cKDTree(H.V).query(V,k=6); w=1/(d+.003)**2; w/=w.sum(1,keepdims=True); W=(H.W[i]*w[...,None]).sum(1); up=sm(-.060,-.030,V[:,1])[:,None]*1.; W=W*(1-up); W[:,ix('head')]+=up[:,0]
    V=V-norm3(np.stack([V[:,0]*0,V[:,1]*0,V[:,2]*0-1],1))*(.0100*sm(-.104,-.132,V[:,1])*sm(.0,-.03,V[:,2]))[:,None]     # the throat goes in under the shirt
    keep=~np.all((V[L['F']][:,:,1]<-.080)&((np.abs(V[L['F']][:,:,0])>.046)|(V[L['F']][:,:,2]>.030)),1); L['F']=L['F'][keep]     # what lies under the shirt is not there
    chk=lambda V,N,F:(normals(V,F)*N).sum()>0; fix=lambda V,N,F:F if chk(V,N,F) else F[:,::-1]
    o.put('new_face',V+J,fix(V,L['N'],L['F']),L['N'],four(W)[2],uv=L['UV'])
    # the skin of the chest under it: from the old body, in the colour of the new neck
    from PIL import Image; import io; im=np.asarray(Image.open(io.BytesIO(L['picture'])).convert('RGB')).astype(float)/255; at_=lambda uv:im[np.clip((uv[:,1]%1*im.shape[0]).astype(int),0,im.shape[0]-1),np.clip((uv[:,0]%1*im.shape[1]).astype(int),0,im.shape[1]-1)]; k_=np.all((H.V[H.F][:,:,1]<-.112)&(H.V[H.F][:,:,2]<.0)&(np.abs(H.V[H.F][:,:,0])<.075),1); u=np.unique(H.F[k_]); new=-np.ones(len(H.V),int); new[u]=np.arange(len(u)); rim=(V[:,1]<V[:,1].min()+.012)&(V[:,2]<-.01); T=cKDTree(V[rim]); j=T.query(H.V[u],k=8)[1]; uv=L['UV'][rim][j[:,0]]; c=np.median(at_(L['UV'][rim]),0); print('colour of the neck',c.round(3)); o.put('new_chest',H.V[u]+J-H.N[u]*(.0010+.0130*sm(-.104,-.140,H.V[u][:,1]))[:,None],new[H.F[k_]],norm3(.32*H.N[u]+.68*norm3(np.array([[0,.45,-1.]]))),four(H.W[u])[2],col=np.tile(c,(len(u),1)))
    open(path.replace('.bin','_new_skin.png'),'wb').write(L['picture']); names=[]
    for n,g in G.items():
        if n in ('Head','Collar','Shirt','Vest'): continue
        k='new_'+n.lower(); names.append(k); o.put(k,g['V'],fix(g['V'],g['N'],g['F']),g['N'],uv=g['UV']); q='new_eye' if 'eye_' in k else k
        if g['picture']: open(path.replace('.bin','_'+q+'.png'),'wb').write(g['picture'])
    print(names,o.sum)
if __name__=='__main__': main(*sys.argv[1:3])
