"""the test head of Mr. Varga: new head, hair and eyes on the simple bust of the drawn heads"""
from finish import *; from people import *; from glbfix import Glb
def go(m=None,out='/tmp/faces/varga.glb',ratio=.26,flat=.62):
    m=m or varga(); V,F=m.V,m.F; UV=PL['U']; Lc=PL['L']; ok=~((V[F][:,:,1]<-.100).any(1)&(np.abs(V[F][:,:,0])>.050).any(1)|(V[F][:,:,1]<-.135).any(1)); F=F[ok]; Lc=Lc[ok]; v,f,u=thin(V,F,Lc,UV,np.zeros(len(V)),ratio); N=m.T.vn(V); d,i=cKDTree(V).query(v); fd=nz(np.array([-.28,.42,-1.])); soft=m.T.smooth(N,6,.6); n=nz((1-flat)*soft[i]+flat*fd); vv,ff,nn,uu,p=corners(v,f,u,n); g=Glb(D0+'square.glb'); fl=lambda q:q*[1,-1]+[0,1]; g.mesh('Head',vv,ff,nn,fl(uu)); hv,hf,hu=m.hair; T=Topo(hf,len(hv)); hv,hf,hn,hu=thinhair(hv,hf,nz(.55*T.vn(hv)+.45*fd),hu,24000); g.mesh('hair',hv,hf,hn,fl(hu))
    for k,(c,r) in zip('rl',m.EY): a,b,t=ball(c,r); T=Topo(b,len(a)); q=corners(a,b,t.reshape(-1,3,2),T.vn(a)); g.mesh('Eye_'+k,q[0],q[1],q[2],fl(q[3]))
    print([i.get('name') for i in g.j['images']]); from PIL import Image; Image.open(OUTF+'varga/skin.png').save(OUTF+'varga/skin_o.png',optimize=True); print(g.picture('_skin',OUTF+'varga/skin_o.png'),g.picture('_hair',m.hairtex)); g.save(out); print('triangles: head',len(ff),'hair',len(hf)); np.savez('/tmp/faces/varga_small.npz',V=vv,F=ff)
if __name__=='__main__': go()
