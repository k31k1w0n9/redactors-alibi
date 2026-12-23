"""target 2 solved: camera looks down at the desk. x right, y up, z towards the viewer. desk top is y=0 here, unit = one paper width / 0.297"""
import numpy as np
C=np.array([672,378.]); VY=-1237.2; CX=668.
def cam(f):
    p=np.arctan((378-VY)/f); F=np.array([0,-np.sin(p),-np.cos(p)]); R=np.array([1.,0,0]); U=np.cross(R,F); return p,F,R,U
def ray(f,q): p,F,R,U=cam(f); return R*(q[0]-CX)/f-U*(q[1]-378)/f+F
def on(f,h,q,ax=1,v=0.): d=ray(f,q); o=np.array([0,h,0.]); return o+d*((v-o[ax])/d[ax])
def proj(f,h,P): p,F,R,U=cam(f); d=np.asarray(P,float)-np.array([0,h,0]); z=d@F; return np.array([CX+f*(d@R)/z,378-f*(d@U)/z])
if __name__=='__main__':
    np.set_printoptions(precision=3,suppress=True)
    for f in (1000,1200,1400,1600,1800):
        a,b,c,d=[on(f,1.,q) for q in ((500,222),(843,222),(888,646),(457,646))]; w=(np.linalg.norm(b-a)+np.linalg.norm(c-d))/2; l=np.linalg.norm((a+b)/2-(c+d)/2); print(f,'pitch',round(np.degrees(cam(f)[0]),1),'vfov',round(2*np.degrees(np.arctan(378/f)),1),'ratio',round(l/w,3))
