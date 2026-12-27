"""paints a face on the skin of a head: tones from the real bones (shade.py), then a few drawn lines and flat shapes"""
from base import *; sys.path.insert(0,'/root/work/faces'); from chisel import *; from shade import *; from eyehole import opening; import drawn_paint as DP
import scipy.sparse as sp; from scipy.ndimage import map_coordinates,distance_transform_edt as dte
rgb=DP.rgb; TRI,BAR,ON=PL['tri'],PL['bar'].astype(float),PL['on']
def tex(A,F): return np.einsum('nk,nk...->n...',BAR,np.asarray(A,float)[F[TRI]])
# the skin: from the lightest to the darkest flat tone
SKIN=dict(hi='#EAC29E',light='#DCB08F',half='#CB9C7C',warm='#AE7C62',shade='#8C614D',dark='#684737',deep='#3A251D',line='#1C0F0B',red='#C76F54',cool='#8F857D',lip='#97574A',lipd='#5E352C')
class Paint:
    def __init__(s,V,F,EY,topo,L,skin=None,planes=(40,.22),extra=None,mirror=1):
        s.V,s.F,s.EY,s.T=V,F,EY,topo; s.c=dict(SKIN,**(skin or {})); s.P=tex(V,F); s.M={k:tex(v,F) for k,v in masks().items()}; sun,op,n,N=light(V,F,topo,L,True,extra=extra,sr=planes[1],rounds=planes[0]); keep=np.clip(masks()['ear'],0,1)
        s.sunv=topo.smooth(sun,14,.6); s.openv=topo.smooth(op,8,.6); s.nv=topo.smooth(n,5,.6); L=nz(np.array(L,float)); s.L=L; s.lam=tex(np.clip(s.nv@L,-1,1),F); s.sun=tex(s.sunv,F); s.open=tex(s.openv,F); s.N=nz(tex(N,F)); s.n=nz(tex(s.nv,F)); s.up=s.n[:,1]; s.bend=tex(curve(V,topo,3),F)
        s.u=-s.P[:,0]*1e3; s.y=s.P[:,1]*1e3; s.front=sm(.10,.32,-s.N[:,2]); s.a=np.ones((len(s.P),3))*rgb(s.c['light'])
    def put(s,col,k,o=1.):
        k=np.clip(np.asarray(k)*o,0,1)[:,None]; s.a=s.a*(1-k)+rgb(s.c.get(col,col))*k
    def tones(s,under=1.,cut=.20,e=.05,half=.56,blush=.8,beard=0.,soft=.16):
        lit=sm(.5-.18,.5+.18,s.sun)*sm(cut-e,cut+e,s.lam); o=s.open; a,b=s.islands(cut); lit=np.maximum(lit,a)*(1-b)
        s.bag=np.max([sm(-7.5,-10,(s.P[:,1]-c[1])*1e3)*sm(-23,-18.5,(s.P[:,1]-c[1])*1e3)*sm(21,14,np.abs(s.P[:,0]-c[0]*1.02)*1e3)*sm(.0,-.03,s.P[:,2]) for c,r in s.EY],0); lit=np.maximum(lit,s.bag*under); o=np.maximum(o,s.bag*under*.75); s.lit=lit     # the brow throws no spot on the skin under the eye
        s.put('half',1-sm(half-soft,half+soft,s.lam),.9); s.put('half',1-sm(.52,.80,o),.7); s.put('hi',sm(.80,.95,s.lam)*sm(.80,.97,o),.85)
        # warm places of the living face: cheeks, nose, ears. Under the light side only a breath of it
        ax=np.abs(s.u); zone=lambda x,y,rx,ry:np.exp(-(((ax-x)/rx)**2+((s.y-y)/ry)**2))*sm(.03,-.03,s.P[:,2])
        s.put('red',zone(37,1,14,12),.26*blush); s.put('red',s.M['nose']*sm(-.09,-.11,s.P[:,2]),.42*blush); s.put('red',s.M['ear'],.38*blush)
        if beard: s.put('cool',np.clip(sm(-4,-18,s.y)*sm(-95,-70,s.y)*sm(.02,-.01,s.P[:,2])*sm(.95,.7,s.M['lips']),0,1),beard)
        s.warmth=s.a.copy(); sh=1-lit; base=s.a.copy(); amb=.55*(.5+.5*s.up)+.45*o; S=np.ones_like(s.a)*rgb(s.c['shade']); k=(1-sm(.34,.56,amb))[:,None]; S=S*(1-k)+rgb(s.c['dark'])*k; k=(sm(.68,.86,amb))[:,None]; S=S*(1-k*.8)+rgb(s.c['warm'])*k*.8
        b=s.n@nz(np.array([.80,.02,-.60])); k=(sm(.52,.78,b)*sm(-.10,.12,s.up)*sm(.55,.75,o))[:,None]; S=S*(1-k*.85)+rgb(s.c['warm'])*k*.85; k=(1-sm(.14,.44,b))[:,None]*sm(.03,-.02,s.P[:,2])[:,None]; S=S*(1-k*.6)+rgb(s.c['dark'])*k*.6     # weak light from the other side: the cheekbone and the jaw stay readable in the shade
        S=S*(.80+.20*base/rgb(s.c['light'])); s.a=base*(1-sh[:,None])+S*sh[:,None]
        s.put('warm',np.exp(-((lit-.5)/.22)**2),.45)                                    # the thin warm edge between light and shade
        s.put('deep',1-sm(.10,.30,o),.85); s.put('dark',(1-sm(.28,.46,o))*(1-.7*sm(1.7,1.3,np.min([np.linalg.norm(s.P-c,axis=1)/r for c,r in s.EY],0))),.55)
    def islands(s,cut,small=(2.2,1.6)):
        """a small loose spot of shade in the light, or of light in the shade, reads as a stain: it goes. (add light, take light) per dot of the picture. small in cm2"""
        from scipy.sparse.csgraph import connected_components as cc; V,F=s.V,s.F; on=(s.sunv>.5)&((s.nv@s.L)>cut); e=np.concatenate([F[:,[0,1]],F[:,[1,2]],F[:,[2,0]]]); n=len(V); _,ar=s.T.fn(V); A=np.zeros(n); np.add.at(A,F.ravel(),np.repeat(ar/3,3)); R=[]
        for want,lim in zip((False,True),small):
            q=e[(on[e[:,0]]==want)&(on[e[:,1]]==want)]; k,l=cc(sp.coo_matrix((np.ones(len(q)),(q[:,0],q[:,1])),(n,n)),directed=False); size=np.bincount(l,A); m=(on==want)&(size[l]<lim*1e-4)&(V[:,2]<.02)&(masks()['ear']<.1); m=m.astype(float); m=np.maximum(m,(s.T.avg@m>0)&(m<1)); m=np.maximum(m,(s.T.avg@m>0)&(m<1)); R.append(tex(m,F))
        return R
    def creases(s,at=.10,w=.05,strong=.8,where=None):
        """a dark line only where the skin really folds, and only on the face and the ears"""
        f=sm(.0,-.02,s.P[:,2])*sm(-74,-66,s.y); f=np.maximum(f*(1-s.M['ear']),s.M['ear']*.75); f=f if where is None else f*where; f=f*np.min([sm(1.25,1.75,np.linalg.norm((s.P-c)*[.72,1,1],axis=1)/r) for c,r in s.EY],0); s.put('dark',sm(at,at+w,s.bend)*f,strong); s.put('line',sm(at*2.2,at*3.2,s.bend)*f,strong*.8)
    def flat(s,img,box,K):
        """a drawing in mm on the front view"""
        U0,U1,Y0,Y1=box; return map_coordinates(img,[(Y1-s.y)*K-.5,(s.u-U0)*K-.5],order=1,mode='constant')*s.front
    BOX=(-75,75,-75,95); KK=10
    def poly(s,P,b=.35,round_=True):
        from PIL import Image,ImageDraw,ImageFilter; U0,U1,Y0,Y1=s.BOX; im=Image.new('L',((U1-U0)*s.KK,(Y1-Y0)*s.KK),0); q=DP.curve(P,10,True) if round_ else P; ImageDraw.Draw(im).polygon([((x-U0)*s.KK,(Y1-y)*s.KK) for x,y in q],fill=255); return s.flat(np.asarray(im.filter(ImageFilter.GaussianBlur(b*s.KK)),float)/255,s.BOX,s.KK)
    def stroke(s,P,w,b=.22):
        from PIL import Image,ImageDraw,ImageFilter; U0,U1,Y0,Y1=s.BOX; im=Image.new('L',((U1-U0)*s.KK,(Y1-Y0)*s.KK),0); d=ImageDraw.Draw(im); q=DP.curve(P,40); ws=np.interp(np.linspace(0,1,len(q)),np.linspace(0,1,len(w)),w)
        for (x,y),r in zip(q,ws): r=r*s.KK/2; x=(x-U0)*s.KK; y=(Y1-y)*s.KK; d.ellipse((x-r,y-r,x+r,y+r),fill=255)
        return s.flat(np.asarray(im.filter(ImageFilter.GaussianBlur(b*s.KK)),float)/255,s.BOX,s.KK)
    def eyes(s,lash=2.2,wing=1.5,low=.9,fold=.8):
        s.eye=[]
        for c,r in s.EY:
            X,up,lo=opening(s.V,s.F,(c,r)); u=-X*1e3; up=up*1e3; lo=lo*1e3; o=np.argsort(u); u,up,lo=u[o],up[o],lo[o]; sg=np.sign(-c[0]); # sg +1: his left eye, right in the picture. The outer corner lies at the end with the larger |u|
            i=np.linspace(0,len(u)-1,9).round().astype(int); U=np.c_[u[i],up[i]+lash*.30]; D=np.c_[u[i],lo[i]-low*.35]; out=-1 if sg>0 else 0
            W=[.5,.8,1.,1.05,1.05,1.05,1.05,1.05,1.] if sg>0 else [1.,1.05,1.05,1.05,1.05,1.05,1.,.8,.5]; e=U[out]+[sg*wing,-.35*wing]; pts=[tuple(a) for a in U]; pts=pts+[tuple(e)] if sg>0 else [tuple(e)]+pts; W=W+[.45] if sg>0 else [.45]+W
            s.put('line',s.stroke(pts,[lash*a for a in W]),.97); m=[tuple(a) for a in D]; W2=[.3,.4,.6,.8,.9,1.,1.,.9,.6]; s.put('dark',s.stroke(m,[low*a for a in (W2 if sg>0 else W2[::-1])],.3),.75)
            if fold: s.put('dark',s.stroke([(a,b+lash*.5+3.0) for a,b in U[1:-1]],[.2,.7,.9,1.,.9,.7,.3],.3),fold*.6)
            s.eye.append(dict(u=u,up=up,lo=lo,sg=sg,c=c,r=r))
    def lips(s,k=.9,line=1.):
        m=np.clip(s.M['lips'],0,1); f=s.front*sm(-.066,-.080,s.P[:,2]); s.put('lip',sm(.35,.62,s.M['up'])*f,k*.95); s.put('lip',sm(.35,.62,s.M['low'])*f,k*.62)
        # the line between the lips: the deepest place of every column
        v=masks(); V=s.V; ok=(v['up']>.4); ok2=(v['low']>.4); X=np.linspace(-.0243,.0243,27); L=[]
        for x in X:
            a=V[ok&(np.abs(V[:,0]-x)<.0015)&(V[:,2]<-.07)]; b=V[ok2&(np.abs(V[:,0]-x)<.0015)&(V[:,2]<-.07)]
            if len(a) and len(b): L.append((-x*1e3,(a[:,1].min()+b[:,1].max())/2*1e3))
        L=sorted(L); s.mouth=L; i=np.linspace(0,len(L)-1,9).round().astype(int); s.put('line',s.stroke([L[j] for j in i],[line*a for a in (.7,1.2,1.4,1.5,1.4,1.5,1.4,1.2,.7)],.22),.95)
    def brow(s,P,col,k=.96,b=.3):
        """P for the right side of the picture, mirrored for the other"""
        for q in (P,[(-x,y) for x,y in P]): s.put(col,s.poly(q,b),k)
    def save(s,out):
        im=np.zeros((TEX*TEX,3)); im[ON]=s.a; have=np.zeros(TEX*TEX,bool); have[ON]=True; i=dte(~have.reshape(TEX,TEX),return_distances=False,return_indices=True); im=im.reshape(TEX,TEX,3)[i[0],i[1]]; Image_(im).save(out)
def Image_(a):
    from PIL import Image; return Image.fromarray(a.clip(0,255).astype(np.uint8))
def view(items,out,size=(420,480),cy=.024,sc=.31,degs=(0,42,-42,90),samples=6,glow=1.):
    """pictures without any lamp: only the paint. items: list of rows, each = (name, list of (V,F,uv or None,picture or colour))"""
    import look,math; from PIL import Image,ImageDraw; R=[]; Z=lambda v:np.stack([v[:,0],-v[:,2],v[:,1]],1)
    for name,parts in items:
        look.clear(); sc_=bpy.context.scene; w=bpy.data.worlds.new('w'); sc_.world=w; w.use_nodes=True; bg=next(n for n in w.node_tree.nodes if n.type=='BACKGROUND'); bg.inputs[0].default_value=(.045,.07,.10,1)
        for k,(v,f,uv,t) in enumerate(parts):
            a=bpy.data.materials.new('m'); a.use_nodes=True; nt=a.node_tree; nt.nodes.clear(); o=nt.nodes.new('ShaderNodeOutputMaterial'); e=nt.nodes.new('ShaderNodeEmission'); nt.links.new(e.outputs[0],o.inputs[0])
            if isinstance(t,str) and not t.startswith('#'): i=nt.nodes.new('ShaderNodeTexImage'); i.image=bpy.data.images.load(t); nt.links.new(i.outputs[0],e.inputs[0])
            else: e.inputs[0].default_value=(*((np.array(rgb(t))/255)**2.2),1)
            m=bpy.data.meshes.new('h'); m.from_pydata(Z(v).tolist(),[],np.asarray(f).tolist()); m.polygons.foreach_set('use_smooth',[True]*len(f))
            if uv is not None: l=m.uv_layers.new(name='UVMap'); l.data.foreach_set('uv',np.asarray(uv,float).ravel())
            m.materials.append(a); ob=bpy.data.objects.new('h',m); sc_.collection.objects.link(ob)
        cams=[((2*math.sin(math.radians(d)),2*math.cos(math.radians(d)),cy),(0,0,cy),-sc) for d in degs]; look.shot(cams,'/tmp/_pv%d.png'%os.getpid(),size,samples); im=Image.open('/tmp/_pv%d.png'%os.getpid()).convert('RGB'); ImageDraw.Draw(im).text((8,8),name,fill=(255,230,120)); R.append(im)
    W=Image.new('RGB',(R[0].width,sum(r.height for r in R))); y=0
    for r in R: W.paste(r,(0,y)); y+=r.height
    W.save(out,quality=93)
def ball(c,r):
    a=np.linspace(0,np.pi*.62,26); b=np.linspace(0,2*np.pi,48,endpoint=False); A,B=np.meshgrid(a,b,indexing='ij'); d=np.stack([np.sin(A)*np.cos(B),np.sin(A)*np.sin(B),-np.cos(A)],-1); v,f=grid(d,True); f=np.array(f); uv=np.stack([.5-.5*v[:,0],.5+.5*v[:,1]],1); return c+v*r*.985,f,uv[f].reshape(-1,2)
