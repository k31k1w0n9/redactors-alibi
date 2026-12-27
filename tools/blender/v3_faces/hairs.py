"""hair as one solid shape with a few broad locks, laid on any head (the same way as the drawn heads)"""
from facepaint import *; from PIL import Image,ImageDraw; from scipy.ndimage import gaussian_filter; from skimage.measure import marching_cubes; from scipy.spatial import cKDTree
import scipy.sparse as sp; from scipy.sparse.csgraph import connected_components as cc
smax=lambda a,b,k:(lambda h:b*(1-h)+a*h+k*h*(1-h))(np.clip(.5+.5*(a-b)/k,0,1)); DEG=1.25
ang=lambda P:-np.degrees(np.arctan2(P[:,0],-(P[:,2]+.02))); X=lambda P:-P[:,0]
def window(poly,closed=True):
    Q=3; w,h_=int(380*DEG*Q),int(300*Q); im=Image.new('L',(w,h_),0); q=DP.curve(poly,8,True) if closed else poly; ImageDraw.Draw(im).polygon([((a+190)*DEG*Q,(170-y)*Q) for a,y in q],fill=1); a=np.asarray(im)>0; D=(dte(~a)-dte(a))/Q; return lambda A,y:map_coordinates(D,[((170-y)*Q).clip(0,h_-1),((A+190)*DEG*Q).clip(0,w-1)],order=1)
def lockdepth(c,seed,w): r=np.random.default_rng(seed); e=np.cumsum(np.r_[-.4,r.uniform(.65,1.5,120)*w]); i=np.searchsorted(e,c).clip(1,120); u=(c-e[i-1])/(e[i]-e[i-1]); return 1-np.abs(2*u-1)**2.4,i
class On:
    def __init__(s,V,F,T): s.V,s.F,s.T=V,F,T; s.N=T.vn(V); PV=PL['V']; q=~((np.abs(PV[:,0])>.0722)&(PV[:,1]>-.012)&(PV[:,1]<.050)&(masks()['ear']>.05)); s.t=cKDTree(V[q]); s.v=V[q]; s.n=s.N[q]
    def out(s,P): d,i=s.t.query(P); return d*np.sign(((P-s.v[i])*s.n[i]).sum(1)+1e-9)
    def solid(s,fn,box,step=.0024,blur=.7):
        ax=[np.arange(a,b,step) for a,b in box]; G=np.stack(np.meshgrid(*ax,indexing='ij'),-1); Pp=G.reshape(-1,3); d=s.out(Pp); v=np.full(len(Pp),.05); use=np.abs(d)<.05; v[use]=fn(Pp[use],d[use]); v=gaussian_filter(v.reshape(G.shape[:3]),blur); q,f,_,_=marching_cubes(v,0); q=np.array([a[0] for a in ax])+q*step
        k,lab=cc(sp.coo_matrix((np.ones(len(f)*2),(np.r_[f[:,0],f[:,1]],np.r_[f[:,1],f[:,2]])),(len(q),)*2)); big=np.bincount(lab); f=f[big[lab[f[:,0]]]>250]; u=np.unique(f); new=np.zeros(len(q),int); new[u]=np.arange(len(u)); q=q[u]; f=new[f]; t=Topo(f,len(q)); n=t.vn(q)
        if ((q-q.mean(0))*n).sum(1).mean()<0: f=f[:,::-1].copy(); t=Topo(f,len(q))
        return t.smooth(q,2,.4),f,t
LAMP=nz(np.array([-.45,.75,-.50]))
def comb(c,q,t,lift=0.): n=t.vn(t.smooth(q,6,.6)); k=np.clip(.5+.5*(n@LAMP)+lift,0,1); return np.stack([np.clip((c+.2)/.8,0,1),k],1)
def strip(path,shade,base,light,glint,seed,few=26,rough=1.,cuts=(.50,.74,.90),calm=()):
    r=np.random.default_rng(seed); w,h_=2048,512; x=np.linspace(0,1,w); t=np.linspace(1,0,h_)[:,None]; wave=sum(np.interp(x,np.linspace(0,1,n),r.normal(size=n))*a for n,a in ((70,.045*rough),(170,.035*rough),(420,.016*rough))); quiet=np.ones(w)
    for a,b in calm: quiet*=1-sm(a-.03,a,x)*sm(b+.03,b,x)
    wave=wave*quiet; edge=lambda a,b=.018:sm(a-b,a+b,t+wave[None]); im=np.ones((h_,w,3))*rgb(shade)
    for col,a in zip((base,light,glint),cuts): k=edge(a)[...,None]; im=im*(1-k)+rgb(col)*k
    for i in range(few*4): a=r.uniform(0,1); wd=r.uniform(.00025,.0007); k=np.exp(-((x-a)/wd)**2)[None]*sm(r.uniform(.25,.6),r.uniform(.62,.8),t)*.55*np.interp(a,x,quiet); col=rgb(glint) if i%3 else rgb(shade); im=im*(1-k[...,None])+col*k[...,None]
    Image.fromarray(im.clip(0,255).astype(np.uint8)).save(path)
SIDE_R=[(66,54),(70,46),(73,30),(75,14),(91,13),(93,34),(97,47),(108,50),(115,44),(118,22),(121,0),(130,-18),(148,-32),(168,-42),(190,-44),(190,-120)]
SIDE_L=[(-a,b) for a,b in SIDE_R[::-1]]
def reyes(on,out,ey):
    """black, a parting on the left side of the picture, the front goes up and over to the right"""
    d=ey-40.8; LINE=window([(-30,92),(-24,101),(-12,99),(2,92),(12,89),(24,94),(36,101),(44,97),(50,84),(57,68)]+SIDE_R+SIDE_L+[(-59,66),(-50,78),(-40,87)],closed=False); part=-.027
    def c_of(P): x=X(P); return np.where(x>part,P[:,2]*.95+.30*(x-part)*sm(.05,.0,P[:,2])+.85*np.minimum(P[:,1]-.140,0)*sm(-.02,-.085,P[:,2])+.10*(x-part)*sm(-.02,-.085,P[:,2]),P[:,2]*.95+.35*(.13-P[:,1]))
    def fn(P,q):
        x=X(P); y=P[:,1]; z=P[:,2]; A=ang(P); top=sm(.07,.135,y); front=sm(.0,-.075,z); t=.0065+.0120*top+.0275*front*top*sm(part,part+.022,x)*(1-.45*sm(.030,.055,x))+.004*sm(.02,.07,z)*sm(-.02,.06,y); t*=1-.55*sm(.02,-.03,y); t*=1-.30*sm(part,part-.02,x)*top; w=-LINE(A,y*1e3); t*=.34+.66*sm(-1.,12.,w); t=np.maximum(t,.0040*sm(.03,.06,z)*sm(-.02,.0,-y)); ld,_=lockdepth(c_of(P),5,.0165); e=q-t-.0021*(ld-.6)*sm(.02,.07,y)+.0032*np.exp(-((x-part)/.0032)**2)*sm(.095,.112,y)*sm(.03,-.01,z); e=smax(e,-(q+.004),.002); return smax(e,-LINE(A,y*1e3)*1e-3,.0022)
    q,f,t=on.solid(fn,((-.108,.108),(-.06,.19),(-.150,.128))); strip(out,'#0C0A09','#1A1513','#2C2521','#4C423C',4,60,2.4,(.46,.80,.97)); return q,f,comb(c_of(q),q,t)
def varga(on,out,ey):
    """short white grey hair that stands up like a brush. It has gone back at the temples"""
    LINE=window([(-46,98),(-38,108),(-28,111),(-16,106),(-6,102),(6,102),(16,106),(28,111),(38,108),(46,98),(53,84),(60,68)]+SIDE_R+SIDE_L+[(-60,68),(-53,84)],closed=False)
    c_of=lambda P:np.clip(-P[:,0],-.064,.064)*.9+.10*P[:,2]*(1-sm(.058,.078,np.abs(P[:,0])))-np.sign(P[:,0])*.085*sm(.058,.078,np.abs(P[:,0]))
    def fn(P,q): x=np.abs(P[:,0]); y=P[:,1]; z=P[:,2]; A=ang(P); flat=sm(.090,.135,y); t=.0034+.0024*sm(.04,.09,y)+.0205*flat*(1-.45*sm(.02,.09,z)); t*=.40+.60*sm(-1,9.,-LINE(A,y*1e3)); ld,_=lockdepth(-P[:,0]*1.+.1*z,9,.011); e=q-t-.0022*(ld-.6)*flat; e=smax(e,-(q+.004),.002); return smax(e,-LINE(A,y*1e3)*1e-3,.002)
    q,f,t=on.solid(fn,((-.108,.108),(-.05,.185),(-.150,.128))); strip(out,'#544D47','#7C746B','#A49A8D','#C9BFB0',7,60,1.5,(.50,.71,.92),calm=((-.1,.155),(.345,.70))); uv=comb(c_of(q),q,t); w=sm(.052,.070,np.abs(q[:,0]))*sm(.140,.118,q[:,1]); g=sm(.44,.56,uv[:,1]); uv[:,1]=uv[:,1]*(1-w)+w*np.where(q[:,0]<0,.60+.09*sm(.06,.12,q[:,1]),np.minimum(uv[:,1],.40)); return q,f,uv     # short sides: one calm tone, no stripes
