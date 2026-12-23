"""view.py out x0 y0 x1 y1 k h [emit]"""
from parts import *; import head2 as h; from lib import mat,box
a=sys.argv; em='emit' in a; bpy.ops.wm.read_factory_settings(use_empty=True); T=h.TEX
S=h.flatm('MarshSkin',T+'m2_skin.png',em); E=h.flatm('MarshEye',T+'m2_eye.png',em,.12,.5); HM=h.flatm('MarshHair',T+'m2_hair.png',em,.5,.3); CM=h.flatm('MarshCloth',T+'m2_coat.png',em,.85,.15)
HN=h.flatm('MarshHandSkin',T+'m2_hands.png',em) if os.path.exists(T+'m2_hands.png') else mat('hs',color='#C9A48C',rough=.7)
for o in fetch('head'): o.data.materials.append(E if 'Eye' in o.name else S)
for o in fetch('hair'): o.data.materials.append(HM)
for o in fetch('hands'): o.data.materials.append(HN)
for o in fetch('coat'): o.data.materials.append(CM)
PM=mat('CaseSheets',color='#77828A',rough=.9); FM=h.flatm('CaseCover',T+'m2_case.png',em,.85,.15); LB=mat('CaseLabel',color='#D0D3D0',rough=.9)
for o in fetch('case'): o.data.materials.append(PM if 'Sheet' in o.name else LB if 'Label' in o.name else FM)
box('desk',(3,.67,.06),(-.75,-.448,.978),mat('desk',color='#3A4650',rough=.7),0)
look(tuple(int(v) for v in a[2:6]),float(a[6]),a[1],samples=5,h=int(a[7]))
