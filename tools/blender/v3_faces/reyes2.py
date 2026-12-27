"""Reyes again, from his old face. A = the old face with very light bones, B = a bit more bones"""
from hairs import *; from people import *; import jaw,glasses as G; from finish import neck,slim
HI=dict(hi='#E2B08A',light='#D7A17A',half='#BD8D6D',warm='#94694F',shade='#694E3E',dark='#584032',deep='#33211A',jaw='#412C22',line='#130B09',red='#CB8260',lip='#74493B',lipl='#A06D58')
def bone_basis():
    f='/root/work/faces/bones.npz'
    if not os.path.exists(f):
        b=headV_(make(old=.05,thin=.7)); names=['cheek/*-cheek-bones-incr','cheek/*-cheek-inner-decr','eyebrows/eyebrows-trans-forward','eyes/*-eye-push1-in','chin/chin-bones-incr','forehead/forehead-temple-decr','eyes/*-eye-height2-incr','eyes/*-eye-scale-incr','eyes/*-eye-height3-decr','neck/measure-neck-circ-decr','eyes/*-eye-corner1-up','cheek/*-cheek-volume-decr','mouth/mouth-scale-horiz-incr','mouth/mouth-lowerlip-volume-decr','mouth/mouth-scale-depth-decr','mouth/mouth-trans-backward','chin/chin-prominent-incr','nose/nose-scale-horiz-decr','nose/nose-point-width-decr','nose/nose-nostrils-width-decr','mouth/mouth-cupidsbow-incr','mouth/mouth-angles-up']; np.savez(f,N=names,D=np.array([headV_(make(old=.05,thin=.7,shape=two(n,1.) if '*' in n else [(n,1.)]))-b for n in names]))
    z=np.load(f); return dict(zip(z['N'],z['D']))
from fit import headV as headV_
def shape(bones):
    Z=np.load('/root/work/faces/fit_reyes.npz'); V=Z['V']; F=PL['F']; T=Topo(F,len(V)); O,B=old_parts('reyes'); oh=O['ReyesHead']; eo=np.array([.0288,.0408,-.0773]); EY=[(eo,.0157),(eo*[-1,1,1],.0157)]; M=masks()
    # back to the old skin, softly: the outline of the old face stays
    near=BVHTree.FromPolygons(oh['V'].tolist(),oh['F'].tolist()); q=np.array([near.find_nearest(Vector(p))[0] for p in V.tolist()]); d=q-V; far=np.linalg.norm(d,axis=1); eye=np.min([np.linalg.norm(V-c,axis=1)/r for c,r in EY],0); w=sm(.012,.006,far)*sm(1.0,1.35,eye)*(1-M['ear'])*sm(-.105,-.085,V[:,1]); keep=np.where(w<.5,1.,0.)*0; D=T.smooth(d*w[:,None],14,.6); V=V+D*(1.0 if bones<1 else .75)
    K=bone_basis(); add={'cheek/*-cheek-bones-incr':(.24,.95),'cheek/*-cheek-inner-decr':(.24,.80),'cheek/*-cheek-volume-decr':(.55,1.05),'eyebrows/eyebrows-trans-forward':(.09,.55),'eyes/*-eye-push1-in':(.17,.75),'chin/chin-bones-incr':(.10,1.15),'forehead/forehead-temple-decr':(.14,.65)}
    for n,a in add.items(): V=V+K[n]*a[0 if bones<1 else 1]
    V=V+K['nose/nose-scale-horiz-decr']*.22+K['nose/nose-point-width-decr']*.30+K['nose/nose-nostrils-width-decr']*.35+K['mouth/mouth-cupidsbow-incr']*.5+K['mouth/mouth-angles-up']*.65+K['eyes/*-eye-height2-incr']*(-.10)+K['eyes/*-eye-scale-incr']*.50+K['eyes/*-eye-corner1-up']*.55+K['neck/measure-neck-circ-decr']*.35+K['mouth/mouth-scale-horiz-incr']*.70+K['mouth/mouth-lowerlip-volume-decr']*.45+K['mouth/mouth-scale-depth-decr']*.45+K['mouth/mouth-trans-backward']*.22+K['chin/chin-prominent-incr']*.15
    V=close(V,F)       # no gap between the lips, or the mouth line gets a light seam
    V=V.copy(); V[:,0]*=1-((.100 if bones<1 else .105)*sm(.004,-.036,V[:,1])+(.20 if bones<1 else .085)*sm(-.024,-.070,V[:,1]))*sm(.0,-.03,V[:,2])*sm(-.105,-.085,V[:,1])     # thin toward the small chin
    V=slim(neck(V,oh['V'],oh['F'],y0=-.082,y1=-.110,shrink=.0004),.10); E=jaw.find(V,F,True); V=jaw.cut(V,F,E,M['ear'],3.8 if bones<1 else 5.4,.3 if bones<1 else 1.0); V2=neck(V,oh['V'],oh['F'],y0=-.058,y1=-.080,shrink=.0004); w=(sm(-.050,-.022,V[:,2])*sm(-.056,-.066,V[:,1]))[:,None]; V=V*(1-w)+V2*w      # beside and behind, the neck fills the collar as before
    E=jaw.find(V,F); return V,F,EY,E,O,B
def old_hair(on,out,H,ey):
    """the volume of his old hair, whole on both sides"""
    c=np.array([0,.055,.005]); T=BVHTree.FromPolygons(H['V'].tolist(),H['F'].tolist()); az=np.arange(-180,180,3.); el=np.arange(-60,91,3.); A,E=np.meshgrid(np.radians(az),np.radians(el),indexing='ij'); D=np.stack([np.cos(E)*np.sin(A),np.sin(E),-np.cos(E)*np.cos(A)],-1); R=np.full(A.shape,np.nan)
    for i in np.ndindex(A.shape): d=D[i]; h=T.ray_cast(Vector(c+d*.35),Vector(-d),.35)[0]; R[i]=np.nan if h is None else np.linalg.norm(np.array(h)-c)
    M=R[(-np.arange(len(az)))%len(az)]                   # the other side
    left=np.degrees(np.sin(A))<0; side=(np.sin(A)*np.cos(E)); w=sm(-.35,-.72,side)[...]*sm(80,55,np.degrees(E)); w=np.where(np.isnan(M),0,w); R2=np.where(np.isnan(R),M,R*(1-w)+np.nan_to_num(M)*w); R2=np.where(np.isnan(R2),.078,R2)
    for _ in range(2): P_=np.pad(R2,((4,4),(0,0)),'wrap'); R2=gaussian_filter(P_,(1.1,1.1),mode='nearest')[4:-4]
    from scipy.interpolate import RegularGridInterpolator as RI; f=RI((np.r_[az,180.],el),np.r_[R2,R2[:1]],bounds_error=False,fill_value=None)
    return c,lambda P:(lambda d,r:r-f(np.stack([np.degrees(np.arctan2(d[:,0],-d[:,2])),np.degrees(np.arcsin((d[:,1]/np.maximum(r,1e-6)).clip(-1,1))).clip(-60,90)],1)))(P-c,np.linalg.norm(P-c,axis=1))
def hair2(on,H,out,ey,arms=()):
    c,rad=old_hair(on,out,H,ey); LINE=window([(-43,84),(-39,101),(-31,113),(-20,114),(-9,108),(1,103),(11,105),(23,112),(33,114),(41,104),(48,90),(54,76),(61,63),(68,53),(70,44),(70,34),(91,34),(93,41)]+SIDE_R[6:]+SIDE_L[:-6]+[(-93,41),(-91,34),(-70,34),(-70,44),(-68,53),(-61,61),(-51,69)],closed=False); part=-.026
    def c_of(P):       # combed from the parting over the forehead to the side and back
        x=X(P); r=x-part; return np.where(r>0,.95*(P[:,2]-6.*np.clip(x,-.06,.06)**2)+.62*np.minimum(P[:,1]-.140,0)+.32*np.minimum(r,.09),P[:,2]*.95+.35*(.13-P[:,1]))
    def fn(P,q):
        A=ang(P); y=P[:,1]; z=P[:,2]; w=LINE(A,y*1e3); x=X(P); ld,_=lockdepth(c_of(P),5,.0165); e=rad(P)+.0010-.0010*(ld-.45)*sm(.02,.07,y); thin=.0022+.030*sm(0.,14.,w); e=np.maximum(e,q-np.where(z<-.02,.045,thin)); low=sm(.01,-.03,y); e=smax(e,q-(.0075-.0050*low),.002)*low+e*(1-low); e=e+.0030*np.exp(-((x-part)/.0032)**2)*sm(.105,.125,y)*sm(.03,-.01,z); e=smax(e,-(q+.004),.002); side_=sm(58,66,np.abs(A))*sm(104,96,np.abs(A)); e=np.where(side_>.02,smax(e,q-(.0017+.030*sm(.046,.074,y)+.05*(1-side_)),.0012),e)       # short in front of the ear, so that nothing sticks out from the front
        for Q in arms:       # the arm of the glasses lies on the hair of the sideburn, not inside it
            k=np.argsort(Q[:,2]); mm=P*1e3; near=(P[:,0]*Q[0,0]>0)&(mm[:,2]>Q[:,2].min()); dy=np.abs(mm[:,1]-np.interp(mm[:,2],Q[k,2],Q[k,1])); e=np.where(near,smax(e,q-(.0019+.009*sm(3.6,12.,dy)+.10*sm(11.,24.,dy)),.0012),e)
        return smax(e,-w*1e-3,.0022)
    q,f,t=on.solid(fn,((-.112,.112),(-.06,.20),(-.160,.135))); silk(out,4,strands=.42); uv=comb(c_of(q)*.85+.075,q,t); fr=sm(-.055,-.095,q[:,2])*sm(.07,.10,q[:,1]); uv[:,1]=np.clip(uv[:,1]+.06*fr*(X(q)>part)-.20*sm(.0,.05,q[:,2]),.01,.985); return q,f,uv
def make_(bones):
    V,F,EY,E,O,B=shape(bones); m=Man(); m.V,m.F,m.EY=V,F,EY; m.T=Topo(F,len(V)); m.who='reyesA' if bones<1 else 'reyesB'; os.makedirs(OUTF+m.who,exist_ok=True); m.O=O; m.B=B; m.E=E; M=masks(); y=EY[0][0][1]*1e3
    m.hairtex=OUTF+m.who+'/hair.png'; g,Lo=G.build('reyes',V,F,EY[0][0],M['ear'],over=1.3); m.g=g; m.hair=hair2(On(V,F,m.T),O['ReyesHair'],m.hairtex,y,[g['pathl'],g['pathr']])
    A=bones<1; yy=lambda P:[(a,b+y) for a,b in P]
    BAND=yy([(-58,40),(-62,20),(-62,4),(-58,-12),(-51,-34),(-40,-60),(-28,-86),(-15,-106),(-6,-118)] if A else [(-56,40),(-61,20),(-61,2),(-59,-9),(-46,-22),(-35,-38),(-32,-54),(-34,-72),(-29,-90),(-15,-114)])
    NOSE=yy([(-14.,3.6),(-12.6,7.2),(-8.5,8.2),(-3.6,5.0),(-1.5,1.),(-1.2,-14),(-1.6,-30),(-.5,-38),(5.5,-41.5),(9.5,-44),(12.5,-47.5),(6,-50.5),(-1,-52.5),(-8,-50.5),(-13.5,-48.5),(-14.5,-43),(-12,-34),(-9.5,-20),(-9.8,-8),(-11.5,-1.5)])
    L2=(-.55,.56,-.62); p=Paint(V,F,EY,m.T,L2,skin=HI,planes=(30,.20),extra=[m.hair[:2]]); p.E=E; p.tones(back=.25,flat=.75,beard=.03,blush=.8,half=.44,band=BAND,front=NOSE)
    # the light side has a front and a side too: the edge runs over the cheekbone and down to the chin, behind it one flat half tone
    SIDE=[(104,24),(82,21),(64,16),(51,8),(42,-5),(35,-20),(29,-36),(24,-52),(18,-70),(14,-82),(60,-96),(104,-60)] if A else [(104,24),(82,21),(66,16),(54,7),(43,-9),(33,-24),(28,-40),(25,-54),(18,-70),(14,-82),(60,-96),(104,-60)]
    p.put('#B0815F' if A else '#A87A5A',p.around(SIDE,.55,False)*(1-p.EAR)*p.lit,.92); p.put('hi',p.around([(76,31),(60,25),(47,16),(35,12),(44,24),(62,34)],2.0),.55 if A else .80)
    if not A: p.put('warm',p.around([(104,23),(82,20),(66,15),(54,7),(43,-8),(32,-21),(25,-32),(27,-36),(36,-30),(48,-22),(60,-13),(80,-3),(104,4)],.55)*(1-p.EAR)*p.lit,.62)
    p.put('half',p.E2,.55); p.jawline(E); p.creases(at=.13,strong=.6); p.ear_shapes()
    # under the lower lip, and beside the brow bone
    p.put('half',p.poly_only(yy([(-13,-86),(0,-88.5),(14,-86),(10,-90.5),(0,-92),(-10,-90.5)]),1.2),.75)
    p.put('#5C3828',p.poly_only(yy([(-13.8,-43),(-8,-45),(-1,-43.6),(5,-43.8),(12.3,-46.6),(6,-50.4),(-1,-52.3),(-8,-50.4),(-13.3,-48.4)]),.5,True),.85)
    p.drawn_lips(klow=.70,lowh=6.4,wide=2.6,tilt=.9,smirk=1.7)
    for s in (1,-1): p.put('warm',p.ring([(u*s+2.0,q+y-3.2) for u,q in Lo],1.5,.9),.40)
    p.put('half',p.poly_only(yy([(-15,4),(-22,8.6),(-34,10.6),(-46,9.4),(-54,3.5),(-44,3.4),(-31,5.6),(-20,3.4)]),.8),.95); p.put('half',p.poly_only(yy([(13,3.4),(17,7.6),(27,10.8),(39,12.2),(50,8.),(54,4.),(44,4.6),(31,6.),(20,3.6)]),.8),.85)
    if not A:        # B: the eye lies deeper, and the chin is a block of its own
        for P in ([(-9,2),(-10,8),(-16,9),(-26,10),(-38,9.5),(-48,7),(-52,2),(-44,3.6),(-31,6),(-20,4),(-13,-3)],[(8,2),(9,7),(15,9),(26,11.4),(38,12.4),(49,8.6),(54,3),(44,5),(31,6.6),(20,4),(12.5,-3)]): p.put('#80593F',p.poly_only(yy(P),.6),.82)
        p.put('warm',p.poly_only(yy([(-14,-86.5),(0,-88.6),(15,-86.5),(11.5,-91.5),(0,-94.2),(-10.5,-91.5)]),.9),.42)
    p.eyes(lash=4.1,wing=2.8,low=.9,fold=.75)
    BR=lambda P:yy([(a,b-.6) for a,b in P]); p.poly_('#0F0A08',BR([(-12.4,8.0),(-13.0,12.0),(-21,14.2),(-31,16.6),(-39.5,18.6),(-46,18.6),(-52,14.6),(-57.5,8.6),(-46.5,12.4),(-34,11.0),(-21,8.6)])); p.poly_('#0F0A08',BR([(10.2,6.6),(11.6,11.4),(19,14.8),(28.5,18.0),(38,20.6),(45,20.6),(49.5,16.0),(46.6,14.6),(38,14.6),(27,12.0),(17,8.2)]))
    p.save(OUTF+m.who+'/skin.png'); m.p=p; m.L=Lo; return m
def eyepic(k=.75):
    from PIL import Image; a=np.asarray(Image.open('/root/work/faces/orig/char_reyes_1968_v2_g3_eye.png').convert('RGB'),float); b=np.asarray(Image.open(D0+'long_eye.png').convert('RGB').resize(a.shape[1::-1]),float); Image.fromarray((a*k+b*(1-k)).astype(np.uint8)).save(OUTF+'eye_r%d.png'%os.getpid())
def shown2(m):
    eyepic()
    P=[(m.V,m.F,UVC,OUTF+m.who+'/skin.png')]+[(*ball(c,r,-11),OUTF+'eye_r%d.png'%os.getpid()) for c,r in m.EY]+[(m.hair[0],m.hair[1],m.hair[2][m.hair[1]].reshape(-1,2),m.hairtex)]
    return P+[(v[0],v[1],None,'#15171B' if 'Hinge' not in k else '#6A6660') for k,v in m.g.items() if isinstance(v,tuple) and 'Lens' not in k]
if __name__=='__main__':
    b=dict(A=.5,B=1.5)[sys.argv[1]]; m=make_(b); view([('Reyes '+sys.argv[1],shown2(m))],f'/tmp/v/r2_{sys.argv[1]}.jpg'); np.savez(f'/tmp/v/r2_{sys.argv[1]}.npz',V=m.V,F=m.F)
