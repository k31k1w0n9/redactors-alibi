"""paints a face on the skin of a head: tones from the real bones (shade.py), then a few drawn lines and flat shapes"""
from base import *; sys.path.insert(0,'/root/work/faces'); from chisel import *; from shade import *; from eyehole import opening; import drawn_paint as DP
import scipy.sparse as sp; from scipy.ndimage import map_coordinates,distance_transform_edt as dte
rgb=DP.rgb; TRI,BAR,ON=PL['tri'],PL['bar'].astype(float),PL['on']
def tex(A,F): return np.einsum('nk,nk...->n...',BAR,np.asarray(A,float)[F[TRI]])
# the skin: from the lightest to the darkest flat tone
SKIN=dict(hi='#EAC29E',light='#DCB08F',half='#CB9C7C',warm='#AE7C62',shade='#8C614D',dark='#684737',deep='#3A251D',line='#1C0F0B',red='#C76F54',cool='#8F857D',lip='#97574A',lipd='#5E352C',jaw='#5A3829')
class Paint:
    def __init__(s,V,F,EY,topo,L,skin=None,planes=(40,.22),extra=None,mirror=1):
        s.V,s.F,s.EY,s.T=V,F,EY,topo; s.c=dict(SKIN,**(skin or {})); s.P=tex(V,F); s.M={k:tex(v,F) for k,v in masks().items()}; sun,op,n,N=light(V,F,topo,L,True,extra=extra,sr=planes[1],rounds=planes[0]); keep=np.clip(masks()['ear'],0,1)
        s.sunv=topo.smooth(sun,14,.6); s.openv=topo.smooth(op,8,.6); s.nv=topo.smooth(n,5,.6); L=nz(np.array(L,float)); s.L=L; s.lam=tex(np.clip(s.nv@L,-1,1),F); s.sun=tex(s.sunv,F); s.open=tex(s.openv,F); s.N=nz(tex(N,F)); s.n=nz(tex(s.nv,F)); s.up=s.n[:,1]; s.bend=tex(curve(V,topo,3),F)
        s.E2=sm(.0738,.0768,np.abs(s.P[:,0]))*sm(.3,.5,s.M['ear'])*sm(-.022,-.012,s.P[:,1]); s.EAR=sm(.0722,.0745,np.abs(s.P[:,0]))*sm(-.030,-.020,s.P[:,1])*sm(-.022,-.016,s.P[:,2]); s.u=-s.P[:,0]*1e3; s.y=s.P[:,1]*1e3; s.front=sm(.10,.32,-s.N[:,2]); s.a=np.ones((len(s.P),3))*rgb(s.c['light'])
    def put(s,col,k,o=1.):
        k=np.clip(np.asarray(k)*o,0,1)[:,None]; s.a=s.a*(1-k)+rgb(s.c.get(col,col))*k
    def tones(s,under=1.,cut=.20,e=.05,half=.56,blush=.8,beard=0.,soft=.16,neck=.42,band=None,front=None,back=.85,flat=0.):
        lit=sm(.5-.18,.5+.18,s.sun)*sm(cut-e,cut+e,s.lam); o=s.open; ear=sm(.05,.3,s.M['ear'])
        ear=s.E2*(s.u>0) if band is not None else ear; lit=s.clean(lit)*(1-ear)+lit*ear
        s.bag=np.max([sm(-7.5,-10,(s.P[:,1]-c[1])*1e3)*sm(-23,-18.5,(s.P[:,1]-c[1])*1e3)*sm(21,14,np.abs(s.P[:,0]-c[0]*1.02)*1e3)*sm(.0,-.03,s.P[:,2]) for c,r in s.EY],0); lit=np.maximum(lit,s.bag*under); o=np.maximum(o,s.bag*under*.75); s.sock=np.max([sm(19,13,np.abs(s.P[:,0]-c[0]*.93)*1e3)*sm(13,9,(s.P[:,1]-c[1])*1e3)*sm(-9,-6,(s.P[:,1]-c[1])*1e3)*sm(.0,-.03,s.P[:,2]) for c,r in s.EY],0); o=np.maximum(o,s.sock*.52); 
        if band is not None:      # one long clear edge from the temple over the cheekbone and the jaw to the chin, as in the old drawing of him
            yy,uu=np.array(band)[:,1],np.array(band)[:,0]; o_=np.argsort(yy); g=np.interp(s.y,yy[o_],uu[o_]); inside=sm(-.8,.8,s.u-g); z=sm(.022,.004,s.P[:,2])*(s.y<118)*(1-s.E2*(s.u>0))*sm(-82,-74,s.y); nose=np.zeros(len(s.P)) if front is None else s.poly(front,.7,front=sm(-.070,-.082,s.P[:,2])); top=sm(60,74,s.y)*sm(-52,-42,s.u); face=inside*(1-nose)*(1-.60*top*(1-s.clean(sm(.32,.68,s.sun)))); lit=lit*(1-z)+z*face; o=np.maximum(o,z*inside*(1-nose)*.60)
        s.lit=lit     # the brow throws no spot on the skin under the eye
        s.put('half',1-sm(half-soft,half+soft,s.lam),.9); s.put('half',1-sm(.52,.80,o),.7); s.put('hi',sm(.80,.95,s.lam)*sm(.80,.97,o),.85)
        # warm places of the living face: cheeks, nose, ears. Under the light side only a breath of it
        ax=np.abs(s.u); zone=lambda x,y,rx,ry:np.exp(-(((ax-x)/rx)**2+((s.y-y)/ry)**2))*sm(.03,-.03,s.P[:,2])
        s.put('red',zone(37,1,14,12),.26*blush); s.put('red',s.M['nose']*sm(-.09,-.11,s.P[:,2]),.42*blush); s.put('red',s.M['ear'],.38*blush)
        if beard: s.put('cool',np.clip(sm(-4,-18,s.y)*sm(-95,-70,s.y)*sm(.02,-.01,s.P[:,2])*sm(.95,.7,s.M['lips']),0,1),beard)
        s.warmth=s.a.copy(); sh=1-lit; base=s.a.copy(); amb=.55*(.5+.5*s.up)+.45*o; S=np.ones_like(s.a)*rgb(s.c['shade']); k=(1-sm(.34,.56,amb))[:,None]; S=S*(1-k)+rgb(s.c['dark'])*k; k=(sm(.68,.86,amb))[:,None]; S=S*(1-k*.8)+rgb(s.c['warm'])*k*.8
        b=s.n@nz(np.array([.80,.02,-.60])); k=(sm(.52,.78,b)*sm(-.10,.12,s.up)*sm(.55,.75,o))[:,None]; S=S*(1-k*back)+rgb(s.c['warm'])*k*back; k=(1-sm(.14,.44,b))[:,None]*sm(.03,-.02,s.P[:,2])[:,None]; S=S*(1-k*.6)+rgb(s.c['dark'])*k*.6     # weak light from the other side: the cheekbone and the jaw stay readable in the shade
        S=S*(1-flat)+rgb(s.c['shade'])*flat
        S=S*(.80+.20*base/rgb(s.c['light'])); s.a=base*(1-sh[:,None])+S*sh[:,None]
        s.put('warm',np.exp(-((lit-.5)/.22)**2),.45)                                    # the thin warm edge between light and shade
        s.put('shade',sm(-70,-84,s.y)*sm(-.075,-.055,s.P[:,2]),neck)
        s.put('deep',1-sm(.10,.30,o),.85); s.put('dark',(1-sm(.28,.46,o))*(1-.7*sm(1.7,1.3,np.min([np.linalg.norm(s.P-c,axis=1)/r for c,r in s.EY],0))),.55)
    def clean(s,k,soft=1.0,round_=1.7,small=(1.6,1.0)):
        """light and shade as an artist cuts them: no ragged edge, no loose stains. soft, round_ in mm, small in cm2"""
        from scipy.ndimage import gaussian_filter as G,label; f=s.V[s.F]; a3=np.linalg.norm(np.cross(f[:,1]-f[:,0],f[:,2]-f[:,0]),axis=1); u=PL['U'][PL['L']]; e1=u[:,1]-u[:,0]; e2=u[:,2]-u[:,0]; a2=np.abs(e1[:,0]*e2[:,1]-e1[:,1]*e2[:,0]); face=(f[:,:,2].mean(1)<-.05)&(a2>1e-12); mm=np.sqrt(np.median(a3[face]/a2[face]))*1e3/TEX
        on=np.zeros(TEX*TEX); on[ON]=1; im=np.zeros(TEX*TEX); im[ON]=k; on=on.reshape(TEX,TEX); im=im.reshape(TEX,TEX); blur=lambda q,r:G(q*on,r/mm)/np.maximum(G(on,r/mm),1e-3); b=blur(im,round_)>.5
        for want,lim in zip((False,True),small):
            l,n=label((b==want)&(on>0)); size=np.bincount(l.ravel()); bad=size*mm*mm/100<lim; bad[0]=False; b=np.where(bad[l],not want,b)
        s.mm=mm; return blur(b.astype(float),soft).reshape(-1)[ON].clip(0,1)
    def islands(s,cut,small=(2.2,1.6)):
        """a small loose spot of shade in the light, or of light in the shade, reads as a stain: it goes. (add light, take light) per dot of the picture. small in cm2"""
        from scipy.sparse.csgraph import connected_components as cc; V,F=s.V,s.F; on=(s.sunv>.5)&((s.nv@s.L)>cut); e=np.concatenate([F[:,[0,1]],F[:,[1,2]],F[:,[2,0]]]); n=len(V); _,ar=s.T.fn(V); A=np.zeros(n); np.add.at(A,F.ravel(),np.repeat(ar/3,3)); R=[]
        for want,lim in zip((False,True),small):
            q=e[(on[e[:,0]]==want)&(on[e[:,1]]==want)]; k,l=cc(sp.coo_matrix((np.ones(len(q)),(q[:,0],q[:,1])),(n,n)),directed=False); size=np.bincount(l,A); m=(on==want)&(size[l]<lim*1e-4)&(V[:,2]<.02)&(masks()['ear']<.1); m=m.astype(float); m=np.maximum(m,(s.T.avg@m>0)&(m<1)); m=np.maximum(m,(s.T.avg@m>0)&(m<1)); R.append(tex(m,F))
        return R
    def creases(s,at=.10,w=.05,strong=.8,where=None):
        """a dark line only where the skin really folds, and only on the face and the ears"""
        f=sm(.0,-.02,s.P[:,2])*sm(-74,-66,s.y)*sm(58,50,np.abs(s.u)); f=np.maximum(f*(1-s.M['ear']),s.M['ear']*.75); f=f if where is None else f*where; s.mouthline(); f=f*np.min([sm(6.5,11,np.hypot((np.abs(s.u)-abs(q[0])),s.y-q[1])) for q in (s.mouth[0],s.mouth[-1])],0)*(1-sm(.1,.4,s.M['lips'])); f=f*np.min([sm(1.25,1.75,np.linalg.norm((s.P-c)*[.72,1,1],axis=1)/r) for c,r in s.EY],0); s.put('dark',sm(at,at+w,s.bend)*f,strong); s.put('line',sm(at*2.2,at*3.2,s.bend)*f,strong*.8)
    def flat(s,img,box,K,front=None):
        """a drawing in mm on the front view"""
        U0,U1,Y0,Y1=box; return map_coordinates(img,[(Y1-s.y)*K-.5,(s.u-U0)*K-.5],order=1,mode='constant')*(s.front if front is None else front)
    BOX=(-75,75,-75,95); KK=10
    def poly(s,P,b=.35,round_=True,front=None):
        from PIL import Image,ImageDraw,ImageFilter; U0,U1,Y0,Y1=s.BOX; im=Image.new('L',((U1-U0)*s.KK,(Y1-Y0)*s.KK),0); q=DP.curve(P,10,True) if round_ else P; ImageDraw.Draw(im).polygon([((x-U0)*s.KK,(Y1-y)*s.KK) for x,y in q],fill=255); return s.flat(np.asarray(im.filter(ImageFilter.GaussianBlur(b*s.KK)),float)/255,s.BOX,s.KK,front)
    def stroke(s,P,w,b=.22,front=None):
        from PIL import Image,ImageDraw,ImageFilter; U0,U1,Y0,Y1=s.BOX; im=Image.new('L',((U1-U0)*s.KK,(Y1-Y0)*s.KK),0); d=ImageDraw.Draw(im); q=DP.curve(P,40); ws=np.interp(np.linspace(0,1,len(q)),np.linspace(0,1,len(w)),w)
        for (x,y),r in zip(q,ws): r=r*s.KK/2; x=(x-U0)*s.KK; y=(Y1-y)*s.KK; d.ellipse((x-r,y-r,x+r,y+r),fill=255)
        return s.flat(np.asarray(im.filter(ImageFilter.GaussianBlur(b*s.KK)),float)/255,s.BOX,s.KK,front)
    def eyes(s,lash=2.2,wing=1.5,low=.9,fold=.8):
        s.eye=[]
        for c,r in s.EY:
            X,up,lo=opening(s.V,s.F,(c,r)); u=-X*1e3; up=up*1e3; lo=lo*1e3; o=np.argsort(u); u,up,lo=u[o],up[o],lo[o]; sg=np.sign(-c[0]); # sg +1: his left eye, right in the picture. The outer corner lies at the end with the larger |u|
            i=np.linspace(0,len(u)-1,9).round().astype(int); U=np.c_[u[i],up[i]+lash*.24]; D=np.c_[u[i],lo[i]-low*.35]; out=-1 if sg>0 else 0
            W=[.5,.8,1.,1.05,1.05,1.05,1.05,1.05,1.] if sg>0 else [1.,1.05,1.05,1.05,1.05,1.05,1.,.8,.5]; e=U[out]+[sg*wing,-.35*wing]; pts=[tuple(a) for a in U]; pts=pts+[tuple(e)] if sg>0 else [tuple(e)]+pts; W=W+[.45] if sg>0 else [.45]+W
            near=sm(.0,-.03,s.P[:,2]); s.put('line',s.stroke(pts,[lash*a for a in W],.22,near),.98); m=[tuple(a) for a in D]; W2=[.3,.4,.6,.8,.9,1.,1.,.9,.6]; s.put('dark',s.stroke(m,[low*a for a in (W2 if sg>0 else W2[::-1])],.3),.9)
            if fold: s.put('dark',s.stroke([(a,b+lash*.5+3.0) for a,b in U[1:-1]],[.2,.7,.9,1.,.9,.7,.3],.3),fold*.6)
            s.eye.append(dict(u=u,up=up,lo=lo,sg=sg,c=c,r=r))
    def lips(s,k=.9,low=.62,lowc='lip',line=1.,corner=0.,tilt=0.,wide=1.6):
        m=np.clip(s.M['lips'],0,1); f=s.front*sm(-.066,-.080,s.P[:,2]); s.put('lip',sm(.35,.62,s.M['up'])*f,k*.95); s.put(lowc,sm(.35,.62,s.M['low'])*f,k*low)
        s.mouthline(); L=s.mouth; i=np.linspace(0,len(L)-1,9).round().astype(int); P=[L[j] for j in i]; a,b=P[0],P[-1]; P=[(a[0]-wide,a[1]+corner)]+P+[(b[0]+wide,b[1]+corner+tilt)]; deep=sm(-.030,-.042,s.P[:,2]); s.put('line',s.stroke(P,[line*a for a in (.5,1.,1.35,1.5,1.5,1.45,1.5,1.5,1.35,1.,.5)],.2,deep),.97)
    def around(s,P,b=.6,round_=True):
        """a drawing laid around the head: points (angle, height mm), angle 0 = chin, + = right in the picture. For shapes on the side of the face"""
        from PIL import Image,ImageDraw,ImageFilter; import jaw; K=8; im=Image.new('L',(260*K,200*K),0); q=DP.curve(P,10,True) if round_ else P; ImageDraw.Draw(im).polygon([((a+130)*K,(100-y)*K) for a,y in q],fill=255); a=-jaw.ang2(s.P); return map_coordinates(np.asarray(im.filter(ImageFilter.GaussianBlur(b*K)),float)/255,[(100-s.y)*K-.5,(a+130)*K-.5],order=1,mode='constant')*sm(.04,.02,s.P[:,2])
    def ear_shapes(s,cols=('shade','shade'),k=(.75,.85),b=.45):
        """two simple shapes in the ear, seen from the side: the hollow under the rim and the bowl. Points: 0..1 from front to back, 0..1 from the lobe up"""
        from PIL import Image,ImageDraw,ImageFilter; e=masks()['ear']; q=(np.abs(s.V[:,0])>.0772)&(e>.3)&(s.V[:,1]>-.03)&(s.V[:,1]<.07); z0,z1=np.percentile(s.V[q,2],[1,99]); y0,y1=np.percentile(s.V[q,1],[.5,99.5]); K=400; px=float(b*K/((z1-z0)*1e3)); on=sm(.0715,.0735,np.abs(s.P[:,0]))*sm(.0,.25,np.abs(s.N[:,0]))*(np.sign(s.N[:,0])==np.sign(s.P[:,0])); X=(s.P[:,2]-z0)/(z1-z0); Y=(s.P[:,1]-y0)/(y1-y0)
        for P,c,kk in zip(([(.13,.66),(.18,.80),(.38,.905),(.66,.90),(.80,.78),(.68,.83),(.50,.835),(.34,.78),(.24,.64)],[(.08,.49),(.26,.575),(.47,.55),(.57,.43),(.48,.30),(.31,.255),(.17,.28),(.25,.385)]),cols,k):
            im=Image.new('L',(2*K,2*K),0); ImageDraw.Draw(im).polygon([((x+.5)*K,(1.5-y)*K) for x,y in DP.curve(P,10,True)],fill=255); s.put(c,map_coordinates(np.asarray(im.filter(ImageFilter.GaussianBlur(float(np.ravel(px)[0]))),float)/255,[(1.5-Y)*K,(X+.5)*K],order=1,mode='constant')*on,kk)
    def drawn_lips(s,up=4.6,lowh=6.0,kup=.95,klow=.45,lowc='lipl',line=1.6,wide=2.4,corner=.2,tilt=2.4,bow=.9,even=False,drop=0.,smirk=0.):
        """the mouth as an artist draws it: one long line, a dark thin upper lip, a lower lip that is only a soft shade. The fold between the lips is painted dark too"""
        s.mouthline(); L=np.array(s.mouth); u0,u1=L[0,0],L[-1,0]; T=np.linspace(0,1,41); U=u0+(u1-u0)*T; Y=np.interp(U,L[:,0],L[:,1]); from scipy.ndimage import gaussian_filter1d as g1; Y=g1(Y,2,mode='nearest')
        if even: u1=(u1-u0)/2; u0=-u1; U=u0+(u1-u0)*T; Y=(Y+Y[::-1])/2
        Y=Y+drop*(np.abs(2*T-1)**2)+smirk*sm(.55,1.05,T)**2; f=sm(.05,.22,-s.N[:,2])*sm(-.060,-.072,s.P[:,2])
        h=np.sin(np.pi*T)**.62; bw=1-bow*.30*np.exp(-((T-.5)/.07)**2)+.10*np.exp(-((np.abs(T-.5)-.14)/.07)**2)
        A=list(zip(U,Y))+list(zip(U[::-1],(Y+up*h*bw)[::-1])); B=list(zip(U,Y))+list(zip(U[::-1],(Y-lowh*np.sin(np.pi*T)**.75)[::-1]))
        s.put('lip',s.poly(A,.35,False,f),kup); s.put(lowc,s.poly(B,.8,False,f),klow)
        P=[(u0-wide,Y[0]+corner)]+[(U[i],Y[i]) for i in np.linspace(0,40,9).round().astype(int)]+[(u1+wide,Y[-1]+corner+tilt)]; deep=sm(-.030,-.042,s.P[:,2]); yl=np.interp(s.u,U,Y); fold=sm(1.9,1.2,np.abs(s.y-yl))*sm(.42,.18,-s.N[:,2])*sm(u0+3,u0+7,s.u)*sm(u1-3,u1-7,s.u)*sm(-.045,-.055,s.P[:,2]); s.put('line',np.maximum(s.stroke(P,[line*a for a in (.45,.85,1.15,1.35,1.4,1.35,1.4,1.35,1.15,.85,.45)],.18,deep),fold),.97)
    def mouthline(s):
        """the line between the lips: the deepest place of every column"""
        if hasattr(s,'mouth'): return
        v=masks(); V=s.V; ok=(v['up']>.4); ok2=(v['low']>.4); X=np.linspace(-.0243,.0243,27); L=[]
        for x in X:
            a=V[ok&(np.abs(V[:,0]-x)<.0015)&(V[:,2]<-.07)]; b=V[ok2&(np.abs(V[:,0]-x)<.0015)&(V[:,2]<-.07)]
            if len(a) and len(b): L.append((-x*1e3,(a[:,1].min()+b[:,1].max())/2*1e3))
        s.mouth=sorted(L)
    def brow(s,P,col,k=.96,b=.3):
        """P for the right side of the picture, mirrored for the other"""
        for q in (P,[(-x,y) for x,y in P]): s.put(col,s.poly(q,b),k)
    def poly_only(s,P,b,deep=False): return s.poly(P,b,front=sm(-.070,-.082,s.P[:,2]) if deep else None)
    def poly_(s,col,P,k=.98,b=.28): s.put(col,s.poly(P,b),k)
    def ring(s,P,w,b=.6):
        from PIL import Image,ImageDraw,ImageFilter; U0,U1,Y0,Y1=s.BOX; im=Image.new('L',((U1-U0)*s.KK,(Y1-Y0)*s.KK),0); q=[((x-U0)*s.KK,(Y1-y)*s.KK) for x,y in P]; ImageDraw.Draw(im).line(q+q[:2],fill=255,width=int(w*s.KK),joint='curve'); return s.flat(np.asarray(im.filter(ImageFilter.GaussianBlur(b*s.KK)),float)/255,s.BOX,s.KK)
    def jawline(s,E,long=(17,25),k=.92,soft=.7):
        """one clean dark shape under the jaw on the neck, darker than the shade of the face, and a thin light edge on the bone"""
        import jaw; dy=jaw.below(s.P,E); a=jaw.ang2(s.P); on=sm(114,103,np.abs(a))*(1-s.E2)*sm(.055,.035,s.P[:,2]); far=np.interp(a,[-110,-40,0,40,110],[long[0]*.7,long[0],long[0]*1.15,long[1],long[1]])       # + = his right = the shade side
        s.put('shade',sm(-1,-4,dy)*on,.75); d=sm(.4,-soft,dy)*sm(-far-2.2,-far+.6,dy)*on; s.put('jaw',d,k); s.put('warm',np.exp(-((dy-2.6)/1.5)**2)*on*(1-s.lit),.55); s.put('hi',np.exp(-((dy-2.4)/1.4)**2)*on*s.lit*sm(20,45,np.abs(a)),.45); s.jd=dy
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
def ball(c,r,yaw=0.):
    a=np.linspace(0,np.pi*.62,26); b=np.linspace(0,2*np.pi,48,endpoint=False); A,B=np.meshgrid(a,b,indexing='ij'); d=np.stack([np.sin(A)*np.cos(B),np.sin(A)*np.sin(B),-np.cos(A)],-1); v,f=grid(d,True); f=np.array(f); uv=np.stack([.5-.5*v[:,0],.5+.5*v[:,1]],1); y_=np.radians(yaw); v=np.stack([v[:,0]*np.cos(y_)-v[:,2]*np.sin(y_),v[:,1],v[:,0]*np.sin(y_)+v[:,2]*np.cos(y_)],1); return c+v*r*.985,f,uv[f].reshape(-1,2)
