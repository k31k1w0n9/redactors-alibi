"""vm.py who out x0 y0 x1 y1 k h [emit] [grid]: a quick look from the interview camera. Only for me, never a game picture"""
import sys; W=sys.argv[1]; sys.path.insert(0,'/home/user/work/src3')
from build3 import *; from lib import mat
import parts; parts.PD=f'/tmp/mm/{W}/'; a=sys.argv; em='emit' in a; bpy.ops.wm.read_factory_settings(use_empty=True); fl=h2.flatm; T=TX+W
S=dict(head=fl('S',T+'_skin.png',em),hair=fl('H',T+'_hair.png',em,.5,.3),suit=fl('C',T+'_suit.png',em,.85,.15)); E=fl('E',T+'_eye.png',em,.12,.5); G=mat('G',color='#3A3230',rough=.3,metal=.6); BW=mat('B',color='#5E2226',rough=.7); K=fl('K',T+'_cap.png',em,.85,.15) if W=='novak' else BW
for p in ('head','hair','suit','extra','glasses'):
    if not os.path.exists(parts.PD+p+'.pkl') or ('no'+p) in a: continue
    for o in fetch(p): o.data.materials.clear(); o.data.materials.append(E if 'Eye' in o.name else dict(S,extra=K,glasses=G)[p])
look(tuple(int(v) for v in a[3:7]),float(a[7]),a[2],samples=6,h=int(a[8]),g=10 if 'grid' in a else 0)
