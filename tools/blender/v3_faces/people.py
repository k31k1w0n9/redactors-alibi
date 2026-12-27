"""the people with their new faces. python3 people.py reyes varga -> /tmp/faces/<who>/*, a picture without lamp"""
from facepaint import *; from old import parts; from olds import FILES,HEAD,T as TT; import time,hairs
two=lambda n,k:B2(n,k); D0='/root/work/mh/dh/'; OUTF='/tmp/faces/'; UVC=PL['U'][PL['L']].reshape(-1,2)
SPEC=dict(
 reyes=dict(old=.12,thin=.80,shape=[('head/head-rectangular',.12),('head/head-fat-decr',.75),('head/head-scale-horiz-decr',.16),('head/head-invertedtriangular',.42),('chin/chin-width-decr',.18),('chin/chin-bones-incr',.25),('chin/chin-prominent-incr',.30),('nose/nose-greek-incr',.25),('nose/nose-width1-incr',.2),('nose/nose-point-width-incr',.15),('nose/nose-scale-depth-decr',.28),('nose/nose-point-up',.15),('eyebrows/eyebrows-trans-forward',.38),('eyebrows/eyebrows-trans-down',.45),('forehead/forehead-temple-decr',.5),('mouth/mouth-upperlip-volume-incr',.15),('neck/measure-neck-circ-decr',.5)]+two('cheek/*-cheek-bones-incr',.7)+two('cheek/*-cheek-inner-decr',.5)+two('cheek/*-cheek-volume-decr',.35)+two('eyes/*-eye-push1-in',.4)+two('eyes/*-eye-height2-incr',.35)),
 varga=dict(old=1.,thin=.75,shape=[('head/head-square',.45),('head/head-fat-decr',.55),('chin/chin-width-incr',.45),('chin/chin-bones-incr',.55),('chin/chin-jaw-drop-incr',.20),('chin/chin-prominent-incr',.35),('chin/chin-cleft-incr',.4),('nose/nose-hump-incr',.35),('nose/nose-scale-vert-incr',.15),('nose/nose-scale-depth-decr',.25),('nose/nose-width2-incr',.25),('nose/nose-point-width-incr',.3),('eyebrows/eyebrows-trans-forward',.35),('eyebrows/eyebrows-trans-down',.15),('forehead/forehead-temple-decr',.7),('neck/measure-neck-circ-decr',.9),('mouth/mouth-angles-up',.8)]+two('cheek/*-cheek-bones-incr',.8)+two('cheek/*-cheek-volume-decr',.30)+two('ears/*-ear-scale-incr',.55)+two('ears/*-ear-lobe-incr',.8)+two('ears/*-ear-wing-incr',.5)+two('eyes/*-eye-push1-in',.4)+two('eyes/*-eye-bag-incr',.3)+two('eyes/*-eye-height2-incr',.4)))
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
    m=build('reyes'); O,B=old_parts('reyes'); eo=np.array([.0288,.0408,-.0773]); d=eo-m.EY[0][0]*[np.sign(m.EY[0][0][0]),1,1]; d[0]=0; oh=O['ReyesHead']; from finish import neck; m.V=neck(m.V+d,oh['V'],oh['F'],shrink=.0004); m.EY=[(c+d,r) for c,r in m.EY]; v,f=m.V,m.F; m.hairtex=OUTF+'reyes/hair.png'; m.hair=hairs.reyes(hairs.On(v,f,m.T),m.hairtex,m.EY[0][0][1]*1e3)
    TN=BVHTree.FromPolygons(v.tolist(),f.tolist()); TO=BVHTree.FromPolygons(oh['V'].tolist(),oh['F'].tolist()); z=lambda T,y:T.ray_cast(Vector((0,y,-.3)),Vector((0,0,1)),.6)[0][2]; dz=min(z(TN,y)-z(TO,y) for y in (.030,.034,.038)); m.glass=[]
    for k,q in O.items():
        if 'Glass' in k: w=q['V'].copy(); w[:,2]+=dz*sm(-.01,-.075,w[:,2]); m.glass.append((k,w,q['F']))
    p=Paint(v,f,m.EY,m.T,L,extra=[m.hair[:2]]); p.tones(beard=.05); p.creases(at=.12); p.lips(); p.eyes(lash=2.7); y=m.EY[0][0][1]*1e3
    p.brow([(8,y+9.6),(17,y+12.4),(30,y+15.8),(41,y+16.4),(50.5,y+11.6),(41,y+11.8),(30,y+10.4),(19,y+7.0),(9,y+4.0)],'#130C0A'); p.save(OUTF+'reyes/skin.png'); m.p=p; return m
def varga():
    m=build('varga'); v,f=m.V,m.F; m.hairtex=OUTF+'varga/hair.png'; m.hair=hairs.varga(hairs.On(v,f,m.T),m.hairtex,m.EY[0][0][1]*1e3); p=Paint(v,f,m.EY,m.T,L,planes=(14,.16),extra=[m.hair[:2]]); y0=m.EY[0][0][1]*1e3; p.tones(under=.8,blush=.7); p.creases(at=.055,w=.06,strong=.68); [p.put('warm',p.stroke(q,[.2,.9,1.1,.9,1.1,.9,.2],.35),.75) for q in ([(-24,y0+38),(-14,y0+40),(-4,y0+38.6),(4,y0+38.6),(14,y0+40),(24,y0+38)],[(-19,y0+30),(-10,y0+31.6),(0,y0+30),(10,y0+31.6),(19,y0+30)])]; p.lips(k=.6); p.eyes(lash=1.7,fold=.5); y=m.EY[0][0][1]*1e3
    p.brow([(10,y+9.5),(17,y+12.6),(29,y+15.2),(41,y+13.6),(50,y+9.5),(42,y+10.6),(30,y+11.0),(19,y+8.4),(11,y+5.4)],'#5F574F'); p.save(OUTF+'varga/skin.png'); m.p=p; m.glass=[]; return m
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
