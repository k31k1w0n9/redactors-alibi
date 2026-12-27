"""hair as one solid shape with a few broad locks, laid on any head (the same way as the drawn heads)"""
from facepaint import *; from PIL import Image,ImageDraw; from scipy.ndimage import gaussian_filter; from skimage.measure import marching_cubes; from scipy.spatial import cKDTree
import scipy.sparse as sp; from scipy.sparse.csgraph import connected_components as cc
smax=lambda a,b,k:(lambda h:b*(1-h)+a*h+k*h*(1-h))(np.clip(.5+.5*(a-b)/k,0,1)); DEG=1.25
ang=lambda P:-np.degrees(np.arctan2(P[:,0],-(P[:,2]+.02))); X=lambda P:-P[:,0]
def window(poly,closed=True):
    Q=3; w,h_=int(380*DEG*Q),int(300*Q); im=Image.new('L',(w,h_),0); q=DP.curve(poly,8,True) if closed else poly; ImageDraw.Draw(im).polygon([((a+190)*DEG*Q,(170-y)*Q) for a,y in q],fill=1); a=np.asarray(im)>0; D=(dte(~a)-dte(a))/Q; return lambda A,y:map_coordinates(D,[((170-y)*Q).clip(0,h_-1),((A+190)*DEG*Q).clip(0,w-1)],order=1)
def lockdepth(c,seed,w): r=np.random.default_rng(seed); e=np.cumsum(np.r_[-.4,r.uniform(.65,1.5,120)*w]); i=np.searchsorted(e,c).clip(1,120); u=(c-e[i-1])/(e[i]-e[i-1]); return 1-np.abs(2*u-1)**2.4,i
class On:
    def __init__(s,V,F,T): s.V,s.F,s.T=V,F,T; s.N=T.vn(V); PV=PL['V']; q=~((np.abs(PV[:,0])>.0722)&(PV[:,1]>-.012)&(PV[:,1]<.050)&(masks()['ear']>.30)); s.t=cKDTree(V[q]); s.v=V[q]; s.n=s.N[q]
    def out(s,P): d,i=s.t.query(P); return d*np.sign(((P-s.v[i])*s.n[i]).sum(1)+1e-9)
    def solid(s,fn,box,step=.0024,blur=.7):
        ax=[np.arange(a,b,step) for a,b in box]; G=np.stack(np.meshgrid(*ax,indexing='ij'),-1); Pp=G.reshape(-1,3); d=s.out(Pp); v=np.full(len(Pp),.05); use=np.abs(d)<.05; v[use]=fn(Pp[use],d[use]); v=gaussian_filter(v.reshape(G.shape[:3]),blur); q,f,_,_=marching_cubes(v,0); q=np.array([a[0] for a in ax])+q*step
        k,lab=cc(sp.coo_matrix((np.ones(len(f)*2),(np.r_[f[:,0],f[:,1]],np.r_[f[:,1],f[:,2]])),(len(q),)*2)); big=np.bincount(lab); f=f[big[lab[f[:,0]]]>250]; u=np.unique(f); new=np.zeros(len(q),int); new[u]=np.arange(len(u)); q=q[u]; f=new[f]; t=Topo(f,len(q)); n=t.vn(q)
        if ((q-q.mean(0))*n).sum(1).mean()<0: f=f[:,::-1].copy(); t=Topo(f,len(q))
        return t.smooth(q,2,.4),f,t
def tuck(V,hair,top,lo=88,hi=122,under=1.1):
    """skin above the ear that would look out of the hair goes under it. top = height of the ear in mm"""
    H=BVHTree.FromPolygons(hair[0].tolist(),hair[1].tolist()); A=np.abs(ang(V)); n=0
    for i in np.where((A>lo-8)&(A<hi+8)&(V[:,1]*1e3>top-1)&(V[:,1]*1e3<top+26)&(np.abs(V[:,0])>.05))[0]:
        p=V[i]; s=np.sign(p[0]); h=H.ray_cast(Vector((s*.2,p[1],p[2])),Vector((-s,0,0)),.4)[0]
        if h is None: continue
        k=sm(lo-8,lo,A[i])*sm(hi+8,hi,A[i])*sm(top-1,top+1.5,p[1]*1e3); d=abs(p[0])-(abs(h[0])-under*1e-3)
        if d>0 and abs(h[0])>.055: V[i,0]=s*(abs(p[0])-d*k); n+=1
    return n
LAMP=nz(np.array([-.45,.75,-.50]))
def comb(c,q,t,lift=0.): n=t.vn(t.smooth(q,6,.6)); k=np.clip(.5+.5*(n@LAMP)+lift,0,1); return np.stack([np.clip((c+.2)/.8,0,1),k],1)
def strip(path,shade,base,light,glint,seed,few=26,rough=1.,cuts=(.50,.74,.90),calm=(),locks=0.):
    r=np.random.default_rng(seed); w,h_=2048,512; x=np.linspace(0,1,w); t=np.linspace(1,0,h_)[:,None]; wave=sum(np.interp(x,np.linspace(0,1,n),r.normal(size=n))*a for n,a in ((70,.045*rough),(170,.035*rough),(420,.016*rough))); quiet=np.ones(w)
    for a,b in calm: quiet*=1-sm(a-.03,a,x)*sm(b+.03,b,x)
    k=np.cumsum(r.uniform(.034,.075,60))-.1; j=np.searchsorted(k,x).clip(1,59); v=(x-k[j-1])/(k[j]-k[j-1]); broad=(1-2*np.abs(v-.42)**1.3*1.9)*locks+np.interp(x,np.linspace(0,1,330),r.normal(size=330))*.018*(locks>0); wave=wave*quiet+broad*(1-quiet); edge=lambda a,b=.018:sm(a-b,a+b,t+wave[None]); im=np.ones((h_,w,3))*rgb(shade)
    for col,a in zip((base,light,glint),cuts): k=edge(a)[...,None]; im=im*(1-k)+rgb(col)*k
    for i in range(few*4): a=r.uniform(0,1); wd=r.uniform(.00025,.0007); k=np.exp(-((x-a)/wd)**2)[None]*sm(r.uniform(.25,.6),r.uniform(.62,.8),t)*.55*np.interp(a,x,quiet); col=rgb(glint) if i%3 else rgb(shade); im=im*(1-k[...,None])+col*k[...,None]
    Image.fromarray(im.clip(0,255).astype(np.uint8)).save(path)
def silk(path,seed,cols=('#120F0D','#1B1714','#2E2723','#5A4E47','#3E3530'),at=(.0,.53,.80,.92,1.),fine=.55,strands=0.):
    """dark smooth hair with a soft sheen and fine lines, no hard patches"""
    r=np.random.default_rng(seed); w,h_=2048,512; x=np.linspace(0,1,w); t=np.linspace(1,0,h_)[:,None]; g=sum(np.interp(x,np.linspace(0,1,n),r.normal(size=n))*a for n,a in ((60,.35),(240,.5),(700,.5))); v=(t+.045*g[None]*sm(.25,.7,t)).clip(0,1); C=np.array([rgb(c) for c in cols]); im=np.stack([np.interp(v,at,C[:,k]) for k in range(3)],-1); l=np.zeros(w)
    for i in range(260): a=r.uniform(0,1); l+=np.exp(-((x-a)/r.uniform(.0004,.0011))**2)*r.uniform(-1,.7)
    for i in range(150): a=r.uniform(0,1); q=np.exp(-((x-a)/r.uniform(.0010,.0024))**2)[None]*sm(r.uniform(.45,.62),r.uniform(.66,.86),t); im=im*(1+strands*(1. if i%2 else -.86)*q[...,None])      # clear single strands, as the old drawing had them
    im=im*(1+fine*l.clip(-1,1)[None,:,None]*sm(.30,.75,t)[...,None]); Image.fromarray(im.clip(0,255).astype(np.uint8)).save(path)
SIDE_R=[(66,54),(70,46),(73,30),(75,14),(91,13),(93,34),(97,47),(108,50),(115,44),(118,22),(121,0),(130,-18),(148,-32),(168,-42),(190,-44),(190,-120)]
SIDE_L=[(-a,b) for a,b in SIDE_R[::-1]]
def reyes(on,out,ey):
    """black, a parting on the left side of the picture, the front goes up and over to the right"""
    d=ey-40.8; LINE=window([(-30,92),(-24,101),(-12,99),(2,92),(12,89),(24,94),(36,101),(44,97),(50,84),(57,68)]+SIDE_R+SIDE_L+[(-59,66),(-50,78),(-40,87)],closed=False); part=-.027
    def c_of(P): x=X(P); return np.where(x>part,P[:,2]*.95+.30*(x-part)*sm(.05,.0,P[:,2])+.85*np.minimum(P[:,1]-.140,0)*sm(-.02,-.085,P[:,2])+.10*(x-part)*sm(-.02,-.085,P[:,2]),P[:,2]*.95+.35*(.13-P[:,1]))
    def fn(P,q):
        x=X(P); y=P[:,1]; z=P[:,2]; A=ang(P); top=sm(.07,.135,y); front=sm(.0,-.075,z); t=.0065+.0120*top+.0275*front*top*sm(part,part+.022,x)*(1-.45*sm(.030,.055,x))+.004*sm(.02,.07,z)*sm(-.02,.06,y); t*=1-.55*sm(.02,-.03,y); t*=1-.30*sm(part,part-.02,x)*top; w=LINE(A,y*1e3); t*=.36*(.42+.58*sm(0.,9.,w)); t=np.maximum(t,.0040*sm(.03,.06,z)*sm(-.02,.0,-y)); ld,_=lockdepth(c_of(P),5,.0165); e=q-t-.0021*(ld-.6)*sm(.02,.07,y)+.0032*np.exp(-((x-part)/.0032)**2)*sm(.095,.112,y)*sm(.03,-.01,z); e=smax(e,-(q+.004),.002); return smax(e,-LINE(A,y*1e3)*1e-3,.0022)
    q,f,t=on.solid(fn,((-.108,.108),(-.06,.19),(-.150,.128))); strip(out,'#0C0A09','#1A1513','#2C2521','#4C423C',4,60,2.4,(.46,.80,.97)); return q,f,comb(c_of(q),q,t)
def varga(on,out,ey):
    """short white grey hair, brushed up and back. It starts soft at the forehead, and the short sides have broad locks too"""
    LINE=window([(-47,98),(-38,109),(-28,112),(-17,107),(-7,103.5),(6,103),(16,106.5),(28,112),(38,109),(47,98),(54,84),(61,68)]+[(a,b-(6.5 if 92<a<116 else 0)) for a,b in SIDE_R]+[(a,b-(6.5 if -116<a<-92 else 0)) for a,b in SIDE_L]+[(-61,68),(-54,84)],closed=False); on.line=LINE
    side=lambda P:sm(.054,.064,np.abs(P[:,0])); lean=lambda P:P[:,2]+.35*(P[:,1]-.08)
    c_of=lambda P:np.clip(-P[:,0],-.064,.064)*.9+.10*P[:,2]*(1-side(P))-np.sign(P[:,0])*side(P)*(.085+1.15*np.clip(lean(P)+.055,0,.17))
    def fn(P,q):
        x=np.abs(P[:,0]); y=P[:,1]; z=P[:,2]; A=ang(P); flat=sm(.090,.135,y); w=LINE(A,y*1e3); t=.0034+.0024*sm(.04,.09,y)+.0205*flat*(1-.45*sm(.02,.09,z)); t*=.42*(.16+.30*sm(100,125,np.abs(A))*sm(.05,.02,y)+.84*sm(0,17,w)); ld,_=lockdepth(-P[:,0]*1.+.1*z,9,.011); ls,_=lockdepth(lean(P),4,.026); e=q-t-.0021*(ld-.6)*flat*sm(0,14,w)-.0013*(ls-.5)*(1-flat)*sm(2,12,w); e=smax(e,-(q+.004),.002); B_=np.abs(A); e=np.minimum(e,np.maximum.reduce([x-.0752,.066-x,(B_-110-9*sm(.052,.058,y))*.0013,(89-B_)*.0013,.0486-y,y-.060]));     # no bare skin right above the ear
        return smax(e,-w*1e-3,.002)
    q,f,t=on.solid(fn,((-.108,.108),(-.05,.185),(-.150,.128))); silk(out,7,('#544E48','#777068','#9B9288','#D2C9BC','#B7AEA2'),(.0,.40,.64,.90,1.),.26); uv=comb(c_of(q),q,t); w=sm(.052,.070,np.abs(q[:,0]))*sm(.142,.112,q[:,1]); top=sm(.075,.125,q[:,1]); uv[:,1]=uv[:,1]*(1-w)+w*np.where(q[:,0]<0,.62+.10*top,.42+.09*top); return q,f,uv
