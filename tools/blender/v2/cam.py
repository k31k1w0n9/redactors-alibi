"""Camera solve for target 1 from its vanishing points. World: x right along back wall, y depth, z up, camera at (0,0,h)."""
import numpy as np
W,H=1344,756; C=np.array([W/2,H/2])
def solve(v1=(-1548,355),v2=(1040,330)):
    a=np.array(v1,float)-C; b=np.array(v2,float)-C
    f=np.sqrt(-(a@b))
    X=np.array([-a[0],a[1],f]); X[1]*=1  # image y down
    dx=-np.array([a[0],a[1],f]); dx/=np.linalg.norm(dx)   # +x points away from the left vanishing point
    dy=np.array([b[0],b[1],f]); dy/=np.linalg.norm(dy)
    dx-=dy*(dx@dy); dx/=np.linalg.norm(dx)
    dz=np.cross(dx,dy); dz/=np.linalg.norm(dz)
    if dz[1]>0: dz=-dz
    R=np.stack([dx,dy,dz])      # rows: world axes in camera (x right, y down, z fwd)
    return f,R
def ray(R,f,p): 
    d=np.array([p[0]-C[0],p[1]-C[1],f]); return R@d
def on(R,f,h,p,axis,val):
    d=ray(R,f,p); o=np.array([0,0,h],float); t=(val-o[axis])/d[axis]; return o+t*d
def proj(R,f,h,P):
    d=R.T@(np.asarray(P,float)-np.array([0,0,h])); return C+f*d[:2]/d[2]
if __name__=='__main__':
    f,R=solve(); print('f',f,'vfov',2*np.degrees(np.arctan(378/f)),'hfov',2*np.degrees(np.arctan(672/f)))
    print(R)
    for h in (1.25,1.35,1.45):
        print('h',h)
        for n,p in dict(FL=(107,592),FL_far=(400,505),far_r=(1305,572),near_r=(1090,735)).items(): print('  desk',n,on(R,f,h,p,2,.76).round(2))
        for n,p in dict(blot_l=(470,567),blot_f=(822,607),blot_r=(884,547),blot_b=(577,524),lamp=(1000,565),phone_f=(1172,622),ash=(1070,665),mug=(478,543),cass=(590,625)).items(): print('  ',n,on(R,f,h,p,2,.76).round(2))
