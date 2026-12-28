from gear import *; import look
look.clear(); look.light(); p=Person(**FENCER); f=.07207
C=dict(upper=(.75,.76,.78),sole=(.62,.60,.56),laces=(.85,.85,.85),rim=(.7,.71,.73),wire=(.05,.055,.065),dark=(.01,.01,.012),trim=(.7,.72,.74),lining=(.55,.57,.6),bib=(.8,.8,.8),strap=(.35,.37,.4),tongue=(.7,.71,.73),frame=(.03,.07,.20),shell=(.03,.07,.20),silver=(.6,.62,.65))
Z=lambda V:np.stack([V[:,0],-V[:,2],V[:,1]],1)
for i,sd in enumerate((1,-1)):
    for n,(V,F) in shoe(f,sd,-.062,.203): look.mesh('s%d%s'%(i,n),Z(V)+[-.55,(.09-i*.18),-.05],F,C[n])
hb=np.array([f for f in p.faces('body') if all(p.V[i,1]>1.44 for i in f)],dtype=object)
for i,k in enumerate(('club','own','club')):
    o=np.array([i*.42,0,0]); M=Mask(k)
    look.mesh('h%d'%i,Z(p.V-p.J['head'])+o,hb,(.70,.53,.43))
    for n,(V,F) in M.parts: look.mesh('m%d%s'%(i,n),Z(V)+o,F,C[n],mat=None)
    if i==0:
        a,b=hair(p); look.mesh('hair',Z(a[0])+o,a[1],(.02,.018,.017),rough=.5); look.mesh('hair2',Z(b[0])+o,b[1],(.028,.024,.022),rough=.45)
    if i==2: V,F=cap(p); look.mesh('cap',Z(V)+o,F,(.8,.8,.8))
look.shot([((1.2,4,1.0),(.15,0,.03),-1.65),((-.8,-4,.6),(.15,0,.03),-1.65)],'/tmp/p.jpg',(1000,520),16)
