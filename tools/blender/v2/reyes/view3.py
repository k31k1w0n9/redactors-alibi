"""view3.py out x0 y0 x1 y1 k h [emit]"""
from build3 import *; from lib import mat,box
a=sys.argv; em='emit' in a; bpy.ops.wm.read_factory_settings(use_empty=True); fl=h2.flatm
S=fl('ReyesSkin',TX+'r3_skin.png',em); E=fl('ReyesEye',TX+'r3_eye.png',em,.12,.5); H=fl('ReyesHair',TX+'r3_hair.png',em,.5,.3); C=fl('ReyesCloth',TX+'r3_suit.png',em,.85,.15); HN=fl('ReyesHandSkin',TX+'r3_hands.png',em); G=mat('ReyesGlasses',color='#14161A',rough=.35); K=mat('ReyesClip',color='#8E1D22',rough=.4)
for p in ('head','hair','suit','hands','glasses'):
    for o in fetch(p): o.data.materials.clear(); o.data.materials.append(E if 'Eye' in o.name else K if 'Clip' in o.name else dict(head=S,hair=H,suit=C,hands=HN,glasses=G)[p])
box('desk',(3,.67,.06),(-.7,-.448-.06,DZ-.03),mat('desk',color='#3A4650',rough=.7),0)
look(tuple(int(v) for v in a[2:6]),float(a[6]),a[1],samples=6,h=int(a[7]))
