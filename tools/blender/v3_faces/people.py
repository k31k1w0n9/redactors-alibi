"""the people with their new faces. python3 people.py reyes varga -> /tmp/faces/<who>/*, a picture without lamp"""
from facepaint import *; from old import parts; from olds import FILES,HEAD,T as TT; import time,hairs
two=lambda n,k:B2(n,k); D0='/root/work/mh/dh/'; OUTF='/tmp/faces/'; UVC=PL['U'][PL['L']].reshape(-1,2)
SPEC=dict(
 # a nervous clerk: young, narrow, soft cheeks, a small chin
 reyes=dict(old=.10,thin=.80,shape=[('head/head-rectangular',.12),('head/head-fat-decr',.55),('head/head-scale-horiz-decr',.16),('head/head-invertedtriangular',.42),('chin/chin-width-decr',.22),('chin/chin-bones-incr',.20),('chin/chin-prominent-incr',.12),('nose/nose-greek-incr',.25),('nose/nose-width1-incr',.2),('nose/nose-point-width-incr',.15),('nose/nose-scale-depth-decr',.28),('nose/nose-point-up',.15),('eyebrows/eyebrows-trans-forward',.28),('eyebrows/eyebrows-trans-down',.15),('forehead/forehead-temple-decr',.4),('mouth/mouth-trans-backward',.55),('mouth/mouth-scale-depth-decr',.35),('mouth/mouth-angles-down',.35),('neck/measure-neck-circ-decr',.8)]+two('cheek/*-cheek-bones-incr',.55)+two('eyes/*-eye-push1-in',.3)+two('eyes/*-eye-height2-incr',.75)+two('eyes/*-eye-scale-incr',.45)+two('eyes/*-eye-corner1-down',.45)),
 # an old gentleman: heavy lids, bags, cheeks that hang a little, a small smile
 varga=dict(old=1.,thin=.72,shape=[('head/head-square',.42),('head/head-age-incr',.75),('head/head-fat-decr',.45),('chin/chin-width-incr',.30),('chin/chin-bones-incr',.40),('chin/chin-jaw-drop-incr',.25),('chin/chin-prominent-incr',.25),('chin/chin-cleft-incr',.3),('nose/nose-hump-incr',.35),('nose/nose-scale-vert-incr',.25),('nose/nose-scale-depth-decr',.25),('nose/nose-width2-incr',.25),('nose/nose-point-width-incr',.35),('nose/nose-point-down',.2),('eyebrows/eyebrows-trans-forward',.25),('forehead/forehead-temple-decr',.8),('neck/measure-neck-circ-decr',1.),('neck/neck-double-incr',.25),('mouth/mouth-angles-up',1.),('mouth/mouth-upperlip-volume-decr',.3),('mouth/mouth-laugh-lines-in',.5)]+two('cheek/*-cheek-bones-incr',.7)+two('cheek/*-cheek-volume-decr',.15)+two('cheek/*-cheek-trans-down',.30)+two('ears/*-ear-scale-incr',.45)+two('ears/*-ear-lobe-incr',.9)+two('ears/*-ear-wing-incr',.4)+two('eyes/*-eye-push1-in',.4)+two('eyes/*-eye-bag-incr',.7)+two('eyes/*-eye-height2-incr',.55)+two('eyes/*-eye-scale-incr',.30)+two('eyes/*-eye-corner1-down',.60)))
L=(-.60,.62,-.60)
def close(V,F): o=OldHead.__new__(OldHead); o.F=F; o.lips=masks()['lips']; return o.close(V)
def old_parts(who):
    R,B,j=parts(FILES[who]); h=B['head'][:3,3]; return {k:dict(v,V=(v['V']-h)*TT,N=None if v['N'] is None else v['N']*TT) for k,v in R.items()},B
def radial(V,F,c,dirs):
    T=BVHTree.FromPolygons(V.tolist(),F.tolist()); r=np.zeros(len(dirs)); c_=Vector(c)
    for i,d in enumerate(dirs.tolist()): h=T.ray_cast(c_+Vector(d)*.4,-Vector(d),.4)[0]; r[i]=np.nan if h is None else (h-c_).length
    return r
def refit(Vh,oldV,oldF,V,F,c=(0,.05,.0)):
    """old hair on a new skull: every point keeps its distance along the ray from the middle of the skull"""
    d=Vh-np.array(c); r=np.linalg.norm(d,axis=1); dn=d/r[:,None]; u,inv=np.unique(np.round(dn,2),axis=0,return_inverse=True); u=nz(u); a=radial(oldV,oldF,c,u); b=radial(V,F,c,u); dr=np.nan_to_num(b-a); from scipy.spatial import cKDTree; dd,i=cKDTree(u).query(u,k=min(24,len(u))); dr=(dr[i]*np.exp(-(dd/.12)**2)).sum(1)/np.exp(-(dd/.12)**2).sum(1); return Vh+dn*dr[inv.ravel()][:,None]
class Man: pass
def build(who):
    m=Man(); v,f,e=head(make(**SPEC[who])); v=close(v,f); m.V,m.F,m.EY=v,f,e; m.T=Topo(f,len(v)); m.who=who; os.makedirs(OUTF+who,exist_ok=True); return m
def reyes():
    m=build('reyes'); O,B=old_parts('reyes'); eo=np.array([.0288,.0408,-.0773]); d=eo-m.EY[0][0]*[np.sign(m.EY[0][0][0]),1,1]; d[0]=0; oh=O['ReyesHead']; from finish import neck,slim; m.V=slim(neck(m.V+d,oh['V'],oh['F'],shrink=.0004),.13); m.EY=[(c+d,r) for c,r in m.EY]; v,f=m.V,m.F; m.hairtex=OUTF+'reyes/hair.png'; m.hair=hairs.reyes(hairs.On(v,f,m.T),m.hairtex,m.EY[0][0][1]*1e3)
    TN=BVHTree.FromPolygons(v.tolist(),f.tolist()); TO=BVHTree.FromPolygons(oh['V'].tolist(),oh['F'].tolist()); z=lambda T,y:T.ray_cast(Vector((0,y,-.3)),Vector((0,0,1)),.6)[0][2]; dz=min(z(TN,y)-z(TO,y) for y in (.030,.034,.038)); m.glass=[]
    for k,q in O.items():
        if 'Glass' in k: w=q['V'].copy(); w[:,2]+=dz*sm(-.01,-.075,w[:,2]); m.glass.append((k,w,q['F']))
    p=Paint(v,f,m.EY,m.T,L,extra=[m.hair[:2]]); p.tones(beard=.05); p.creases(at=.12); p.lips(corner=-.7); p.eyes(lash=3.9,wing=2.2,low=1.2); y=m.EY[0][0][1]*1e3
    p.brow([(7.5,y+14.6),(17,y+16.4),(29,y+17.4),(41,y+15.6),(51,y+10.2),(41,y+11.8),(29,y+12.6),(18,y+11.0),(8.6,y+8.6)],'#130C0A')     # the inner ends go up: worried, not angry
    for q in (1,-1): p.put('warm',p.stroke([(q*3.6,y+9),(q*4.4,y+13),(q*3.8,y+17)],[.2,.9,.2],.4),.6)
    p.save(OUTF+'reyes/skin.png'); m.p=p; return m
def varga():
    from finish import slim; import jaw; m=build('varga'); V_=m.V.copy(); V_[:,0]*=1+.085*sm(-.014,-.040,V_[:,1])*sm(-.082,-.060,V_[:,1])*sm(-.084,-.052,V_[:,2])*sm(.040,.020,V_[:,2])*(1-masks()['ear']*sm(-.018,-.008,V_[:,1])); m.V=slim(V_,.13); E=jaw.find(m.V,m.F,True); m.V=jaw.cut(m.V,m.F,E,masks()['ear'],3.4,.7); E=jaw.find(m.V,m.F); m.E=E; v,f=m.V,m.F; m.hairtex=OUTF+'varga/hair.png'; m.hair=hairs.varga(hairs.On(v,f,m.T),m.hairtex,m.EY[0][0][1]*1e3); print('tucked',hairs.tuck(v,m.hair,48.5)); p=Paint(v,f,m.EY,m.T,L,planes=(14,.16),extra=[m.hair[:2]]); y0=m.EY[0][0][1]*1e3; Y=lambda P:[(a,b+y0) for a,b in P]
    p.tones(under=.8,blush=.7,flat=.30); p.jawline(E,long=(15,22),k=.88); p.put('warm',np.exp(-((p.jd+9.5)/2.6)**2)*sm(48,30,np.abs(jaw.ang2(p.P)))*sm(-.02,-.05,p.P[:,2]),.45); p.creases(at=.055,w=.06,strong=.68); y=y0
    for q in ([(-37,y+35),(-26,y+37.4),(-10,y+36.2),(8,y+36.2),(25,y+37.4),(36,y+35)],[(-31,y+28.4),(-20,y+30.2),(-6,y+29.2),(7,y+29.2),(20,y+30.2),(31,y+28.4)]): p.put('warm',p.stroke(q,[.1,.8,1.25,1.3,1.25,.8,.1],.5),.72)
    for q in (1,-1):                                                       # the lines of somebody who smiles often
        for a in ([(47,y+.5),(51.5,y+2.6),(56,y+3.2)],[(47,y-2.6),(52,y-3.6),(56.5,y-5.6)]): p.put('dark',p.stroke([(q*u,w) for u,w in a],[.9,.8,.2],.35),.55)
    p.put('#6A4030',p.poly_only(Y([(-17.5,-55),(-10,-57),(-2,-55),(5,-55.5),(16.5,-57),(10,-60.5),(0,-63.),(-9,-61)]),.7,True),.6); p.drawn_lips(up=3.6,lowh=4.6,kup=.55,klow=.35,lowc='lip',line=1.7,wide=2.6,corner=1.5,tilt=0.,even=True,drop=1.1); p.eyes(lash=2.9,wing=1.4,low=1.1,fold=.6)
    p.brow([(9.5,y+13.2),(18,y+16.4),(30,y+17.0),(42,y+13.4),(53,y+6.8),(43,y+9.8),(31,y+12.2),(20,y+11.4),(10.6,y+8.8)],'#6B645C'); p.save(OUTF+'varga/skin.png'); m.p=p; m.glass=[]; return m
def shown(m,eye='long_eye.png'):
    P=[(m.V,m.F,UVC,OUTF+m.who+'/skin.png')]+[(*ball(c,r),D0+eye) for c,r in m.EY]
    if m.hair: P.append((m.hair[0],m.hair[1],m.hair[2][m.hair[1]].reshape(-1,2),m.hairtex))
    return P+[(w,q,None,'#101215') for k,w,q in m.glass]
if __name__=='__main__':
    R=[]
    for w in sys.argv[1:]:
        t=time.time(); m=globals()[w](); 
        R.append((w,shown(m,'long_eye.png' if w=='reyes' else 'square_eye.png'))); print(w,round(time.time()-t,1),'s')
    view(R,f'/tmp/v/p_{sys.argv[1]}.jpg')
