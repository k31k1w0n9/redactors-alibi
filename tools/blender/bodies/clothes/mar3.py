"""soft shade and colours for Sterling's clothes"""
from parts import *; import pickle,paint
d=pickle.load(open('mar_parts.pkl','rb')); PA=d['parts']; G=Ground(d['body'],*[(p['V'],p['F']) for p in PA if p['kind'] not in('button','trim')]); COL=dict(suit=('#33323A','#4D4C56','#121217'),cotton=('#D6DBDA','#EEF1EE','#74818B'),trim=('#0C0C0F','#1D1D23','#050506'),skin=('#CFA586','#DDB698','#6E4C3B'),button=('#17171B','#33333B','#08080A'))
for p in PA:
    V,N=p['V'],p['N']; s=shade(V,N,G); s=s if p['kind']=='button' else .5*s+.5*(lap(p['F'],len(V))@s); p['col']=paint.tone(*COL[p['kind']],V,N,s,p.get('seam',0.)); p['s']=s
    if p['kind']=='skin': p['col']=np.tile(np.array([.824,.675,.553]),(len(V),1)) # the same as the painted skin above it
pickle.dump(d,open('mar_done.pkl','wb'))
