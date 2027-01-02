"""cuts the clothes out of the body suit that comes with the CC0 base body"""
from posed import *
import bpy
sm=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
def subdiv(V,F,W,n):
    """smooth subdivision with Blender, weights go along"""
    m=bpy.data.meshes.new('s'); used=np.unique([i for f in F for i in f]); new=-np.ones(len(V),int); new[used]=np.arange(len(used))
    m.from_pydata([tuple(map(float,v)) for v in V[used]],[],[tuple(int(new[i]) for i in f) for f in F]); m.update()
    o=bpy.data.objects.new('s',m); bpy.context.scene.collection.objects.link(o)
    for j in range(W.shape[1]):
        g=o.vertex_groups.new(name=str(j))
        for k,i in enumerate(used):
            if W[i,j]>1e-4: g.add([k],float(W[i,j]),'REPLACE')
    d=o.modifiers.new('d','SUBSURF'); d.levels=n; d.render_levels=n; d.boundary_smooth='ALL'
    e=o.evaluated_get(bpy.context.evaluated_depsgraph_get()); q=e.to_mesh(); q.calc_loop_triangles()
    v=np.empty(len(q.vertices)*3,np.float32); q.vertices.foreach_get('co',v); t=np.empty(len(q.loop_triangles)*3,np.int32); q.loop_triangles.foreach_get('vertices',t)
    w=np.zeros((len(q.vertices),W.shape[1]))
    for i,x in enumerate(q.vertices):
        for g in x.groups: w[i,g.group]=g.weight
    e.to_mesh_clear(); bpy.data.objects.remove(o); return v.reshape(-1,3).astype(float),t.reshape(-1,3),w/np.maximum(w.sum(1,keepdims=True),1e-9)
def normals(V,F):
    n=np.cross(V[F[:,1]]-V[F[:,0]],V[F[:,2]]-V[F[:,0]]); N=np.zeros_like(V)
    for i in range(3): np.add.at(N,F[:,i],n)
    return N/np.maximum(np.linalg.norm(N,axis=1,keepdims=True),1e-12)
def clip(V,F,h,extra,short=.0035):
    """keeps the part with h>0 and cuts the triangles exactly on the line. extra: arrays that go along"""
    A=[V]+list(extra); keep=h>0; inn=keep[F].sum(1); out=[F[inn==3]]; edge={}; add=[]; n=len(V)
    def cut(a,b):
        k=(min(a,b),max(a,b))
        if k not in edge: edge[k]=n+len(add); t=h[k[0]]/(h[k[0]]-h[k[1]]); add.append((k[0],k[1],t))
        return edge[k]
    more=[]
    for f in F[(inn>0)&(inn<3)]:
        k=keep[f]
        if k.sum()==1: i=int(np.argmax(k)); a,b,c=f[i],f[(i+1)%3],f[(i+2)%3]; more.append((a,cut(a,b),cut(a,c)))
        else: i=int(np.argmin(k)); a,b,c=f[i],f[(i+1)%3],f[(i+2)%3]; p,q=cut(a,b),cut(a,c); more+=[(p,b,c),(p,c,q)]
    if add: I=np.array([x[:2] for x in add]); t=np.array([x[2] for x in add])[:,None]; A=[np.concatenate([x,x[I[:,0]]*(1-t)+x[I[:,1]]*t]) for x in A]
    F=np.concatenate([out[0],np.array(more,int).reshape(-1,3)]); u=np.unique(F); new=-np.ones(len(A[0]),int); new[u]=np.arange(len(u)); V,F,X=tidy(A[0][u],new[F],[x[u] for x in A[1:]],short); return even(V,F),F,X
def tidy(V,F,extra,short=.0035,rounds=6):
    """no tiny triangles along a cut: short edges there become one point, and the edge gets an even line"""
    A=[V]+list(extra)
    for _ in range(rounds):
        b=border(F,len(A[0])); E=np.unique(np.sort(np.concatenate([F[:,[0,1]],F[:,[1,2]],F[:,[2,0]]]),1),axis=0); l=np.linalg.norm(A[0][E[:,0]]-A[0][E[:,1]],axis=1); c=np.nonzero((l<short)&(b[E[:,0]]|b[E[:,1]]))[0]
        if not len(c): break
        to=np.arange(len(A[0])); used=np.zeros(len(A[0]),bool)
        for i in c[np.argsort(l[c])]:
            p,q=E[i]
            if used[p] or used[q]: continue
            if b[q] and not b[p]: p,q=q,p       # the point on the edge stays
            if b[p]==b[q]:
                for x in A: x[p]=(x[p]+x[q])/2
            to[q]=p; used[p]=used[q]=True
        F=to[F]; F=F[(F[:,0]!=F[:,1])&(F[:,1]!=F[:,2])&(F[:,0]!=F[:,2])]; u=np.unique(F); new=-np.ones(len(A[0]),int); new[u]=np.arange(len(u)); F=new[F]; A=[x[u] for x in A]
    return A[0],F,A[1:]
def even(V,F,rounds=12):
    """smooths only the open edge, along itself"""
    E=np.concatenate([F[:,[0,1]],F[:,[1,2]],F[:,[2,0]]]); k=np.sort(E,1); u,c=np.unique(k,axis=0,return_counts=True); B=u[c==1]; B=np.concatenate([B,B[:,::-1]]); n=np.maximum(np.bincount(B[:,0],minlength=len(V)),1)[:,None]; m=np.bincount(B[:,0],minlength=len(V))==2; V=V.copy()
    for _ in range(rounds): S=np.zeros_like(V); np.add.at(S,B[:,0],V[B[:,1]]); V[m]+=((S/n-V)*.5)[m]
    return V
def smooth(V,F,rounds,amount=.5,fix=None):
    E=np.concatenate([F[:,[0,1]],F[:,[1,2]],F[:,[2,0]]]); E=np.concatenate([E,E[:,::-1]]); c=np.bincount(E[:,0],minlength=len(V))[:,None]
    for _ in range(rounds):
        S=np.zeros_like(V); np.add.at(S,E[:,0],V[E[:,1]]); d=(S/np.maximum(c,1)-V)*amount; V=V+(d if fix is None else d*(1-fix[:,None]))
    return V
def border(F,n):
    """points on an open edge"""
    E=np.concatenate([F[:,[0,1]],F[:,[1,2]],F[:,[2,0]]]); k=np.sort(E,1); u,c=np.unique(k,axis=0,return_counts=True); b=np.zeros(n,bool); b[u[c==1].ravel()]=True; return b
def loop(F,n):
    """one round of smooth subdivision (Loop): a matrix from the old points to the new ones, and the new triangles"""
    from scipy.sparse import coo_matrix
    E=np.concatenate([F[:,[0,1]],F[:,[1,2]],F[:,[2,0]]]); O=np.concatenate([F[:,2],F[:,0],F[:,1]]); k=np.sort(E,1); u,inv,c=np.unique(k,axis=0,return_inverse=True,return_counts=True); inv=inv.ravel(); m=len(u); rim=c==1
    r=[];q=[];w=[]; e=np.arange(m)
    for j in (0,1): r.append(n+e); q.append(u[:,j]); w.append(np.where(rim,.5,.375))
    a=~rim[inv]; r.append(n+inv[a]); q.append(O[a]); w.append(np.full(a.sum(),.125))
    b=np.zeros(n,bool); b[u[rim].ravel()]=True; D=np.concatenate([u,u[:,::-1]]); val=np.bincount(D[:,0],minlength=n); beta=np.where(val==3,3/16,3/(8*np.maximum(val,1)))
    i=np.arange(n); r.append(i); q.append(i); w.append(np.where(b,.75,1-val*beta)); g=~b[D[:,0]]; r.append(D[g,0]); q.append(D[g,1]); w.append(beta[D[g,0]])
    B=np.concatenate([u[rim],u[rim][:,::-1]]); r.append(B[:,0]); q.append(B[:,1]); w.append(np.full(len(B),.125))
    S=coo_matrix((np.concatenate(w),(np.concatenate(r),np.concatenate(q))),shape=(n+m,n)).tocsr(); t=len(F); e0,e1,e2=n+inv[:t],n+inv[t:2*t],n+inv[2*t:]
    return S,np.concatenate([np.stack([F[:,0],e0,e2],1),np.stack([F[:,1],e1,e0],1),np.stack([F[:,2],e2,e1],1),np.stack([e0,e1,e2],1)])
class Suit:
    """the pieces in the quiet pose. y is measured on the first body (bodymap.py), so the cut stays the same on every body"""
    def __init__(s,p,level=1):
        from bodymap import old_y,new_y
        s.p=p; s.R=rest(p); V,F,W=subdiv(p.V,p.faces('helper-tights'),p.W,level); s.V,s.F,s.W=V,F,W; b=lambda n:BODY.index(n); J=p.J
        s.arm=sum(W[:,b(k+q)] for k in ('upperarm','lowerarm','hand') for q in ('_r','_l'))
        x,_,z=V.T; y=old_y(p,V[:,1]); N=normals(V,F); s.N=N
        up=lambda q:((V-J['upperarm'+q])@s.R['upperarm'+q][:3,1]); fo=lambda q:((V-J['lowerarm'+q])@s.R['lowerarm'+q][:3,1]); s.fore=np.where(x>0,fo('_r'),fo('_l')); s.upper=np.where(x>0,up('_r'),up('_l')); isarm=s.arm>.5
        s.skin=smooth(V,F,1,.5)-N*.0060                                   # what the clothes lie on
        # --- jacket: the back ends at the waist, the front goes down to a point between the legs ---
        a=np.arctan2(x/.135,-(z+.02)/.10); front=np.cos(a); side=np.abs(np.sin(a)); f=sm(-.30,.35,front)
        # the American rules of September 2005, m.25.4: in guard the jacket covers at least 10 cm of the breeches. So its edge lies on the hips, not at the waist
        hem=(.918-.006*np.clip(-front,0,1))*(1-f)+f*(np.minimum(.912,.820+.66*np.maximum(np.abs(x)-.012,0)) if WHO=='sterling' else np.minimum(.910,.824+.60*np.maximum(np.abs(x)-.020,0)))
        L=np.linalg.norm(J['hand_r']-J['lowerarm_r']); wrist=L-.010-s.fore; neck=1.500+.022*np.cos(a)-y
        h=np.where(isarm,np.where(s.fore>0.02,wrist,1.),np.minimum(y-hem,np.where(np.abs(x)<.11,neck,1.)))
        # a sleeve is a flat tube: it does not get narrow at the wrist as the arm does, and it ends open
        d=np.where(isarm,.0030+.0025*sm(-.02,.10,s.fore)+.0095*sm(.12,.235,s.fore),.0020); Vj=smooth(V,F,7,.55,fix=s.arm*.55)
        s.jacket=clip(Vj+N*d[:,None],F,h,[W,h[:,None],a[:,None],y[:,None]],.007)
        # --- breeches: from the waist to under the knee ---
        kn=np.where(x>0,(V-J['calf_r'])@s.R['calf_r'][:3,1],(V-J['calf_l'])@s.R['calf_l'][:3,1]); s.kn=kn; low=.088-kn; h=np.where(isarm,-1.,np.minimum(1.045-y,np.where(y<.75,low,1.)))
        # breeches are no tights: wide at the seat and the thigh, a bag over the knee, tight only in the band under it (photos of 9 October 2005)
        lo=.62 if WHO=='sterling' else 1.; seat=sm(.79,.86,y)*sm(1.03,.96,y)*sm(-.010,.045,z+.02); Vb=smooth(V,F,4,.55); Vs=smooth(V,F,46,.6,fix=1-seat); Vb=Vb+(Vs-Vb)*seat[:,None]
        d=-.0025+.0055*sm(.93,.80,y)+.0040*seat+.0060*sm(-.24,-.08,kn)*sm(.046,.020,kn)*(y<.8)-.0030*sm(.026,.044,kn)*(y<.8)
        s.breeches=clip(Vb+N*d[:,None],F,h,[W,low[:,None],kn[:,None],y[:,None]],.007)
        # --- socks ---
        h=np.where((y<.6)&~isarm,np.minimum(kn-.050,y-.055),-1.); s.socks=clip(V-N*.0045,F,h,[W,kn[:,None],h[:,None]])
if __name__=='__main__':
    import look,sys; look.clear(); look.light(); p=Person(**FENCER); s=Suit(p); Q=poses(); P=Q['lunge']; n=0
    for i,k in enumerate(('rest','lunge','guard')):
        o=np.array([i*1.75,0,0]); f=(lambda V,W:V) if k=='rest' else (lambda V,W:move(V,W,s.R,Q[k]))
        for nm,g,c in (('socks',s.socks,(.75,.77,.8)),('breeches',s.breeches,(.8,.8,.8)),('jacket',s.jacket,(.85,.85,.84))): look.mesh(nm+k,Bl(f(g[0],g[2][0])+o),g[1],c); n+=len(g[0])
    print('points',n//3,{k:len(getattr(s,k)[0]) for k in ('jacket','breeches','socks')})
    look.shot([((2,-9,1.0),(2,0,.85),-5.3),((1,9,1.4),(2,0,.85),-5.3)],'/tmp/p.jpg',(1000,420),12)
