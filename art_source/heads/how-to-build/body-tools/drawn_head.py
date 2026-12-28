"""Heads in the drawn style of our other people, made the same way as Reyes and Victor (tools/blender/v2/reyes, victor_novak):
a plain smooth head, a face painted by hand in a few flat planes with clear edges, light that is almost flat (the paint carries it), and hair as one solid shape.
Every shape of paint is a polygon that I drew, in millimetres on the front view of the plain head. Paint first on the plain head, then bend it: the paint stays where it belongs."""
import sys,os; from old_head import *; from teacher import VARGA
BASE_=[x for x in VARGA['extra'] if x[0].split('/')[0] in ('torso','legs','arms','buttocks')]
def person(extra,old=.35,k=None):
    kw=dict(VARGA); kw.pop('high'); kw['old']=old; kw['extra']=BASE_+list(extra); return Person(scale=k,**kw)
K_=Person(**VARGA).k
PLAIN=[('neck/measure-neck-circ-decr',.3)]
def solid_mesh(V,F,W=None): return subdiv(V,F,W,2)
class Plain:
    """the plain head: the places on the picture, and where each point of the picture lies"""
    def __init__(s):
        p=person(PLAIN,k=K_); s.p=p; h=p.J['head']; s.ix=[i for i,(f,g) in enumerate(zip(p.F,p.G)) if g=='body' and all(p.V[j,1]>h[1]-.17 and abs(p.V[j,0])<.12 for j in f)]; s.f=[p.F[i] for i in s.ix]
        V,F,L,U=smooth_uv(p,s.f,[p.FT[i] for i in s.ix]); s.U,s.is_main,s.is_neck=pack_uv(V-h,F,L,U); s.V=V-h; s.F=F; s.L=L; OldHead.texels(s); s.at_=lambda A:OldHead.at_(s,A)
if __name__=='__main__':
    P=Plain(); np.savez('/root/work/mh/dh/plain.npz',V=P.V,F=P.F,L=P.L,U=P.U,tri=P.tri,bar=P.bar,on=P.on); g=groups(); print('eyes',[P.p.V[g[f'helper-{q}-eye']].mean(0)-P.p.J['head'] for q in 'rl'],P.V.min(0),P.V.max(0))
    import look; look.clear(); look.light(); Z=lambda v:np.stack([-v[:,0],v[:,2],v[:,1]],1); look.mesh('h',Z(smooth(P.V,P.F,10,.5)),P.F,(.75,.68,.62)); look.shot([((0,-2,.03),(0,0,.03),-.30),((-2,0,.03),(0,0,.03),-.30)],'/tmp/dh_plain.png',(900,900),12)
    from PIL import Image,ImageDraw; im=Image.open('/tmp/dh_plain.png'); d=ImageDraw.Draw(im)
    for m in range(-150,151,10):
        c=(255,255,0) if m%50==0 else (60,90,90)
        for ox in (450,1350): d.line((ox+m*3,0,ox+m*3,900),fill=c)
        y=450-(m-30)*3; d.line((0,y,1800,y),fill=c); d.text((2,y),str(m),fill=(255,255,0)); d.text((902,y),str(m),fill=(255,255,0)); d.text((450+m*3,2),str(m),fill=(255,255,0)); d.text((1350+m*3,2),str(m),fill=(255,255,0))
    im.save('/tmp/dh_plain.png')
