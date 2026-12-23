"""original drawing of a crimson crack in the pane, for target picture 3"""
import numpy as np, sys
from PIL import Image, ImageDraw, ImageFilter
N=1024; S=2; g=np.random.default_rng(12); im=Image.new('L',(N*S,N*S),0); d=ImageDraw.Draw(im)
H=np.array([.880,.165]); SC=.62; H2=np.array([.930,.118])          # hole centre, in pane parts (x from the left, y from the top)
AS=1.02/.78                      # pane is wider than high: work in metres
def P(x,y): return ((H2[0]+(x-H[0])*SC)*N*S,(H2[1]+(y-H[1])*SC*1.12)*N*S)
def line(pts,w0,w1):
    q=[np.array(pts[0],float)]
    for a,b in zip(pts[:-1],pts[1:]):
        a,b=np.array(a,float),np.array(b,float); n=max(2,int(np.linalg.norm(b-a)/.018))
        for i in range(1,n+1): t=i/n; j=g.normal(0,.0016,2)*(1 if i<n else .3); q.append(a+(b-a)*t+j)
    m=len(q)
    for i,(a,b) in enumerate(zip(q[:-1],q[1:])): w=(w0+(w1-w0)*i/m)*.62; d.line([P(*a),P(*b)],fill=255,width=max(1,int(round(w*S))))
hx,hy=H
def e(a,r): return (hx+math.cos(a)*r/AS*1.0,hy+math.sin(a)*r)
import math
R=.052
# long branches, read from the picture as directions and lengths, drawn by hand
line([e(math.radians(195),R),(.74,.115),(.655,.085),(.53,-.05)],3.6,1.8)
line([e(math.radians(160),R),(.785,.225),(.715,.300),(.640,.390),(.520,.465),(.425,.535)],4.6,1.0)
line([e(math.radians(98),R),(.866,.420),(.815,.560),(.770,.690),(.722,.835)],4.4,1.0)
line([(.866,.420),(.885,.520)],1.8,.8); line([e(math.radians(70),R),(.918,.310),(.952,.415)],3.0,1.2)
line([e(math.radians(228),R),(.826,.060),(.770,-.05)],3.0,1.8); line([e(math.radians(262),R),(.868,.055)],2.6,1.2); line([e(math.radians(292),R),(.918,.010)],2.6,1.4); line([e(math.radians(325),R),(.948,.088)],2.6,1.0); line([e(math.radians(35),R),(.955,.255)],2.6,1.0)
line([e(math.radians(125),R),(.838,.275),(.808,.345)],2.4,.8); line([e(math.radians(178),R),(.808,.178)],2.0,.7); line([e(math.radians(210),R),(.834,.108)],2.0,.8); line([e(math.radians(110),R),(.852,.262)],2.0,.8)
line([(.758,.120),(.752,.190),(.765,.248)],2.2,1.6); line([(.800,.075),(.846,.062)],1.6,1.2); line([(.812,.215),(.842,.262),(.868,.270)],2.0,1.4); line([(.872,.330),(.922,.318)],1.6,.9); line([(.905,.12),(.935,.118)],1.2,.7)
A=[math.radians(a) for a in range(0,360,12)]; ring=[e(a,R*(1+g.uniform(-.13,.13))) for a in A]; ring.append(ring[0]); line(ring,3.4,3.4)
hole=Image.new('L',(N*S,N*S),0); ImageDraw.Draw(hole).polygon([P(*q) for q in ring],fill=255)
L=np.asarray(im.filter(ImageFilter.GaussianBlur(1.0)).resize((N,N),Image.LANCZOS),float); G=np.asarray(hole.filter(ImageFilter.GaussianBlur(1.2)).resize((N,N),Image.LANCZOS),float)
y,x=np.mgrid[0:N,0:N]; dist=np.hypot((x/N-H2[0])*AS,(y/N-H2[1]))/.62; out=np.stack([np.clip(L*1.25,0,255),G,np.clip(dist/1.0,0,1)*255],-1).astype(np.uint8)
Image.fromarray(out).save(sys.argv[1]); print('ok',out.shape)
