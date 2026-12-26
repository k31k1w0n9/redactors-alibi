"""MakeHuman base mesh (CC0 1.0) as plain arrays. metres, x right, y away from the viewer, z up; the person faces -y"""
import sys,gzip,json,os,numpy as np
import os
D=os.environ.get('MAKEHUMAN','/root/work/mh/x/anny/data/mpfb2/').rstrip('/')+'/'  # the CC0 body data of MakeHuman
def tgt(name,n=19158):
    """one MakeHuman morph target"""
    d=np.zeros((n,3)); 
    with gzip.open(D+'targets/'+name+'.target.gz','rt') as f:
        for l in f:
            if l[0]=='#' or not l.strip(): continue
            i,x,y,z=l.split(); d[int(i)]=(float(x),-float(z),float(y))
    return d*.1
def base():
    V=[];F=[];G=[];T=[];FT=[];g=''
    for l in open(D+'3dobjs/base.obj'):
        a=l.split()
        if not a: continue
        if a[0]=='v': V.append([float(a[1]),-float(a[3]),float(a[2])])
        elif a[0]=='vt': T.append([float(a[1]),float(a[2])])
        elif a[0]=='g': g=a[1]
        elif a[0]=='f': F.append([int(q.split('/')[0])-1 for q in a[1:]]); FT.append([int(q.split('/')[1])-1 for q in a[1:]]); G.append(g)
    F=[f[:3] if len(f)==4 and f[2]==f[3] else f for f in F]
    return np.array(V)*.1,F,np.array(G),np.array(T),FT
def groups():
    g=json.load(open(D+'mesh_metadata/basemesh_vertex_groups.json')); return {k:np.concatenate([np.arange(a,b+1) for a,b in v]) for k,v in g.items()}
def rig(V):
    """bone heads and tails for a shape"""
    r=json.load(open(D+'rigs/standard/rig.game_engine.json')); r=r.get('bones',r); g=groups(); B={}
    def pt(s):
        if s['strategy']=='CUBE': return V[g[s['cube_name']]].mean(0)
        return V[s['vertex_indices']].mean(0) if 'vertex_indices' in s else V[s['vertex_index']]
    for k,b in r.items(): B[k]=dict(h=pt(b['head']),t=pt(b['tail']),p=b['parent'] or None)
    w=json.load(open(D+'rigs/standard/weights.game_engine.json'))['weights']; names=list(B); W=np.zeros((len(V),len(names)))
    for i,n in enumerate(names):
        for v,x in w.get(n,[]): W[int(v),i]=x
    return B,names,W/np.maximum(W.sum(1,keepdims=True),1e-9)
MACRO=[('macrodetails/caucasian-female-young',1.),('macrodetails/universal-female-young-averagemuscle-averageweight',.55),('macrodetails/universal-female-young-averagemuscle-minweight',.45)]
def woman(extra=()):
    V,F,G,T,FT=base()
    for n,k in list(MACRO)+list(extra): V=V+tgt(n)*k
    return V,F,G,T,FT
if __name__=='__main__':
    V,F,G,T,FT=woman(); print(V.shape,len(F),V.min(0),V.max(0)); g=groups(); np.set_printoptions(precision=4,suppress=True)
    from collections import Counter; print(Counter(G).most_common(12))
    for s in 'lr':
        e=V[g[f'helper-{s}-eye']]; print(s,'eye',e.mean(0),np.linalg.norm(e-e.mean(0),axis=1).max())
        for k in '12': print(s,k,len(g[f'helper-{s}-eyelashes-{k}']),V[g[f'helper-{s}-eyelashes-{k}']].mean(0))
    b=np.arange(13380); mid=b[np.abs(V[b,0])<1e-4]; m=mid[(V[mid,2]>V[mid,2].max()-.26)&(V[mid,1]<V[g['helper-l-eye']].mean(0)[1]+.03)]; m=m[np.argsort(-V[m,2])]; print([(int(i),*[float(x) for x in np.round(V[i,1:],4)]) for i in m])
