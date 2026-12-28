"""python3 drawn_build.py long|round|square -> dh/<who>.glb : a head in the drawn style, in the frame of the head (x = his right, y = up, -z = the face)"""
import sys,os,math; from drawn_head import *; from drawn_paint import U0,U1,Y0,Y1,K,rgb; import drawn_paint as DP
from PIL import Image,ImageDraw; from scipy.ndimage import distance_transform_edt,map_coordinates,gaussian_filter,distance_transform_edt as dte; from skimage.measure import marching_cubes; from scipy.spatial import cKDTree; from mathutils import Vector
WHO_=sys.argv[1]; OUT='/root/work/mh/dh/'; B_=both
smax=lambda a,b,k:(lambda h:b*(1-h)+a*h+k*h*(1-h))(np.clip(.5+.5*(a-b)/k,0,1))
MEN=dict(
 long=dict(old=1.0,shape=[('head/head-scale-horiz-decr',.42),('head/head-scale-vert-incr',.36),('chin/chin-width-incr',.45),('chin/chin-triangle',-.0),('head/head-rectangular',.45),('head/head-fat-decr',.35),('nose/nose-scale-vert-incr',.22),('nose/nose-scale-depth-incr',.34),('nose/nose-hump-incr',.40),('nose/nose-width2-incr',.25),('nose/nose-point-down',.15),('chin/chin-height-incr',.45),('chin/chin-prominent-incr',.25),('mouth/mouth-scale-horiz-decr',.15),('neck/measure-neck-circ-decr',.7)]+B_('cheek/*-cheek-bones-incr',.8)+B_('cheek/*-cheek-volume-decr',.55)+B_('ears/*-ear-scale-vert-incr',.6)),
 round=dict(old=.45,shape=[('head/head-round',.85),('head/head-fat-incr',.62),('head/head-scale-vert-decr',.30),('nose/nose-point-width-incr',.95),('nose/nose-volume-incr',.55),('nose/nose-scale-vert-decr',.25),('nose/nose-point-up',.25),('nose/nose-flaring-incr',.4),('chin/chin-width-incr',.35),('chin/chin-height-decr',.35),('neck/neck-double-incr',.5),('neck/measure-neck-circ-incr',.35)]+B_('cheek/*-cheek-volume-incr',.75)+B_('ears/*-ear-scale-incr',.55)+B_('ears/*-ear-wing-incr',.4)),
 square=dict(old=1.0,shape=[('head/head-square',.95),('head/head-scale-horiz-incr',.20),('chin/chin-width-incr',.80),('chin/chin-jaw-drop-incr',.35),('chin/chin-bones-incr',.7),('chin/chin-cleft-incr',.5),('chin/chin-prominent-incr',.45),('nose/nose-width1-incr',.4),('nose/nose-width2-incr',.7),('nose/nose-greek-incr',.45),('nose/nose-curve-concave',.25),('eyebrows/eyebrows-trans-forward',.5),('eyebrows/eyebrows-trans-down',.35),('neck/measure-neck-circ-incr',.45),('forehead/forehead-scale-vert-decr',.25)]+B_('ears/*-ear-wing-incr',.7)+B_('cheek/*-cheek-bones-incr',.4)))
M_=MEN[WHO_]; pl=np.load(OUT+'plain.npz'); F=pl['F']; L=pl['L']; U=pl['U']; PV=pl['V']; f0=None
def body():
    p0=person(PLAIN,k=K_); h0=p0.J['head']; ix=[i for i,(f,g) in enumerate(zip(p0.F,p0.G)) if g=='body' and all(p0.V[j,1]>h0[1]-.17 and abs(p0.V[j,0])<.12 for j in f)]; f=[p0.F[i] for i in ix]
    p=person(M_['shape'],M_['old'],K_); h=p.J['head']; m=mask('ears/l-ear-scale-incr')+mask('ears/r-ear-scale-incr'); l=mask('mouth/mouth-lowerlip-volume-incr')+mask('mouth/mouth-upperlip-volume-incr'); V,F2,W=subdiv(p.V,f,np.stack([m+1e-3,1.001-m.clip(0,1)],1),2); W2=subdiv(p.V,f,np.stack([l+1e-3,1.001-l.clip(0,1)],1),2)[2]; assert (F2==F).all(); return p,h,V-h,W[:,0].clip(0,1),W2[:,0].clip(0,1)
p,h,V,ear,LIPS=body(); g=groups()
# a smooth head: the small bumps go, the eyelids, the nose and the lips stay
eyes=[p.V[g[f'helper-{q}-eye']]-h for q in 'rl']; EY=[(e.mean(0),np.linalg.norm(e-e.mean(0),axis=1).max()) for e in eyes]
near=np.min([np.linalg.norm(V-e,axis=1)/k for e,k in EY],0); keep=np.maximum.reduce([sm(1.75,1.35,near),sm(.05,.4,ear),sm(.030,.022,np.linalg.norm((V-[0,-.033,V[np.abs(V[:,0])<.01][:,2].min()+.02])*[.8,1.2,1],axis=1))]); V=smooth(V,F,10,.55,fix=keep); H=type('H',(OldHead,),{})
LIP=mask('mouth/mouth-lowerlip-volume-incr')+mask('mouth/mouth-upperlip-volume-incr'); o_=OldHead.__new__(OldHead); o_.F=F; o_.lips=LIPS; V=o_.close(V); EAR=(np.abs(PV[:,0])>.0722)&(PV[:,1]>-.012)&(PV[:,1]<.050)&(ear>.05)
N=normals(V,F)
def picture():
    """the paint of the plain head on the skin"""
    a=np.load(OUT+WHO_+'_canvas.npy').astype(float); b=np.load(OUT+WHO_+'_ears.npy').astype(float); tri,bar,on=pl['tri'],pl['bar'].astype(float),pl['on']; at=lambda A:np.einsum('nk,nk...->n...',bar,np.asarray(A,float)[F[tri]]); D_=PV-V; calm=smooth(D_,F,40,.6); kk=np.maximum(sm(1.9,1.3,near),sm(.05,.4,LIPS))[:,None]; kk=smooth(np.repeat(kk,3,1),F,3,.6)[:,:1]; Pl=V+calm*(1-kk)+D_*kk; ek=((np.abs(PV[:,0])>.066)&(PV[:,2]>-.03))[:,None]; Pl=np.where(ek,PV,Pl); P=at(Pl); E=sm(.0716,.0734,np.abs(P[:,0]))*(P[:,1]>-.014)*(P[:,1]<.052); n=norm3(at(normals(PV,F))); u=-P[:,0]*1e3; y=P[:,1]*1e3
    look_=lambda I:np.stack([map_coordinates(I[...,k],[(Y1-y)*K,(u-U0)*K],order=1,mode='nearest') for k in range(3)],1); c=look_(a); c=c*(1-E[:,None])+look_(b)*E[:,None]
    f_=np.load(OUT+WHO_+'_face.npy').astype(float); d=-P[:,2]*1e3; side=lambda poly,b=.5:map_coordinates(DP.m(poly,b),[(Y1-y)*K,(np.clip(d,-90,94)-U0)*K],order=1,mode='nearest')
    under=side([(130,-70),(92,-71.5),(70,-69),(50,-62),(34,-51),(25,-40),(19,-22),(15,-6),(-95,-6),(-95,-125),(130,-125)],.45); shade=side([(130,-60),(70,-60),(20,-40),(14,-2),(2,-6),(6,-34),(18,-58),(34,-78),(50,-96),(62,-104),(130,-104)],.6); r_=(u>0)&(y<0); nk=np.where((np.maximum(shade,sm(.5,-.5,u-np.interp(y,[-125,-95,-70],[14,22,30])))>.5)[:,None],rgb('#543D2E'),rgb('#BE8F72')); q_=np.maximum(shade,sm(.8,-.8,u-np.interp(y,[-125,-95,-70],[14,22,30])))[:,None]; nk=rgb('#543D2E')*q_+rgb('#BE8F72')*(1-q_); jaw=look_(f_)*(1-under[:,None])+nk*under[:,None]; c=np.where(r_[:,None],jaw*(1-E[:,None])+c*E[:,None],c)
    back=(sm(.010,.030,P[:,2])*(1-E))[:,None]; a_=np.degrees(np.arctan2(np.abs(P[:,0]),-(P[:,2]+.02))); plain=np.where((u<0)[:,None]|(a_>128)[:,None],rgb('#5E4535'),np.where((r_&(under>.5))[:,None],nk,rgb('#A9785C'))); c=c*(1-back)+plain*back; c=c*(1-.0)
    im=np.zeros((TEX*TEX,3)); im[on]=c; have=np.zeros(TEX*TEX,bool); have[on]=True; i=dte(~have.reshape(TEX,TEX),return_distances=False,return_indices=True); im=im.reshape(TEX,TEX,3)[i[0],i[1]]; Image.fromarray(im.clip(0,255).astype(np.uint8)).save(OUT+WHO_+'_skin.png')
# ------------------------------------------------------------------ hair: one solid shape
DEG=1.25    # mm for one degree around the head, for drawing the hair line
def field(P):
    """how far outside the skull, or outside the body for the clothes"""
    if BODY_[0] is not None: Vb,Nb=BODY_[0]; d,i=cKDTree(Vb).query(P); return d*np.sign(((P-Vb[i])*Nb[i]).sum(1)+1e-9)
    q=~EAR; t=cKDTree(V[q]); d,i=t.query(P); n=N[q][i]; return d*np.sign(((P-V[q][i])*n).sum(1)+1e-9)
def window(poly,closed=True):
    """signed distance in mm to a drawing in (degrees around the head, height in mm). negative inside"""
    Q=3; w,h_=int(380*DEG*Q),int(300*Q); im=Image.new('L',(w,h_),0); q=DP.curve(poly,8,True) if closed else poly; ImageDraw.Draw(im).polygon([((a+190)*DEG*Q,(170-y)*Q) for a,y in q],fill=1); a=np.asarray(im)>0; D=(dte(~a)-dte(a))/Q; return lambda A,y:map_coordinates(D,[((170-y)*Q).clip(0,h_-1),((A+190)*DEG*Q).clip(0,w-1)],order=1)
def lockdepth(c,seed,w):
    """rounded locks with uneven widths: 0 in the groove, 1 on top"""
    r=np.random.default_rng(seed); e=np.cumsum(np.r_[-.4,r.uniform(.65,1.5,90)*w]); i=np.searchsorted(e,c).clip(1,90); u=(c-e[i-1])/(e[i]-e[i-1]); return 1-np.abs(2*u-1)**2.4,i
BODY_=[None]
def solid(fn,box,step=.0024,blur=.7):
    ax=[np.arange(a,b,step) for a,b in box]; G=np.stack(np.meshgrid(*ax,indexing='ij'),-1); Pp=G.reshape(-1,3); d=field(Pp); v=np.full(len(Pp),.05); use=np.abs(d)<.05; v[use]=fn(Pp[use],d[use]); v=gaussian_filter(v.reshape(G.shape[:3]),blur); q,f,_,_=marching_cubes(v,0); q=np.array([a[0] for a in ax])+q*step; f=f[:,::-1] if np.linalg.det(np.eye(3))>0 else f
    # only the big pieces
    import scipy.sparse as sp; from scipy.sparse.csgraph import connected_components as cc; k,lab=cc(sp.coo_matrix((np.ones(len(f)*2),(np.r_[f[:,0],f[:,1]],np.r_[f[:,1],f[:,2]])),(len(q),)*2)); big=np.bincount(lab); ok=big[lab[f[:,0]]]>250; f=f[ok]; use=np.unique(f); new=np.zeros(len(q),int); new[use]=np.arange(len(use)); q=q[use]; f=new[f]
    n=normals(q,f)
    if ((q-q.mean(0))*n).sum(1).mean()<0: f=f[:,::-1]
    return smooth(q,f,2,.4),f
ang=lambda P:-np.degrees(np.arctan2(P[:,0],-(P[:,2]+.02)))    # + = to the right for the one who looks at him
LAMP=norm(np.array([-.45,.75,-.50]))   # where the light on the hair comes from: from the front, the right of the picture and above
def comb_uv(c,q,f,bands=.35,lift=0.):
    """place on the strip of hair colours: across = the strand, up = light or shade"""
    n=normals(smooth(q,f,6,.6),f); t=np.clip(.5+.5*(n@LAMP)+lift,0,1); return np.stack([np.clip((c+.2)/.8,0,1),t],1)
def strip(path,shade,base,light,glint,seed,few=26,rough=1.):
    """the colours of the hair: flat tones with toothed edges, broad locks and only a few drawn strands"""
    r=np.random.default_rng(seed); w,h_=2048,512; x=np.linspace(0,1,w); t=np.linspace(1,0,h_)[:,None]; wave=sum(np.interp(x,np.linspace(0,1,n),r.normal(size=n))*a for n,a in ((70,.045*rough),(170,.035*rough),(420,.016*rough))); edge=lambda a,b=.018:sm(a-b,a+b,t+wave[None]); im=np.ones((h_,w,3))*rgb(shade)
    for col,a in ((base,.50),(light,.74),(glint,.90)): k=edge(a)[...,None]; im=im*(1-k)+rgb(col)*k
    for i in range(few*4): # strands: thin lines, lighter in the light and darker in the shade
        a=r.uniform(0,1); wd=r.uniform(.00025,.0007); k=np.exp(-((x-a)/wd)**2)[None]*sm(r.uniform(.25,.6),r.uniform(.62,.8),t)*.55; col=rgb(glint) if i%3 else rgb(shade); im=im*(1-k[...,None])+col*k[...,None]
    Image.fromarray(im.clip(0,255).astype(np.uint8)).save(path)
def hair():
    X=lambda P:-P[:,0]      # to the right of the picture
    if WHO_=='long':        # full short hair, a parting on the right side of the picture, it starts low on the forehead
        LINE=window([(-26,91),(-10,96),(8,100),(24,102),(31,101),(38,93),(46,85),(56,70)]+[(66,54),(70,46),(73,30),(75,14),(91,13),(93,34),(97,47),(108,50),(115,44),(118,22),(121,0),(130,-18),(148,-32),(168,-42),(190,-44),(190,-120),(-190,-120)]+[(-190,-44),(-168,-42),(-148,-32),(-130,-18),(-121,0),(-118,22),(-115,44),(-108,50),(-97,47),(-93,34),(-91,13),(-75,14),(-73,30),(-70,46),(-66,54)]+[(-59,63),(-52,72),(-40,83)]); part=.034
        def c_of(P): x=X(P); return np.where(x<part,P[:,2]*.95-.30*(part-x)*sm(.05,.0,P[:,2]),P[:,2]*.95+.55*np.maximum(0,x-part)*0+.35*(.13-P[:,1]))
        def fn(P,d):
            x=X(P); y=P[:,1]; z=P[:,2]; A=ang(P); top=sm(.07,.135,y); front=sm(.0,-.075,z); t=.0070+.0070*top+.0100*front*top*sm(part,part-.03,x)+.004*sm(.02,.07,z)*sm(-.02,.06,y); t*=1-.55*sm(.02,-.03,y); t*=1-.25*sm(part,part+.02,x)*top; w=-LINE(A,y*1e3); t*=.30+.70*sm(-1.,13.,w); ld,_=lockdepth(c_of(P),3,.0165); e=d-t-.0030*(ld-.6)*sm(.02,.07,y)+.0030*np.exp(-((x-part)/.0032)**2)*sm(.095,.112,y)*sm(.03,-.01,z); e=smax(e,-(d+.004),.002); return smax(e,-LINE(A,y*1e3)*1e-3,.0025)
        q,f=solid(fn,((-.105,.105),(-.06,.19),(-.145,.125))); strip(OUT+'long_hair.png','#2A2C30','#4C4F53','#74787B','#A9ACAE',4); return [('hair',q,f,comb_uv(c_of(q),q,f))]
    if WHO_=='round':       # bald on top, a soft ring of white hair, and a big moustache
        RING=[(190,58),(160,61),(130,67),(112,74),(96,75),(84,67),(76,54),(73,40),(76,30),(82,24),(89,27),(93,38),(97,47),(108,50),(115,44),(118,22),(121,0),(130,-16),(148,-28),(168,-36),(190,-38)]; LINE=window([(-a,b) for a,b in RING]); L2=window(RING)
        c_of=lambda P:P[:,1]*.9+.55*P[:,2]
        def fn(P,d): A=ang(P); y=P[:,1]; w=np.minimum(LINE(A,y*1e3),L2(A,y*1e3))*1e-3; ld,_=lockdepth(c_of(P),5,.013); t=.0085+.0055*np.exp(-((np.abs(A)-108)/24)**2)*np.exp(-((y-.055)/.03)**2); t*=1-.5*sm(.01,-.03,y); w=w+.0045*(1-ld); t*=(.35+.65*sm(0,.013,-w))*(.55+.45*sm(82,104,np.abs(A))); e=smax(d-t-.0030*(ld-.6),w,.004); return smax(e,-(d+.004),.002)
        q,f=solid(fn,((-.125,.125),(-.06,.11),(-.075,.135))); R=[('hair',q,f,comb_uv(c_of(q),q,f,lift=.05))]
        MO=np.array([(0,-9.0),(6,-8.4),(13,-9.0),(20,-13),(27,-20),(34,-27.0),(41,-29),(38,-34),(31,-36),(23,-35),(14,-31.6),(6,-29.4),(0,-28.0)],float); poly=[tuple(a) for a in MO]+[(-a,b) for a,b in MO[::-1][1:-1]]; Q=8; im=Image.new('L',(120*Q,60*Q),0); ImageDraw.Draw(im).polygon([((a+60)*Q,(5-b)*Q) for a,b in DP.curve(poly,8,True)],fill=1); a_=np.asarray(im)>0; D=(dte(~a_)-dte(a_))/Q; y0=EY[0][0][1]*1e3-38.6
        w=lambda P:map_coordinates(D,[((5-(P[:,1]*1e3-MY))*Q).clip(0,60*Q-1),((-P[:,0]*1e3+60)*Q).clip(0,120*Q-1)],order=1)*1e-3; c_=lambda P:(P[:,1]+.42*np.abs(P[:,0]))*1.6
        def mo(P,d): x=np.abs(P[:,0]); ld,_=lockdepth(c_(P),8,.0105); t=.0105-.0030*np.exp(-(x/.0030)**2)-.0035*sm(.024,.042,x)-.0016*(1-ld); e=smax(d-t,w(P),.006); e=np.where(P[:,2]>-.04,.05,e); return smax(e,-(d+.003),.002)
        q,f=solid(mo,((-.050,.050),(-.055,.010),(-.140,-.045)),.0016,.8); R.append(('moustache',q,f,comb_uv(c_(q),q,f,lift=.02))); strip(OUT+'round_hair.png','#7A8084','#BDC0BF','#E4E5E1','#FAFAF6',6,16); return R
    # square: short hair that stands up like a brush, straight across the forehead
    LINE=window([(-44,92),(-33,102),(-16,99),(0,96),(16,99),(33,102),(44,92),(52,78),(60,66)]+[(66,54),(70,46),(73,30),(75,14),(91,13),(93,34),(97,47),(108,50),(115,44),(118,22),(121,0),(130,-18),(148,-32),(168,-42),(190,-44),(190,-120),(-190,-120)]+[(-190,-44),(-168,-42),(-148,-32),(-130,-18),(-121,0),(-118,22),(-115,44),(-108,50),(-97,47),(-93,34),(-91,13),(-75,14),(-73,30),(-70,46),(-66,54)]+[(-60,66),(-52,78)],closed=False)
    c_of=lambda P:np.where((np.abs(P[:,0])<.064)&(P[:,2]<.06),-P[:,0]*.9+.10*P[:,2],np.where(P[:,2]<.06,P[:,2]*.9+.1,P[:,0]*.9))
    def fn(P,d): x=np.abs(P[:,0]); y=P[:,1]; z=P[:,2]; A=ang(P); flat=sm(.085,.125,y); t=.0036+.0026*sm(.04,.09,y)+.030*flat; cap=y-(.166+.012*sm(.04,-.08,z)-.0016*np.sin(-P[:,0]*230)); t*=.45+.55*sm(-1,9.,-LINE(A,y*1e3)); e=smax(d-t,cap,.004); e=smax(e,x-(.0800-.10*np.maximum(0,y-.12)),.006); ld,_=lockdepth(-P[:,0]*1.+.1*z,9,.012); e=e-.0016*(ld-.6)*flat; e=smax(e,-(d+.004),.002); return smax(e,-LINE(A,y*1e3)*1e-3,.002)
    q,f=solid(fn,((-.105,.105),(-.05,.19),(-.145,.125))); strip(OUT+'square_hair.png','#3F4245','#6B6F72','#94989A','#BCBFBF',7,30); return [('hair',q,f,comb_uv(c_of(q),q,f))]
def bust():
    """a shirt collar that lies on the neck, a shirt and a calm vest with a few broad ribs, only as much as the picture shows"""
    f=[q for q,g_ in zip(p.F,p.G) if g_=='body' and all(p.V[j,1]>h[1]-.42 and abs(p.V[j,0])<.24 for j in q)]; Vb,Fb,_=subdiv(p.V,f,np.ones((len(p.V),1)),2); Vb=smooth(Vb-h,Fb,14,.6); keep=np.linalg.norm(Vb,axis=1)>.0; BODY_[0]=(Vb,normals(Vb,Fb)); band=[(3,-106),(20,-98),(45,-88),(80,-76),(120,-67),(180,-62),(190,-62),(190,-96),(180,-96),(120,-101),(92,-108),(66,-120),(46,-140),(37,-152),(24,-136),(11,-117)]; R1=window(band,False); L1=window([(-a,b) for a,b in band],False); A0=lambda P:-np.degrees(np.arctan2(P[:,0],-P[:,2])); out=[]
    low=lambda P,a:np.minimum(P[:,1]-a,.05)
    def collar(P,d): w=np.minimum(R1(A0(P),P[:,1]*1e3),L1(A0(P),P[:,1]*1e3))*1e-3; t=.0075+.0045*sm(-.07,-.105,P[:,1]); return smax(d-t,w,.0025)
    def shirt(P,d): u=np.abs(P[:,0]); return smax(d-.0050,P[:,1]+.092+.10*u-.02*sm(.0,.05,P[:,2]),.004)
    def vest(P,d): u=np.abs(P[:,0]); y=P[:,1]; v=(-.098-y)*.62-u; v=np.where(P[:,2]<.0,-v*0+(.034+(-.105-y)*-.30-u),(.050-u)); e=smax(d-.0105,v,.004); return smax(e,y+.090,.004)
    tone=lambda q,f,c,l=0.:comb_uv(c,q,f,lift=l)
    for n,fn,box in (('Collar',collar,((-.095,.095),(-.165,-.045),(-.10,.10))),('Shirt',shirt,((-.21,.21),(-.36,-.07),(-.16,.13))),('Vest',vest,((-.21,.21),(-.36,-.07),(-.16,.13)))): q,f_=solid(fn,box,.0026 if n!='Collar' else .0018,.9); q=smooth(q,f_,6,.5); out.append((n,q,f_,tone(q,f_,q[:,0]*1.4+.2,.02)))
    BODY_[0]=None; strip(OUT+'collar.png','#7C7A78','#B4B0A8','#C9C5BC','#D0CCC4',11,0,0.); strip(OUT+'shirt.png','#5F5E60','#8B8986','#9B9893','#A19E98',11,0,0.); r=2*np.pi*np.linspace(0,1,2048)*.8/1.4/.030; g_=(.5-.5*np.cos(r))[None,:,None]; strip(OUT+'vest.png','#222328','#34353B','#42444A','#494B51',12,0,0.); a=np.asarray(Image.open(OUT+'vest.png'),float); Image.fromarray((a*(1-.11*g_)).astype(np.uint8)).save(OUT+'vest.png'); return out
def ray(T,a,b): h_=T.ray_cast(Vector((a,b,-.3)),Vector((0,0,1)),.5)[0]; return None if h_ is None else np.array(h_)
from mathutils.bvhtree import BVHTree
TR=BVHTree.FromPolygons(V.tolist(),F.tolist())
def glasses():
    """small half glasses, low on the nose: flat on top, round below, thin gold brown wire"""
    if WHO_!='long': return []
    ey=EY[0][0][1]; cy=ey-.0265; L_=[]; z0=ray(TR,0,cy+.004)[2]-.0035; at=lambda x:z0+.0025+2.2*x*x; cx=.0310
    for s in (1,-1):
        t=np.linspace(np.pi,2*np.pi,28); P=[(s*(cx+.0205*np.cos(a)),cy+.0045+.0165*np.sin(a)) for a in t]+[(s*(cx+.0205-k*.0041),cy+.0055) for k in range(0,11)]; L_.append((np.array([(x,y,at(abs(x))) for x,y in P]),.00125,True)); e=cx+.0205; half=lambda y,z:(lambda q:.07 if q is None else q[0])(TR.ray_cast(Vector((.15,y,z)),Vector((-1,0,0)),.2)[0]); a=spline([[e,cy+.0050,at(e)]]+[[max(half(cy+.0050+k*.021,z)+.0022,e+.001),cy+.0050+k*.021,z] for k,z in ((.25,-.070),(.55,-.045),(.85,-.020),(1.,-.004))]+[[half(cy+.026,.0)+.0015,cy+.024,.008]],30)*[s,1,1]; L_.append((a,.00115,False))
    L_.append((spline([[-(cx-.0205),cy+.0050,at(.0105)],[0,cy+.0085,at(0)-.0030],[cx-.0205,cy+.0050,at(.0105)]],14),.00125,False)); return L_
def tube_(P,r,closed,n=8):
    P=np.asarray(P,float); d=np.gradient(P,axis=0) if not closed else np.roll(P,-1,0)-np.roll(P,1,0); d=norm3(d); up=np.array([0,0,1.]); a=norm3(np.cross(d,up)+1e-9); b=np.cross(d,a); t=np.linspace(0,2*np.pi,n,endpoint=False); v=(P[:,None]+r*(np.cos(t)[None,:,None]*a[:,None]+np.sin(t)[None,:,None]*b[:,None])).reshape(-1,3); m=len(P); f=[]
    for i in range(m if closed else m-1):
        for j in range(n): i2=(i+1)%m; q=[i*n+j,i2*n+j,i2*n+(j+1)%n,i*n+(j+1)%n]; f+=[[q[0],q[1],q[2]],[q[0],q[2],q[3]]]
    return v,np.array(f)
def go():
    global MY
    # where the moustache sits on this face: under his own nose
    tip=V[(np.abs(V[:,0])<.004)&(V[:,1]<.03)&(V[:,1]>-.03)]; MY=1e3*(V[:,1][np.argmin(np.linalg.norm(PV-np.array([0,-.0075,-.112]),axis=1))])+7.5; picture(); from look import clear; clear(); scene=[]
    def mat(n,tex=None,col=None,rough=.7,spec=.2):
        a=bpy.data.materials.new(n); a.use_nodes=True; b=next(x for x in a.node_tree.nodes if x.type=='BSDF_PRINCIPLED'); b.inputs['Roughness'].default_value=rough; b.inputs['Metallic'].default_value=0; b.inputs['Specular IOR Level'].default_value=spec
        if tex: t=a.node_tree.nodes.new('ShaderNodeTexImage'); t.image=bpy.data.images.load(tex); a.node_tree.links.new(t.outputs[0],b.inputs['Base Color'])
        else: b.inputs['Base Color'].default_value=(*((np.array(rgb(col))/255)**2.2),1)
        return a
    Z=lambda v:np.stack([v[:,0],-v[:,2],v[:,1]],1)
    def put(n,v,f,uv,ma,nn=None):
        """uv: one place for each corner"""
        me=bpy.data.meshes.new(n); me.from_pydata(Z(v).tolist(),[],f.tolist()); me.polygons.foreach_set('use_smooth',[True]*len(f)); 
        if uv is not None: l=me.uv_layers.new(name='UVMap'); l.data.foreach_set('uv',np.asarray(uv,float).ravel())
        me.materials.append(ma); 
        if nn is not None: me.normals_split_custom_set_from_vertices([tuple(x) for x in Z(nn)])
        ob=bpy.data.objects.new(n,me); bpy.context.scene.collection.objects.link(ob)
    fd=norm(np.array([.38,.35,-1.])); cl=bust(); low_=~((V[F][:,:,1]<-.100).any(1)&(np.abs(V[F][:,:,0])>.050).any(1)|(V[F][:,:,1]<-.135).any(1)); F_=F[low_]; L_all=L[low_]; nn=norm3(.32*N+.68*fd); put('Head',V,F_,U[L_all].reshape(-1,2),mat('Skin',OUT+WHO_+'_skin.png'),nn); locks=hair(); hm=mat('Hair',OUT+WHO_+'_hair.png',rough=.6,spec=.2)
    for n,q,f,uv in locks: put(n,q,f,uv[f].reshape(-1,2),hm,norm3(.55*normals(q,f)+.45*fd)); print(n,len(f))
    for n,q,f,uv in cl: put(n,q,f,uv[f].reshape(-1,2),mat(n,OUT+n.lower()+'.png',rough=.85,spec=.15),norm3(.6*normals(q,f)+.4*fd))
    em=mat('Eye',OUT+WHO_+'_eye.png',rough=.12,spec=.5)
    for i,(e,k) in enumerate(EY): a=np.linspace(0,np.pi*.62,26); b=np.linspace(0,2*np.pi,48,endpoint=False); A,B=np.meshgrid(a,b,indexing='ij'); d=np.stack([np.sin(A)*np.cos(B),np.sin(A)*np.sin(B),-np.cos(A)],-1); v,f=grid(d,True); uv=np.stack([.5-.5*v[:,0],.5+.5*v[:,1]],1); put('Eye_'+'rl'[i],e+v*k*.985,np.array(f),uv[np.array(f)].reshape(-1,2),em)
    gl=mat('Glasses',col='#33261A',rough=.4)
    for i,(P_,r,c) in enumerate(glasses()): v,f=tube_(P_,r,c); put(f'Glass{i}',v,f,None,gl)
    bpy.ops.export_scene.gltf(filepath=OUT+WHO_+'.glb',export_format='GLB',export_animations=False,export_yup=True,export_image_format='AUTO'); print('eyes',EY[0][0].round(4),'top',V[:,1].max().round(3),'chin',V[(V[:,2]<-.06)&(np.abs(V[:,0])<.02)][:,1].min().round(3))
    if os.environ.get('FAST'): return
    import look; look.light(); w=bpy.context.scene.world; next(x for x in w.node_tree.nodes if x.type=='BACKGROUND').inputs[1].default_value=2.2; next(x for x in w.node_tree.nodes if x.type=='BACKGROUND').inputs[0].default_value=(.5,.55,.62,1); look.shot([((0,2,.02),(0,0,.02),-.33),((1.36,1.46,.02),(0,0,.02),-.33),((2,0,.02),(0,0,.02),-.33),((-1.36,1.46,.02),(0,0,.02),-.33),((-1.2,-1.6,.02),(0,0,.02),-.33)],f'/tmp/dh_{WHO_}.jpg',(400,440),8)
go()
