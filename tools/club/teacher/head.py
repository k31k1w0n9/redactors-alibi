"""Mr. Varga's head, from the game's own plain head shape: bent into a thin old man, hair as one solid shape, painted by hand in flat planes."""
from base import *
from PIL import Image,ImageDraw,ImageFilter
from scipy.spatial import cKDTree
from scipy.ndimage import gaussian_filter as gf
from skimage.measure import marching_cubes
def sm(a,b,v): t=np.clip((v-a)/(b-a),0,1); return t*t*(3-2*t)
gs=lambda v,c,s: np.exp(-((v-c)/s)**2)
H=grab(CHARACTERS+'char_reyes_1968_v2.glb',['ReyesHead'])[0]['ReyesHead']; V0=H['v']; F=H['f']
def bend(co):
    c=co.copy(); x,y,z=c.T.copy(); s=np.sign(x); ax=np.abs(x); front=sm(.045,.10,z)
    # thin: narrow jaw, hollow cheeks and temples
    c[:,0]*=1-.085*gs(y,1.440,.030)*sm(.0,.03,ax)-.045*gs(y,1.475,.022)*sm(.03,.05,ax)-.035*gs(y,1.555,.016)*sm(.045,.06,ax)*sm(0,.05,z)
    ch=gs(y,1.466,.014)*gs(ax,.040,.012)*front; c[:,2]-=.0065*ch
    bag=gs(y,1.428,.010)*gs(ax,.034,.011)*front; c[:,2]+=.0030*bag; c[:,1]-=.0045*bag                       # the cheek hangs over the jaw
    c[:,2]+=.0028*gs(y,1.497,.008)*gs(ax,.040,.014)*front                                                       # cheekbones
    c[:,2]+=.0035*gs(y,1.537,.007)*gs(ax,.026,.022)*front                                                       # brow bone
    c[:,2]-=.0026*gs(y,1.5145,.008)*gs(ax,.030,.017)*front                                                      # deep eyes
    # nose: long, with a small hump, the tip hangs
    nose=sm(.150,.158,z)*(ax<.030); tip=gs(y,1.482,.013)*sm(.138,.158,z)*sm(.026,.012,ax); c[:,2]+=.0050*tip; c[:,1]-=.0062*tip
    c[:,2]+=.0036*gs(y,1.503,.009)*sm(.012,.003,ax)*sm(.12,.14,z); c[:,0]*=1+.10*gs(y,1.483,.010)*sm(.128,.142,z)*(ax<.030)
    # thin lips, pulled in, corners down
    lip=gs(y,1.450,.010)*sm(.034,.020,ax)*sm(.11,.13,z); c[:,2]-=.0042*lip; c[:,1]+=(1.450-y)*.30*lip; c[:,1]-=.0004*gs(y,1.450,.006)*sm(.010,.022,ax)*sm(.034,.026,ax)*sm(.10,.12,z)
    c[:,2]+=.0030*gs(y,1.422,.009)*gs(ax,0,.016)*front; c[:,1]-=.0030*sm(1.438,1.415,y)*sm(1.395,1.41,y)*front
    # upper lids hang, more at the outside
    lid=gs(y,1.527,.0045)*sm(.012,.020,ax)*sm(.052,.040,ax)*front; c[:,1]-=.0024*lid*(1+.6*sm(.026,.044,ax)); c[:,2]+=.0010*lid
    # ears grow all life long
    ear=sm(.0715,.0760,ax)*sm(1.462,1.472,y)*sm(1.536,1.526,y)*sm(.060,.045,z)*sm(-.035,-.02,z); e0=np.array([.072,1.500,.022]); k=.17*ear
    c[:,1]+=(y-e0[1])*k; c[:,2]+=(z-e0[2])*k; c[:,0]+=s*.0035*ear
    # neck: thin, two cords in front
    nk=sm(1.425,1.40,y)*sm(.105,.09,z); a=np.arctan2(x,z-.030); c[:,0]*=1-.12*nk; c[:,2]=c[:,2]*(1-.0*nk)-.010*nk*sm(.02,.08,z)
    c[:,2]+=.0030*nk*(gs(ax,.012,.0045)-.6*gs(ax,0,.006))*sm(.03,.06,z)
    c[:,2]-=.012*sm(1.40,1.36,y)*0
    return c
# ---------------------------------------------------------------- hair: one solid shape, combed back
def line_y(phi):
    p=np.degrees(np.abs(phi)); return np.interp(p,[0,10,22,34,46,56,64,70,77,84,98,108,118,135,180],[1.594,1.597,1.606,1.606,1.592,1.566,1.530,1.506,1.503,1.527,1.530,1.516,1.492,1.462,1.452])
def hair(V,N,h=.0023):
    k=(np.abs(V[:,0])>.0745)&(V[:,1]>1.455)&(V[:,1]<1.545)&(V[:,2]>-.03)&(V[:,2]<.065); V=V[~k]; N=N[~k]      # the hair does not grow around the ears
    t=cKDTree(V); ax=[np.arange(-.105,.106,h),np.arange(1.43,1.672,h),np.arange(-.085,.170,h)]; G=np.stack(np.meshgrid(*ax,indexing='ij'),-1); sh=G.shape[:3]; P=G.reshape(-1,3)
    d,i=t.query(P,k=4,distance_upper_bound=.03); ok=np.isfinite(d).all(1); f=np.full(len(P),.03); w=1/np.maximum(d[ok],1e-5)**2; w/=w.sum(1,keepdims=True); f[ok]=((P[ok][:,None]-V[i[ok]])*N[i[ok]]).sum(2)@np.ones(4)*0+(((P[ok][:,None]-V[i[ok]])*N[i[ok]]).sum(2)*w).sum(1)
    inside=(np.linalg.norm((P-[0,1.54,.045])/[.055,.07,.07],axis=1)<1); f[inside&~ok]=-.03
    x,y,z=P.T; phi=np.arctan2(x,z-.045); up=y-line_y(phi)
    top=sm(1.575,1.615,y); side=sm(.035,.065,np.abs(x)); back=sm(.03,-.02,z)
    thick=.0055+.0075*top*sm(.10,.02,z)+.0055*top*gs(z,.095,.028)+.0052*side*sm(1.50,1.54,y)+.0050*back*sm(1.47,1.52,y)
    thick*=sm(-.001,.010,up)**.7
    s=strand(P); gro=.5+.5*np.cos(2*np.pi*s[0]/2.0); env=f-thick+.0013*gro**3*sm(.004,.014,up)
    cut=-up*.7; k=.004; hh=np.clip(.5+.5*(env-cut)/k,0,1); g=cut*(1-hh)+env*hh+k*hh*(1-hh); g=np.maximum(g,-(f+.004))
    ear=((np.abs(x)-.082)/.0145)**2+((y-1.500)/.040)**2+((z-.020)/.031)**2; g=np.maximum(g,(1-ear)*.012)
    v,F2,_,_=marching_cubes(gf(g.reshape(sh),.45),0,spacing=(h,)*3); v+=[a[0] for a in ax]; return v,F2
def strand(P):
    """which strand a place belongs to: (number of the strand, how far along)"""
    x,y,z=P.T; t=np.arctan2(x,y-1.525+.30*np.clip(z-.03,-.2,.2)*0); a=t*.085+.006*np.sin(z*30)*np.cos(t); sag=.30*(z-.03)*np.sin(np.clip(np.abs(t),0,1.6))*np.sign(t); return (a-sag)/.0070,z
def hair_colour(v,n):
    """only light and shade. The strands are a small picture on top of it: across = the number of the strand"""
    phi=np.arctan2(v[:,0],v[:,2]-.045); up=v[:,1]-line_y(phi); low=sm(.030,.0,up)*sm(.035,.06,np.abs(v[:,0])); c=(1-.30*low)*(1-.22*sm(1.49,1.455,v[:,1])); return np.repeat(c[:,None],3,1)*np.array([.97,.985,1.])
def hair_picture(w=1024,h=128,strands=32):
    rng=np.random.default_rng(8); im=np.zeros((h,w,3)); X=(np.arange(w)+.5)/w*strands; tone=np.zeros(w); edge=np.concatenate([[0],np.sort(rng.random(strands*3-1)*strands),[strands]])
    for a,b in zip(edge[:-1],edge[1:]): m=(X>=a)&(X<b); t=np.clip((X[m]-a)/(b-a),0,1); tone[m]=(.68+.28*rng.random())*(1-.45*np.abs(2*t-1)**5)
    tone=gf(tone,1.2,mode='wrap'); im[:]=tone[None,:,None]*np.array([.965,.985,1.]); y=np.arange(h)/h*2*np.pi; im*=(1+.05*np.sin(y)[:,None,None]*np.sin(X*1.7)[None,:,None]); return Image.fromarray((np.clip(im,0,1)*255).astype('uint8'))
# ---------------------------------------------------------------- the paint on the face: polygons and strokes in front view, x and y of the plain head in mm (y from 1.40 m)
Q=6; W0,Y0,Y1=90,-50,240      # -90..90 mm, 1.35..1.64
class Paint:
    def __init__(s): s.w,s.h=2*W0*Q,(Y1-Y0)*Q; s.c=np.zeros((s.h,s.w,3)); s.a=np.zeros((s.h,s.w))
    def px(s,p): return [((x+W0)*Q,(Y1-y)*Q) for x,y in p]
    def put(s,m,col,op):
        col=np.array([int(col[i:i+2],16)/255 for i in (1,3,5)]); m=np.clip(m*op,0,1); a=m+s.a*(1-m); s.c=np.where(a[...,None]>1e-5,(col*m[...,None]+s.c*(s.a*(1-m))[...,None])/np.maximum(a,1e-5)[...,None],s.c); s.a=a
    def poly(s,p,col,op=1,blur=.4,both=True):
        for k in ((1,-1) if both else (1,)):
            im=Image.new('L',(s.w,s.h),0); ImageDraw.Draw(im).polygon(s.px([(k*x,y) for x,y in curve(p,True)]),fill=255); s.put(gf(np.asarray(im)/255.,blur*Q),col,op)
    def line(s,p,wd,col,op=1,blur=.25,both=True):
        for k in ((1,-1) if both else (1,)):
            im=Image.new('L',(s.w,s.h),0); d=ImageDraw.Draw(im); L=curve(p,False,10); n=len(L); ww=np.interp(np.linspace(0,1,n),np.linspace(0,1,len(wd)),wd)
            for (x,y),r in zip(L,ww): X,Y=s.px([(k*x,y)])[0]; r=r*Q/2; d.ellipse([X-r,Y-r,X+r,Y+r],fill=255)
            for i in range(n-1): d.line(s.px([(k*L[i][0],L[i][1]),(k*L[i+1][0],L[i+1][1])]),fill=255,width=max(1,int(ww[i]*Q)))
            s.put(gf(np.asarray(im)/255.,blur*Q),col,op)
def curve(p,closed,n=6):
    p=[np.array(q,float) for q in p]; m=len(p); out=[]
    for i in range(m if closed else m-1):
        a,b,c,d=(p[(i+k)%m] if closed else p[min(max(i+k,0),m-1)] for k in (-1,0,1,2))
        for t in np.linspace(0,1,n,endpoint=False): out.append(tuple(.5*((2*b)+(c-a)*t+(2*a-5*b+4*c-d)*t*t+(3*b-a-3*c+d)*t**3)))
    if not closed: out.append(tuple(p[-1]))
    return out
def paint():
    p=Paint(); D='#4A3329'; M='#7C5A4B'; L='#E3C8B4'; R='#B07463'
    # planes: temples, sockets, under the cheekbones, sides of the nose, over the lip
    p.poly([(46,188),(56,180),(62,160),(60,140),(52,132),(47,150),(45,170)],M,.30,3); p.poly([(14,131),(22,134),(34,134),(44,129),(49,120),(44,111),(32,107),(20,109),(13,115),(11,123)],M,.55,1.8)
    p.poly([(26,80),(34,86),(48,88),(58,96),(56,78),(48,58),(38,46),(32,56),(27,68)],M,.50,3.2); p.poly([(8.5,122),(11,108),(14,96),(19,85),(16,78),(11,80),(8,92),(7,108)],M,.42,1.4)
    p.poly([(-6,69),(6,69),(7,60),(-7,60)],M,.35,1.5,False); p.poly([(-13,40),(13,40),(10,33),(-10,33)],M,.45,1.6,False); p.poly([(-30,10),(30,10),(46,40),(56,60),(60,40),(50,5),(30,-20),(-30,-20),(-50,5),(-60,40),(-56,60),(-46,40)],D,.38,3,False)
    p.poly([(14,93),(24,97),(38,98),(47,96),(40,90),(26,89)],L,.45,2.5); p.poly([(-20,146),(20,146),(38,158),(36,182),(0,190),(-36,182),(-38,158)],L,.22,7,False); p.poly([(-3.2,122),(3.2,122),(4.2,100),(6,86),(0,82),(-6,86),(-4.2,100)],L,.45,1.2,False)
    p.poly([(-9,92),(9,92),(11,82),(4,77),(-4,77),(-11,82)],R,.26,2.2,False); p.poly([(24,92),(36,95),(44,88),(38,78),(28,80)],R,.20,4)
    # nostrils and the wings of the nose
    p.poly([(4,78.4),(8,80),(11,78.6),(9,76.4),(5,76.2)],'#2A1A15',.95,.45); p.line([(15.5,89),(18,84),(17,78),(13.5,76.4)],(.3,1.1,1.0,.2),D,.75,.3); p.line([(3.6,75),(9,74.8),(13,76)],(.3,1.1,.3),D,.6,.4)
    # the fold from the nose to the mouth, and from the mouth down
    p.line([(18,88),(23.5,79),(27.5,68),(28.5,57),(27,50)],(.3,1.7,2.0,1.6,.2),D,.80,.45); p.line([(20.4,88),(25.8,79),(30,68),(31,57)],(.2,1.0,1.1,.2),L,.40,.5); p.line([(25,49),(27.5,42),(27,34),(24,27)],(.3,1.5,1.4,.2),D,.62,.5)
    p.line([(36,84),(40,70),(39,56),(35,46)],(.2,1.3,1.4,.2),D,.42,.8); p.line([(44,86),(47,72),(45,58)],(.2,1.0,.2),D,.30,.8)
    # mouth: a thin line, corners down
    p.poly([(-22,50.4),(-12,54.5),(-4,56),(0,55),(4,56),(12,54.5),(22,49.6),(10,49.8),(0,50.6),(-10,49.8)],'#99695B',.80,.5,False); p.poly([(-20,49.2),(0,50),(20,49.2),(12,43.4),(0,42),(-12,43.4)],'#AE7D6C',.75,.7,False)
    p.line([(-24.5,50.6),(-14,49.8),(-5,50.8),(0,50.2),(5,50.8),(14,49.8),(24.5,50.6)],(.5,1.2,1.4,1.1,1.4,1.2,.5),'#38211A',.95,.22,False); p.line([(-9,41),(0,39.6),(9,41)],(.2,1.4,.2),D,.5,.5,False)
    for a in (-13,-8.5,-3.6,2.6,7.4,12): p.line([(a,56),(a*1.06,63)],(.2,.8,.2),M,.45,.3,False)
    # eyes: dark upper lid, soft bags, many small lines at the outside
    p.line([(13.6,115.6),(18,120.6),(24,123.8),(30,124.2),(37,121.6),(42.6,116.6),(46,113)],(.5,1.5,1.9,1.9,1.8,1.5,.2),'#241612',.95,.22); p.line([(16,114.6),(23,112.4),(31,112),(38,113.6),(42,116)],(.3,.6,.7,.7,.4),'#3E2820',.70,.22)
    p.line([(14,124),(21,128.8),(30,129.6),(39,126.4),(45.6,120)],(.3,1.1,1.3,1.2,.2),D,.70,.35); p.poly([(16,111),(24,108.6),(33,108.8),(41,112),(38,104),(28,100.6),(19,104)],R,.30,1.2); p.line([(14.6,108),(20,102.4),(28,99.6),(36,101.6),(42,107)],(.2,1.1,1.5,1.2,.2),D,.62,.4)
    p.line([(17,104),(25,96),(34,95)],(.2,.9,.2),D,.35,.5); p.line([(20.6,101),(28,97.8),(36,99.6)],(.2,.8,.2),L,.5,.45)
    for q in ([(46,118),(52,121),(57,125)],[(47,115),(53,115.4),(59,116)],[(46,111),(52,108),(57,104)],[(44,108),(49,103),(53,97)]): p.line(q,(.9,.8,.15),D,.55,.28)
    # forehead: three long lines, two short ones between the brows
    for y,o in ((151,.62),(161,.60),(171,.45)):
        p.line([(-36,y-3),(-22,y+1.2),(-8,y-.8),(2,y+.4),(12,y+1.4),(26,y+1),(38,y-3.4)],(.2,1.1,1.3,1.0,1.3,1.1,.2),M,o,.35,False); p.line([(-34,y-4.8),(-22,y-.8),(-8,y-2.8),(2,y-1.6),(12,y-.6),(26,y-1),(36,y-5.2)],(.2,.8,.9,.7,.9,.8,.2),L,o*.6,.4,False)
    p.line([(-5,128),(-6.4,136),(-5.4,143)],(.3,1.4,.2),D,.6,.35,False); p.line([(5.6,127),(7,134),(6.4,140)],(.3,1.3,.2),D,.55,.35,False); p.line([(-9,123.4),(0,121.4),(9,123.4)],(.2,1.0,.2),D,.5,.4,False)
    # brows: white, bushy, a dark edge below
    p.line([(11,131),(20,134.6),(32,135.4),(43,131.4),(49,125)],(1.2,2.4,2.6,2.0,.5),'#5C4A42',.75,.6); rng=np.random.default_rng(5)
    for i in range(46):
        t=i/45; x=10+38*t; y=132.2+4.2*np.sin(np.pi*min(1,t*1.15)**.9)-5.5*max(0,t-.62)/.38; a=np.radians(62-86*t+rng.normal()*9); l=5.2+2.4*rng.random(); y+=rng.normal()*.8-1.2; p.line([(x,y),(x+np.cos(a)*l*.6,y+np.sin(a)*l*.6),(x+np.cos(a-.35)*l,y+np.sin(a-.35)*l)],(.95,.8,.15),('#D9DBDB','#B8BCBF','#8F9497')[rng.integers(3)],.88,.14)
    # some brown spots of old age, and a grey shadow of a close shave
    for x,y,r in ((41,170,2.6),(-34,176,2.0),(47,150,1.8),(-48,96,2.2),(52,88,1.6),(-22,186,1.7)): p.poly([(x+r*np.cos(a)*1.2,y+r*np.sin(a)) for a in np.linspace(0,6.28,8,endpoint=False)],'#9A6B52',.42,.7,False)
    p.poly([(-34,58),(-20,66),(0,66),(20,66),(34,58),(46,64),(50,40),(34,16),(0,8),(-34,16),(-50,40),(-46,64)],'#8E8C8C',.16,3,False)
    im=np.concatenate([p.c,p.a[...,None]],2); im=im.reshape(p.h//2,2,p.w//2,2,4).mean((1,3)); return Image.fromarray((im*255+.5).astype('uint8'),'RGBA')
def skin(co,V,N,F,plain):
    """soft colour per corner: darker in hollows, redder on nose and ears, dark under the chin"""
    from scipy.sparse import coo_matrix,diags
    E=np.concatenate([F[:,[0,1]],F[:,[1,2]],F[:,[2,0]]]); n=len(V); A=coo_matrix((np.ones(2*len(E)),(np.r_[E[:,0],E[:,1]],np.r_[E[:,1],E[:,0]])),(n,n)).tocsr(); A.data[:]=1; A=diags(1/np.maximum(np.asarray(A.sum(1)).ravel(),1))@A
    cav=np.zeros(n)
    for it,wt in ((3,1.),(12,1.),(40,.6)):
        a=V.copy()
        for _ in range(it): a=A@a
        k=((a-V)*N).sum(1); cav+=wt*np.clip(k/(.0011*np.sqrt(it/3)),-1,1.6)
    for _ in range(3): cav=A@cav
    x,y,z=co.T; ax=np.abs(x); base=np.array([.73,.565,.465]); c=np.repeat(base[None],n,0); c*=(1-.26*np.clip(cav,0,2)+.10*np.clip(-cav,0,2))[:,None]
    ear=(sm(.0725,.076,ax)*sm(1.462,1.472,y)*sm(1.536,1.526,y))[:,None]; c=c*(1-.55*ear)+c*np.array([1.07,.86,.80])*.55*ear
    nk=sm(1.415,1.395,y)[:,None]; c=c*(1-nk*.18); return np.clip(c,0,1)
def tube(L,r,n=8,closed=False):
    L=np.array(L,float); m=len(L); T=np.roll(L,-1,0)-np.roll(L,1,0) if closed else np.gradient(L,axis=0); T/=np.linalg.norm(T,axis=1,keepdims=True); up=np.array([0,1,.02]) if closed is False else np.array([0,0,1.]); V=[];F=[]
    for p,t in zip(L,T):
        a=np.cross(t,up); a/=max(np.linalg.norm(a),1e-9); b=np.cross(a,t)
        for k in range(n): q=2*np.pi*k/n; V.append(p+r*(np.cos(q)*a+np.sin(q)*b))
    for i in range(m if closed else m-1):
        for k in range(n): a=i*n+k; b=i*n+(k+1)%n; c=((i+1)%m)*n+(k+1)%n; d=((i+1)%m)*n+k; F+= [(a,b,c),(a,c,d)]
    if not closed: V+=[L[0],L[-1]]; q=len(V); F+=[(q-2,(k+1)%n,k) for k in range(n)]+[(q-1,(m-1)*n+k,(m-1)*n+(k+1)%n) for k in range(n)]
    return np.array(V),np.array(F)
def glasses():
    """black frame, round below and straighter above, like in the picture"""
    P=[]; zf=lambda x:.1525-2.6*x*x
    for s in (-1,1):
        cx,cy=.0325,1.5135; L=[]
        for a in np.linspace(0,2*np.pi,30,endpoint=False): x=cx+.0232*np.sign(np.cos(a))*abs(np.cos(a))**.86; y=cy+(.0165 if np.sin(a)>0 else .0205)*np.sign(np.sin(a))*abs(np.sin(a))**.88; L.append((s*x,y,zf(x)))
        P.append(tube(L,.0013,8,True)); P.append(tube([(s*.0556,1.5205,zf(.0556)),(s*.0640,1.5210,.136),(s*.0735,1.5200,.110),(s*.0765,1.5185,.070),(s*.0775,1.5170,.036),(s*.0770,1.5080,.018),(s*.0765,1.498,.006)],.0012))
    P.append(tube([(-.0100,1.5160,zf(.01)),(-.0045,1.5195,.1560),(.0045,1.5195,.1560),(.0100,1.5160,zf(.01))],.0013)); V=[];F=[];n=0
    for v,f in P: V.append(v); F.append(f+n); n+=len(v)
    return np.concatenate(V),np.concatenate(F)
def ball(s,n=28):
    """an eye: a ball with its own small picture seen from the front"""
    c=np.array([s*.0288,1.5190,.1249]); r=.0157; th=np.linspace(0,np.pi,n//2+1); ph=np.linspace(0,2*np.pi,n+1); V=np.array([[np.sin(t)*np.cos(p),np.sin(t)*np.sin(p),np.cos(t)] for t in th for p in ph]); F=[]
    for i in range(n//2):
        for k in range(n): a=i*(n+1)+k; F+=[(a,a+n+1,a+1),(a+1,a+n+1,a+n+2)]
    return c,r,V,np.array(F)
def eye_picture(n=256):
    y,x=np.mgrid[1:-1:n*1j,-1:1:n*1j]; r=np.hypot(x,y); a=np.arctan2(y,x); c=np.ones((n,n,3))*[.74,.72,.70]; c*=(1-.25*sm(.35,1,r))[...,None]; red=np.clip(sm(.45,.9,np.abs(x)),0,1)[...,None]*.25; c=c*(1-red)+np.array([.70,.48,.43])*red
    ir=sm(.43,.40,r)[...,None]; f=(.5+.5*np.sin(a*29+2*np.sin(a*5)))[...,None]; I=np.array([.27,.31,.33])*(.8+.5*f)*(1-.55*sm(.30,.42,r))[...,None]; c=c*(1-ir)+I*ir; c=c*(1-sm(.175,.155,r)[...,None])+.02*sm(.175,.155,r)[...,None]
    c*=(1-.55*sm(.10,.62,y))[...,None]; g=np.exp(-(((x+.13)/.055)**2+((y-.16)/.055)**2))[...,None]; c=c*(1-g)+.95*g; return Image.fromarray((np.clip(c,0,1)*255).astype('uint8'))
if __name__=='__main__':
    i,inv=weld(V0,F); co=V0[i]; f=inv[F]; f=f[(f[:,0]!=f[:,1])&(f[:,1]!=f[:,2])&(f[:,0]!=f[:,2])]; v=bend(co); n=normals(v,f); col=skin(co,v,n,f,co); hv,hf=hair(v,n); hn=normals(hv,hf); hc=hair_colour(hv,hn)
    im=paint(); im.save('varga_face.png'); eye_picture().save('varga_eye.png'); hair_picture().save('varga_hair.png'); hq,hz=strand(hv); huv=np.c_[hq/32,hz*4]; gv,gf_=glasses(); np.savez('varga_head.npz',co=co,v=v,f=f,n=n,c=col,hv=hv,hf=hf,hn=hn,hc=hc,huv=huv,gv=gv,gf=gf_); print(len(v),len(f),'hair',len(hv),len(hf))
