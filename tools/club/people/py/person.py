"""a person from the CC0 MakeHuman base body, turned into the game's axes: +x = the right side, y up, -z = where the chest looks. Feet at y = 0."""
import os; from mhbase import *
BODY=['pelvis','spine_01','spine_02','spine_03','neck_01','head']+[b+s for s in ('_r','_l') for b in ('clavicle','upperarm','lowerarm','hand','thigh','calf','foot')]
def shape(fem=.5,old=0.,thin=.5,muscle='averagemuscle',extra=(),strong=0.):
    V,F,G,T,FT=base()
    for s,k in (('female',fem),('male',1-fem)):
        for a,q in (('young',1-old),('old',old)):
            if k*q<=0: continue
            V=V+tgt(f'macrodetails/caucasian-{s}-{a}')*k*q
            for w,z in (('averageweight',1-thin),('minweight',thin)):
                for mm,u in ((muscle,1-strong),('maxmuscle',strong)):
                    if u*z>0: V=V+tgt(f'macrodetails/universal-{s}-{a}-{mm}-{w}')*k*q*z*u
    for n,k in extra: V=V+tgt(n)*k
    return V,F,G,T,FT
def both(n,k): return [(n.replace('*','l'),k),(n.replace('*','r'),k)]
G2=lambda v: np.stack([-v[...,0],v[...,2],v[...,1]],-1)
class Person:
    def __init__(s,high=None,scale=None,**kw):
        V,F,G,T,FT=shape(**kw); B,names,W=rig(V)
        body=np.unique([i for f,g in zip(F,G) if g=='body' for i in f]); lo=V[body,2].min(); k=scale or high/(V[body,2].max()-lo)
        s.k=k; s.high=k*(V[body,2].max()-lo); t=lambda v:G2((v-[0,0,lo])*k); s.V=t(V); s.F=F; s.G=G; s.T=T; s.FT=FT
        s.J={b:t(B[b]['h']) for b in B}; s.E={b:t(B[b]['t']) for b in B}; s.par={b:B[b]['p'] for b in B}; s.fine=names; s.Wf=W
        def up(b):
            while b not in BODY: b=s.par[b]
            return b
        s.W=np.zeros((len(V),len(BODY)))
        for i,b in enumerate(names): s.W[:,BODY.index(up(b) if b!='Root' else 'pelvis')]+=W[:,i]
    def faces(s,g): return [f for f,h in zip(s.F,s.G) if h==g]
norm=lambda v:np.asarray(v,float)/max(np.linalg.norm(v),1e-9)
def seg(a,b,ref):
    """a frame at a: y goes to b, z is the part of ref across it. The same rule as in fencer_pose.gd"""
    y=norm(np.subtract(b,a)); z=norm(np.asarray(ref,float)-y*np.dot(ref,y)); x=np.cross(y,z); M=np.eye(4); M[:3,0],M[:3,1],M[:3,2],M[:3,3]=x,y,z,a; return M
def rest(p):
    """the frame of every bone in the quiet pose"""
    J,E=p.J,p.E; R={}
    for b in BODY[:6]: M=np.eye(4); M[:3,3]=J[b]; R[b]=M
    for s in ('_r','_l'):
        S,L,H=J['upperarm'+s],J['lowerarm'+s],J['hand'+s]; mid=S+(H-S)*np.dot(L-S,H-S)/np.dot(H-S,H-S); pole=norm(L-mid)
        R['clavicle'+s]=seg(J['clavicle'+s],S,(0,1,0)); R['upperarm'+s]=seg(S,L,pole); R['lowerarm'+s]=seg(L,H,pole)
        R['hand'+s]=seg(H,J['middle_01'+s],np.cross(J['middle_01'+s]-H,J['index_01'+s]-J['pinky_01'+s])*(1 if s=='_r' else -1))
        for b,e in (('thigh'+s,'calf'+s),('calf'+s,'foot'+s)): R[b]=seg(J[b],J[e],(0,0,-1))
        M=np.eye(4); f=norm((J['ball'+s]-J['foot'+s])*[1,0,1]); M[:3,0]=f; M[:3,1]=(0,1,0); M[:3,2]=np.cross(f,(0,1,0)); M[:3,3]=J['foot'+s]; R['foot'+s]=M
    return R
FENCER=dict(high=1.72,fem=.62,old=0.,thin=.62,extra=both('arms/*-upperarm-scale-vert-incr',.55)+both('arms/*-lowerarm-scale-vert-incr',.45)+[('torso/torso-muscle-pectoral-decr',.4)])
# slim, with long legs, as in Keiki's picture 01
FENCER=dict(high=1.765,fem=.62,old=0.,thin=.75,extra=both('arms/*-upperarm-scale-vert-incr',1.15)+both('arms/*-lowerarm-scale-vert-incr',1.0)+[('torso/torso-muscle-pectoral-decr',.6),('legs/upperlegs-height-incr',.55),('legs/lowerlegs-height-incr',.55),('torso/measure-napetowaist-dist-decr',.45),('torso/measure-waist-circ-decr',.55),('torso/torso-muscle-dorsi-decr',1.),('torso/measure-hips-circ-decr',.30),('buttocks/buttocks-volume-incr',.55)]+both('legs/*-upperleg-fat-decr',.7)+both('legs/*-lowerleg-fat-decr',.6)+both('legs/*-lowerleg-muscle-incr',.55)+both('legs/*-upperleg-muscle-decr',.4)+both('arms/*-upperarm-shoulder-muscle-decr',.9)+both('arms/*-upperarm-fat-decr',.8)+both('arms/*-upperarm-muscle-decr',.6)+both('arms/*-lowerarm-fat-decr',.6)+both('arms/*-lowerarm-muscle-decr',.5))
FENCER_3=FENCER # the thin one of the third picture
# Keiki, Dec 27: "Too skinny". Two strong bodies, not the same one, measured against the mask in Keiki's picture 01
HALE_4=dict(high=1.765,fem=.45,old=0.,thin=.50,strong=.30,extra=[('stomach/stomach-tone-incr',.6)]+both('arms/*-upperarm-scale-vert-incr',.9)+both('arms/*-lowerarm-scale-vert-incr',.9)+[('legs/upperlegs-height-incr',.5),('legs/lowerlegs-height-incr',.5),('buttocks/buttocks-volume-incr',.8),('torso/torso-muscle-dorsi-decr',.7),('torso/torso-muscle-pectoral-decr',.6),('legs/measure-thigh-circ-incr',.5),('torso/measure-shoulder-dist-incr',.25)]+both('arms/*-upperarm-muscle-incr',.35)+both('arms/*-lowerarm-muscle-incr',.4)+both('legs/*-lowerleg-muscle-incr',.35)) # the strong ones of pictures 4 to 13
# Keiki, Dec 29: "too think and chubby". Fit, not heavy: arms and thighs as wide as in picture 01, measured against the mask, and Sterling's shoulders 5 cm narrower
HALE=dict(high=1.765,fem=.45,old=0.,thin=.60,strong=.22,extra=[('stomach/stomach-tone-incr',.6)]+both('arms/*-upperarm-scale-vert-incr',.9)+both('arms/*-lowerarm-scale-vert-incr',.9)+[('legs/upperlegs-height-incr',.5),('legs/lowerlegs-height-incr',.5),('buttocks/buttocks-volume-incr',.8),('torso/torso-muscle-dorsi-decr',.7),('torso/torso-muscle-pectoral-decr',.6),('torso/measure-shoulder-dist-incr',.25)]+both('arms/*-lowerarm-muscle-incr',.15)+both('arms/*-upperarm-shoulder-muscle-decr',.5)+both('arms/*-upperarm-fat-decr',.3)+both('legs/*-upperleg-fat-decr',.10)+both('legs/*-lowerleg-muscle-incr',.35))
STERLING=dict(high=1.80,fem=.55,old=0.,thin=.45,strong=.30,extra=[('stomach/stomach-tone-incr',.8),('stomach/stomach-pregnant-decr',1.),('torso/torso-scale-depth-decr',.7)]+both('arms/*-upperarm-scale-vert-incr',.9)+both('arms/*-lowerarm-scale-vert-incr',.8)+[('legs/upperlegs-height-incr',.45),('legs/lowerlegs-height-incr',.45),('torso/measure-waist-circ-incr',.1),('torso/torso-scale-horiz-incr',.15),('torso/torso-muscle-pectoral-decr',.5)]+both('arms/*-upperarm-shoulder-muscle-decr',.9)+both('arms/*-upperarm-muscle-incr',.05)+both('arms/*-lowerarm-muscle-incr',.25)+both('legs/*-upperleg-fat-decr',.05)+both('legs/*-lowerleg-muscle-incr',.55))
WHO=os.environ.get('WHO','sterling') # which of the two bodies the other files work on
FENCER={'hale':HALE,'sterling':STERLING}[WHO]
if __name__=='__main__':
    import look; p=Person(**FENCER); R=rest(p)
    for a,b in (('upperarm_r','lowerarm_r'),('lowerarm_r','hand_r'),('hand_r','middle_01_r'),('thigh_r','calf_r'),('calf_r','foot_r'),('pelvis','spine_01'),('spine_01','spine_02'),('spine_02','spine_03'),('spine_03','neck_01'),('neck_01','head'),('upperarm_r','upperarm_l'),('thigh_r','thigh_l')): print(a,b,np.linalg.norm(p.J[a]-p.J[b]).round(4))
    for b in BODY: print(b,p.J[b].round(3))
    B=lambda v:np.stack([v[:,0],-v[:,2],v[:,1]],-1); look.clear(); look.light(); look.mesh('b',B(p.V),p.faces('body'),(.7,.5,.4)); look.mesh('t',B(p.V)+[1.4,0,0],p.faces('helper-tights'))
    look.shot([((.7,6,.9),(.7,0,.88),-2.7),((.7,-6,.9),(.7,0,.88),-2.7),((6,0,.9),(0,0,.88),-2.7)],'/tmp/t1.jpg',(600,440),12)
