"""The damp mark of a shoe with a narrow heel, with white stone dust in it (clue P-05). Toe = up. One picture for both feet, the game turns one over.
Run: python3 tools/pictures/shoe_marks.py assets/environment/textures/shoe_mark.png"""
import sys, numpy as np
from PIL import Image, ImageDraw, ImageFilter
W,H=320,800; k=3; rng=np.random.default_rng(12)                                  # 400 dots = 13 cm: the whole mark is 26 cm long
def smooth(pts,n=24):
    p=np.array(pts,float); out=[]
    for i in range(len(p)):
        a,b,c,d=p[i-1],p[i],p[(i+1)%len(p)],p[(i+2)%len(p)]
        for t in np.linspace(0,1,n,endpoint=False): out.append(.5*((2*b)+(-a+c)*t+(2*a-5*b+4*c-d)*t*t+(-a+3*b-3*c+d)*t**3))
    return [tuple(q*k) for q in np.array(out)]
im=Image.new('L',(W*k,H*k),0); d=ImageDraw.Draw(im)
d.polygon(smooth([(150,60),(196,110),(232,200),(236,300),(206,400),(178,455),(140,452),(112,390),(84,290),(88,180),(116,98)]),fill=255)      # the front of the sole, a pointed toe
d.rounded_rectangle((134*k,690*k,186*k,742*k),radius=16*k,fill=255)                                                                       # the narrow heel
sole=np.asarray(im.resize((W,H),Image.LANCZOS),float)/255
def noise(c,s): r=np.random.default_rng(s); return np.asarray(Image.fromarray((r.random((H//c+2,W//c+2))*255).astype('uint8')).resize((W,H),Image.BICUBIC),float)/255
soft=np.asarray(Image.fromarray((sole*255).astype('uint8')).filter(ImageFilter.GaussianBlur(7)),float)/255
worn=np.clip(.55+.9*(noise(46,1)-.35),.35,1); damp=np.clip(soft*1.25,0,1)*worn*.74                                                        # wet wool is darker
edge=np.clip(soft*4*(1-soft),0,1); dust=np.zeros((H,W)); y,x=np.mgrid[0:H,0:W]
dens=(.35*edge+.55*sole*(noise(60,3)>.52)+1.3*sole*(y>680)+.10*soft)*np.clip(noise(30,5)*1.5,0,1.2)
layer=Image.new('L',(W*k,H*k),0); dd=ImageDraw.Draw(layer); n=0
while n<2600:
    px,py=rng.uniform(0,W),rng.uniform(0,H)
    if rng.random()<dens[int(py),int(px)]: r=rng.choice([.7,1.1,1.7,2.6],p=[.42,.35,.18,.05]); dd.ellipse(((px-r)*k,(py-r)*k,(px+r)*k,(py+r)*k),fill=int(rng.uniform(150,255))); n+=1
dust=np.asarray(layer.resize((W,H),Image.LANCZOS),float)/255; film=np.clip(sole*(y>680)*.42+edge*.16*noise(24,8),0,1)                      # a thin film of dust under the heel
white=np.clip(dust+film,0,1); a=1-(1-damp)*(1-white); c=np.array([26,9,12])[None,None]*(1-(white/np.maximum(a,1e-3))[...,None])+np.array([214,213,205])[None,None]*(white/np.maximum(a,1e-3))[...,None]
Image.fromarray(np.dstack([np.clip(c,0,255),a*255]).astype('uint8'),'RGBA').save(sys.argv[1]); print(sys.argv[1])
