"""Real finger joints for a hand that has none. The first models of the game have the same hand with 15 finger joints and good weights.
Every point of a hand has a kind of address that doesn't change when the fingers bend: how far it is, along the skin, from the five fingertips and from the wrist.
So each point of the new hand finds the point with the same address on the old hand, and takes its weights."""
import os,numpy as np, scipy.sparse as sp
from scipy.sparse.csgraph import dijkstra, connected_components
from scipy.spatial import cKDTree
from glb_read import Glb
NAMES=['thumb','index','middle','ring','pinky']; OLD=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../../assets/characters/char_reyes_1968.glb')
def weld(V,T):
    u,ix=np.unique(V.round(5),axis=0,return_inverse=True); ix=ix.reshape(-1); F=ix[T]; F=F[(F[:,0]!=F[:,1])&(F[:,1]!=F[:,2])&(F[:,0]!=F[:,2])]; return u,F,ix
def graph(U,F):
    E=np.concatenate([F[:,[0,1]],F[:,[1,2]],F[:,[2,0]]]); d=np.linalg.norm(U[E[:,0]]-U[E[:,1]],axis=1); G=sp.coo_matrix((d,(E[:,0],E[:,1])),(len(U),len(U))).tocsr(); G=G.maximum(G.T)
    # shorter ways over the inside of the triangles: go two steps at once
    H=(G>0).astype(float); H2=(H@H).tocoo(); m=H2.row<H2.col; a,b=H2.row[m],H2.col[m]; K=sp.coo_matrix((np.linalg.norm(U[a]-U[b],axis=1),(a,b)),G.shape).tocsr(); return K.maximum(K.T)
def tips_of(U,G,ring):
    D=dijkstra(G,indices=ring,min_only=True); order=np.argsort(-D); found=[]; dead=np.zeros(len(U),bool)
    for t in order:
        if dead[t]: continue
        r=dijkstra(G,indices=t,limit=.03); near=r<.016
        if D[near].max()<=D[t]+1e-9 and D[t]>.06: found.append(t)
        dead|=r<.012
        if len(found)==5: break
    assert len(found)==5,found
    R=np.array([dijkstra(G,indices=t) for t in found]); between=R[:,found]+np.eye(5); th=int(np.argmax(between.min(1))) # the thumb is the loneliest
    way=lambda i,j:R[i][(R[j]>.044)&(R[j]<.050)].min(); o=[th]; rest=[i for i in range(5) if i!=th] # neighbours: from the thumb to the next finger, and on
    while rest: n=min(rest,key=lambda j:way(o[-1],j)); rest.remove(n); o.append(n)
    return [found[i] for i in o],R[o],D
def hands(V,T,U=None):
    """splits a mesh into hands: (points, triangles, numbers in the welded mesh, open wrist ring)"""
    U,F,ix=weld(V,T); G=graph(U,F); n,lab=connected_components(G); E=np.sort(np.concatenate([F[:,[0,1]],F[:,[1,2]],F[:,[2,0]]]),1); e,c=np.unique(E,axis=0,return_counts=True); bd=np.unique(e[c==1]); o=[]
    for k in range(n):
        sel=np.where(lab==k)[0]
        if len(sel)<800: continue
        mp=-np.ones(len(U),int); mp[sel]=np.arange(len(sel)); o.append((U[sel],mp[F[lab[F[:,0]]==k]],sel,mp[bd[lab[bd]==k]]))
    return U,F,ix,o
_old={}
def old_hand(side):
    if side in _old: return _old[side]
    g=Glb(OLD); W=g.world(); i=[k for k,n in enumerate(g.j['nodes']) if n.get('name')=='Reyes_Body'][0]; n=g.j['nodes'][i]; sk=g.j['skins'][n['skin']]; p=g.j['meshes'][n['mesh']]['primitives'][0]; V,T=[(V,T) for m,V,T in g.meshes() if m=='Reyes_Body'][0]
    Jn=g.acc(p['attributes']['JOINTS_0']).astype(int); w=g.acc(p['attributes']['WEIGHTS_0']); nm=[g.names[k] for k in sk['joints']]
    U,F,ix,H=hands(V,T); first=np.full(len(U),-1); first[ix[::-1]]=np.arange(len(V))[::-1]
    for u,f,sel,ring in H:
        if len(u)>2500 or (u[:,0].mean()>0)!=(side=='l'): continue
        cols=['hand']+[f'{x}_0{k}' for x in NAMES for k in(1,2,3)]; Q=np.zeros((len(u),16))
        for a in range(4):
            for q,(jj,ww) in enumerate(zip(Jn[first[sel],a],w[first[sel],a])):
                b=nm[jj][:-2]; Q[q,cols.index(b) if b in cols else 0]+=ww
        Q/=Q.sum(1,keepdims=True); G=graph(u,f); t,R,D=tips_of(u,G,ring); J={x:[W[g.names.index(f'{x}_0{k}_{side}')][:3,3] for k in(1,2,3)] for x in NAMES}
        o=[min(range(5),key=lambda i:np.linalg.norm(u[t[i]]-J[x][2])) for x in NAMES]; assert o==[0,1,2,3,4],o
        _old[side]=dict(U=u,F=f,W=Q,tips=t,R=R,D=D,J=J,hand=W[g.names.index('hand_'+side)][:3,3]); return _old[side]
def address(R,t): return (R/R[:,t].sum()*20).T
def fit(u,f,ring,side,smooth=3):
    """weights for 16 joints (hand, 5 x 3) and the joints themselves"""
    O=old_hand(side); G=graph(u,f); t,R,D=tips_of(u,G,ring); A=address(O['R'],O['tips']); B=address(R,t)
    d,i=cKDTree(A).query(B,k=6); q=1/(d+1e-4)**2; q/=q.sum(1,keepdims=True); W=(O['W'][i]*q[...,None]).sum(1)
    H=(graph(u,f)>0).astype(float); H=H+sp.eye(len(u)); H=sp.diags(1/np.asarray(H.sum(1)).ravel())@H
    for _ in range(smooth): W=H@W
    J={}; tr=cKDTree(B)
    for k,x in enumerate(NAMES):
        J[x]=[]
        for m in range(3): # the skin around a joint on the old hand, and the same skin on the new one
            j=O['J'][x][m]; r=np.linalg.norm(O['U']-j,axis=1); near=np.argsort(r)[:24]; q=np.exp(-(r[near]/r[near].min()/1.3)**2); _,h=tr.query(A[near],k=3); J[x].append((u[h].mean(1)*q[:,None]).sum(0)/q.sum())
            # points all around: the same middle on the old hand tells how far the joint is from this middle, that is nearly nothing on a finger
        J[x].append(u[t[k]])
    return W,J,dict(tips=t,R=R,D=D)
