"""Desk dressing seen in target picture 1 (original models) and simple stand-ins for clue props that the game already has."""
from lib import *
from lib import _finish
from PIL import ImageDraw, ImageFont
def D():
    d={}
    d['felt']=mat('HatFelt',tex=texset('felt2','#596066',.05,.92,.03,bump=.25,seed=61,mottle=1.2),nstr=.5)
    d['band']=mat('HatBand',color='#1E2327',rough=.6)
    d['paper']=mat('Paper',tex=texset('paper','#D9DDDF',.018,.85,.03,bump=.06,seed=65),nstr=.2)
    d['pedge']=mat('PaperEdge',color='#C4C9CC',rough=.9)
    d['dkplastic']=mat('RecorderDark',color='#23282D',rough=.45); d['ltplastic']=mat('RecorderGrey',color='#6F7A82',rough=.42)
    d['key']=mat('RecorderKey',color='#2B3035',rough=.4); d['redkey']=mat('RecorderRedKey',color='#A3241F',rough=.4); d['win']=mat('RecorderWindow',color='#0C1013',rough=.12)
    d['manila']=mat('Manila',tex=texset('manila3','#8C6C4C',.03,.8,.03,bump=.08,seed=67),nstr=.2); d['redtab']=mat('RedTab',color='#B81D1B',rough=.7); d['label']=mat('FolderLabel',color='#D8C3A6',rough=.8)
    d['ash']=mat('AshtrayBlack',color='#14171A',rough=.22); d['pen']=mat('PenSteel',color='#5D666D',rough=.3,metal=.9); d['wire']=mat('Wire',color='#3A4248',rough=.35,metal=.9)
    d['ceramic']=mat('StandInMug',color='#CFCBC2',rough=.32); d['amber']=mat('StandInAmber',color='#9A4A12',rough=.2); d['cap']=mat('StandInCap',color='#E4E7E8',rough=.45); d['phone']=mat('StandInPhone',color='#B9BDBE',rough=.36); d['btn']=mat('StandInButton',color='#3A4046',rough=.4)
    d['blot']=mat('BlotterBoard',color='#1B2025',rough=.7)
    return d
def paperstack(d,n=22,w=.245,l=.318,h=.058):
    r=np.random.default_rng(5); P=[]; z=0; t=h/n; ang=0; ox=oy=0
    for i in range(n):
        ox=.7*ox+r.normal(0,.0022); oy=.7*oy+r.normal(0,.0022); a=r.normal(0,.9)
        P.append(box('s',(w,l,t*.985),(ox,oy,z+t*.4),d['paper'] if i>n-3 else (d['pedge'] if i%3 else d['paper']),0,rot=(0,0,a),uv=3)); z+=t
    return join('prop_paper_stack_v2',P)
def fedora(d):
    N=72; P=[]
    def crown(u,v):     # v 0 band -> 1 top centre
        a=2*math.pi*u; s=math.sin(a); c=math.cos(a); r=1.0-.11*min(v/.72,1)**1.6 if v<.72 else .89*math.cos((v-.72)/.28*math.pi/2)**.50
        z=.004+.078*min(v/.72,1)**.95+(.016*math.sin((v-.72)/.28*math.pi/2) if v>=.72 else 0)
        x,y=.080*r*c,.097*r*s
        top=max(0,min(1,(z-.045)/.04)); z-=.019*math.exp(-(x/.026)**2)*top*(1-.25*(y/.09)**2)          # centre crease
        pin=math.exp(-((y+.058)/.030)**2)*max(0,min(1,(z-.030)/.05)); x*=1-.17*pin; z+= -.012*max(0,-y/.09)*top*0+.008*(y/.09)*top
        return x,y,z
    P.append(grid('crown',crown,N,34,d['felt'],closedu=True))
    def band(u,v): a=2*math.pi*u; k=1.012; z=.003+.026*v; r=(1-.11*((z-.004)/.078)**1.6 if z>.004 else 1); return .080*k*r*math.cos(a),.097*k*r*math.sin(a),z
    P.append(grid('band',band,N,3,d['band'],closedu=True))
    def brim(v,a,t):
        c,s=math.cos(a),math.sin(a); rx=.078+(.128-.078)*v; ry=.095+(.150-.095)*v; side=abs(c)**2; z=.002+.011*side*v**2.2-.008*max(0,-s)*v**2+t
        return rx*c,ry*s,z
    P.append(grid('btop',lambda u,v:brim(v,2*math.pi*u,.0022),N,8,d['felt'],closedu=True)); P.append(grid('bbot',lambda u,v:brim(1-v,2*math.pi*u,-.0008),N,8,d['felt'],closedu=True))
    P.append(tube('edge',[brim(1,2*math.pi*i/N,.0007) for i in range(N)],.0019,d['band'],6,closed=True))
    for o in P[:4]:
        bm=bmesh.new(); bm.from_mesh(o.data); bmesh.ops.remove_doubles(bm,verts=bm.verts,dist=1e-5); bmesh.ops.recalc_face_normals(bm,faces=bm.faces) if o is P[0] else None; bm.to_mesh(o.data); bm.free()
    return join('prop_fedora_v2',P)
def recorder(d):
    P=[box('base',(.140,.225,.022),(0,0,.013),d['dkplastic'],.004,3),box('body',(.132,.216,.030),(0,.001,.037),d['ltplastic'],.0055,3)]
    P.append(box('deck',(.122,.112,.003),(0,-.036,.0525),d['dkplastic'],.001,2)); P.append(box('lid',(.108,.060,.004),(0,-.016,.0545),d['ltplastic'],.0015,2)); P.append(box('win',(.082,.022,.0012),(0,-.016,.0570),d['win'],0))
    for i in range(6): P.append(box('key',(.0185,.026,.010),(-.050+i*.020,-.078,.0560),d['redkey'] if i==0 else d['key'],.0018,2,rot=(6,0,0)))
    P.append(box('grille',(.112,.066,.0014),(0,.066,.0524),d['ltplastic'],.0005,1))
    for r in range(9): P.append(box('slot',(.102,.0026,.0008),(0,.040+r*.0065,.0533),d['dkplastic'],0))
    for x in(-1,1):
        for y in(-1,1): P.append(box('foot',(.012,.012,.004),(x*.055,y*.095,.002),d['dkplastic'],0))
    return join('prop_cassette_recorder_v2',P)
def notebook(d):
    n=768; im=Image.new('RGB',(n,1024),(222,226,228)); dr=ImageDraw.Draw(im)
    for y in range(120,1000,30): dr.line((40,y,n-24,y),fill=(178,192,203),width=2)
    dr.line((78,0,78,1024),fill=(196,150,150),width=2); p=f'{TEX}/notepage.png'; im.save(p)
    m=bpy.data.materials.new('NotePage'); m.use_nodes=True; b=next(x for x in m.node_tree.nodes if x.type=='BSDF_PRINCIPLED'); t=m.node_tree.nodes.new('ShaderNodeTexImage'); t.image=img(p); m.node_tree.links.new(t.outputs[0],b.inputs['Base Color']); b.inputs['Roughness'].default_value=.85
    w,l=.185,.262; P=[box('cover',(w,l,.0022),(0,0,.0011),d['dkplastic'],.0008,2),box('pages',(w-.006,l-.006,.010),(.001,0,.0074),d['pedge'],.0006,1)]
    P.append(grid('page',lambda u,v:(-w/2+.006+(w-.010)*u,-l/2+.004+(l-.008)*v,.0128+.0007*math.sin(math.pi*u)),6,6,m))
    for i in range(24):
        y=-l/2+.012+i*(l-.024)/23; P.append(tube('ring',[(-w/2+.004+.0072*math.cos(a),y,.0072+.0080*math.sin(a)) for a in np.linspace(0,2*math.pi,13)[:-1]],.00075,d['wire'],5,closed=True))
    pen=lathe('pen',[(0,-.070),(.0010,-.070),(.0034,-.056),(.0044,-.048),(.0046,.010),(.0050,.011),(.0050,.052),(.0042,.056),(.0030,.066),(0,.067)],d['pen'],18)
    pen.data.transform(Matrix.Translation((.035,.030,.0182))@Matrix.Rotation(math.radians(8),4,'Z')@Matrix.Rotation(math.radians(-90),4,'X').to_4x4()); P+= [pen,box('clip',(.0022,.036,.0012),(.0313,.053,.0236),d['pen'],.0004,1,rot=(0,0,8))]
    return join('prop_notebook_pen_v2',P)
def folder(d):
    w,l=.155,.225; P=[box('back',(w,l,.0011),(0,0,.0008),d['manila'],.0003,1,uv=3)]
    P.append(box('sheet',(w-.012,l-.010,.0030),(.005,-.001,.0030),d['paper'],.0003,1,rot=(0,0,-1.5))); P.append(box('redsheet',(.050,.030,.0009),(.052,-.040,.0052),d['redtab'],0,rot=(0,0,-6)))
    P.append(box('tab',(.034,.050,.0010),(w/2+.010,-.045,.0010),d['paper'],.0003,1)); P.append(box('tab2',(.022,.040,.0010),(w/2+.006,.004,.0052),d['redtab'],.0003,1))
    P.append(grid('front',lambda u,v:(-w/2+w*u,-l/2+l*v,.0058+.0055*u*u),8,2,d['manila'],uv=1)); P.append(grid('frontb',lambda u,v:(w/2-w*u,-l/2+l*v,.0052+.0055*(1-u)**2),8,2,d['manila']))
    P.append(grid('label',lambda u,v:(-.030+.062*u,.020+.040*v,.0066+.0055*(( -.030+.062*u+w/2)/w)**2),4,1,d['label'])); return join('prop_manila_folder_v2',P)
def ashtray(d):
    o=lathe('ash',[(0,.006),(.036,.006),(.040,.010),(.041,.026),(.043,.029),(.055,.0295),(.0590,.027),(.0600,.022),(.0590,.004),(.0565,0),(0,0)],d['ash'],64,angle=50); P=[o]
    for i in range(3):
        a=math.radians(35+120*i); P.append(box('n',(.020,.0095,.0042),(.050*math.cos(a),.050*math.sin(a),.0290),d['band'],.001,1,rot=(0,0,math.degrees(a))))
    return join('prop_ashtray_v2',P)
# ---- stand-ins: the game has its own versions, these only fill the test room ----
def mug(d):
    P=[lathe('m',[(0,.004),(.033,.004),(.0365,.010),(.0372,.096),(.0385,.099),(.0408,.098),(.0410,.094),(.0405,.006),(.038,0),(0,0)],d['ceramic'],48)]
    P.append(tube('h',[(-.040+(-.030)*math.sin(t)*1.0,0,.052+.030*math.cos(t)) for t in np.linspace(.05,math.pi-.05,14)],.0055,d['ceramic'],10)); P.append(lathe('tea',[(0,.074),(.0368,.074)],d['win'],32)); return join('standin_mug',P)
def bottle(d):
    P=[lathe('b',[(0,0),(.0175,0),(.0185,.002),(.0185,.050),(.016,.054),(.016,.056),(0,.056)],d['amber'],32),lathe('c',[(0,.055),(.0205,.055),(.0205,.071),(.0195,.073),(0,.073)],d['cap'],40),lathe('l',[(.0188,.012),(.0188,.044)],d['cap'],32)]; return join('standin_bottle',P)
def blotter(d):
    w,l=.690,.430; P=[box('b',(w,l,.005),(0,0,.0025),d['blot'],.0012,2)]; pw,pl=.615,.405; cut=.075
    im=Image.new('RGB',(1536,1024),(206,211,213)); r=np.random.default_rng(3); dr=ImageDraw.Draw(im,'RGBA')
    for (cx,cy,s) in((1250,800,70),(1190,770,40),(1315,780,38),(1260,730,26),(1140,810,14),(1350,730,12),(1210,860,18)):
        q=[(cx+s*(1+.25*r.normal())*math.cos(a)*1.3,cy+s*(1+.25*r.normal())*math.sin(a)*.7) for a in np.linspace(0,2*math.pi,18)]; dr.polygon(q,fill=(140,143,140,110))
    from PIL import ImageFilter; im=im.filter(ImageFilter.GaussianBlur(3)); p=f'{TEX}/blotpaper.png'; im.save(p)
    m=bpy.data.materials.new('BlotPaper'); m.use_nodes=True; b=next(x for x in m.node_tree.nodes if x.type=='BSDF_PRINCIPLED'); t=m.node_tree.nodes.new('ShaderNodeTexImage'); t.image=img(p); m.node_tree.links.new(t.outputs[0],b.inputs['Base Color']); b.inputs['Roughness'].default_value=.9
    def f(u,v):
        x=-pw/2+pw*u; y=-pl/2+pl*v; e=max(0,abs(x)-(pw/2-cut)); lim=pl/2-e*.75
        y=max(-lim,min(lim,y)) if x<0 or y>0 else y
        z=.0060; k=((x-(pw/2-.105))+(-(y)-(pl/2-.030)))/1.414
        if k>0: R=.034; a=min(k/R,1.75); o=R*math.sin(a)-k; x+=o*.707; y-=o*.707; z+=R*(1-math.cos(a))
        return x,y,z
    g=grid('p',f,60,42,m); P.append(g); m.use_backface_culling=False; return join('standin_blotter',P)
def phone(d):
    c=d['phone']; P=[]
    P.append(prism('body',[(-.115,.006),(.115,.006),(.115,.086),(.075,.098),(.028,.100),(-.095,.052),(-.115,.040)],.205,c,'x',.007,4)); P.append(box('foot',(.19,.21,.008),(0,0,.004),d['dkplastic'],.002,1))
    a=math.radians(21.5); M=Matrix.Translation((0,-.035,.0772))@Matrix.Rotation(a,4,'X'); face=[box('fp',(.165,.118,.003),(0,0,0),c,.0012,2)]
    for r in range(4):
        for q in range(3): face.append(box('k',(.0170,.0145,.008),(-.004+(q-1)*.0235,.030-r*.0205,.0045),d['btn'],.0018,2))
    face.append(box('strip',(.070,.0055,.002),(-.004,-.0495,.0022),d['btn'],.0005,1))
    for o in face: o.data.transform(M)
    P+=face
    for s in(-1,1): P.append(prism('prong',[(.012,.095),(.046,.095),(.046,.122),(.040,.130),(.018,.130),(.012,.122)],.016,c,'x',.004,3,center=(s*.045,.012,0)))
    pts=[(x,.041,.140-.55*x*x) for x in np.linspace(-.112,.112,17)]; P.append(tube('grip',pts,[.0205,.0215,.0185,.0165,.0155]+[.015]*7+[.0155,.0165,.0185,.0215,.0205],c,20))
    for s in(-1,1): e=lathe('cup',[(0,-.024),(.024,-.024),(.0285,-.018),(.0290,-.006),(.026,.012),(.018,.022),(0,.026)],c,28); e.data.transform(Matrix.Translation((s*.112,.041,.126))@Matrix.Rotation(math.radians(-s*12),4,'Y')); P.append(e)
    # coiled cord on the left
    path=[(-.128,.030,.112),(-.150,.005,.085),(-.172,-.030,.048),(-.186,-.050,.016),(-.178,-.075,.009),(-.150,-.090,.009),(-.120,-.080,.010),(-.104,-.062,.014)]; pp=np.array(path); tt=np.linspace(0,1,len(pp)); T=np.linspace(0,1,60); C=np.stack([np.interp(T,tt,pp[:,i]) for i in range(3)],1)
    for _ in range(6): C[1:-1]=.25*C[:-2]+.5*C[1:-1]+.25*C[2:]
    n=620; tq=np.linspace(0,1,n); B=np.stack([np.interp(tq,T,C[:,i]) for i in range(3)],1); G=np.gradient(B,axis=0); G/=np.linalg.norm(G,axis=1,keepdims=True); U=np.cross(G,[0,0,1.]); U/=np.linalg.norm(U,axis=1,keepdims=True)+1e-9; V=np.cross(G,U); ph=np.arange(n)*2*math.pi/9
    hel=B+.0052*(np.cos(ph)[:,None]*U+np.sin(ph)[:,None]*V); P.append(tube('cord',hel,.0016,c,5)); return join('standin_phone',P)
def door(d):
    leaf=mat('StandInDoor',tex=texset('door2','#26343F',.06,.5,.04,bump=.06,seed=71),nstr=.3); hw=mat('StandInDoorHardware',color='#3B454D',rough=.35,metal=.9); gl=mat('StandInDoorGlass',color='#080C10',rough=.6,spec=.1); W,H=.90,2.155; P=[]
    # leaf made from stiles and rails so the glass sits in a real opening. origin: left bottom of the leaf, on the wall plane, faces -Y
    P+=[box('sl',(.175,.040,H),(.0875,-.002,H/2),leaf,.002,2),box('sr',(.185,.040,H),(W-.0925,-.002,H/2),leaf,.002,2),box('rt',(W-.36,.040,.175),(W/2,-.002,H-.0875),leaf,.002,2),box('rb',(W-.36,.040,.725),(W/2,-.002,.3625),leaf,.002,2)]
    x0,x1,z0,z1=.175,W-.185,.725,H-.175; cx,cz=(x0+x1)/2,(z0+z1)/2; P.append(box('g',(x1-x0,.006,z1-z0),(cx,.006,cz),gl,0))
    for (w,h,x,z) in((x1-x0+.03,.022,cx,z0),(x1-x0+.03,.022,cx,z1),(.022,z1-z0,x0,cz),(.022,z1-z0,x1,cz)): P.append(box('bead',(w,.018,h),(x,-.024,z),leaf,.005,3))
    for i in range(5): P.append(box('gr',(.004,.004,.50),(x0+.02+i*(x1-x0-.04)/4,-.0212,.36),gl,0))
    for z in(.11,.61): P.append(box('gr',(x1-x0-.036,.004,.004),(cx,-.0212,z),gl,0))
    for (w,h,x,z) in((.075,H+.09,-.045,(H+.09)/2),(.075,H+.09,W+.045,(H+.09)/2),(W+.165,.080,W/2,H+.050)):
        P.append(box('cs',(w,.045,h),(x,-.020,z),leaf,.004,3)); v=w<h; P.append(box('cs2',(w*.45 if v else w,.062,h if v else h*.45),(x+(-.018 if x<0 else .018)*(1 if v else 0),-.026,z+(0 if v else .018)),leaf,.005,3))
    P+=[box('gap',(.006,.02,H),(-.004,.004,H/2),gl,0),box('gap',(.006,.02,H),(W+.004,.004,H/2),gl,0),box('gap',(W,.02,.006),(W/2,.004,H+.004),gl,0)]
    P.append(box('esc',(.058,.006,.215),(.085,-.025,.985),hw,.0015,2)); P.append(tube('lv',[(.085,-.026,1.02),(.085,-.062,1.02),(.100,-.070,1.02),(.150,-.070,1.016),(.205,-.066,1.012)],[.009,.009,.0095,.0085,.0070],hw,14))
    for z in(.35,1.0,1.8): P.append(tube('hinge',[(W+.004,-.026,z-.05),(W+.004,-.026,z+.05)],.007,hw,10))
    return join('standin_door',P)
