import sys; sys.path.insert(0,'/home/user/work/src')
from lib import *; import models as mo, dressing as dr, clues as cl, shade_tex, json
OUT='/home/user/work/glb'; only=sys.argv[1:]; st={}
def go():
    m=mo.M(); d=dr.D(); d['gapdark']=m['gasket']; cl.C(d,m); a,b=shade_tex.glow()
    m['shade']=mat('RedShadeGlass',color='#8C090C',rough=.42,spec=.12,emis_tex=a,estr=.75,double=True); m['shadein']=mat('RedShadeInside',color='#D9564A',rough=.5,emis_tex=b,estr=1.0)
    m['glass']=mat('FlutedGlass',color='#A9C3D2',rough=.16,alpha=.35); return m,d
L=[(mo,n) for n in 'lamp pendant desk chair switch cabinet partition'.split()]+[(dr,n) for n in 'paperstack fedora recorder notebook folder ashtray mug bottle blotter phone door'.split()]
L+=[(cl,n) for n in 'p02 p03 p04 cupboard gamedesk baydesk baycabinet baydoor bayframe'.split()]
cl.mo_cab=mo.cabinet
cl.gamedesk=lambda d,m: mo.desk(m,2.08,.96,.745,slot=True)
for mod,n in L:
    if only and n not in only: continue
    reset(); m,d=go(); f=getattr(mod,n); r=f(m) if mod is mo else f(d,m) if n in('p04','gamedesk','baydesk','baycabinet','baydoor','bayframe') else f(d); obs=[r] if not isinstance(r,tuple) else [r[0],*r[1]]
    fn=obs[0].name.replace('_frame','')+'.glb'
    bpy.ops.export_scene.gltf(filepath=f'{OUT}/{fn}',export_format='GLB',export_yup=True,export_apply=True,export_tangents=True,export_image_format='AUTO',export_animations=False)
    dm=[max(o.dimensions[i] for o in obs) for i in range(3)]; st[fn]=dict(tris=sum(tris(o) for o in obs),size_m=[round(x,3) for x in dm],kb=os.path.getsize(f'{OUT}/{fn}')//1024); print('OK',fn,st[fn])
json.dump(st,open(f'{OUT}/stats_{"_".join(only) or "all"}.json','w'),indent=1)
