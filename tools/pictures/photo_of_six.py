# second step after photo_of_six.gd: a colour print that stood in the light for a while, a little pale, warm in the shadows, soft, with a white edge. Run it in the project folder
import numpy as np; from PIL import Image, ImageFilter
im=Image.open('/tmp/six_raw.png').convert('RGB'); a=np.asarray(im.filter(ImageFilter.GaussianBlur(1.0)),float)/255; H,W=a.shape[:2]; g=a.mean(-1,keepdims=True)
a=g+(a-g)*.80; a=.055+a*.90; a=a*np.array([1.03,1.0,.93]); yy,xx=np.mgrid[0:H,0:W]; r=np.hypot((xx/W-.5)*1.1,(yy/H-.5)); a*=(1-.38*np.clip(r-.28,0,1)**1.3)[...,None]
rng=np.random.default_rng(3); a+=rng.normal(0,.016,(H,W,1)); a=np.clip(a,0,1); b=22; e=np.minimum.reduce([xx,yy,W-1-xx,H-1-yy]); a[e<b]=np.array([.90,.88,.83])*(1-.02*rng.random((H,W,1)))[e<b]
o=Image.fromarray((a*255+.5).astype(np.uint8)).resize((776,548),Image.LANCZOS); o.save('assets/ui/photos/photo_of_six.png'); print(o.size)
