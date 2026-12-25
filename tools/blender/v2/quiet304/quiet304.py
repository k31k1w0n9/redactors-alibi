"""The quiet Office 304. Few things, plain faces, round shapes. Original models, CC0.
Run: OUT=<folder> TEX=<folder> python quiet304.py [names]. Units: metres, Z up, front faces -Y."""
import sys, os; sys.path.insert(0,os.path.join(os.path.dirname(os.path.abspath(__file__)),'..')); sys.path.insert(0,'/home/user/work/src')
from lib import *
from lib import _finish
import models as mo
OUT=os.environ.get('OUT','/home/user/work/glb'); only=sys.argv[1:]

def M():
    d={}
    d['steel']=mat('CabinetSteelPaint',tex=texset('cabsteel3','#485F70',.05,.46,.05,bump=.12,seed=21,mottle=1.5),nstr=.4); d['gap']=mat('DarkGap',color='#070B10',rough=.9); d['knob']=mat('SatinNickel',color='#A9B4BC',rough=.34,metal=1)
    d['opal']=mat('OpalGlass',color='#E9EFF3',rough=.35,emis='#E4EFF6',estr=1.0); d['fit']=mat('LampFitting',color='#1C252D',rough=.4,metal=.6)
    d['shade']=mat('RedShadeGlass',color='#8C090C',rough=.40,emis='#C40C14',estr=.5,double=True,spec=.3); d['shadein']=mat('RedShadeInside',color='#D9564A',rough=.5,emis='#FF4A38',estr=1.0); d['bulb']=mat('LampBulb',color='#FFE9D8',rough=.3,emis='#FFD9BE',estr=3); d['black']=mat('BlackSteel',color='#0D1217',rough=.38,metal=.5)
    d['leather']=mat('ChairLeather',color='#22303C',rough=.55); d['wood']=mat('ChairDarkWood',color='#1A232B',rough=.45); d['cord']=mat('RedString',color='#B00E14',rough=.8)
    d['board']=mat('GreyBoard',color='#5B6A76',rough=.9); d['paper']=mat('PaperWhite',color='#C9CFD2',rough=.9); d['pedge']=mat('PaperEdge',color='#AEB7BC',rough=.95)
    d['case']=mat('RecorderCase',color='#2A343D',rough=.5); d['panel']=mat('RecorderPanel',color='#6F7D88',rough=.42,metal=.35); d['reel']=mat('ReelSteel',color='#AEB9C0',rough=.35,metal=.6); d['tape']=mat('Tape',color='#15110F',rough=.4)
    return d

def globe(d,drop=.615):
    """round white glass lamp, as in old American city halls. Origin: middle of the glass. The rod goes up to the ceiling."""
    r=.142; n=48; prof=[(0,-r*.94)]+[(r*math.sin(a),-r*.94*math.cos(a)) for a in np.linspace(0,math.pi,n)[1:-3]]; top=prof[-1]; prof+=[(.058,top[1]+.012),(.058,top[1]+.026)]
    z=top[1]+.022; P=[lathe('glass',prof,d['opal'],112,angle=80)]
    P.append(lathe('fitter',[(.0,z-.004),(.069,z-.004),(.071,z),(.071,z+.022),(.060,z+.034),(.022,z+.046),(.012,z+.060),(.012,z+.075),(0,z+.075)],d['fit'],40)); P.append(tube('rod',[(0,0,z+.07),(0,0,drop+.0)],.0065,d['fit'],12))
    P.append(lathe('rose',[(0,drop-.030),(.014,drop-.030),(.040,drop-.018),(.062,drop-.004),(.064,drop+.004),(0,drop+.004)],d['fit'],36)); return join('prop_globe_lamp',P)

def dome(d):
    """small red desk lamp with a round shade"""
    zc=.262; R=.112; P=[lathe('base',[(0,0),(.072,0),(.075,.004),(.073,.012),(.052,.020),(.012,.026),(.008,.034),(0,.034)],d['black'],48)]
    P.append(tube('stem',[(0,0,.030),(0,0,zc+.075)],.0062,d['black'],14))
    def cap(k,h,off): return [(k*math.sin(a),off+h*math.cos(a)) for a in np.linspace(math.radians(93),0,22)]
    o=lathe('out',cap(R,.100,zc),d['shade'],64,angle=70); i=lathe('in',cap(R-.004,.095,zc),d['shadein'],64,angle=70); bm=bmesh.new(); bm.from_mesh(i.data); bmesh.ops.reverse_faces(bm,faces=bm.faces); bm.to_mesh(i.data); bm.free(); P+=[o,i]
    P.append(tube('rim',[(R*math.cos(a),R*math.sin(a),zc-.004) for a in np.linspace(0,2*math.pi,65)[:-1]],.0024,d['shade'],8,closed=True)); P.append(lathe('knob',[(0,zc+.098),(.009,zc+.098),(.010,zc+.106),(.006,zc+.114),(0,zc+.115)],d['black'],20)); P.append(sphere('bulb',.026,(0,0,zc+.022),d['bulb'],20,12,(1,1,1.1)))
    return join('prop_dome_lamp_red',P)

def lowcabinet(d,W=1.56,D=.50,H=.98):
    """low steel cabinet, closed, two plain doors on thin legs. The trace is on the front RIGHT corner, next to Victor's chair."""
    s=d['steel']; zb=.135; P=[box('body',(W-.03,D-.02,H-.026-zb),(0,.004,zb+(H-.026-zb)/2),s,.003,2,uv=1.0),box('top',(W,D,.026),(0,0,H-.013),s,.0022,2)]; fy=-(D-.02)/2+.004
    for q in(-1,1):
        w=(W-.03)/2-.016; h=H-.026-zb-.036; x=q*((W-.03)/4+.001); z=zb+.018+h/2; P.append(box('gap',(w+.010,.004,h+.010),(x,fy-.0004,z),d['gap'],0)); P.append(box('door',(w,.018,h),(x,fy-.006,z),s,.0035,3))
        kn=lathe('kn',[(0,0),(.007,0),(.007,.012),(.015,.018),(.0165,.024),(.013,.030),(0,.032)],d['knob'],24); kn.data.transform(Matrix.Translation((q*.050,fy-.015,z+.10))@Matrix.Rotation(math.pi/2,4,'X')); P.append(kn)
        for y in(-1,1): P.append(tube('leg',[(q*(W/2-.075),y*(D/2-.065),zb+.01),(q*(W/2-.060),y*(D/2-.055),0)],[.015,.011],d['fit'],14))
    # the trace, the same as before: a wiped streak, one grey hair, a drop of blood
    bl=mat('DriedBlood',color='#3A0608',rough=.55); hr=mat('GreyHair',color='#B8BCC0',rough=.4); wi=mat('WipedSteel',color='#8096A6',rough=.30,alpha=.55); cx,cy,zt=W/2,-D/2,H+.0002
    P.append(prism('wipe',[(cx-a,cy+b) for a,b in((.004,.006),(.20,.010),(.26,.050),(.20,.105),(.05,.085),(.004,.045))],.0004,wi,'z',center=(0,0,zt+.0002)))
    P.append(tube('hair',[(cx-.030-.055*t,cy+.012+.018*math.sin(3.2*t),zt+.0012+.002*math.sin(6*t)) for t in np.linspace(0,1,14)],.00045,hr,5))
    P+= [sphere('b1',.0032,(cx-.011,cy+.009,zt),bl,12,6,(1,1,.25)),sphere('b2',.0016,(cx-.020,cy+.006,zt),bl,8,5,(1,1,.25)),box('b3',(.0045,.0006,.009),(cx-.012,cy-.0002,H-.0082),bl,0)]
    return join('prop_low_cabinet_p04',P)

def roundchair(d):
    """Victor's chair: one bent arch for the back, a plain padded panel, no slats. Sitter faces -Y."""
    w=d['wood']; P=[lathe('seat',[(0,0),(.200,0),(.220,.008),(.223,.024),(.206,.040),(.12,.050),(0,.052)],d['leather'],48)]; place(P[0],(0,0,.430))
    rake=.17; W=.198; zt=.745; Y=lambda x,z: .185+max(0,z-.45)*rake+.030*(1-(x/W)**2)
    arch=[(-W*.93,.225,0),(-W*.96,.200,.25),(-W,.185,.45),(-W,Y(-W,.60),.60)]+[(W*math.cos(a),Y(W*math.cos(a),zt+W*.92*math.sin(a)),zt+W*.92*math.sin(a)) for a in np.linspace(math.pi,0,25)]+[(W,Y(W,.60),.60),(W,.185,.45),(W*.96,.200,.25),(W*.93,.225,0)]
    P.append(tube('arch',arch,.0125,w,12))
    def edge(u):       # the panel: flat at the bottom, round at the top
        k=W-.030; z0=.590
        if u<.18: return -k,z0+(zt-z0)*u/.18
        if u<.62: a=math.pi*(1-(u-.18)/.44); return k*math.cos(a),zt+k*.92*math.sin(a)
        if u<.80: return k,zt-(zt-z0)*(u-.62)/.18
        return k-2*k*(u-.80)/.20,z0
    for off,fl in((-.013,0),(.013,1)):
        def pad(u,v,off=off,fl=fl): x,z=edge(u if fl else 1-u); cz=.74; x*=v; z=cz+(z-cz)*v; return (x,Y(x,z)+off*(1-.75*v**6),z)
        P.append(grid('pad',pad,60,8,d['leather'],closedu=True))
    P.append(tube('low',[(x,Y(x,.560),.560) for x in np.linspace(-W,W,13)],.0095,w,10))
    for s in(-1,1): P.append(tube('leg',[(s*.178,-.190,0),(s*.152,-.140,.435)],[.0105,.0150],w,12))
    P.append(tube('ring',[(.158*math.cos(a),.020+.158*math.sin(a),.215) for a in np.linspace(0,2*math.pi,49)[:-1]],.0075,w,8,closed=True)); return join('prop_round_back_chair',P)

def flatrecorder(d):
    """a small tape recorder that lies flat, two open reels under a carrying handle"""
    P=[box('case',(.300,.235,.075),(0,0,.0405),d['case'],.012,4),box('deck',(.276,.211,.004),(0,0,.079),d['panel'],.003,2)]
    for q,f in((-1,.050),(1,.034)):
        x=q*.068; P+= [lathe('tape',[(0,.081),(f,.081),(f,.087),(0,.087)],d['tape'],40),lathe('hub',[(0,.0875),(.016,.0875),(.016,.092),(0,.093)],d['reel'],24),lathe('fl',[(.050,.0880),(.058,.0880),(.058,.0895),(.050,.0895)],d['reel'],48)]; [place(o,(x,.030,0)) for o in P[-3:]]
        for i in range(3): a=math.radians(90+120*i+q*20); c,s=math.cos(a),math.sin(a); P.append(prism('sp',[(u*c-v*s,u*s+v*c) for u,v in((.012,-.008),(.052,-.012),(.052,.012),(.012,.008))],.0014,d['reel'],'z',0,center=(x,.030,.0888)))
    P.append(box('head',(.070,.022,.014),(0,-.052,.087),d['case'],.003,2)); [P.append(box('key',(.020,.014,.008),(-.048+.024*i,-.086,.084),d['case'],.002,2)) for i in range(5)]
    P.append(tube('handle',[(-.075,-.117,.050),(-.070,-.140,.050),(.070,-.140,.050),(.075,-.117,.050)],.006,d['case'],10)); return join('prop_flat_recorder',P)

def desk(d,W=2.08,D=.96,HT=.745,R=.085):
    """Victor's desk with round corners, drawers on the left and right"""
    m=mo.M(); o=mo.desk(m,W,D,HT); bm=bmesh.new(); bm.from_mesh(o.data)
    kill=[f for f in bm.faces if all(v.co.z>HT-.0305 for v in f.verts)]; bmesh.ops.delete(bm,geom=kill,context='FACES'); bm.to_mesh(o.data); bm.free()
    top=prism('top',rrect(W,D,R,10),.030,m['desk'],'z',.0035,3,uv=1.1,center=(0,0,HT-.015)); return join('prop_desk_round_corners',[o,top])

def bundle(d,h,name,seed,w=.235,l=.320):
    """papers tied with red string, between two grey boards"""
    r=np.random.default_rng(seed); P=[]; n=max(6,int(h/.0062)); t=(h-.006)/n; ox=oy=0; z=.003
    P.append(box('b0',(w+.010,l+.010,.003),(0,0,.0015),d['board'],0))
    for i in range(n):
        ox=.6*ox+r.normal(0,.0018); oy=.6*oy+r.normal(0,.0018); P.append(box('s',(w+r.normal(0,.0012),l+r.normal(0,.0012),t*(.80 if i%3 else .96)),(ox,oy,z+t*.5),d['paper'] if i%3 else d['pedge'],0,rot=(0,0,float(r.normal(0,.55))))); z+=t
    P.append(box('b1',(w+.010,l+.010,.003),(0,0,z+.0015),d['board'],0,rot=(0,0,float(r.normal(0,.5))))); z+=.003; e=.0026
    def loop(a,b,c0,axis):   # a square loop around the bundle, sunk a little in the corners
        q=[(-a,0),(-a,z*.5),(-a+.002,z+.0005),(-a*.5,z+e*.8),(0,z+e*.6),(a*.5,z+e*.8),(a-.002,z+.0005),(a,z*.5),(a,0)]
        return [((x,c0,y) if axis=='x' else (c0,x,y)) for x,y in q]
    for k in(-.0016,.0022): P.append(tube('sx',loop(w/2+.007,0,.012+k,'x'),.0016,d['cord'],7)); P.append(tube('sy',loop(l/2+.007,0,-.010+k,'y'),.0016,d['cord'],7))
    kx,ky,kz=-.010,.012,z+.004; P.append(sphere('knot',.0052,(kx,ky,kz),d['cord'],12,8,(1.2,1,.8)))
    for s,ang,ln in((1,35,.046),(-1,-20,.040)):
        a=math.radians(ang); pts=[(kx+s*ln*math.sin(math.pi*u)*math.cos(a+s*(u-.5)*1.1),ky+ln*math.sin(math.pi*u)*math.sin(a+(u-.5)*1.1),kz+.001+.010*math.sin(math.pi*u)**2) for u in np.linspace(0,1,15)]; P.append(tube('bow',pts,.0015,d['cord'],7))
        P.append(tube('tail',[(kx,ky,kz),(kx+s*.030,ky-.022,kz-.001),(kx+s*.048,ky-.046,z+.0016),(kx+s*.052,ky-.070,z+.0015)],.0015,d['cord'],7))
    return join(name,P)


L={'globe':globe,'dome':dome,'lowcabinet':lowcabinet,'roundchair':roundchair,'flatrecorder':flatrecorder,'desk':desk,'bundle':lambda d:bundle(d,.062,'prop_paper_bundle',12,.225,.310)}
if __name__=='__main__':
    for n,f in L.items():
        if only and n not in only: continue
        reset(); r=f(M()); fn=r.name+'.glb'
        bpy.ops.export_scene.gltf(filepath=f'{OUT}/{fn}',export_format='GLB',export_yup=True,export_apply=True,export_tangents=False,export_image_format='AUTO',export_animations=False)
        print('OK',fn,dict(tris=tris(r),size=[round(x,3) for x in r.dimensions],kb=os.path.getsize(f'{OUT}/{fn}')//1024),flush=True)
