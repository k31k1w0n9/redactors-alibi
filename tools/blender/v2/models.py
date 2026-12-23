"""Original Office 304 models, made from measurements of target picture 1. Each function returns one object, origin on its base."""
from lib import *
def M():
    """shared materials (glTF-safe: colour, roughness, metal, normal, emission only)"""
    d={}
    t=lambda n,*a,**k: texset(n,*a,**k)
    d['desk']=mat('DeskSlatePaint',tex=t('desk3','#3C5065',.09,.50,.06,bump=.10,seed=3,mottle=1.9),nstr=.35)
    d['deskbody']=mat('DeskBodyPaint',tex=t('deskbody3','#2D4055',.08,.56,.05,bump=.10,seed=8,mottle=1.8),nstr=.35)
    d['wood']=mat('ChairDarkWood',tex=t('chairwood2','#222D38',.05,.52,.05,bump=.06,seed=11),nstr=.5)
    d['steel']=mat('CabinetSteelPaint',tex=t('cabsteel3','#485F70',.05,.46,.05,bump=.12,seed=21,mottle=1.5),nstr=.4)
    d['steelin']=mat('CabinetInside',color='#1B2733',rough=.7)
    d['nickel']=mat('SatinNickel',color='#A9B4BC',rough=.34,metal=1)
    d['nickel2']=mat('SlotSteel',color='#5E6E7A',rough=.42,metal=.4)
    d['handle']=mat('DrawerHandle',color='#8CA0AD',rough=.42,metal=.25)
    d['card']=mat('LabelCard',color='#5A6D7B',rough=.8)
    d['brass']=mat('AgedBrass',tex=t('brass','#A67A45',.12,.34,.10,metal=1,bump=.12,seed=31,mottle=1.4),nstr=.4)
    d['bronze']=mat('DarkBronze',tex=t('bronze','#75613F',.18,.42,.12,metal=1,bump=.15,seed=35,mottle=1.4),nstr=.5)
    d['knob']=mat('BlackBronze',color='#2A2A26',rough=.35,metal=.9)
    d['enamel']=mat('BlackEnamel',tex=t('enamel2','#0D1216',.04,.40,.05,bump=.05,seed=41),nstr=.25,coat=.2)
    d['white']=mat('WhiteEnamel',tex=t('whiteenamel','#DDE4E8',.03,.38,.04,bump=.05,seed=45),nstr=.25)
    d['bulb']=mat('PendantBulb',color='#FFFFFF',rough=.3,emis='#F2F8FF',estr=14)
    d['lampbulb']=mat('LampBulb',color='#FFE9D8',rough=.3,emis='#FFD9BE',estr=7)
    d['frame']=mat('BlackSteelFrame',tex=t('frame','#0F151B',.10,.42,.06,metal=.4,bump=.10,seed=51),nstr=.4)
    d['plate']=mat('SwitchIvory',color='#C9D2D6',rough=.42)
    d['screw']=mat('SwitchScrew',color='#8D989E',rough=.4,metal=.8)
    d['gasket']=mat('DarkGap',color='#070B10',rough=.9)
    return d

def lamp(m):
    """red banker's lamp. 0.28 wide shade, 0.30 tall. Front (open side of the chain) faces -Y."""
    P=[]
    # stepped base: foot, sloped shoulder, top plate with a sunk lip
    def frus(n,w0,d0,w1,d1,z0,z1,b): 
        v=[(sx*w0/2,sy*d0/2,z0) for sx,sy in((-1,-1),(1,-1),(1,1),(-1,1))]+[(sx*w1/2,sy*d1/2,z1) for sx,sy in((-1,-1),(1,-1),(1,1),(-1,1))]
        o=new(n,v,[(3,2,1,0),(4,5,6,7)]+[(i,(i+1)%4,4+(i+1)%4,4+i) for i in range(4)]); return _f(o,b)
    def _f(o,b): 
        from lib import _finish; return _finish(o,m['bronze'],b,3,uv=4)
    P+=[frus('foot',.205,.135,.205,.135,0,.010,.0022),frus('shoulder',.200,.130,.150,.086,.010,.030,.0018),frus('lip',.150,.086,.150,.086,.030,.034,.0012),frus('plate',.136,.072,.132,.068,.034,.0365,.0010)]
    P.append(lathe('collar',[(0,.036),(.017,.036),(.017,.039),(.013,.042),(.0105,.044),(.0100,.050),(.0078,.052),(.0075,.214),(.0100,.216),(.0100,.224),(.0060,.228),(0,.228)],m['brass'],28,uvs=(6,1)))
    # shade: half barrel of red glass, rolled left end, flat right end
    L=.280; zc=.186; ry=.071; rz=.113; th=.0030
    def prof(t,k,inset):   # t 0..1 front lip -> over the top -> back lip
        a=math.pi*t; c,s=math.cos(a),math.sin(a); e=.95
        y=-math.copysign(abs(c)**e,c)*(ry-inset)*k; z=abs(s)**.93*(rz-inset)*k
        return y,z
    def shade(inset,mt,flip,name):
        n=30
        def ends(u):       # rounded shoulders at both ends, tighter on the right
            x=-L/2+L*u; d=min(u,1-u)*L; r=.020 if u<.5 else .012
            return x,(1 if d>=r else .80+.20*math.sqrt(max(0,1-((r-d)/r)**2)))
        us=[0,.004,.012,.025,.045,.07]+list(np.linspace(.12,.90,9))+[.955,.972,.985,.995,1]
        vs=[];fs=[];uvs=[]
        for u in us:
            x,k=ends(u); x+= (inset if u<.02 else -inset if u>.98 else 0)
            for j in range(n+1): y,z=prof(j/n,k,inset); vs.append((x,y,zc+z)); uvs.append((u,j/n))
        N=n+1
        for i in range(len(us)-1):
            for j in range(n): a=i*N+j; q=(a,a+N,a+N+1,a+1); fs.append(q if flip else q[::-1])
        for i,rev in((0,False),(len(us)-1,True)):   # end caps
            c=len(vs); x=vs[i*N][0]; vs.append((x,0,zc)); uvs.append((us[i],.25))
            for j in range(n): q=(c,i*N+j,i*N+j+1); fs.append(q if (rev!=flip) else q[::-1])
        me=bpy.data.meshes.new(name); me.from_pydata([tuple(map(float,v)) for v in vs],[],fs); l=me.uv_layers.new(name='UVMap').data
        for lp in me.loops: l[lp.index].uv=uvs[lp.vertex_index]
        o=bpy.data.objects.new(name,me); bpy.context.scene.collection.objects.link(o)
        from lib import _finish; return _finish(o,mt,0,angle=50,keepuv=True)
    P+=[shade(0,m['shade'],True,'shade_out'),shade(th,m['shadein'],False,'shade_in')]
    # thin rim that closes the glass edge
    rim=[(-L/2+.001,-.0555,zc),(-L/2+.012,-ry+.0015,zc),(L/2-.008,-ry+.0015,zc),(L/2-.001,-.0555,zc),(L/2-.001,.0555,zc),(L/2-.008,ry-.0015,zc),(-L/2+.012,ry-.0015,zc),(-L/2+.001,.0555,zc)]
    P.append(tube('rim',rim,.0017,m['shade'],8,closed=True))
    tl=Matrix.Translation((0,0,zc+.050))@Matrix.Rotation(math.radians(-27),4,'X')@Matrix.Translation((0,0,-zc-.050))
    for o in P[-3:]: o.data.transform(tl)
    # bracket, bulb, side knob, chain
    P.append(tube('arm',[(0,0,.222),(0,0,.262),(0,.0,.292)],.005,m['brass'],10))
    P.append(tube('socket',[(-.088,0,.226),(-.050,0,.226)],[.013,.013],m['brass'],16))
    P.append(sphere('lampbulb',.026,(-.006,0,.212),m['lampbulb'],24,14,(1.75,1,1)))
    kn=lathe('knob',[(0,0),(.0115,0),(.0125,.002),(.0115,.005),(.0065,.0075),(.0055,.014),(.0085,.018),(.0100,.025),(.0088,.033),(.0050,.0385),(0,.040)],m['knob'],20)
    kn.data.transform(Matrix.Translation((L/2-.002,0,zc+.040))@Matrix.Rotation(math.pi/2,4,'Y')); P.append(kn)
    cx,cy=.100,-.040; z0,z1=zc+.030,.062; k=30
    for i in range(k): P.append(sphere(f'bead{i}',.0017,(cx,cy,z0-(z0-z1)*i/(k-1)),m['brass'],6,4))
    P.append(sphere('ball',.0072,(cx,cy,z1-.0075),m['brass'],20,12))
    return join('prop_banker_lamp_red_v2',P)

def pendant(m,drop=.75):
    """wide black cone pendant. Origin at the centre of the rim, cord goes up."""
    out=[(.2050,.000),(.2068,.003),(.2050,.006),(.2010,.010),(.1950,.020),(.1860,.036),(.1720,.053),(.1500,.069),(.1230,.0815),(.0930,.0905),(.0670,.0965),(.0500,.1030),(.0400,.1130),(.0350,.1260),(.0330,.1420),(.0325,.1800),(.0300,.1850),(.0160,.1900),(.0060,.1960)]
    P=[lathe('shade_out',out,m['enamel'],72,uvs=(3,1),angle=60)]
    inn=[(.0010,.0915),(.0300,.0905),(.0650,.0890),(.0920,.0835),(.1210,.0745),(.1470,.0625),(.1680,.0470),(.1815,.0310),(.1905,.0165),(.1965,.0060),(.2010,.0018),(.2050,.0000)]
    P.append(lathe('shade_in',inn[::-1],m['white'],72,uvs=(3,1),angle=60))
    # inside must face down / inward
    me=P[-1].data; me.flip_normals() if me.polygons[0].normal.z>0 else None
    P.append(lathe('socket',[(0,.050),(.019,.050),(.0205,.053),(.0205,.092),(0,.092)],m['white'],24))
    P.append(sphere('bulb',.036,(0,0,.024),m['bulb'],32,20))
    P.append(tube('cord',[(0,0,.19),(0,0,.19+drop)],.0045,m['enamel'],10))
    P.append(lathe('canopy',[(0,.19+drop-.035),(.012,.19+drop-.033),(.040,.19+drop-.018),(.052,.19+drop-.004),(.052,.19+drop),(0,.19+drop)],m['enamel'],32,uvs=(3,1)))
    return join('prop_pendant_cone_v2',P)

def desk(m,W=1.95,D=.88,HT=.76,slot=False):
    """smooth slate desk. Drawer side faces -Y."""
    P=[box('top',(W,D,.030),(0,0,HT-.015),m['desk'],.0035,3,uv=1.1)]
    P.append(box('under',(W-.07,D-.07,.010),(0,0,HT-.035),m['deskbody'],.001,1,uv=1.1))
    pw,pd=.46,D-.10; ph=HT-.040-.045; zc=.045+ph/2; ox=W/2-.055-pw/2; fy=-pd/2
    for s in(-1,1):
        x=s*ox; P.append(box('ped',(pw,pd,ph),(x,0,zc),m['deskbody'],.003,2,uv=1.1)); P.append(box('kick',(pw-.05,pd-.06,.05),(x,0,.025),m['deskbody'],.002,1))
        # stiles that stand proud, then drawers set in a dark gap
        zt=.045+ph; hs=[.150,.150,.300]; z=zt-.028
        for h in hs:
            cz=z-h/2; P.append(box('gap',(pw-.062,.006,h+.008),(x,fy-.0012,cz),m['gasket'],0)); 
            P.append(box('drawer',(pw-.074,.020,h-.004),(x,fy-.004,cz),m['deskbody'],.0028,3,uv=1.1))
            hz=cz; P.append(box('pull',(.098,.010,.013),(x,fy-.036,hz),m['handle'],.0028,3))
            for q in(-1,1): P.append(box('post',(.010,.024,.010),(x+q*.036,fy-.024,hz),m['handle'],.0015,2))
            z-=h+.022
        for q in(-1,1): P.append(box('stile',(.026,.012,ph),(x+q*(pw/2-.013),fy-.004,zc),m['deskbody'],.002,2,uv=1.1))
    # knee-hole apron, front and back
    kw=2*(ox-pw/2); 
    P.append(box('apron',(kw,.020,.075),(0,fy+.030,HT-.040-.0375),m['deskbody'],.002,2,uv=1.1)); P.append(box('apronb',(kw,.020,.075),(0,-fy-.030,HT-.040-.0375),m['deskbody'],.002,2,uv=1.1))
    if slot:   # the recessed steel slot for the truth slips, as on the old desk
        sx,sy=W/2-.24,D/2-.075; P+= [box('slotframe',(.34,.09,.004),(sx,sy,HT+.0012),m['nickel2'],.0012,2),box('slotrec',(.28,.030,.0012),(sx,sy,HT+.0034),m['gasket'],0)]
    return join('prop_desk_slate_v2',P)

def chair(m):
    """slatted wooden desk chair. The back rest is at -Y? No: sitter faces -Y, back rest at +Y."""
    w=m['wood']; P=[]; yb=.205; rake=.16   # back leans away (+Y) as it goes up
    Y=lambda z: yb+max(0,z-.45)*rake
    # crest rail: shaped top line, bent in plan, ends turned back
    n=40; W=.500; zb,zt=.985,1.055
    def top(u): x=abs(2*u-1); return zt+.007*(1/(1+math.exp((x-.62)*26)))-.020*max(0,(x-.93)/.07)**2
    def bend(u): x=2*u-1; return .034*x*x
    v=[];f=[]
    for i in range(n+1):
        u=i/n; x=-W/2+W*u; e=.011+.002*math.cos(math.pi*(2*u-1)/2)
        for (yy,zz) in((-e,zb),(e,zb),(e,top(u)),(-e,top(u))): v.append((x,Y(zz)-bend(u)+yy,zz))
    for i in range(n):
        for k in range(4): a=i*4+k; b=i*4+(k+1)%4; f.append((a,b,b+4,a+4))
    f+=[(0,1,2,3),(n*4+3,n*4+2,n*4+1,n*4)]
    o=new('crest',v,f)
    from lib import _finish; P.append(_finish(o,w,.0045,3,uv=3))
    # outer posts, a little closer at the seat, running down as back legs
    for s in(-1,1):
        pts=[(s*.188,yb+.045,0),(s*.183,yb+.012,.24),(s*.180,yb,.44),(s*.186,Y(.70),.70),(s*.201,Y(.995)-bend(.9),.995)]
        P.append(ribbon('post',pts,.030,.024,w,[.8,.95,1.1,1.05,1.0]))
    # five flat spindles, fanned
    for i in range(5):
        q=(i-2)/2; P.append(ribbon('slat',[(q*.066,yb-.012,.445),(q*.074,Y(.70)-.004,.70),(q*.086,Y(1.0)-bend(.5+q*.17),.995)],.0165,.011,w,[1,1,1]))
    # seat with a rounded front, slight dish, rails, front legs, stretchers
    seat=[]; 
    for x,y in rrect(.445,.430,.045,6): seat.append((x*(1.0 if y<0 else .93),y))
    P.append(prism('seat',seat,.032,w,'z',.008,3,uv=3,center=(0,0,.440)))
    for s in(-1,1):
        P.append(tube('leg',[(s*.190,-.185,0),(s*.178,-.172,.20),(s*.168,-.160,.426)],[.0125,.0175,.0190],w,14,uv=3))
        P.append(tube('side',[(s*.184,-.178,.165),(s*.186,yb+.018,.165)],.0095,w,10,uv=3))
    P.append(tube('frontst',[(-.181,-.174,.235),(.181,-.174,.235)],.0100,w,10,uv=3)); P.append(tube('backst',[(-.183,yb+.014,.225),(.183,yb+.014,.225)],.0095,w,10,uv=3))
    return join('prop_chair_slatted_v2',P)
def ribbon(name,pts,wx,wy,mt,k):
    """rectangular bar that follows points, smooth between them"""
    P=np.array(pts,float); t=np.linspace(0,1,len(P)); tt=np.linspace(0,1,13); C=np.stack([np.interp(tt,t,P[:,i]) for i in range(3)],1); K=np.interp(tt,t,k)
    # light smoothing so bends are not kinked
    for _ in range(2): C[1:-1]=.25*C[:-2]+.5*C[1:-1]+.25*C[2:]
    v=[];f=[]
    for c,q in zip(C,K):
        for a,b in((-1,-1),(1,-1),(1,1),(-1,1)): v.append((c[0]+a*wx/2*q,c[1]+b*wy/2*q,c[2]))
    for i in range(len(C)-1):
        for j in range(4): a=i*4+j; b=i*4+(j+1)%4; f.append((a,b,b+4,a+4))
    f+=[(3,2,1,0),tuple(range(len(v)-4,len(v)))]
    from lib import _finish; return _finish(new(name,v,f),mt,.0035,2,uv=3)

def switch(m):
    """single toggle wall switch. Back sits on the wall at y=0, faces -Y."""
    P=[prism('plate',rrect(.082,.132,.004,4),.0065,m['plate'],'y',.0020,3,center=(0,-.0032,0))]
    P.append(prism('slot',rrect(.0125,.0265,.001,2),.0010,m['gasket'],'y',center=(0,-.0067,0)))
    P.append(box('toggle',(.0095,.017,.0115),(0,-.0120,.0045),m['plate'],.0018,3,rot=(-28,0,0)))
    for s in(-1,1):
        c=lathe('screw',[(0,0),(.0034,0),(.0032,.0009),(0,.0013)],m['screw'],16); c.data.transform(Matrix.Translation((0,-.0064,s*.0400))@Matrix.Rotation(math.pi/2,4,'X')); P.append(c)
        P.append(box('cut',(.0052,.0004,.0008),(0,-.0078,s*.0400),m['gasket'],0))
    return join('prop_light_switch_v2',P)

def cabinet(m,opened=.13,W=.62,D=.60,H=1.40):
    """four drawer steel cabinet, second drawer from the top is open. Faces -Y."""
    s=m['steel']; P=[]; t=.018; fy=-D/2
    P+=[box('L',(t,D,H-.021),(-W/2+t/2,0,(H-.021)/2),s,.0020,2),box('R',(t,D,H-.021),(W/2-t/2,0,(H-.021)/2),s,.0020,2),box('T',(W+.002,D+.002,.022),(0,0,H-.011),s,.0030,3),box('B',(W-.01,D-.01,.05),(0,0,.025),s,.002,2),box('Bk',(W-.01,.012,H-.02),(0,D/2-.006,H/2),s,0)]
    n=4; top=H-.030; bot=.055; pit=(top-bot)/n
    P.append(box('inside',(W-.05,.006,H-.08),(0,D/2-.02,H/2),m['steelin'],0))
    for i in range(n):
        z=top-pit*(i+.5); h=pit-.012; w=W-2*t-.006; o=opened if i==1 else 0
        P.append(box('rail',(W-2*t,.02,.012),(0,fy+.012,top-pit*(i+1)),s,.001,1))
        y=fy-.004-o; P.append(box('front',(w,.020,h),(0,y+.010,z),s,.0032,3))
        if o:   # drawer body, thin sides with a rolled top edge, hanging folders
            L=.50; sh=h*.80; zz=z-h/2+sh/2+.012
            for q in(-1,1):
                P.append(box('dside',(.0025,L,sh),(q*(w/2-.016),y+.02+L/2,zz),s,0)); P.append(box('dlip',(.009,L,.009),(q*(w/2-.016),y+.02+L/2,zz+sh/2),s,.002,2)); P.append(box('slide',(.010,L,.026),(q*(w/2-.010),y+.02+L/2,z-.012),m['handle'],.0015,1))
            P.append(box('dbot',(w-.03,L,.003),(0,y+.02+L/2,z-h/2+.012),m['steelin'],0))
            for k in range(9): P.append(box('file',(w-.06,.004,sh*.86+.012*((k*7)%3-1)),(0,y+.045+k*.013,zz+.004),m['card'],.0008,1,rot=(4-(k*5)%7,0,0)))
        else: P.append(box('block',(w-.02,.04,h-.01),(0,y+.045,z),m['steelin'],0))
        # label holder and bar handle
        lx,lz=0,z+h*.20; a,b,c=.072,.052,.0055
        P.append(box('card',(a-.006,.0012,b-.006),(lx,y-.0008,lz),m['card'],0))
        for q in(-1,1): P.append(box('lh',(a,.004,c),(lx,y-.002,lz+q*(b-c)/2),m['handle'],.0010,2)); P.append(box('lv',(c,.004,b),(lx+q*(a-c)/2,y-.002,lz),m['handle'],.0010,2))
        hz=z-h*.22; P.append(box('bar',(.118,.0125,.0105),(0,y-.0300,hz),m['handle'],.0028,3))
        for q in(-1,1): P.append(box('leg',(.010,.028,.0095),(q*.050,y-.0140,hz),m['handle'],.0014,2))
    return join('prop_filing_cabinet_v2',P)

def partition(m,W=1.203,H=1.985,z0=.0):
    """black steel frame with three fluted panes. Runs along X, room side faces -Y. Panes are their own objects so the game's glass shader can go on them."""
    f=m['frame']; P=[]; d=.055; x=lambda q:q-W/2
    bars=[(0,.022),(.219,.052),(.786,.048),(1.110,.040)]          # left edge, two mullions, right edge
    for a,w in bars: P.append(box('v',(w,d,H-z0),(x(a+w/2),0,(H+z0)/2),f,.0025,2,uv=2))
    end=1.150
    P.append(box('head',(end,d+.006,.052),(x(end/2),0,H-.026),f,.0025,2,uv=2)); P.append(box('sill',(end,d+.006,.062),(x(end/2),0,z0+.031),f,.0025,2,uv=2))
    glass=[(bars[i][0]+bars[i][1],bars[i+1][0]) for i in range(3)]
    for a,b in glass:   # slim glazing beads
        for q in(-1,1): P.append(box('bead',(.008,.010,H-z0-.114),(x(a+.004 if q<0 else b-.004),-.014,(H+z0)/2+.005),f,.0015,1))
    fr=join('prop_partition_frame_v2',P); panes=[]
    for i,(a,b) in enumerate(glass):
        w=b-a
        front=grid('pf',lambda u,v,a=a,w=w:(x(a+w*u),-.0025,z0+.060+(H-.050-z0-.060)*v),1,1,m['glass'])
        back=grid('pb',lambda u,v,a=a,w=w:(x(a+w*(1-u)),.0025,z0+.060+(H-.050-z0-.060)*v),1,1,m['glass'])
        panes.append(join(f'FlutedPane_v2_{"ABC"[i]}',[front,back]))
    return fr,panes
