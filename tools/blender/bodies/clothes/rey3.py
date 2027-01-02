"""soft shade and colours for Reyes's clothes"""
from parts import *; import pickle,paint
d=pickle.load(open('rey_parts.pkl','rb')); PA=d['parts']; G=Ground(d['body'],*[(p['V'],p['F']) for p in PA if p['kind']!='button']); COL=dict(suit=('#38383E','#525158','#131318'),cotton=('#A9BDCD','#C9D7E0','#56697C'),tie=('#DADADA','#FFFFFF','#4A4A4A'),button=('#1E2026','#3A3E48','#0C0D10'))
for p in PA:
    V,N=p['V'],p['N']; s=shade(V,N,G); s=s if p['kind']=='button' else .5*s+.5*(lap(p['F'],len(V))@s); c=paint.tone(*COL[p['kind']],V,N,s,p.get('seam',0.)); p['col']=c; p['s']=s
pickle.dump(d,open('rey_done.pkl','wb'))
