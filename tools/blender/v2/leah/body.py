"""Leah's body: CC0 MakeHuman base mesh, young, round face, a small smile, both arms round a case book. Faces -y, feet at z=0."""
import sys; sys.path[:0]=['/home/user/work/src','/home/user/work/src2','/home/user/leah']
from mh import *; import math
from scipy.spatial.transform import Rotation as Ro
E='expression/units/caucasian/'
FACE=[('head/head-oval',.55),('head/head-round',.12),('head/head-age-incr',.25),('head/head-scale-vert-decr',.35),('head/head-fat-decr',.3),('head/head-scale-depth-decr',.1),('cheek/l-cheek-volume-incr',.15),('cheek/r-cheek-volume-incr',.15),('cheek/l-cheek-bones-incr',.40),('cheek/r-cheek-bones-incr',.40),('eyes/l-eye-scale-incr',.35),('eyes/r-eye-scale-incr',.35),('eyes/l-eye-height2-incr',.35),('eyes/r-eye-height2-incr',.35),('nose/nose-point-up',.20),('nose/nose-width2-decr',.35),('nose/nose-scale-horiz-decr',.2),('chin/chin-width-decr',.25),('mouth/mouth-scale-horiz-incr',.10),('mouth/mouth-lowerlip-volume-incr',.35),('mouth/mouth-upperlip-volume-incr',.35),('mouth/mouth-angles-up',.35),('neck/neck-scale-horiz-decr',.25)]
SMILE=[(E+'mouth-corner-puller',.30),(E+'mouth-elevation',.0),(E+'eye-left-slit',.0)]
H=1.65
def shape():
    V,F,G,T,FT=woman()
    for n,k in FACE+SMILE:
        if k: V=V+tgt(n)*k
    s=H/1.6054; V=V*s; V[:,2]-=V[:13380,2].min(); return V,F,G,T,FT
norm=lambda v:np.asarray(v,float)/np.linalg.norm(v)
def rot(axis,ang): return Ro.from_rotvec(norm(axis)*ang).as_matrix()
def rb(a,b):
    a,b=norm(a),norm(b); c=np.cross(a,b); s=np.linalg.norm(c); return np.eye(3) if s<1e-9 else rot(c/s,math.atan2(s,a@b))
def pose(B,cfg):
    """two hand targets, finger bends, head turn -> bone: 4x4"""
    D={b:np.eye(4) for b in B}
    def child(b,root):
        while b:
            if b==root: return True
            b=B[b]['p']
        return False
    def turn(root,R,piv,shift=np.zeros(3)):
        M=np.eye(4); M[:3,:3]=R; M[:3,3]=piv-R@piv+shift
        for b in D:
            if child(b,root): D[b]=M@D[b]
    at=lambda b,e='h':(D[b]@np.append(B[b][e],1))[:3]
    for root,ax,a in cfg.get('turn',[]): turn(root,rot(ax,math.radians(a)),at(root))
    for s in 'lr':
        c=cfg[s]
        for ax,a in c.get('clav',[]): turn('clavicle_'+s,rot(ax,math.radians(a)),at('clavicle_'+s))
        S=at('upperarm_'+s); Wr=np.array(c['wrist'],float); a=np.linalg.norm(B['lowerarm_'+s]['h']-B['upperarm_'+s]['h']); b=np.linalg.norm(B['hand_'+s]['h']-B['lowerarm_'+s]['h'])
        d=Wr-S; L=np.linalg.norm(d); k=min(1.,(a+b)*.995/L); 
        if k<1: print('arm',s,'short by',round(L-(a+b),3))
        L*=k; Wr=S+d*k; u=norm(d); pole=np.array(c['pole'],float); pole=norm(pole-u*(pole@u)); ca=(a*a+L*L-b*b)/(2*a*L); El=S+u*a*ca+pole*a*math.sqrt(max(0,1-ca*ca)); c['elbow']=El
        turn('upperarm_'+s,rb(at('lowerarm_'+s)-S,El-S),S); turn('lowerarm_'+s,rb(at('hand_'+s)-at('lowerarm_'+s),Wr-El),El)
        # half of the hand's turn goes into the forearm
        Hd=at('hand_'+s); m=at('middle_01_'+s)-Hd; ix=at('index_01_'+s)-at('pinky_01_'+s); X=norm(m); Z=norm(np.cross(ix,m)*(1 if s=='l' else -1)); Y=np.cross(Z,X)
        X2=norm(c['fingers']); Z2=np.array(c['back'],float); Z2=norm(Z2-X2*(Z2@X2)); Y2=np.cross(Z2,X2); Rh=np.stack([X2,Y2,Z2],1)@np.stack([X,Y,Z],1).T
        ax=norm(Wr-El); q=Ro.from_matrix(Rh).as_quat(); tw=2*math.atan2(q[:3]@ax,q[3]); tw=(tw+math.pi)%(2*math.pi)-math.pi; turn('lowerarm_'+s,rot(ax,tw*.5),Hd); turn('hand_'+s,Rh@rot(ax,-tw*.5),Hd)
        for f,an in c.get('spread',{}).items(): b=f'{f}_01_{s}'; turn(b,rot(Z2,math.radians(an)),at(b))
        for f,bd in c['curl'].items():
            for i,g in enumerate(bd):
                b=f'{f}_0{i+1}_{s}'; H0=at(b); m=at(b,'t')-H0; ixx=at('index_01_'+s)-at('pinky_01_'+s); axis=norm(ixx) if f!='thumb' else norm(np.cross(m,at('index_01_'+s)-H0)); sg=(-1 if s=='r' else 1)*(1 if f!='thumb' else (-1 if s=='r' else 1)); turn(b,rot(axis,math.radians(g)*sg),H0)
    return D
def skin(V,W,names,D):
    M=np.stack([D[n] for n in names]); X=np.einsum('vb,bij,vj->vi',W,M,np.c_[V,np.ones(len(V))]); return X[:,:3]
BOOK=dict(c=np.array([.0,-.165,1.115]),size=(.235,.022,.300),tilt=-8.)   # held against the chest
FG=dict(index=(20,34,22),middle=(22,36,24),ring=(24,38,24),pinky=(26,40,24),thumb=(6,10,8))
HUG=dict(turn=[('spine_03',(1,0,0),2.),('neck_01',(1,0,0),4.)],
 r=dict(clav=[((0,1,0),-3)],wrist=(-.060,-.236,1.035),pole=(-.75,.30,-.75),fingers=(.98,.06,.10),back=(-.05,-1,.05),spread=dict(index=-2,ring=2,pinky=4,thumb=8),curl=FG),
 l=dict(clav=[((0,1,0),3)],wrist=(.055,-.238,1.165),pole=(.75,.30,-.75),fingers=(-.93,.06,.28),back=(.05,-1,.05),spread=dict(index=2,ring=-2,pinky=-4,thumb=-8),curl=FG))
def make(cfg=HUG):
    V,F,G,T,FT=shape(); B,names,W=rig(V); D=pose(B,cfg); X=skin(V,W,names,D); return V,X,F,G,T,FT,B,names,W,D
