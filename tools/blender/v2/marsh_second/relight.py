"""My paint is meant to be seen as painted. The game's lamp makes some parts lighter or darker, so this measures the difference
(real game picture against my own painted parts, never against the target picture) and gives every material a soft correction map.
relight.py paint            -> renders my painted parts and a part-number picture
relight.py fit shot.png     -> updates ratio.npz"""
from parts import *; import head2 as h,mview; from lib import mat; from scipy.ndimage import gaussian_filter as gf,binary_erosion
BXR=(372,212,704,640); S=1920/1344; NAMES_=['skin','hair','hands','coat','case','eye']; COL=['#FF0000','#00FF00','#0000FF','#FFFF00','#00FFFF','#FF00FF']
def scene(ids):
    bpy.ops.wm.read_factory_settings(use_empty=True); T=h.TEX
    if ids:
        M={}
        for n,c in zip(NAMES_,COL):
            m=bpy.data.materials.new(n); m.use_nodes=True; b=next(x for x in m.node_tree.nodes if x.type=='BSDF_PRINCIPLED'); b.inputs['Base Color'].default_value=(0,0,0,1); b.inputs['Specular IOR Level'].default_value=0; b.inputs['Emission Color'].default_value=(*[int(c[i:i+2],16)/255 for i in (1,3,5)],1); b.inputs['Emission Strength'].default_value=1; M[n]=m
    else: M={n:h.flatm(n,T+f'm2_{n}.png',True) for n in NAMES_}
    for p in ('head','hair','hands','coat','case'):
        for o in fetch(p): o.data.materials.append(M['eye' if 'Eye' in o.name else 'skin' if p=='head' else p])
def shoot(out):
    mview.setup(res=(1920,1080),crop=BXR,samples=4,out=out,lights=False)
if sys.argv[1]=='paint':
    scene(False); shoot('/tmp/mm/rl_paint.png'); scene(True); bpy.data.worlds.new('q'); shoot('/tmp/mm/rl_id.png')
else:
    P=np.asarray(Image.open('/tmp/mm/rl_paint.png').convert('RGB'),float)/255; I=np.asarray(Image.open('/tmp/mm/rl_id.png').convert('RGB'),float); H,W=P.shape[:2]; x0,y0=int(round(BXR[0]*S)),int(round(BXR[1]*S)); G=np.asarray(Image.open(sys.argv[2]).convert("RGB").resize((1920,1080),Image.LANCZOS),float)[y0:y0+H,x0:x0+W]/255
    f=float(sys.argv[3]) if len(sys.argv)>3 else 1.; old=dict(np.load('/home/user/work/ratio.npz')) if os.path.exists('/home/user/work/ratio.npz') and 'new' not in sys.argv else {}; out={}; xs=np.arange(W)/S+BXR[0]
    for n,c in zip(NAMES_,COL):
        cc=np.array([int(c[i:i+2],16) for i in (1,3,5)],float); m=(np.abs(I-cc).max(2)<60); m&=(xs>397)[None]|(n!='coat'); m=binary_erosion(m,iterations=2)
        if m.sum()<30: continue
        lp,lg=h.lin(P)+.0012,h.lin(G)+.0012; r=np.log(lp/lg).clip(-1.6,1.6); sg=dict(skin=7,hair=8,hands=6,coat=11,case=25,eye=6)[n]; w=gf(m.astype(float),sg)+1e-6; R=np.stack([gf(r[...,k]*m,sg)/w for k in range(3)],-1); far=gf(m.astype(float),60)+1e-9; F=np.stack([gf(r[...,k]*m,60)/far for k in range(3)],-1); a=np.clip(w*4,0,1)[...,None]; R=R*a+F*(1-a); mean=np.array([r[...,k][m].mean() for k in range(3)])
        lum=R.mean(2,keepdims=True); R=lum+(R-lum)*(.25 if n=='hair' else 1.); new=old.get(n,np.zeros_like(R))+R*f; g=new.mean((0,1),keepdims=True); mm=np.array([new[...,k][m].mean() for k in range(3)]); new=mm+(new-mm).clip(-.75,.75)
        if n=='hair': k=new.mean(2,keepdims=True); new=k+(mm-mm.mean())*.35
        out[n]=new; print(n,'mean error x',np.exp(mean).round(2),'spread',round(float(r[m].std()),2))
    np.savez_compressed('/home/user/work/ratio.npz',**out)
