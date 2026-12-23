"""target 3 camera helpers. bay axes in blender form: x right, y away from viewer, z up. model = bay - OFF"""
import numpy as np
OFF=np.array([-.05,.04,-.148]); CAMB=np.array([-1.09,-2.07,1.32]); f=1142.; _y=np.radians(36.87); _p=np.arctan(43/1142.)
F=np.array([np.sin(_y)*np.cos(_p),np.cos(_y)*np.cos(_p),-np.sin(_p)]); R=np.cross(F,[0,0,1]); R/=np.linalg.norm(R); U=np.cross(R,F)
CAM=CAMB-OFF
def ray(q): q=np.asarray(q,float); d=R*((q[...,0:1]-672)/f)-U*((q[...,1:2]-378)/f)+F; return d/np.linalg.norm(d,axis=-1,keepdims=True)
def crop(q): q=np.asarray(q,float); return q/4+np.array([370,200])     # 1400x1800 close-up of Marsh -> target pixels
def proj(P): d=np.asarray(P,float)-CAM; z=d@F; return np.stack([672+f*(d@R)/z,378-f*(d@U)/z],-1)
def on_z(q,z): d=ray(q); return CAM+d*((z-CAM[2])/d[...,2:3])
def on_y(q,y): d=ray(q); return CAM+d*((y-CAM[1])/d[...,1:2])
if __name__=='__main__':
    np.set_printoptions(precision=3,suppress=True)
    dz=.86+.148
    for n,q,h in (('R wrist',(320,1530),.045),('R knuckle',(470,1530),.045),('R tip',(630,1560),.02),('L wrist',(950,1400),.05),('L knuckle',(1040,1400),.055),('L tip a',(1000,1500),.02),('L tip b',(1110,1520),.02)): print(n,on_z(crop(q),dz+h))
    print('folder',[on_z(crop(q),dz+.012) for q in ((830,1700),(1280,1610),(870,1445),(560,1490))])
    from PIL import Image
    im=np.asarray(Image.open('/mnt/project-files/redactors-alibi/targets/target-3-marsh-interrogation.jpg').convert('RGB')).astype(float)
    def s(q,r=3): x,y=crop(q).astype(int); return '#%02X%02X%02X'%tuple(im[y-r:y+r+1,x-r:x+r+1].reshape(-1,3).mean(0).round().astype(int))
    for n,q in dict(forehead=(440,280),cheekL=(330,440),cheekLit=(420,470),nose=(480,430),chin=(470,570),neck=(370,680),neckLit=(420,760),lip=(460,520),hair=(300,200),hairlit=(480,180),hairdark=(200,400),brow=(390,335),eyewhite=(530,372),iris=(395,372),shirt=(290,680),shirt2=(480,880),coatlit=(560,1000),coat=(400,1150),coatdark=(160,1200),lapel=(330,920),sleeve=(780,1100),hand=(420,1530),handlit=(980,1420),folder=(880,1550),deskl=(1150,1650),door=(650,300),wall=(1000,900)).items(): print(n,s(q),end='  ')
