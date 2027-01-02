"""soft shade and colours for Leah's clothes"""
from parts import *; import pickle,paint
d=pickle.load(open('leah_parts.pkl','rb')); PA=d['parts']; G=Ground(d['body'],d['book'],*[(p['V'],p['F']) for p in PA if p['kind']!='button']); COL=dict(knit=('#C08A2E','#DDAA4E','#6E4A1C'),rib=('#B27E28','#CF9A42','#64421A'),wool=('#33404F','#465668','#121A24')); COT=('#D8DEDF','#EEF1F0','#76868F')
for p in PA:
    V,N=p['V'],p['N']; s=shade(V,N,G); s=s if p['kind']=='button' else .5*s+.5*(lap(p['F'],len(V))@s); C=COT if p['kind']=='cotton' else COL.get(p['kind'],('#5A3A1A','#8A6032','#2E1C0E'))
    if p['name'].startswith('small'): C=('#C9CFD0','#F4F5F3','#6F7E87')
    c=paint.tone(*C,V,N,s,p.get('seam',0.)); 
    if 'fold' in p: c=mix(c,rgb('#121A24'),.55*sm(.80,1.,p['fold'])*0+.35*sm(.12,0,p['fold']))
    p['col']=c; p['s']=s; print(p['name'],s.min().round(2),np.median(s).round(2),s.max().round(2))
pickle.dump(d,open('leah_done.pkl','wb'))
