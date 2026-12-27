"""small helpers: tubes, bands and grids"""
from hands import *
def grid(P,close=False,flip=False):
    """P: rows x columns x 3 -> points and triangles"""
    r,c=P.shape[:2]; V=P.reshape(-1,3); F=[]
    for i in range(r-1):
        for j in range(c if close else c-1):
            a,b=i*c+j,i*c+(j+1)%c; q=(a,b,b+c,a+c); F+=[(q[0],q[1],q[2]),(q[0],q[2],q[3])]
    F=np.array(F); return V,(F[:,::-1] if flip else F)
def join(*L):
    V=[];F=[];n=0
    for v,f in L: V.append(v); F.append(np.asarray(f)+n); n+=len(v)
    return np.concatenate(V),np.concatenate(F)
def tube(path,r,n=8,cap=True):
    path=np.asarray(path,float); T=np.gradient(path,axis=0); T/=np.linalg.norm(T,axis=1,keepdims=True)+1e-12; u=norm(np.cross(T[0],(.3,1,.2) if abs(T[0][1])<.9 else (1,0,0))); rows=[]
    r=np.broadcast_to(r,len(path))
    for p,t,k in zip(path,T,r):
        u=norm(u-t*np.dot(u,t)); w=np.cross(t,u); a=np.linspace(0,2*np.pi,n,endpoint=False); rows.append(p+k*(np.cos(a)[:,None]*u+np.sin(a)[:,None]*w))
    if cap: rows=[np.repeat(path[:1],n,0)]+rows+[np.repeat(path[-1:],n,0)]
    return grid(np.array(rows),True,True)
def spline(P,n):
    from scipy.interpolate import CubicSpline
    P=np.asarray(P,float); d=np.r_[0,np.cumsum(np.linalg.norm(np.diff(P,axis=0),axis=1))]; return CubicSpline(d,P)(np.linspace(0,d[-1],n))
ip=lambda x,X,Y:np.interp(x,X,Y)
def smoothip(x,X,Y):
    from scipy.interpolate import PchipInterpolator
    return PchipInterpolator(X,Y)(np.clip(x,X[0],X[-1]))
norm3=lambda n:n/np.maximum(np.linalg.norm(n,axis=-1,keepdims=True),1e-12)
def ribbon(path,normal,wide,thick,thin=False):
    """a flat band along a path. normal: away from the body at every point"""
    P=np.asarray(path,float); T=np.gradient(P,axis=0); T=norm3(T); N=norm3(np.asarray(normal,float)); S=norm3(np.cross(T,N)); w=np.broadcast_to(wide,len(P))[:,None]/2; t=np.broadcast_to(thick,len(P))[:,None]
    if thin: return grid(np.stack([P+S*w*a+N*t*b for a,b in ((-1,0),(0,1),(1,0))],1))
    prof=[(-1,0),(-1,.55),(-.90,1),(-.5,1.02),(0,1.04),(.5,1.02),(.90,1),(1,.55),(1,0)]; return grid(np.stack([P+S*w*a+N*t*b for a,b in prof],1),False,False)

rad=np.radians
