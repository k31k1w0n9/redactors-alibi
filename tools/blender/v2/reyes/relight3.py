"""same idea as for Marsh: corrects my own paint for the game's lamp, measured against my own paint"""
from build3 import *; from scipy.ndimage import binary_erosion
BXR=(340,285,660,612); S=1920/1344; N=['skin','hair','hands','suit','eye']; COL=['#FF0000','#00FF00','#0000FF','#FFFF00','#FF00FF']
def scene(ids):
    bpy.ops.wm.read_factory_settings(use_empty=True); M_={}
    def em(n,c): m=bpy.data.materials.new(n); m.use_nodes=True; b=next(x_ for x_ in m.node_tree.nodes if x_.type=='BSDF_PRINCIPLED'); b.inputs['Base Color'].default_value=(0,0,0,1); b.inputs['Specular IOR Level'].default_value=0; b.inputs['Emission Color'].default_value=(*c,1); b.inputs['Emission Strength'].default_value=1; return m
    for n,c in zip(N,COL): M_[n]=em(n,[int(c[i:i+2],16)/255 for i in (1,3,5)]) if ids else h2.flatm(n,TX+f'r3_{n}.png',True)
    bk=em('bk',(0,0,0))
    for p in ('head','hair','suit','hands','glasses'):
        for o in fetch(p): o.data.materials.clear(); o.data.materials.append(bk if p=='glasses' or 'Clip' in o.name else M_['eye' if 'Eye' in o.name else 'skin' if p=='head' else p])
if sys.argv[1]=='paint':
    scene(False); mview.setup(res=(1920,1080),crop=BXR,samples=4,out='/tmp/mm/r3_paint.png',lights=False); scene(True); bpy.data.worlds.new('q'); mview.setup(res=(1920,1080),crop=BXR,samples=4,out='/tmp/mm/r3_id.png',lights=False)
else:
    rd=lambda f:np.asarray(Image.open(f).convert('RGB'),float); P=rd('/tmp/mm/r3_paint.png')/255; I=rd('/tmp/mm/r3_id.png'); H,W=P.shape[:2]; x0,y0=int(round(BXR[0]*S)),int(round(BXR[1]*S)); G=np.asarray(Image.open(sys.argv[2]).convert('RGB').resize((1920,1080),Image.LANCZOS),float)[y0:y0+H,x0:x0+W]/255; f=float(sys.argv[3]); R0='/home/user/work/ratio3.npz'; old=dict(np.load(R0)) if os.path.exists(R0) and 'new' not in sys.argv else {}; out={}
    for n,c in zip(N,COL):
        cc=np.array([int(c[i:i+2],16) for i in (1,3,5)],float); m=binary_erosion(np.abs(I-cc).max(2)<60,iterations=2)
        if m.sum()<15: out[n]=old.get(n,np.zeros((H,W,3))); print(n,'too small'); continue
        r=np.log((h2.lin(P)+.0012)/(h2.lin(G)+.0012)).clip(-1.6,1.6); sg=dict(skin=7,hair=8,hands=9,suit=11,eye=6)[n]; w=gf(m.astype(float),sg)+1e-6; R=np.stack([gf(r[...,k]*m,sg)/w for k in range(3)],-1); far=gf(m.astype(float),60)+1e-9; F=np.stack([gf(r[...,k]*m,60)/far for k in range(3)],-1); a=np.clip(w*4,0,1)[...,None]; R=R*a+F*(1-a); new=old.get(n,np.zeros_like(R))+R*f; mm=np.array([new[...,k][m].mean() for k in range(3)]); new=mm+(new-mm).clip(-.75,.75); 
        if n=='hair': k=new.mean(2,keepdims=True); new=k+(mm-mm.mean())*.5
        out[n]=new; print(n,'mean error x',np.exp(np.array([r[...,k][m].mean() for k in range(3)])).round(2),'spread',round(float(r[m].std()),2))
    np.savez_compressed(R0,**out)
