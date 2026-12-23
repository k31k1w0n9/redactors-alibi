import json,sys,copy
import rbase as R; from rbase import *
arm,B,P=load(); hb=M.weld(P['Reyes_Body']); co0=hb['co'].copy(); W=hb['w']; N=hb['names']; import copy
cfg=dict(r=dict(R.POSE['r'],wrist=(-.185,-.330,DZ+.028),fingers=(.62,-.78,.0),spread=dict(index=5,pinky=-7)),l=dict(R.POSE['l'],wrist=(.190,-.330,DZ+.028),fingers=(-.80,-.60,.0),spread=dict(index=-5,pinky=7)))
J={'index':[-4,-16,-12],'middle':[-6,-18,-12],'ring':[-6,-18,-12],'pinky':[-4,-16,-12],'thumb':[-6,-6,-6]}
for s in 'rl': cfg[s]['curl']={k:list(v) for k,v in J.items()}
tgt={'index':-.0015,'middle':-.0015,'ring':-.0015,'pinky':-.0012,'thumb':-.001}
def low():
    D=M.pose(B,cfg); h=dict(hb); h['co']=co0.copy(); M.skin(h,D); c=h['co']; return {(f,s,k):c[W[:,N.index(f'{f}_0{k}_{s}')]>.5][:,2].min()-DZ for f in J for s in 'rl' for k in (1,2,3)},c
for it in range(14):
    L,c=low()
    for f in J:
        for s in 'rl':
            e=tgt[f]-min(L[f,s,3],L[f,s,2]+0.0); g=min(6,max(-6,e*1000*.45)); cfg[s]['curl'][f][0]-=g*(1 if f!='thumb' else 1)
L,c=low()
for s in 'rl': print(s,{f:[round(x,1) for x in cfg[s]['curl'][f]] for f in J},[round(L[f,s,k]*1000,1) for f in J for k in(1,2,3)],'palm',round(1000*(c[W[:,N.index('hand_'+s)]>.5][:,2].min()-DZ),1))
json.dump({s:{k:cfg[s][k] for k in('wrist','fingers','curl','spread')} for s in 'rl'},open('/tmp/mm/pose3.json','w'))
