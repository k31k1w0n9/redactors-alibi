import numpy as np, glob, os, math
from PIL import Image, ImageDraw, ImageFilter
O=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../assets/ui/'); S='/tmp/shots/'; ONLY=[n for n in os.environ.get('ONLY','').split(',') if n]   # ONLY=P-07,P-08 makes only these photos again
rng=np.random.default_rng(4)
def noise(w,h,cells,seed):
    r=np.random.default_rng(seed); return np.asarray(Image.fromarray((r.random((max(2,h//cells),max(2,w//cells)))*255).astype('uint8')).resize((w,h),Image.BICUBIC),float)/255-.5
def grade(im,sat=.82,gain=1.0,vig=.42):
    a=np.asarray(im.convert('RGB'),float)/255; g=a.mean(2,keepdims=True); a=(g+(a-g)*sat)*gain; h,w=a.shape[:2]; y,x=np.mgrid[-1:1:h*1j,-1:1:w*1j]; v=1-vig*np.clip((x*x+y*y)-.35,0,None)[...,None]*.7
    a=np.clip(a*v,0,1); a=a**.92; a+=rng.normal(0,.012,a.shape[:2])[...,None]; return Image.fromarray((np.clip(a,0,1)*255).astype('uint8'))
def crop(im,r):
    w,h=im.size
    if w/h>r: nw=int(h*r); return im.crop(((w-nw)//2,0,(w-nw)//2+nw,h))
    nh=int(w/r); return im.crop((0,(h-nh)//2,w,(h-nh)//2+nh))
G={'P-04':1.15,'P-05':1.15,'P-06':1.0,'P-07':1.1,'P-08':1.5,'S-glass':1.25,'S-door':1.8}
for f in glob.glob(S+'ph_*.png')+glob.glob(S+'pb_*.png'): # the later one wins: the shoe marks are a little model
    n=os.path.basename(f)[3:-4]
    if ONLY and n not in ONLY: continue
    if n in('marsh','reyes'): im=Image.open(f); w,h=im.size; x0=int(w*(.245 if n=='marsh' else .2)); im=im.crop((x0,int(h*.12),x0+int(h*.88*.78),h)).resize((312,400),Image.LANCZOS); n='face_'+n; im=grade(im,.85,1.12,.3)
    else:
        if n=='S-desk': im=crop(Image.open(f),1.5)
        else: im=Image.open(f)
        im=grade(crop(im,4/3).resize((640,480) if n[0]=='S' else (448,336),Image.LANCZOS),.85,G.get(n,1.0)*(1.12 if f.split('/')[-1][:2]=='pb' else 1.0))
    im.save(O+'photos/'+(n if n.startswith('face') else ('scene_'+n[2:] if n[0]=='S' else n))+'.png')
if ONLY and 'T-01' not in ONLY: raise SystemExit
t=Image.open(S+'ph_S-glass.png').convert('RGB'); w,h=t.size; t=t.crop((int(w*.34),int(h*.24),int(w*.34)+int(w*.42),int(h*.24)+int(w*.42*.75))).resize((448,336),Image.LANCZOS); grade(t,.9,1.35).save(O+'photos/T-01.png')
if ONLY: raise SystemExit   # what comes now draws the people we never see, the paper and the board
# people we never see clearly: a shape behind the ribbed glass, like in the office
def shape(name,kind,seed):
    W,H=312*2,400*2; m=Image.new('L',(W,H),0); d=ImageDraw.Draw(m); cx=W//2+{'victor':-14,'novak':16,'someone':0}[kind]
    d.ellipse((cx-105,250,cx+105,520),fill=255); d.rectangle((cx-48,480,cx+48,600),fill=255); d.ellipse((cx-265,565,cx+265,1000),fill=255); d.rectangle((cx-265,760,cx+265,H),fill=255)
    if kind=='victor': d.ellipse((cx-190,268,cx+190,342),fill=255); d.rounded_rectangle((cx-116,150,cx+116,310),46,fill=255)
    if kind=='novak': d.ellipse((cx-124,205,cx+118,345),fill=255); d.ellipse((cx-190,292,cx+30,338),fill=255); d.polygon([(cx-300,640),(cx+300,640),(cx+330,H),(cx-330,H)],fill=255)
    if kind=='someone': d.polygon([(cx-250,700),(cx-60,560),(cx+60,560),(cx+250,700),(cx+240,H),(cx-240,H)],fill=255); d.polygon([(cx-150,560),(cx-60,520),(cx,640),(cx+60,520),(cx+150,560),(cx+40,720),(cx-40,720)],fill=255)
    m=np.asarray(m.filter(ImageFilter.GaussianBlur(13)),float)/255; x=np.arange(W); rib=26; ph=(x%rib)/rib-.5; sx=np.clip(x+ph*34,0,W-1).astype(int); m=m[:,sx]
    y,xx=np.mgrid[0:H,0:W]; lit=.62-.34*(y/H)+.12*np.exp(-((xx-W*.62)**2+(y-H*.28)**2)/(2*190**2))+noise(W,H,120,seed)*.07
    c=np.stack([lit*.40,lit*.58,lit*.74],2); c=c*(1-.84*m[...,None])+m[...,None]*np.array([.022,.034,.052]); e=np.cos(ph*2*math.pi); c*= (0.86+.15*e)[None,:,None]; c+=((np.abs(ph-.18)<.045)*.05)[None,:,None]*(1-m[...,None]*.6)
    grade(Image.fromarray((np.clip(c,0,1)*255).astype('uint8')).resize((312,400),Image.LANCZOS),1,1.12,.3).save(O+'photos/face_%s.png'%name)
shape('victor','victor',1); shape('novak','novak',2); shape('someone','someone',3)
# paper: cool off-white with soft stains and fibres
W,H=768,832; n=sum(noise(W,H,c,c)*a for c,a in((256,.05),(90,.035),(20,.02),(4,.025))); f=np.zeros((H,W)); im=Image.new('L',(W,H),0); d=ImageDraw.Draw(im)
for i in range(420): x,y,a=rng.uniform(0,W),rng.uniform(0,H),rng.uniform(0,6.28); L=rng.uniform(6,26); d.line((x,y,x+math.cos(a)*L,y+math.sin(a)*L),fill=int(rng.uniform(20,70)))
f=np.asarray(im,float)/255; y,x=np.mgrid[0:H,0:W]; edge=np.minimum.reduce([x,y,W-1-x,H-1-y])/60.; dark=np.clip(1-edge,0,1)**2*.09
p=np.array([.845,.875,.905])[None,None]*(1+(n-f*.10-dark)[...,None]); Image.fromarray((np.clip(p,0,1)*255).astype('uint8')).save(O+'paper.png')
# board: dark blue cork
W,H=1840,1000; n=noise(W,H,3,1)*.30+noise(W,H,7,2)*.34+noise(W,H,18,3)*.22+noise(W,H,220,4)*.30; sp=np.clip(noise(W,H,5,9)-.30,0,1)*2.2; pit=np.clip(-noise(W,H,6,11)-.30,0,1)*2.4
y,x=np.mgrid[-1:1:H*1j,-1:1:W*1j]; lamp=np.exp(-((x+.18)**2/1.1+(y+.45)**2/.9))*.75+.42
b=np.array([.105,.165,.235])[None,None]*(1+(n*.9+sp-pit)[...,None])*lamp[...,None]; Image.fromarray((np.clip(b,0,1)*255).astype('uint8')).save(O+'board.png')
