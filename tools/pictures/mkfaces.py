"""The photos of Victor and Novak: cuts the picture from the interview room to a portrait and gives it the look of the other photos."""
import numpy as np, sys
from PIL import Image, ImageOps
S,O=sys.argv[1],sys.argv[2]; rng=np.random.default_rng(4)
def grade(im,sat,gain,vig):
    a=np.asarray(im.convert('RGB'),float)/255; g=a.mean(2,keepdims=True); a=(g+(a-g)*sat)*gain; h,w=a.shape[:2]; y,x=np.mgrid[-1:1:h*1j,-1:1:w*1j]; v=1-vig*np.clip((x*x+y*y)-.35,0,None)[...,None]*.7
    a=np.clip(a*v,0,1)**.92; a+=rng.normal(0,.012,a.shape[:2])[...,None]; return Image.fromarray((np.clip(a,0,1)*255).astype('uint8'))
# who: left edge, top edge, height (all as a part of the picture), mirrored, light
for who,(x,y,k,flip,gain) in {'victor':(.235,.185,.815,True,1.10),'novak':(.225,.17,.83,False,1.16)}.items():
    im=Image.open(f'{S}/face_raw_{who}.png'); w,h=im.size; im=im.crop((int(w*x),int(h*y),int(w*x)+int(h*k*.78),int(h*y)+int(h*k))).resize((312,400),Image.LANCZOS)
    grade(ImageOps.mirror(im) if flip else im,.85,gain,.3).save(f'{O}/face_{who}.png')
