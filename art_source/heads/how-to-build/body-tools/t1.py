import sys,time; t=time.time()
from mhbase import *; import look
def macro(w):
    out=[]
    for g,a in w: pass
def person(fem=.5,old=0.,thin=.5,extra=()):
    V,F,G,T,FT=base(); f0=V.copy()
    for s,k in (('female',fem),('male',1-fem)):
        for a,q in (('young',1-old),('old',old)):
            if k*q<=0: continue
            V=V+tgt(f'macrodetails/caucasian-{s}-{a}')*k*q+(tgt(f'macrodetails/universal-{s}-{a}-averagemuscle-averageweight')*(1-thin)+tgt(f'macrodetails/universal-{s}-{a}-averagemuscle-minweight')*thin)*k*q
    for n,k in extra: V=V+tgt(n)*k
    return V,F,G,T,FT
V,F,G,T,FT=person()
import collections; print({k:v for k,v in collections.Counter(G).items() if v>60 or 'joint' not in k})
b=[f for f,g in zip(F,G) if g=='body']; h=[f for f,g in zip(F,G) if g=='helper-tights']
print(V[:13380].min(0),V[:13380].max(0))
B,names,W=rig(V); print(names)
for k in ('thigh_l','calf_l','upperarm_l','lowerarm_l'): print(k,np.linalg.norm(B[k]['h']-B[k]['t']).round(3),B[k]['h'].round(3),B[k]['t'].round(3))
look.clear(); look.light(); o=look.mesh('b',V,b,(.7,.5,.4)); o2=look.mesh('t',V+np.array([1.7,0,0]),h,(.8,.8,.82))
look.shot([((.85,-6,.9),(.85,0,.85),-3.4),((.85,6,.9),(.85,0,.85),-3.4)],'/tmp/t1.jpg',(850,470)); print(time.time()-t)
