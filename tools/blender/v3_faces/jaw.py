"""the edge of the jaw: finds it on any head, cuts it a little clearer, and gives the distance to it for the paint"""
from facepaint import *
from scipy.ndimage import gaussian_filter1d as g1
AX=np.array([0.,.0]); DEGS=np.arange(-118,119,2.)
def ang2(V): return np.degrees(np.arctan2(V[:,0],-(V[:,2]-.012)))      # 0 = chin, + = his right
PRIOR=lambda a:np.interp(np.abs(a),[0,15,35,55,72,88,100,118],[-73,-72,-66,-57,-47,-28,-10,2])
def find(V,F,show=False):
    T=BVHTree.FromPolygons(V.tolist(),F.tolist()); Y=np.arange(-100,16,1.); E=[]
    for a in DEGS:
        d=np.array([np.sin(np.radians(a)),0,-np.cos(np.radians(a))]); r=[]
        for y in Y: h=T.ray_cast(Vector((d[0]*.3,y/1e3,.012+d[2]*.3)),Vector(-d),.3)[0]; r.append(np.nan if h is None else np.hypot(h[0],h[2]-.012)*1e3)
        r=g1(np.nan_to_num(np.array(r),nan=np.nanmean(r)),1.); drop=np.interp(Y+1.5,Y,r)-np.interp(Y-6.5,Y,r); p=PRIOR(a); E.append(Y[np.argmax(drop*np.exp(-((Y-p)/11)**2)+.02*(Y==round(p)))])
    E=np.array(E); E=(E+E[::-1])/2; k=np.median(np.stack([np.roll(E,i) for i in (-2,-1,0,1,2)]),0); k[:3]=E[:3]; k[-3:]=E[-3:]; E=g1(k,2.2,mode='nearest'); 
    if show: print('jaw edge',dict(zip(DEGS[59:].astype(int).tolist()[::6],E[59:].round(0).tolist()[::6])))
    return E
def below(P,E): return P[:,1]*1e3-np.interp(ang2(P),DEGS,E)
def cut(V,F,E,ear,deep=3.6,edge=.7,length=30.):
    """the skin under the edge goes in, the edge itself comes out a hair"""
    dy=below(V,E); a=np.abs(ang2(V)); w=sm(118,102,a)*(1-sm(.60,.88,ear)*sm(-.016,-.004,V[:,1]))*sm(.06,.03,V[:,2]); d=np.stack([V[:,0],0*V[:,0],V[:,2]-.012],1); d=nz(d); k=-deep*sm(1.,-7.,dy)*sm(-length-14,-length+4,dy)+edge*np.exp(-((dy-2.5)/3.2)**2); return V+d*(k*w)[:,None]/1e3
