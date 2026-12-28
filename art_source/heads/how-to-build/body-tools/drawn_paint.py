"""The painted face: polygons in millimetres on the front view of the plain head (u = to the right for the one who looks at him, y = up). The left side of the picture lies in shade, as on Reyes, Victor and Sterling."""
import numpy as np; from PIL import Image,ImageDraw,ImageFilter
U0,U1,Y0,Y1,K=-95,95,-125,150,8; W,H=(U1-U0)*K,(Y1-Y0)*K
rgb=lambda h:np.array([int(h[i:i+2],16) for i in (1,3,5)],float)
px=lambda P:[((x-U0)*K,(Y1-y)*K) for x,y in P]
flip=lambda P:[(-x,y) for x,y in P]
def curve(P,n=14,closed=False):
    P=np.array(P,float); E=np.vstack([P[-1],P,P[0],P[1]]) if closed else np.vstack([2*P[0]-P[1],P,2*P[-1]-P[-2]]); Q=[]
    for i in range(1,len(E)-2):
        a,b,c,d=E[i-1:i+3]
        for t in np.linspace(0,1,n,endpoint=False): Q.append(.5*((2*b)+(-a+c)*t+(2*a-5*b+4*c-d)*t*t+(-a+3*b-3*c+d)*t**3))
    return Q if closed else Q+[P[-1]]
def blurred(im,b): return np.asarray(im.filter(ImageFilter.GaussianBlur(b*K)),float)/255
def m(P,b=.5,round_=False):
    im=Image.new('L',(W,H),0); ImageDraw.Draw(im).polygon(px(curve(P,closed=True) if round_ else P),fill=255); return blurred(im,b)
def st(P,w,b=.25):
    """a stroke of the brush: w = how wide in mm, from the start to the end"""
    im=Image.new('L',(W,H),0); d=ImageDraw.Draw(im); q=curve(P,60); ws=np.interp(np.linspace(0,1,len(q)),np.linspace(0,1,len(w)),w)
    for (x,y),r in zip(px(q),ws): r=r*K/2; d.ellipse((x-r,y-r,x+r,y+r),fill=255)
    return blurred(im,b)
class C:
    def __init__(s,base): s.a=np.ones((H,W,3))*rgb(base)
    def p(s,col,k,o=1.): k=np.clip(k*o,0,1)[...,None]; s.a=s.a*(1-k)+rgb(col)*k
    def both(s,col,f,P,*a,o=1.): s.p(col,np.maximum(f(P,*a),f(flip(P),*a)),o)
INK='#120A06'
SIDE=[(-95,150),(-40,150),(-41,112),(-45,84),(-48,62),(-49.5,52),(-55,45),(-54,37),(-47,31),(-45.5,20),(-41,7),(-35.5,-6),(-31,-18),(-28,-31),(-23,-44),(-16,-55),(-8,-64),(0,-70),(4,-76),(4,-125),(-95,-125)]
def planes(c,side=SIDE,hollow=.6,nose=1.):
    """the flat forms that all of our people have: a light forehead and cheek, one dark side with a clear edge, dark eye hollows, a dark side of the nose"""
    p=c.p
    p('#DFB08D',m([(-34,104),(-8,112),(26,108),(40,84),(41,60),(26,55),(4,52),(-20,56),(-38,62)],4),.95); p('#C79876',m([(-46,96),(-36,100),(-37,60),(-46,58)],3),.8)
    p('#DDAD8B',m([(22,26),(44,30),(49,14),(40,-4),(30,-14),(22,4)],3.5),.9); p('#D6A582',m([(-36,24),(-20,24),(-18,6),(-24,-6),(-33,6)],3),.8)
    p('#B27F63',m([(-45,24),(-38,20),(-30,0),(-25,-14),(-23,-30),(-18,-44),(-26,-38),(-34,-14),(-42,8)],2.2),.9)                                     # between light and shade
    p('#A9785C',m([(58,60),(74,70),(76,-10),(56,-46),(40,-60),(46,-34),(54,-8),(60,20)],2.0),.85)                                                   # the far side of the light half
    p('#B8866A',m([(34,-2),(48,8),(52,-10),(44,-34),(34,-46),(30,-30),(34,-16)],1.4),hollow)                                                          # a thin old cheek
    s=m(side,.55); p('#614736',s); p('#4F392B',s*m([(-95,30),(-62,26),(-56,2),(-46,-22),(-36,-44),(-60,-50),(-95,-30)],3.5),.8); p('#725743',s*m([(-44,2),(-34,-14),(-28,-36),(-18,-54),(-26,-54),(-40,-30),(-50,-8)],2.0),.75); p('#6D523F',s*m([(-60,100),(-42,100),(-49,56),(-62,56)],2.5),.6)
    # eye hollows
    p('#8A614A',m([(-47,44),(-36,49),(-20,48),(-11,44),(-11,31),(-20,29),(-34,28.5),(-45,31)],1.2),.95); p('#5B3A2B',m([(-19,46),(-10,45),(-9,38),(-12,31),(-18,34)],1.1),.95)
    p('#A3765B',m([(11,44),(20,48),(36,49),(46,44),(45,33),(34,28.5),(20,29),(12,32)],1.1),.9); p('#7E533F',m([(9,44),(17,46),(18,36),(12,32)],1.0),.85)
    p('#C08C6F',m([(-44,30),(-32,26.5),(-18,28),(-20,22),(-34,20)],1.6),.6); p('#D09D7D',m([(18,28),(32,26.5),(45,30),(36,20),(20,22)],1.6),.6)
    # nose: a light front, a dark side, a dark underside
    p('#E2B491',m([(-4,48),(5,48),(6,20),(9,2),(6,-3),(-2,-2),(-5,6),(-4,24)],1.0),nose); p('#744C39',m([(-10,46),(-3.6,47),(-4.6,24),(-5.4,9),(-6,1),(-9,-2),(-15,-4),(-15,4),(-11,12),(-10,28)],.6)); p('#5F3C2C',m([(-10,46),(-4,46),(-5,34),(-10,33)],1.3),.8)
    p('#B98567',m([(9,2),(14,6),(16,-1),(13,-5),(8,-3)],.9),.8); p('#F0C8A8',m([(0,6),(4,6),(5,0),(1,0)],1.0),.7)
    p('#4E2D20',m([(-15,-3.5),(-9,-3.2),(-3,-6),(0,-7),(4,-6),(9,-3.4),(14,-4),(10,-7.6),(4,-9.2),(-3,-9.4),(-10,-8)],.5)); p('#9C6D54',m([(-7,-10),(6,-10),(5,-19),(-6,-19)],1.8),.5)
def ears(c):
    for s,(a,b,h) in ((-1,('#7A5140','#4B3026','#95694F')),(1,('#C08E70','#7E5442','#DDAF8D'))):
        E=[(66,40),(70,45),(79,45),(85,38),(84,22),(80,4),(75,-6),(67,-4),(64,14)]; E=[(s*x,y) for x,y in E]; c.p(a,m(E,.6)); c.p(b,m([(s*x,y) for x,y in [(70,34),(75,36),(78,28),(77,14),(73,8),(70,16)]],.9),.95); c.p(h,st([(s*70,41),(s*78,41.5),(s*82,32),(s*80,18),(s*76,6)],(.8,1.8,2.0,1.6,.8),.5),.8)
NECK_=[True]
def neck(c,cut=-66):
    if not NECK_[0]: return
    nk=m([(-95,-34),(-56,-34),(-50,-48),(-42,-58),(-30,-66),(-14,-72),(0,-73.5),(14,-72),(30,-66),(42,-58),(50,-48),(56,-34),(95,-34),(95,-125),(-95,-125)],.5); lit=m([(16,-125),(20,-104),(28,-92),(40,-80),(50,-66),(54,-50),(95,-30),(95,-125)],.7); c.p('#543D2E',nk*(1-lit)); c.p('#66493A',nk*(1-lit)*m([(-30,-84),(-6,-90),(6,-125),(-40,-125)],3),.6); c.p('#BE8F72',nk*lit)
def eyes(c,heavy=1.,sad=0.,lash=3.0):
    """a thick dark upper lid, a thin lower one. heavy = how far the upper lid hangs at the outside"""
    d=-1.6*heavy; a=[(-46,34.5+d),(-43,38.2+d*.7),(-37,41.6+d*.2),(-31,42.8),(-24,41.4),(-18.5,37.6),(-15,33.8)]; b=[(15,34),(18.5,38),(24,41.8),(31,43),(37,41.8+d*.2),(43,38.4+d*.7),(46.5,34.8+d)]
    for q,k in ((a,'#6E4736'),(b,'#97694F')): c.p(k,st([(x,y+4.2) for x,y in q],(.4,1.6,2.2,2.0,1.6,.4),.5),.85)
    c.p(INK,st(a,(.7,lash*.9,lash*1.15,lash*1.1,lash,lash*.7,.6),.3)); c.p(INK,st(b,(.6,lash*.7,lash*.95,lash*1.05,lash*1.0,lash*.8,.7),.3))
    c.p('#5C3B2C',st([(-42,31.6),(-37,29.6),(-30,28.8),(-22,30),(-17,32.4)],(.5,1.1,1.1,1.0,.4),.35),.9); c.p('#7A523F',st([(17,32.4),(22,30),(30,28.8),(37,29.6),(42,31.8)],(.4,.9,1.0,1.0,.5),.35),.85)
def mouth(c,smile=1.,thin=1.,y=-33.2):
    """two quiet lips as flat shapes and one clear line. smile lifts the corners"""
    e=y+.6+1.6*smile; t=4.6*thin; b=7.6*thin
    c.p('#A1715C',m([(-22,e),(-12,y-.4),(0,y-.8),(12,y-.4),(22,e),(15,y-b*.75),(6,y-b),(-6,y-b),(-15,y-b*.75)],.45)); c.p('#C08C75',m([(-2,y-2),(13,y-1.8),(9,y-b*.72),(-1,y-b*.78)],.8),.8)
    c.p('#7A4C3D',m([(-23,e),(-13,y+t*.62),(-4,y+t),(0,y+t*.78),(4,y+t),(13,y+t*.62),(23,e),(12,y-.5),(0,y-.9),(-12,y-.5)],.4)); c.p('#2B120C',st([(-24.5,e+.8),(-14,y+.2),(0,y-.5),(14,y+.2),(24.5,e+.8)],(.6,1.4,1.6,1.4,.6),.25),.97)
    c.p('#8D6250',m([(-12,y-b-2.2),(12,y-b-2.2),(8,y-b-6),(-8,y-b-6)],1.0),.75); c.p('#E0B18E',m([(-9,y-b-9),(13,y-b-8),(11,y-b-20),(1,y-b-24),(-8,y-b-18)],1.7),.8)
def lines(c,forehead=(),fold=1.,bag=1.):
    """at most three or four lines: they are what makes him old"""
    for P in forehead: c.p('#9A6D54',st(P,(.3,1.2,1.4,1.1,.3),.35),.8); c.p('#EDC3A2',st([(x,y-1.8) for x,y in P],(.2,.8,.8,.2),.5),.5)
    if fold: c.p('#5F3E2F',st([(-15,-1),(-21,-9),(-26,-19),(-28,-28)],(.6,2.0,1.9,.5),.45),.9*fold); c.p('#8F6049',st([(15,-1),(21,-9),(26,-19),(28,-28)],(.5,1.7,1.6,.4),.45),.9*fold); c.p('#E6B896',st([(18,-9),(23,-18),(25,-26)],(.2,1.2,.2),.6),.0*fold)
    if bag: c.p('#8B5E49',m([(-41,28.5),(-32,25.4),(-22,26),(-16,29.5),(-20,22.4),(-31,20.2),(-39,23)],.7),.70*bag); c.p('#A87659',m([(41,28.5),(32,25.4),(22,26),(16,29.5),(20,22.4),(31,20.2),(39,23)],.7),.70*bag)
def eye_picture(out,iris='#4A3324',dark='#2A1C15',warm='#7A5638',n=512):
    """the eye of Reyes, with another colour: the upper half lies in the shade of the lid"""
    sm=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((np.asarray(x,float)-a)/(b-a),0,1)); y,x_=np.mgrid[0:n,0:n]; x_=(x_+.5)/n*2-1; y=1-(y+.5)/n*2; r=np.hypot(x_,y); s=lambda a,b,v:sm(a,b,v)[...,None]; c=np.ones((n,n,3))*rgb('#C9BDB2'); c=c*(1-s(.05,.42,y)*.75)+rgb('#352A29')*s(.05,.42,y)*.75; c=c*(1-s(.25,.62,np.abs(x_))*.45)+rgb('#5A4643')*s(.25,.62,np.abs(x_))*.45
    R=.43; ir=1-s(R-.02,R+.02,r); a=np.arctan2(y,x_); fib=(.5+.5*np.sin(a*23+3*np.sin(a*7)))[...,None]; I=rgb(dark)*(1-.3*fib)+rgb(iris)*.3*fib; I=I*(1-.5*s(0,.30,y))+rgb(warm)*(.45*sm(-.05,-.26,y)*sm(.33,.2,r))[...,None]; g=s(R-.10,R-.01,r); I=I*(1-g*.75)+rgb('#17100D')*g*.75; c=c*(1-ir)+I*ir; pu=1-s(.155,.185,r); c=c*(1-pu)+rgb('#0B0908')*pu; gl=1-s(.04,.07,np.hypot(x_-.09,y-.13)); c=c*(1-gl)+rgb('#D8E0E4')*gl; Image.fromarray(c.clip(0,255).astype(np.uint8)).save(out)
# ------------------------------------------------------------------ the three men
def long_(c):
    planes(c,hollow=.9); neck(c); mouth(c,1.1,.72); eyes(c,1.9); lines(c,[[(-24,76),(-8,79),(12,78),(30,74)]],1.1,1.45)
    B=[(-50,45.6),(-46,51.4),(-38,55.4),(-28,56.4),(-18,54.4),(-9,50.4),(-9,46.2),(-18,48.8),(-28,50.4),(-38,49.6)]
    for P in (B,flip(B)): c.p('#26211F',m(P,.35))
    c.p('#5B544F',st([(12,51.6),(22,53.8),(34,54),(43,51.4)],(.2,.9,.8,.2),.3),.7)
def round_(c):
    side=[(x if x>-20 or y>40 else x-3,y) for x,y in SIDE]; planes(c,side,hollow=.0,nose=.9); neck(c); mouth(c,1.3,.8); eyes(c,.5); lines(c,[[(-26,72),(-10,75),(10,75),(27,71)]],0.,.6)
    B=[(-49,47),(-47,54),(-38,59),(-28,60),(-17,56.5),(-11,51),(-12,47),(-20,49.5),(-30,51.5),(-40,50.5)]
    for P,k in ((B,'#7E8284'),(flip(B),'#C9CAC6')): c.p(k,m(P,.35))
    for x in (-42,-34,-26,-18): c.p('#55595C',st([(x-3,51.4),(x,54),(x+3.4,57.4)],(.3,.9,.3),.25),.9)
    for x in (18,26,34,42): c.p('#8B8E8E',st([(x+3,51.4),(x,54),(x-3.4,57.4)],(.3,.9,.3),.25),.9)
def square(c):
    side=[(x+(-4 if -50<y<10 and x>-60 else 0),y) for x,y in SIDE]; planes(c,side,hollow=.75); neck(c); mouth(c,1.3,.62); eyes(c,2.2,lash=2.8); lines(c,[[(-26,72),(-9,75),(10,75),(27,71)]],1.1,1.5)
    B=[(-52,48),(-47,53),(-36,55.6),(-24,56),(-9,52.4),(-8.4,47.6),(-18,49.6),(-30,50.6),(-40,49.6)]
    for P in (B,flip(B)): c.p('#3A3735',m(P,.35))
FACES=dict(long=long_,round=round_,square=square)
if __name__=='__main__':
    L=[]
    for n,f in FACES.items(): c=C('#CB9B7B'); f(c); L.append(c.a.clip(0,255).astype(np.uint8)); FC=C('#CB9B7B'); NECK_[0]=False; f(FC); NECK_[0]=True; np.save(f'/root/work/mh/dh/{n}_face.npy',FC.a.clip(0,255).astype(np.uint8)); np.save(f'/root/work/mh/dh/{n}_canvas.npy',L[-1]); ears(c); np.save(f'/root/work/mh/dh/{n}_ears.npy',c.a.clip(0,255).astype(np.uint8))
    eye_picture('/root/work/mh/dh/long_eye.png'); eye_picture('/root/work/mh/dh/round_eye.png','#4F6A4A','#2B3A2A','#7F9A6A'); eye_picture('/root/work/mh/dh/square_eye.png','#6A5A34','#3A3018','#9A8448')
    Image.fromarray(np.concatenate(L,1)).resize((W*3//2,H//2)).save('/tmp/dh_canvas.png')
