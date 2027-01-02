"""writes Reyes A or B into his model: head, hair, new glasses with lenses. python3 reyes2_glb.py A|B"""
from reyes2 import *; from finish import *; from glbfix import Glb; import expr
def go(k):
    m=make_(dict(A=.5,B=1.5)[k]); O=m.O; oh=O['ReyesHead']; B=m.B; V,F=m.V,m.F; UV=PL['U']; Lc=PL['L']; h=B['head'][:3,3]; un=lambda q:q*TT+h
    ok=~((V[F][:,:,1]<-.134).any(1)|((V[F][:,:,1]<-.098)&(np.abs(V[F][:,:,0])>.058)).any(1)); F=F[ok]; Lc=Lc[ok]; M=masks(); eye=np.min([np.linalg.norm(V-c,axis=1)/r for c,r in m.EY],0); jd=np.abs(jaw.below(V,m.E)); keep=np.maximum.reduce([sm(1.7,1.2,eye),sm(.1,.5,M['lips']),.7*sm(.1,.5,M['nose']),.6*M['ear'],.5*sm(9,5,jd)*(np.abs(jaw.ang2(V))<112),.35*sm(-.02,-.06,V[:,2])*sm(-.07,-.05,V[:,1])]); keep=np.where((V[:,1]>.10)|(V[:,2]>.03),0.,keep)
    v,f,u=thin(V,F,Lc,UV,keep,.27); return m,v,f,u,un,oh,O,B
def write(k,out):
    m,v,f,u,un,oh,O,B=go(k); V,F=m.V,m.F; N=m.T.vn(V); d,i=cKDTree(V).query(v); fd=nz(np.array([-.28,.42,-1.])); soft=m.T.smooth(N,6,.6); n=nz(.38*soft[i]+.62*fd); g=Glb(FILES['reyes']); tr=cKDTree(oh['V']); w=OUTF+m.who+'/'; vv,ff,uu,DD,skin=expr.put(g,'ReyesHead','reyes',m,V,F,PL['U'][PL['L']],v,f,u,n,w+'skin.png',un,TT,lambda q:(lambda i:(oh['J'][i],oh['Wt'][i]))(tr.query(q)[1]),fd); H=O['ReyesHair']; hv,hf,hu=m.hair; T=Topo(hf,len(hv)); hn=nz(.36*T.vn(hv)+.64*fd); hv,hf,hn,hu=thinhair(hv,hf,hn,hu,24000); d,i=cKDTree(H['V']).query(hv); g.mesh('ReyesHair',un(hv),hf,hn*TT,hu*[1,-1]+[0,1],H['J'][i],H['Wt'][i])
    q=m.g; j=O['ReyesGlassBridge']; J,W=j['J'][0],j['Wt'][0]; tri=0
    for name,L in dict(ReyesGlassRiml=['Riml'],ReyesGlassRimr=['Rimr'],ReyesGlassBridge=['Bridge','Padl','Padr'],ReyesGlassArml=['Arml','Hingel'],ReyesGlassArmr=['Armr','Hinger']).items():
        a,b=G.join([q[x][:2] for x in L]); a,b,n=G.flat(a,b); tri+=len(b); g.mesh(name,un(a),b,n*TT,np.zeros((len(a),2)),np.tile(J,(len(a),1)),np.tile(W,(len(a),1)))
    P=[];K=[];C=[];o=0
    for x in 'lr': a,b,n,c=G.lens_mesh(m.L,q['Lens'+x][0],q['Lens'+x][1],x); P.append(a); K.append(b+o); C.append(c); o+=len(a)
    P=np.concatenate(P); K=np.concatenate(K); C=np.concatenate(C); tri+=len(K); g.add('ReyesGlassLens','ReyesGlassBridge',un(P),K,np.tile([0,0,1.],(len(P),1)),np.tile(J,(len(P),1)),np.tile(W,(len(P),1)),dict(name='ReyesLens',alphaMode='BLEND',doubleSided=True,pbrMetallicRoughness=dict(baseColorFactor=[.86,.93,1,1],metallicFactor=0,roughnessFactor=.6)),C)
    eyepic(); import shutil; shutil.copy(OUTF+'eye_r%d.png'%os.getpid(),w+'eye.png'); g.picture('eye',w+'eye.png'); g.picture('skin',w+'skin_o.png'); g.picture('hair',m.hairtex); g.save(out); print('triangles: head',len(ff),'hair',len(hf),'glasses',tri); np.savez(w+'small.npz',V=vv,F=ff,U=uu,**{'D_'+k:d for k,d in DD.items()})
    view([('Reyes '+k,shown2(m))],f'/tmp/v/r2_{k}.jpg')
if __name__=='__main__': k=sys.argv[1]; write(k,f'/tmp/faces/reyes_{k}.glb')
