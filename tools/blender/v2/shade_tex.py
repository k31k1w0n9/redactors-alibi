"""Glow maps for the red glass shade. u runs along the shade, v runs front lip -> top -> back lip."""
from lib import *
def glow():
    n=512; u,v=np.meshgrid(np.linspace(0,1,n),np.linspace(1,0,n))
    t=np.clip(v/.5,0,1)                       # 0 at the front lip, 1 at the crown
    bulb=np.exp(-((u-.60)/.34)**2)            # the lamp inside sits right of the middle
    e=(.50+.62*bulb)*(1-.50*t**1.5); e=np.where(v>.5,.35+.25*bulb,e)
    e*=1-.35*np.exp(-(u/.05)**2)-.15*np.exp(-((1-u)/.03)**2)
    out=np.stack([e,e*.010+.006*bulb*(1-t),e*.009+.004*bulb*(1-t)],-1); save(out**(1/2.2)*.98,'shade_glow_out')
    k=.55+.75*np.exp(-((u-.52)/.30)**2)*(1-.25*t); inn=np.stack([k,k*.27,k*.20],-1); save(np.clip(inn,0,1)**(1/2.2),'shade_glow_in')
    return f'{TEX}/shade_glow_out.png',f'{TEX}/shade_glow_in.png'
