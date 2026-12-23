"""poses the CC0 hands so that their joints land on the traced joints of the picture"""
from pv import *; from mh import *; import t3,math; from fit_face import V0; from scipy.optimize import least_squares; from scipy.spatial.transform import Rotation as Ro
V0=V0+.7*(tgt('hands/l-hand-fingers-diameter-incr')+tgt('hands/r-hand-fingers-diameter-incr')); B,NAMES,W=rig(V0); _,F,G,T,FT=base(); FIN=('index','middle','ring','pinky'); SC=1.02
Z=1.008; # desk top in model space
MARK=dict(
 r=dict(wrist=((452,580),1.052),index=[(488,571),(499,577),(512,586),(526.5,599.5)],middle=[(486,577.5),(495,584),(505,594),(516.2,601.6)],ring=[(476.5,588.5),(486.7,595),(496.7,601.3),(506.7,606.2)],pinky=[(470,597),(477,602),(483,605),(491.5,607.6)],thumb=[None,(503,570.5),(514,577),(526,584.5)],tip=dict(index=1.026,middle=1.020,ring=1.015,pinky=1.014,thumb=1.040),fd=(.80,-.45,-.10),back=(-.25,-.65,.75)),
 l=dict(wrist=((613,549),1.074),index=[(632.4,552),(639.8,561),(640.8,570),(638.7,579.7)],middle=[(638,550.5),(645.2,557.5),(648,567.5),(646.8,577.5)],ring=[(643,552.5),(650,561.5),(652.4,570),(651.3,579.3)],pinky=[(646,556),(652,564),(653.5,571),(652.5,578.5)],thumb=[None,(610,558),(614.5,566),(618.6,575.8)],tip=dict(index=1.037,middle=1.033,ring=1.024,pinky=1.020,thumb=1.040),fd=(.25,-.90,-.35),back=(.15,-.55,.85)))
def rv(a): return Ro.from_rotvec(a).as_matrix()
def frame(s):
    H=B['hand_'+s]['h']; m=B['middle_01_'+s]['h']-H; ix=B['index_01_'+s]['h']-B['pinky_01_'+s]['h']; X=m/np.linalg.norm(m); Zz=np.cross(ix,m)*(1 if s=='l' else -1); Zz/=np.linalg.norm(Zz); return H,np.stack([X,np.cross(Zz,X),Zz],1)
def fk(s,p):
    """joint positions and bone matrices. p: wrist 3, turn 3, then per finger 4, thumb 5"""
    H,M0=frame(s); R=rv(p[3:6])@MARK[s]['R0']; D={}; A=R@M0.T*SC; wr=p[:3]; to=lambda q,A,o,c:(q-c)@A.T+o
    D['hand_'+s]=(A,wr,H); J={}
    for k,f in enumerate(FIN+('thumb',)):
        q=p[6+4*k:10+4*k] if f!='thumb' else p[22:27]; Ap,op,cp=A,wr,H; js=[]
        for i in range(3):
            b=f'{f}_0{i+1}_{s}'; o=to(B[b]['h'],Ap,op,cp); js.append(o)
            if f=='thumb': L=rv(M0@q[:3]) if i==0 else rv(M0@np.array([0,1,0.])*q[2+i])
            else: L=rv(M0@np.array([0,0,1.])*q[3])@rv(M0@np.array([0,1,0.])*q[0]) if i==0 else rv(M0@np.array([0,1,0.])*q[i])
            Ap=Ap@L; op,cp=o,B[b]['h']; D[b]=(Ap,op,cp)
        js.append(to(B[f'{f}_03_{s}']['t'],Ap,op,cp)); J[f]=np.array(js)
    return J,D
def solve(s):
    K=MARK[s]; x=np.array(K['fd'],float); x/=np.linalg.norm(x); z=np.array(K['back'],float); z-=x*(z@x); z/=np.linalg.norm(z); K['R0']=np.stack([x,np.cross(z,x),z],1); w0=t3.on_z(np.array([K['wrist'][0]],float),K['wrist'][1])[0]
    rest=np.radians([18,28,16,0]*4+[0,0,0,10,18]); sg=np.radians([22,20,14,5]*4+[22,22,22,16,16])
    def res(p):
        J,_=fk(s,p); r=[(t3.proj(p[None,:3])[0]-K['wrist'][0])*.9,(p[2]-K['wrist'][1])/.008,p[3:6]/math.radians(45)]
        for f in FIN+('thumb',):
            u=t3.proj(J[f]); r+=[(u[i]-K[f][i])*(1.3 if i==3 else (.35 if i==0 else 1.0)) for i in range(4) if K[f][i] is not None]; r.append((J[f][3,2]-K['tip'][f])/.0025); r.append(np.minimum(J[f][1:3,2]-(K['tip'][f]+.004),0)/.002)
        r.append((p[6:]-rest)/sg*.9); r.append(np.minimum(np.r_[p[[6,7,8,10,11,12,14,15,16,18,19,20]]],0)*20); return np.concatenate([np.atleast_1d(q).ravel() for q in r])
    q=least_squares(res,np.r_[w0,0,0,0,rest],max_nfev=80); J,D=fk(s,q.x); print(s,'cost',round(q.cost,1),'wrist',q.x[:3].round(3),'turn',np.degrees(q.x[3:6]).round(0)); 
    for f in FIN+('thumb',): print('  ',f,'px off',[round(float(np.hypot(*(t3.proj(J[f][i:i+1])[0]-K[f][i]))),1) for i in range(4) if K[f][i] is not None],'bend',np.degrees(q.x[6+4*(FIN+('thumb',)).index(f):][:3]).round(0),'tip z',J[f][3,2].round(3))
    return q.x,D
def hand_mesh(s,D,p,fore=None):
    """skinned hand with a piece of the arm"""
    H,M0=frame(s); A=rv(p[3:6])@MARK[s]['R0']@M0.T*SC; col=[i for i,n in enumerate(NAMES) if n in D]; low=NAMES.index('lowerarm_'+s); w=W[:13380].copy(); own=w[:,col].sum(1)+w[:,low]; near=(own>.6)&(np.linalg.norm(V0[:13380]-H,axis=1)<.24); dist=(V0[:13380]-H)@(B['lowerarm_'+s]['h']-H)/np.linalg.norm(B['lowerarm_'+s]['h']-H); near&=dist<.085
    X=np.zeros((13380,3)); tw=np.zeros(13380)
    for i in col: a,o,c=D[NAMES[i]]; X+=w[:,i:i+1]*((V0[:13380]-c)@a.T+o); tw+=w[:,i]
    # the arm follows the forearm direction
    if fore is not None:
        u0=(B['lowerarm_'+s]['h']-H); u0/=np.linalg.norm(u0); u1=A@u0; u1/=np.linalg.norm(u1); v=np.cross(u1,fore); sn=np.linalg.norm(v); R=rv(v/sn*math.atan2(sn,u1@fore)) if sn>1e-6 else np.eye(3)
    else: R=np.eye(3)
    X+=w[:,low:low+1]*((V0[:13380]-H)@(R@A).T+p[:3]); tw+=w[:,low]; X/=np.maximum(tw,1e-9)[:,None]
    fs=[f for f,g in zip(F,G) if g=='body' and all(near[i] for i in f)]; used=np.unique(np.concatenate(fs)); ix=-np.ones(13380,int); ix[used]=np.arange(len(used)); return X[used],[[ix[i] for i in f] for f in fs]
ELBOW=dict(r=np.array([-.268,-.085,1.090]),l=np.array([.212,-.095,1.115]))
def build():
    O=[]
    for s in 'rl':
        p,D=solve(s); fo=ELBOW[s]-p[:3]; X,fs=hand_mesh(s,D,p,fo/np.linalg.norm(fo)); o=mesh('MarshHand_'+s,X,fs); md=o.modifiers.new('s','SUBSURF'); md.levels=1; bpy.context.view_layer.objects.active=o; bpy.ops.object.modifier_apply(modifier='s'); o['wrist']=p[:3].tolist(); o['fore']=(fo/np.linalg.norm(fo)).tolist(); O.append(o)
    return O
if __name__=='__main__':
    bpy.ops.wm.read_factory_settings(use_empty=True); from lib import mat,box; O=build(); sk=mat('s',color='#C9A48C',rough=.7); [o.data.materials.append(sk) for o in O]; box('desk',(3,.67,.06),(-.75,-.448,.978),mat('desk',color='#3A4650',rough=.7),0)
    fo=mat('f',color='#CFCBBB',rough=.85); c=[t3.on_z(np.array([q],float),1.028)[0] for q in ((580,616),(691,597),(585,562),(493,576))]; mesh('fold',[tuple(q) for q in c]+[(q[0],q[1],1.009) for q in c],[(0,1,2,3),(0,4,5,1),(1,5,6,2),(2,6,7,3),(3,7,4,0)],fo,smooth=False); print(np.array(c).round(3))
    look((432,528,662,632),5,'/tmp/mm/hd.png',samples=8,h=430)
    a=Image.open('/tmp/mm/hd.png'); w,h=a.size; b=Image.new('RGB',((w-6)//2,2*h)); b.paste(a.crop((0,0,(w-6)//2,h)),(0,0)); b.paste(a.crop(((w-6)//2+6,0,w,h)),(0,h)); b.save('/tmp/mm/hd.png')
