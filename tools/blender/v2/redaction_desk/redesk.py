"""redaction desk for Case 2, drawn from target picture 2. Original models and textures.
usage: redesk.py   ->  glb/prop_redaction_desk_case2.glb.  Desk top is z=0 in here, 1 unit of the picture = K metres"""
import sys; sys.path.insert(0,'/home/user/work/src'); sys.path.insert(0,'/home/user/work')
from lib import *; from lib import _finish; import cam2
from PIL import Image,ImageDraw,ImageFont,ImageFilter
K=1.5; FF=1390.; H=.82417
def G(q,y=0.):
    p=cam2.on(FF,H,q,1,y); return np.array([p[0],-p[2],p[1]])*K         # picture pixel -> blender metres on the desk
MID=lambda x,y:(x*1.1/4+395,y*1.1/4+210)                                # close-up pixel -> picture pixel
tl,tr,br,bl=[G(q) for q in ((500,222),(843,222),(888,646),(457,646))]; PC=(tl+tr+br+bl)/4; PW=.297*K; PH=(tl[1]+tr[1]-bl[1]-br[1])/2
def uv(q): p=G(MID(*q)); return (p[0]-PC[0])/PW+.5,.5-(p[1]-PC[1])/PH    # 0..1 across and down the paper
FB='/usr/share/fonts/opentype/inter/Inter-Bold.otf'; FN='/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf'
def stretch(text,font,size,w,h,fill,ls=0):
    """lettering squeezed to an exact box"""
    f=ImageFont.truetype(font,size); W=sum(int(f.getlength(c))+ls for c in text)+8; im=Image.new('L',(W,int(size*1.4)),0); d=ImageDraw.Draw(im); x=4
    for c in text: d.text((x,0),c,font=f,fill=255); x+=int(f.getlength(c))+ls
    return im.crop(im.getbbox()).resize((max(1,int(w)),max(1,int(h))),Image.LANCZOS)
def report():
    n,m=1448,2048; g=np.random.default_rng(3); base=np.ones((m,n,3))*srgb('#DEE5EB'); N_=fnoise(1024,1.6,4); N_=np.tile(N_,(2,2))[:m,:n]; F_=np.tile(fnoise(1024,.3,5,lo=40),(2,2))[:m,:n]; base*=(1+.012*N_+.010*F_)[...,None]
    im=Image.fromarray((np.clip(base,0,1)*255).astype(np.uint8)); d=ImageDraw.Draw(im); X=lambda u:u*n; Y=lambda v:v*m; ink=(20,29,38); lnc=(36,49,62)
    def ln(a,b,w=3): (u0,v0),(u1,v1)=uv(a),uv(b); d.line((X(u0),Y(v0),X(u1),Y(v1)),fill=lnc,width=w)
    def bar(x0,y0,x1,y1,col): (u0,v0),(u1,v1)=uv((x0,(y0+y1)/2)),uv((x1,(y0+y1)/2)); h=(uv((900,y1))[1]-uv((900,y0))[1]); d.rectangle((X(u0),Y(v0-h/2),X(u1),Y(v0+h/2)),fill=col)
    # headline (test-10 changed the words with tools/pictures/city_hall.py, the model was not built again)
    for t,(x0,x1,y0,y1) in (('CITY HALL',(838,1176,110,155)),('AUDIT REPORT',(752,1262,177,222))):
        u0,u1=uv((x0,(y0+y1)/2))[0],uv((x1,(y0+y1)/2))[0]; v0,v1=uv((1000,y0))[1],uv((1000,y1))[1]; t_=stretch(t,FB,120,X(u1-u0),Y(v1-v0),0,4); im.paste(Image.new('RGB',t_.size,ink),(int(X((u0+u1)/2)-t_.size[0]/2),int(Y(v0))),t_)
    # straight tables: left/right from the average of the measured edges
    L,R=.075,.925; L2,R2=.075,.925
    yv=lambda y:uv((1000,y))[1]; r=[yv(y) for y in (270,368,424,480)]; sp1=uv((1200,320))[0]
    d.rectangle((X(L),Y(r[0]),X(R),Y(r[3])),outline=lnc,width=4)
    for v in r[1:3]: d.line((X(L),Y(v),X(R),Y(v)),fill=lnc,width=4)
    d.line((X(sp1),Y(r[0]),X(sp1),Y(r[1])),fill=lnc,width=4); d.line((X(.5),Y(r[1]),X(.5),Y(r[3])),fill=lnc,width=4)
    q=[yv(y) for y in (507,551,556,1385,1497)]; d.rectangle((X(L),Y(q[0]),X(R),Y(q[1])),fill=(198,208,217),outline=lnc,width=4); d.rectangle((X(L),Y(q[2]),X(R),Y(q[4])),outline=lnc,width=4); d.line((X(L),Y(q[3]),X(R),Y(q[3])),fill=lnc,width=4); d.line((X(.5),Y(q[3]),X(.5),Y(q[4])),fill=lnc,width=4)
    for b in ((478,287,636,300),(1226,287,1353,300),(470,382,650,396),(1035,382,1188,396),(466,439,582,453),(1035,439,1121,453),(391,1405,610,1422),(1040,1405,1205,1422)): bar(*b,(158,172,184))
    bar(459,524,705,538,(112,128,143))
    # hand-drawn black bars
    def marker(x0,y0,x1,y1):
        (u0,v0),(u1,v1)=uv((x0,(y0+y1)/2)),uv((x1,(y0+y1)/2)); h=(uv((900,y1))[1]-uv((900,y0))[1])*m; xs=np.arange(X(u0),X(u1),3.); w=fnoise(1024,1.8,int(g.integers(1e6)))[:,0]; o=lambda k:np.interp(np.linspace(0,1000,len(xs)),np.arange(1024),np.roll(w,k*211))
        yc=Y(v0)+o(1)*1.3; top=yc-h/2+o(2)*1.2; bot=yc+h/2+o(3)*1.2; pts=[(a,b) for a,b in zip(xs,top)]+[(xs[-1]+g.uniform(-5,5),yc[-1]+k*h/5) for k in (-2,-1,0,1,2)]+[(a,b) for a,b in zip(xs[::-1],bot[::-1])]+[(xs[0]+g.uniform(-5,5),yc[0]+k*h/5) for k in (2,1,0,-1,-2)]; d.polygon(pts,fill=(33,38,44))
        for k in range(4): y_=yc-h/2+h*(k+.5)/4; d.line([(a,b) for a,b in zip(xs,y_)],fill=(44+int(g.integers(-5,6)),)*3,width=2)
    for b in ((476,320,830,343),(1228,320,1423,343),(561,662,1567,690),(440,709,1500,735),(435,755,1573,783),(431,802,935,828),(545,944,1505,968),(427,990,1582,1017),(425,1040,1287,1066),(530,1193,1597,1220),(409,1244,1228,1272)): marker(*b)
    im=im.filter(ImageFilter.GaussianBlur(.6)); p=f'{TEX}/rd_report.png'; im.save(p); return p
def plainmat(name,p,rough=.7,metal=0,spec=.4,nrm=None,nstr=.5):
    m=mat(name,color='#FFFFFF',rough=rough,metal=metal,spec=spec); nt=m.node_tree; b=next(x for x in nt.nodes if x.type=='BSDF_PRINCIPLED'); t=nt.nodes.new('ShaderNodeTexImage'); t.image=img(p); nt.links.new(t.outputs[0],b.inputs['Base Color'])
    if nrm: a=nt.nodes.new('ShaderNodeTexImage'); a.image=img(nrm,True); q=nt.nodes.new('ShaderNodeNormalMap'); q.inputs['Strength'].default_value=nstr; nt.links.new(a.outputs[0],q.inputs['Color']); nt.links.new(q.outputs[0],b.inputs['Normal'])
    return m
def flatuv(o,x0,x1,y0,y1,ax=(0,1),M=None):
    me=o.data
    if not me.uv_layers: me.uv_layers.new(name='UVMap')
    for l in me.loops: c=me.vertices[l.vertex_index].co; me.uv_layers[0].data[l.index].uv=((c[ax[0]]-x0)/(x1-x0),(c[ax[1]]-y0)/(y1-y0))
def brushed(name,col,n=512,seed=1,var=.06,along=0):
    st=(40,1) if along==0 else (1,40); return texset(name,col,var=var,rough=.34,rvar=.05,metal=.55,n=n,grain=st,bump=.05,seed=seed,mottle=1.6)
def materials():
    m={}
    m['top']=mat('RdDeskTop',tex=texset('rd_desk','#40566B',.05,.62,.05,bump=.05,seed=3,mottle=1.9),nstr=.25); m['body']=mat('RdDeskBody',tex=texset('rd_body','#2C3E50',.05,.62,.05,bump=.05,seed=8,mottle=1.8),nstr=.25)
    m['gap']=mat('RdGap',color='#05080C',rough=.95); m['handle']=mat('RdHandle',color='#33414E',rough=.45,metal=.3)
    m['rail']=mat('RdRail',tex=texset('rd_rail','#474D53',.05,.42,.05,metal=.5,bump=.06,seed=12),nstr=.3); m['groove']=mat('RdGroove',color='#14181C',rough=.7); m['screw']=mat('RdScrew',color='#7A838B',rough=.35,metal=.6)
    m['steel']=mat('RdSteelLight',tex=brushed('rd_steel','#8D979F',seed=21),nstr=.2); m['steeld']=mat('RdSteelDark',tex=brushed('rd_steeld','#565D64',seed=25),nstr=.2)
    m['knob']=mat('RdKnob',color='#A9B0B6',rough=.28,metal=.65); m['knurl']=mat('RdKnurl',color='#7C848B',rough=.42,metal=.6)
    m['plate']=mat('RdPlate',tex=texset('rd_plate','#3E4449',.06,.45,.05,metal=.45,bump=.10,seed=31),nstr=.35); m['body2']=mat('RdGaugeBody',tex=texset('rd_gauge','#7F8890',.05,.40,.05,metal=.45,bump=.08,seed=36),nstr=.3)
    m['needle']=mat('RdNeedle',color='#1C262F',rough=.4); return m
def screw(c,r,m,ang=30,lay=None):
    o=[lathe('s',[(0,0),(r,0),(r,r*.25),(r*.75,r*.45),(0,r*.5)],m['screw'],20),box('sl',(r*1.7,r*.26,r*.12),(0,0,r*.47),m['groove'],0,rot=(0,0,ang))]
    for x in o: x.data.transform(Matrix.Translation(c))
    return o
def knob(c,r,h,m):
    n=28; prof=[(0,0),(r,0),(r,h*.12),(r*.97,h*.16),(r*.97,h*.80),(r*.98,h*.86),(r*.90,h),(0,h)]; o=lathe('knob',prof,m['knob'],48,angle=30); t=[]
    for i in range(n*2): a=2*math.pi*i/(n*2); t.append(box('kn',(r*.045,r*.05,h*.60),(r*.985*math.cos(a),r*.985*math.sin(a),h*.48),m['knurl'],0,rot=(0,0,math.degrees(a))))
    for x in [o]+t: x.data.transform(Matrix.Translation(c))
    return [o]+t
def rounded(w,h,r,n=5):
    P=[]
    for cx,cy,a0 in ((w/2-r,h/2-r,0),(-w/2+r,h/2-r,90),(-w/2+r,-h/2+r,180),(w/2-r,-h/2+r,270)):
        for i in range(n+1): a=math.radians(a0+90*i/n); P.append((cx+r*math.cos(a),cy+r*math.sin(a)))
    return P
def ring(name,outer,inner,z0,z1,m,bev=0):
    """flat frame between two outlines with the same number of points"""
    n=len(outer); V=[(x,y,z) for z in (z0,z1) for P in (outer,inner) for x,y in P]; I=lambda k,l,i:(k*2+l)*n+i%n; F=[]
    for i in range(n):
        F+=[(I(1,0,i),I(1,0,i+1),I(1,1,i+1),I(1,1,i)),(I(0,0,i),I(0,1,i),I(0,1,i+1),I(0,0,i+1)),(I(0,0,i),I(0,0,i+1),I(1,0,i+1),I(1,0,i)),(I(0,1,i),I(1,1,i),I(1,1,i+1),I(0,1,i+1))]
    o=new(name,V,F); return _finish(o,m,bev,2,angle=35)
def lens(name,W,D,win,zlo,hgt,m,mt,cy,kr):
    """sliding carriage. origin at its middle on the desk"""
    ww,wd,wy=win; P=[ring('fr',rounded(W,D,.004),[(x,y+wy) for x,y in rounded(ww,wd,.002)],zlo,zlo+hgt,m[mt],.0014)]
    for s in (-1,1): P+=knob((s*(W/2+ww/2)/2,.0,zlo+hgt),kr,kr*.80,m)
    o=join(name,P); o.location=(0,cy,0); return o
def build():
    m=materials(); O=[]
    dW=.987*K; yb=.9236*K; yf=.4372*K; D=yb-yf; T_=.024*K
    # desk with drawers
    P=[box('top',(dW,D,T_),(0,(yb+yf)/2,-T_/2),m['top'],.003,3)]; b=T_; H_=.34*K; fy=yf+.010
    kx=.205*K
    P+=[box('L',((dW/2-kx),D-.03,H_),(-(dW/2+kx)/2+.004,(yb+yf)/2+.005,-b-H_/2),m['body'],.002,1),box('R',((dW/2-kx),D-.03,H_),((dW/2+kx)/2-.004,(yb+yf)/2+.005,-b-H_/2),m['body'],.002,1),box('apron',(2*kx,.02,.035*K),(0,fy+.012,-b-.018*K),m['body'],.002,1),box('knee',(2*kx,.01,H_),(0,yb-.05,-b-H_/2),m['gap'],0)]
    for s in (-1,1):
        cx=s*.318*K; w=.196*K; P+=[box('gap',(w+.008,.006,.20*K),(cx,fy+.006,-b-.105*K),m['gap'],0),box('dr',(w,.016,.19*K),(cx,fy+.002,-b-.103*K),m['body'],.003,2),box('bar',(.062*K,.012,.0075*K),(cx,fy-.024,-.0735*K),m['handle'],.003,3)]
        for q in (-1,1): P.append(box('leg',(.008,.026,.007*K),(cx+q*.026*K,fy-.012,-.0735*K),m['handle'],.002,1))
    O.append(join('RdDesk',P))
    # paper: a sheet with softly lifted corners
    g=lambda u,v:(PC[0]+(u-.5)*PW*(.978+.022*v),PC[1]+(v-.5)*PH,.0012+.0050*(max(0,abs(u-.5)*2-.80)/.2)**2*(max(0,abs(v-.5)*2-.82)/.18)**2+.0010*math.sin(u*7+v*4)*(abs(v-.5)*2)**3+.0010)
    pm=plainmat('RdReport',report(),.82,0,.2); O.append(grid('RdPaper',g,24,32,pm,keepuv=True))
    # rails
    P=[]
    for s,t,bm in ((-1,(470,240),(421,632)),(1,(875,240),(925,632))):
        a,b_=G(t),G(bm); x=s*.1735*K; y0,y1=b_[1]-.004*K,a[1]+.004*K; w=.0205*K; L=y1-y0; c=(y0+y1)/2; th=.0075*K; sl=.0062*K
        out=rounded(w,L,.003); inn=[(xx,yy+0) for xx,yy in rounded(sl,L*.86,sl*.499)]; r_=ring('rail',out,inn,0,th,m['rail'],.0009); r_.data.transform(Matrix.Translation((x,c,0))); gv=box('groove',(sl+.002,L*.87,.0012),(x,c,.0010),m['groove'],0); P+=[r_,gv]
        for yy in (y0+.010*K,y1-.010*K): P+=screw((x,yy,th),.0042*K,m,35 if s<0 else -20)
    O.append(join('RdRails',P))
    # carriages
    dy=lambda y,n:G((672,y))[1]-G((672,y+n))[1]; c1=.6755*K-dy(400,15.5); c2=.5535*K-dy(535,13.5)
    O.append(lens('RdLensClear',.3675*K,.0875*K,(.3090*K,.0705*K,.0022*K),.0085*K,.0135*K,m,'steel',c1,.0118*K)); O.append(lens('RdLensRed',.3690*K,.0520*K,(.3110*K,.0390*K,.0015*K),.0085*K,.0115*K,m,'steeld',c2,.0118*K))
    # truth slip plate
    px_,py_=-.325*K,.7875*K; W,D_=.190*K,.113*K; sw,sd=.160*K,.036*K; so=.0*K; oy=-.0030*K
    P=[ring('pl',rounded(W,D_,.004),[(x,y+oy) for x,y in rounded(sw,sd,.0015)],0,.0065*K,m['plate'],.0016)]
    P+=[box('w1',(sw+.004,.002,.05),(0,oy+sd/2+.001,-.0235),m['groove'],0),box('w2',(sw+.004,.002,.05),(0,oy-sd/2-.001,-.0235),m['groove'],0),box('w3',(.002,sd,.05),(-sw/2-.001,oy,-.0235),m['groove'],0),box('w4',(.002,sd,.05),(sw/2+.001,oy,-.0235),m['groove'],0),box('w5',(sw,sd,.002),(0,oy,.0009),m['gap'],0)]
    for q in (-1,1):
        for r in (-1,1): P+=screw((q*(W/2-.0085*K),r*(D_/2-.0085*K),.0065*K),.0042*K,m,25*q)
    f=f'{TEX}/rd_ledger.png'; im=Image.new('RGBA',(1024,128),(20,24,28,0)); t=stretch('PRIVATE LEDGER',FB,110,960,92,0,10); im.paste(Image.new('RGBA',t.size,(16,20,24,235)),(32,18),t); hl=Image.new('RGBA',(1024,128),(0,0,0,0)); hl.paste(Image.new('RGBA',t.size,(120,130,138,70)),(34,21),t); hl.alpha_composite(im); hl.save(f)
    e=grid('ledger',lambda u,v:((u-.5)*.140*K,-.0405*K+(v-.5)*.0175*K,.0065*K+.0003),1,1,alphamat('RdLedgerText',f)); P.append(e)
    pl=join('RdSlipPlate',P); pl.location=(px_,py_,0); O.append(pl)
    # truth slip standing in the slot, leaning back
    f=f'{TEX}/rd_slip.png'; n,q=1024,512; im=Image.new('RGB',(n,q),(222,228,234)); d=ImageDraw.Draw(im); t=stretch('TRUTH SLIP',FB,150,612,78,0,8); im.paste(Image.new('RGB',t.size,(26,36,46)),(200,70),t); d.line((90,196,930,196),fill=(120,134,147),width=6); a=np.asarray(im,float)/255*(1+.012*np.tile(fnoise(512,1.5,9),(1,2)))[...,None]; save(a,'rd_slip')
    sm=plainmat('RdSlip',f,.82,0,.2); w,h=.139*K,.083*K; lean=math.radians(44); sink=.0335*K
    def sl_(u,v): x=(u-.5)*w; s=v*h-sink; bend=.004*math.sin(math.pi*v); return (x,s*math.sin(lean)+bend*math.cos(lean),s*math.cos(lean)-bend*math.sin(lean))
    o=grid('RdTruthSlip',sl_,10,10,sm); md=o.modifiers.new('s','SOLIDIFY'); md.thickness=.0006; apply(o); o.data.set_sharp_from_angle(angle=math.radians(30)); o.data.transform(Matrix.Rotation(math.radians(5.6),4,Vector((0,-math.cos(lean),math.sin(lean))))); o.location=(px_+.0045*K,py_+oy-sd/2+.003,.0065*K); O.append(o)
    # pendant shade: rim measured from the picture
    ly=.80*K; f_=G((672,98),0)  # ray of the front rim
    d=cam2.ray(FF,(672,98)); t=(ly-.149)/(-d[2]*1.); rim=(H*K+d[1]*t); print('lamp rim height',round(rim,4),'at',ly)
    sh=lathe('RdLampShade',[(.149,0),(.152,.002),(.152,.007),(.147,.012),(.145,.03),(.142,.075),(.134,.115),(.116,.150),(.084,.176),(.045,.190),(.030,.196),(.030,.245),(.012,.252),(.012,.60)],mat('RdLampBlack',color='#10161C',rough=.42,metal=.25),72,angle=28)
    si=lathe('in',[(.147,.002),(.142,.03),(.138,.075),(.130,.112),(.112,.146),(.080,.171),(.0,.185)],mat('RdLampInside',color='#C9D6DE',rough=.6),72,angle=40); si.data.flip_normals() if False else None
    lp=join('RdLamp',[sh,si]); lp.location=(0,ly,rim); O.append(lp)
    # gauge
    O+=gauge(m); return O
def alphamat(name,f,rough=.6):
    m=mat(name,color='#FFFFFF',rough=rough,spec=.2); nt=m.node_tree; b=next(x for x in nt.nodes if x.type=='BSDF_PRINCIPLED'); t=nt.nodes.new('ShaderNodeTexImage'); t.image=img(f); nt.links.new(t.outputs[0],b.inputs['Base Color']); nt.links.new(t.outputs[1],b.inputs['Alpha']); 
    try: m.surface_render_method='BLENDED'
    except Exception: pass
    return m
GA=dict(w=.147,base=.034,r=.0735,tilt=38,depth=.024,yaw=-20.5)
def gauge(m):
    g=GA; w,b,r=g['w']*K,g['base']*K,g['r']*K; n=40; arc=[(r*math.cos(math.pi*i/n),b+r*math.sin(math.pi*i/n)) for i in range(n+1)]; out=[(-w/2+.004,0),(w/2-.004,0),(w/2,.004)]+arc+[(-w/2,.004)]   # face outline x,up along the face
    # window: half disc with the hub bump
    ri=r*.895; hy=b+.0002; hub=.0185*K; A=[(ri*math.cos(math.pi*i/n),hy+ri*math.sin(math.pi*i/n)) for i in range(n+1)]; Hb=[(-hub*math.cos(math.pi*i/14),hy+hub*math.sin(math.pi*i/14)) for i in range(15)]; win=A+Hb
    t=math.radians(g['tilt']); dep=g['depth']*K; f1=lambda x,s,d:(x,s*math.sin(t)+d*math.cos(t),s*math.cos(t)-d*math.sin(t))   # face coordinates to space, d goes into the body
    P=[]
    # solid body behind the face
    N=len(out); V=[f1(x,s,.006) for x,s in out]; back=[]
    for x,s in out:
        y,z=f1(x,s,0)[1:]; back.append((x*.99,y+dep*(.35+.65*min(1,s/(b+r))) if s>.005 else y+dep*2.1,max(0,z*.97)))
    V+=back; F=[tuple(range(N))[::-1],tuple(range(N,2*N))]+[(i,(i+1)%N,N+(i+1)%N,N+i) for i in range(N)]; P.append(_finish(new('body',V,F),m['body2'],.0022,3,angle=40))
    # rim plate with the window cut out (triangulated in 2D)
    from scipy.spatial import Delaunay
    from marsh_build import inside
    Q=np.array(out+win); B=np.array(win); Oq=np.array(out); X,Y=np.meshgrid(np.linspace(-w/2,w/2,40),np.linspace(0,b+r,36)); Gp=np.c_[X.ravel(),Y.ravel()]; Gp=Gp[inside(Oq*.985+[0,.001],Gp)&~inside(B*1.02-[0,hy*.02],Gp)]; dd=np.sqrt(((Gp[:,None]-Q[None])**2).sum(-1)).min(1); Q=np.vstack([Q,Gp[dd>.003]]); Tt=Delaunay(Q).simplices; c=Q[Tt].mean(1); Tt=Tt[inside(Oq,c)&~inside(B,c)]
    V=[f1(x,s,0) for x,s in Q]+[f1(x,s,.0065) for x,s in out+win]; no,nw=len(out),len(win); F=[]
    for a_,b_,c_ in Tt: e1,e2=Q[b_]-Q[a_],Q[c_]-Q[a_]; F.append((a_,b_,c_) if e1[0]*e2[1]-e1[1]*e2[0]>0 else (a_,c_,b_))
    k=len(Q); F+=[(i,k+i,k+(i+1)%no,(i+1)%no) for i in range(no)]+[(no+i,no+(i+1)%nw,k+no+(i+1)%nw,k+no+i) for i in range(nw)]; F=[tuple(int(j) for j in q) for q in F]
    P.append(_finish(new('rim',V,F),m['body2'],0,angle=30))
    # bright bevel round the window
    P.append(tube('lip',[f1(x,s,-.0002) for x,s in win],.0016,m['knob'],8,closed=True)); P.append(tube('lip2',[f1(x*.988,.0018+s*.985,.0014) for x,s in out],.0030,m['steel'],8,closed=True))
    # dial picture
    f=f'{TEX}/rd_dial.png'; S=1024; im=Image.new('RGB',(S,S//2+120),(214,222,229)); d=ImageDraw.Draw(im); cx,cy=S/2,S/2+20; U=S/2*.985/ri; ay=cy-ri*U*.13; pol=lambda a,rr:(cx+rr*math.cos(math.radians(a)),ay-rr*math.sin(math.radians(a))); R1=ri*U*.775; R0=ri*U*.565
    def wedge(a0,a1,col): d.polygon([pol(a,R1) for a in np.linspace(a0,a1,40)]+[pol(a,R0) for a in np.linspace(a1,a0,40)],fill=col)
    wedge(172,158,(188,204,212)); wedge(170,36,(150,178,190)); wedge(36,5,(140,150,160)); d.line([pol(a,R1) for a in np.linspace(174,2,90)],fill=(28,42,56),width=9)
    for a in (174,146,118,90,62,34,2): d.line([pol(a,R1+4),pol(a,R1-(46 if a in(174,90,34,2) else 32))],fill=(28,42,56),width=9)
    for tx,px,py in (('SAFE',cx-R1-28,82),('RISK',cx+R1-138,84)): t_=stretch(tx,FB,90,128,48,0,2); im.paste(Image.new('RGB',t_.size,(36,48,60)),(int(px),int(cy-py)),t_)
    im.save(f); hgt=im.size[1]; dm=plainmat('RdDial',f,.55,0,.35)
    # triangle fan for the dial
    V=[f1(x,s,.0052) for x,s in A]+[f1(0,hy-.002,.0052)]; F=[(i,i+1,n+1) for i in range(n)]; me=bpy.data.meshes.new('dial'); me.from_pydata(V,[],[f_[::-1] if False else f_ for f_ in F]); ul=me.uv_layers.new(name='UVMap'); XY=A+[(0,hy-.002)]
    for l in me.loops: x,s=XY[l.vertex_index]; ul.data[l.index].uv=((cx+x*U)/S,1-(cy-(s-hy)*U)/hgt)
    me.materials.append(dm); dob=bpy.data.objects.new('dial',me); bpy.context.scene.collection.objects.link(dob); me.update(); 
    if (np.array(me.polygons[0].normal)@np.array([0,-1,1]))<0: me.flip_normals()
    P.append(dob)
    # name on the face
    f=f'{TEX}/rd_valve.png'; im=Image.new('RGBA',(1024,128),(24,32,40,0)); t_=stretch('PLAUSIBILITY VALVE',FB,110,980,92,0,6); im.paste(Image.new('RGBA',t_.size,(28,38,48,245)),(22,18),t_); im.save(f)
    P.append(grid('vt',lambda u,v:f1((u-.5)*w*.83,b*.50+(v-.5)*.0150*K,-.0004),1,1,alphamat('RdValveText',f)))
    body=join('RdGauge',P)
    # needle, turns about the hub
    L=ri*.80; nd=new('RdNeedle',[(-.0026*K,0,0),(.0026*K,0,0),(.0005*K,L,0),(-.0005*K,L,0),(-.0026*K,0,.0016),(.0026*K,0,.0016),(.0005*K,L,.0012),(-.0005*K,L,.0012)],[(3,2,1,0),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)]); _finish(nd,m['needle'],0)
    bx=(G((965,328))+G((1147,376)))/2; Rz=Matrix.Rotation(math.radians(g['yaw']),4,'Z'); body.matrix_world=Matrix.Translation(bx)@Rz
    piv=f1(0,hy,.0030); B_=Matrix((( 1,0,0,0),(0,math.sin(t),-math.cos(t),0),(0,math.cos(t),math.sin(t),0),(0,0,0,1)))   # local x across, y up the face, z out of the face
    nd.matrix_world=Matrix.Translation(bx)@Rz@Matrix.Translation(piv)@B_@Matrix.Rotation(math.radians(36),4,'Z'); return [body,nd]
if __name__=='__main__':
    reset(); obs=build(); print('objects',[o.name for o in obs],'tris',sum(tris(o) for o in obs))
    bpy.ops.export_scene.gltf(filepath='/home/user/work/glb/prop_redaction_desk_case2.glb',export_format='GLB',export_yup=True,export_apply=True,export_tangents=True,export_image_format='AUTO',export_animations=False); print('kb',os.path.getsize('/home/user/work/glb/prop_redaction_desk_case2.glb')//1024)
    if 'shot' in sys.argv:
        s=bpy.context.scene; c=bpy.data.cameras.new('c'); o=bpy.data.objects.new('c',c); s.collection.objects.link(o); s.camera=o; c.sensor_fit='VERTICAL'; c.sensor_height=24; c.lens=12/math.tan(math.radians(30.4265/2)); c.shift_x=0; o.location=(0,0,H*K); o.rotation_euler=(math.radians(90-49.2856),0,0)
        def area(loc,sz,pw,tg=(0,1,0)):
            l=bpy.data.lights.new('a','AREA'); l.size=sz; l.energy=pw; q=bpy.data.objects.new('a',l); s.collection.objects.link(q); q.location=loc; q.rotation_euler=(Vector(tg)-Vector(loc)).to_track_quat('-Z','Y').to_euler()
        area((0,.76*K,.45),.2,7); area((0,-.3,1.2),1.5,10); w=bpy.data.worlds.new('w'); s.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(.10,.15,.2,1)
        s.render.engine='CYCLES'; s.cycles.samples=12; s.cycles.use_denoising=True; s.render.resolution_x,s.render.resolution_y=1344,756; s.view_settings.view_transform='Standard'; s.render.filepath='/tmp/rd.png'; bpy.ops.render.render(write_still=True)
        a=Image.open('/mnt/project-files/redactors-alibi/targets/target-2-redaction-desk.jpg').convert('RGB'); b=Image.open('/tmp/rd.png').convert('RGB'); w=Image.new('RGB',(1344,1512)); w.paste(a,(0,0)); w.paste(b,(0,756)); w.save('/tmp/rdc.png')
