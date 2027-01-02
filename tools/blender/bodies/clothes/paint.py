"""colours on the points, and four small pictures for the stuff: knit, ribs, cotton, wool. Calm: 8 to 12 percent, no more"""
import numpy as np; from PIL import Image; from scipy.ndimage import gaussian_filter
TILE=dict(knit=.024,rib=.020,cotton=.012,wool=.016,suit=.016,tie=.046)
def normal(h,up,size): gy,gx=np.gradient(np.pad(h,4,'wrap')); k=up*h.shape[0]/size; n=np.stack([-gx*k,gy*k,np.ones_like(gx)],-1)[4:-4,4:-4]; return n/np.linalg.norm(n,axis=-1,keepdims=True)
def tie(n=256,out='/tmp/cltex/'):
    """brown silk with small tan dots, every second row moved by half"""
    import os; os.makedirs(out,exist_ok=True); y,x=(np.mgrid[:n,:n]+.5)/n; c=np.ones((n,n,3))*rgb('#51301F'); c*=(1+.05*np.sin(2*np.pi*(x+y)*24))[...,None]
    for cx,cy,col in ((.25,.25,'#C9924F'),(.75,.75,'#C9924F'),(.75,.25,'#8A5A38'),(.25,.75,'#8A5A38')):
        r=np.hypot(x-cx,y-cy)*46; R=2.5 if col=='#C9924F' else 1.3; c=mix(c,rgb(col),sm(R+.35,R-.35,r))
    Image.fromarray((c.clip(0,1)*255+.5).astype(np.uint8)).save(out+'tie.png'); N=normal(.5+.5*np.sin(2*np.pi*(x+y)*24),.00005,TILE['tie']); Image.fromarray(((N*.5+.5)*255+.5).astype(np.uint8)).save(out+'tie_n.png')
def stuff(kind,n=256,out='/tmp/cltex/'):
    if kind=='tie': return tie(n,out)
    import os; os.makedirs(out,exist_ok=True); y,x=(np.mgrid[:n,:n]+.5)/n; rs=np.random.RandomState(4); noise=gaussian_filter(rs.randn(n,n),(1.2,1.2),mode='wrap'); noise/=noise.std()
    if kind=='knit': c=(x*5)%1*2-1; r=(y*6+.55*np.abs(c))%1; h=np.sqrt(np.maximum(0,1-c*c))*(.80+.20*np.sin(np.pi*r)**.8); a=.915+.085*np.clip(h*1.2,0,1); up=.0005
    elif kind=='rib': c=(x*4)%1; h=np.clip(np.sin(np.pi*c)*1.5,0,1)**.8; a=.82+.18*h; up=.0010
    elif kind=='cotton': h=.5+.25*np.sin(2*np.pi*x*24)*np.sin(2*np.pi*y*24); a=.985+.015*h; up=.00006
    else: h=.5+.5*np.sin(2*np.pi*(x+y)*10); a=.955+.045*h; up=.00012
    a=np.clip(a+noise*(.012 if kind!='cotton' else .004),0,1); N=normal(gaussian_filter(h,.8,mode='wrap'),up,TILE[kind]); Image.fromarray((np.repeat(a[...,None],3,2)*255+.5).astype(np.uint8)).save(out+kind+'.png'); Image.fromarray(((N*.5+.5)*255+.5).astype(np.uint8)).save(out+kind+'_n.png'); return out+kind+'.png',out+kind+'_n.png'
sm=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((np.asarray(x,float)-a)/(b-a),0,1))
rgb=lambda h:np.array([int(h[i:i+2],16) for i in (1,3,5)],float)/255
mix=lambda a,b,t:np.asarray(a)*(1-np.asarray(t)[...,None])+np.asarray(b)*np.asarray(t)[...,None]
def tone(mid,light,dark,V,N,s,seam=0.):
    """three tones, as in our drawn people: light where the cloth looks up, dark in the folds"""
    up=N[:,2]*.75+.25; c=mix(np.tile(rgb(mid),(len(V),1)),rgb(light),sm(.25,.9,up)*sm(.55,.85,s)*.60); c=mix(c,rgb(dark),sm(.72,.34,s)*.80); c=mix(c,rgb(dark),sm(.1,-.8,N[:,2])*.30); return mix(c,rgb(dark),np.clip(seam,0,1)*.55)
lin=lambda c:np.where(c<=.04045,c/12.92,((np.maximum(c,1e-6)+.055)/1.055)**2.4)
