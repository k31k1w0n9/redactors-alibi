import sys
from PIL import Image
import numpy as np
def m(p):
    im=Image.open(p).convert('RGB').convert('L'); W,H=im.size; im=im.crop((0,round(H*.075),W,H)); a=np.asarray(im.resize((960,520)),float)
    gx=np.abs(np.diff(a,axis=1))[:-1,:];gy=np.abs(np.diff(a,axis=0))[:,:-1]; e=np.hypot(gx,gy)
    return dict(edges=round((e>18).mean()*100,1),bright=round((a>170).mean()*100,1),median=int(np.median(a)),dark=round((a<20).mean()*100,1))
for p in sys.argv[1:]: print(p.split('/')[-1],m(p))
