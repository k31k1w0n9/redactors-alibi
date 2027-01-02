"""gives the head that Sterling has now all shapes of a talking face, without touching her calm face. python3 sterling_looks.py -> /tmp/faces/sterling.glb
Her head is turned a little inside her model, so everything happens in a frame that looks straight ahead from between her eyes"""
from people import *; import expr; from expr import *; from finish import corners; from glbfix import Glb
def sphere(p): x=np.linalg.lstsq(np.c_[2*p,np.ones(len(p))],(p**2).sum(1),rcond=None)[0]; return x[:3],np.sqrt(x[3]+(x[:3]**2).sum())
class Her: pass
def load():
    O,B=old_parts('sterling'); s=Her(); s.O,s.B=O,B; H=O['MarshHead']; (cl,r1),(cr,r2)=sphere(O['MarshEye_l']['V']),sphere(O['MarshEye_r']['V']); a=np.arctan2(cr[2]-cl[2],cr[0]-cl[0]); s.c=(cl+cr)/2; s.R=np.array([[np.cos(a),0,np.sin(a)],[0,1,0],[-np.sin(a),0,np.cos(a)]]); s.go=lambda q:(q-s.c)@s.R.T; s.back=lambda q:q@s.R+s.c; s.H=H
    s.P=s.go(H['V']); s.V,first,s.ix=np.unique(np.round(s.P,7),axis=0,return_index=True,return_inverse=True); s.ix=s.ix.ravel(); s.F=s.ix[H['F']]; s.EY=[(s.go(cr),(r1+r2)/2),(s.go(cl),(r1+r2)/2)]; s.T=Topo(s.F,len(s.V)); s.N=s.T.vn(s.V); return s
def her_units(s):
    """the free muscles on her own points: the same place on the plain head, and the same side of the lips"""
    f='/tmp/ex/units_sterling.npz'
    if os.path.exists(f): z=np.load(f); return dict(zip(z['N'].tolist(),z['D'].astype(float)))
    b=headV(make(old=.05,thin=.7))-[0,.0408,-.0773]; T=Topo(PL['F'],len(b)); n=T.vn(b); k=np.array([.92,1.,1.]); q=s.V*k+[0,-.0005,-.0085*1.]; W=.007; d,i=cKDTree(np.c_[b,n*W]).query(np.c_[q,s.N*W],k=6); w=1/(d+4e-4)**2; w/=w.sum(1,keepdims=True); D=[]; U=units(); far=sm(.016,.008,d[:,0])
    for v in U.values(): D.append((np.einsum('nk,nkj->nj',w,v[i])/k*far[:,None]).astype(np.float32))
    np.savez(f,N=list(U),D=np.array(D)); return dict(zip(U,[x.astype(float) for x in D]))
def face(s):
    f=Face(s.V,s.F,s.EY); f.U=her_units(s); f.mouth_y=-.0725; f.taper=.0020; f.teeth_z=-.0158; f.browline=([8,20,33,46,58],[13.,16.,21.,24.,17.]); low=(s.V[:,1]<-.0725)&(s.V[:,1]>-.083)&(s.V[:,2]<-.019)&(np.abs(s.V[:,0])<.012); return f,low
def occupied(UV,F,n):
    from PIL import Image,ImageDraw; im=Image.new('1',(n,n)); d=ImageDraw.Draw(im)
    for t in (UV[F]*n): d.polygon([tuple(x) for x in t],fill=1,outline=1)
    return np.asarray(im).ravel().copy()
def write(out='/tmp/faces/sterling.glb',png='/tmp/ex/marsh_g2_skin.png'):
    if not os.path.exists(png):
        os.makedirs('/tmp/ex',exist_ok=True); g0=Glb(FILES['sterling']); i=next(i for i in g0.j['images'] if 'skin' in i['name']); v=g0.j['bufferViews'][i['bufferView']]; o=v.get('byteOffset',0); open(png,'wb').write(bytes(g0.B[o:o+v['byteLength']]))
    s=load(); f,low=face(s); S=Shapes('sterling',s.V,s.F,s.EY,f,low); skin='/tmp/faces/sterling_skin_o.png'; P=finish_paint(png,skin,occupied(s.H['UV'],s.H['F'],2048)); H=s.H; ins=inside(s.V,s.F,(0,-.0440,.0827)); U=dark_mouth(s.F,H['UV'][H['F']]*[1,-1]+[0,1],ins,P); names=list(S.D)
    vv,ff,nn,uu,p=corners(H['V'],H['F'],U,H['N']); same=p; D={k:[(S.D[k][s.ix[p]])@s.R] for k in names}; A,B_,C,UU,J,W=[vv],[ff],[nn],[uu],[H['J'][p]],[H['Wt'][p]]; o=len(vv); near=cKDTree(H['V']); fd=nz(np.array([-.28,.42,-1.]))@s.R
    for q in S.parts:
        v_=q['V']+sum(q['D'].values()) if q['D'] else q['V']; fl=q['F']; ny=np.cross(v_[fl[:,1]]-v_[fl[:,0]],v_[fl[:,2]]-v_[fl[:,0]]).sum(0); fl=fl if ny[2]<0 else fl[:,::-1]; a=s.back(q['V']); n=len(a); i=near.query(a)[1]; A.append(a); B_.append(fl+o); C.append(np.tile(fd,(n,1))); UU.append(np.tile(P[q['col']],(n,1))); J.append(H['J'][i]); W.append(H['Wt'][i]); o+=n
        for k in names: D[k].append(q['D'].get(k,np.zeros((n,3)))@s.R)
    A,B_,C,UU,J,W=[np.concatenate(x) for x in (A,B_,C,UU,J,W)]; h=s.B['head'][:3,3]; g=Glb(FILES['sterling']); g.mesh('MarshHead',A*TT+h,B_,C*TT,UU*[1,-1]+[0,1],J,W); g.shapes('MarshHead',{k:np.concatenate(d)*TT for k,d in D.items()}); print(g.picture('skin',skin)); g.save(out); print('head',len(A),'points',len(B_),'triangles',names)
if __name__=='__main__': write()
