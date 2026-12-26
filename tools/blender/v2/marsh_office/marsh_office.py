"""The rich office of Corinne Marsh, after Keiki's pictures 9 and 10 of 26 December: dark shelves, wooden blinds, a deep red sofa, a tea set,
a leather chair and a wide wooden desk. Original models, CC0. Nothing on them can be read.
Run: OUT=<folder> TEX=<folder> python marsh_office.py [names]. Units: metres, Z up, front faces -Y."""
import sys, os; HERE=os.path.dirname(os.path.abspath(__file__)); sys.path[:0]=[os.path.join(HERE,'..'),os.path.join(HERE,'..','office90s')]
from lib import *
from lib import _finish
from office90s import off, bez, loft, disc
from PIL import ImageDraw, ImageFilter
OUT=os.environ.get('OUT','/home/user/work/glb'); only=sys.argv[1:]; pi=math.pi

def M():
    d={}
    d['wood']=mat('OfficeWood',tex=texset('mo_wood3','#48302A',.10,.42,.07,grain=(16,1),bump=.10,seed=301,mottle=1.3),nstr=.5)
    d['woodv']=mat('OfficeWoodUp',tex=texset('mo_woodv3','#432C25',.10,.46,.07,grain=(1,16),bump=.10,seed=303,mottle=1.3),nstr=.5)
    d['in']=mat('OfficeWoodInside',color='#1E1512',rough=.85); d['gap']=mat('OfficeGap',color='#070607',rough=.9)
    d['red']=mat('SofaLeather',tex=texset('mo_red4','#6B2226',.10,.42,.07,bump=.16,seed=311,mottle=1.5),nstr=.5); d['redb']=mat('SofaButton',color='#541417',rough=.42)
    d['brown']=mat('ChairLeatherBrown',tex=texset('mo_brown4','#5A4233',.10,.36,.07,bump=.16,seed=315,mottle=1.5),nstr=.5); d['brownb']=mat('ChairButton',color='#382519',rough=.42)
    d['brass']=mat('OfficeBrass',color='#8C7140',rough=.36,metal=.85); d['nail']=mat('SofaNail',color='#6E5A34',rough=.38,metal=.8)
    d['china']=mat('China',color='#C9CFD2',rough=.22,spec=.55); d['chinab']=mat('ChinaLine',color='#5C6E86',rough=.3); d['tea']=mat('TeaInCup',color='#3A2010',rough=.15)
    d['shade']=mat('LampShade',color='#A9ACA4',rough=.9,double=True); d['paper']=mat('OfficePaper',color='#BFC4C6',rough=.9); d['ink']=mat('OfficeInk',color='#4A5056',rough=.9)
    d['slat']=mat('BlindSlat',color='#75858F',rough=.55,emis='#3A5468',estr=.22); d['cord']=mat('BlindCord',color='#4A555E',rough=.8)
    return d

# ---------- the sofa ----------
def tuft(x,z,sx,sz,h):
    """deep-buttoned leather: puffed diamonds between folds. x, z along the skin. Returns how far it stands out"""
    a,b=x/sx+z/sz,x/sx-z/sz; p=(abs(math.sin(pi*a/1.0))*abs(math.sin(pi*b/1.0)))**.42; da,db=a-round(a),b-round(b); return h*p-.55*h*math.exp(-(da*da+db*db)/.012)
def buttons(P,name,at,rows,cols,sx,sz,m,r=.0085):
    """one button in each deep point. at(x,z) -> place, normal"""
    for i in range(-cols,cols+1):
        for j in range(rows+1):
            if (i+j)%2: continue
            q=at(i*sx/2,j*sz/2)
            if q is None: continue
            p,n=q; o=sphere('b',r,(0,0,0),m,10,6,(1,1,.55)); o.data.transform(Matrix.Translation(p)@Vector(n).to_track_quat('Z','Y').to_matrix().to_4x4()); P.append(o)
def sofa(d,W=2.02,D=.90,cu=3,name='prop_club_sofa_red'):
    """an old club sofa, deep red leather with buttons. Arms and back have the same height and roll outward. Front at -Y, origin: on the floor, middle"""
    L,B=d['red'],d['redb']; P=[]; R=.098; zc=.655; zs=.40; sx,sz=.150,.130; aw=.215                          # R = the roll on top, zc = its middle, zs = where the seat starts, aw = how wide an arm is
    # the profile of back and arms: from the seat up, over the roll, down on the outside. s = way along it
    prof=[(0,zs-.06),(-.012,.50),(-.030,.585)]; c0=(-.030-R*.92,zc)                                         # first number: 0 = inner face, minus = outward
    arcp=[(c0[0]+R*math.cos(a),c0[1]+R*math.sin(a)) for a in np.linspace(-.35,pi+.55,22)]; tail=[(c0[0]-R*.80,zc-.12),(c0[0]-R*.78,.32),(c0[0]-R*.78,.13)]
    PR=np.array(prof+arcp+tail); seg=np.r_[0,np.cumsum(np.linalg.norm(np.diff(PR,axis=0),axis=1))]; T=seg[-1]; tuftend=seg[len(prof)+11]
    def prof_at(s): return np.array([np.interp(s,seg,PR[:,k]) for k in(0,1)])
    def pn(s): a,b=prof_at(max(0,s-.004)),prof_at(min(T,s+.004)); t=(b-a)/np.linalg.norm(b-a); return prof_at(s),np.array([t[1],-t[0]])
    def skin(name,length,put,ns,nl,ends):                                                                   # a long skin: l along the furniture, s along the profile
        def f(u,v):
            l=(u-.5)*length; s=v*T; p,n=pn(s); fade=min(1,max(0,(tuftend-s)/.05))*min(1,max(0,(length/2-abs(l))/.035)) ; h=tuft(l,s-.06,sx,sz,.020)*fade; return put(l,p[0]+n[0]*h,p[1]+n[1]*h)
        P.append(grid(name,f,nl,ns,L,uv=2.0,keepuv=False))
        def at(x,z):
            s=z+.06
            if s>tuftend-.03 or abs(x)>length/2-.05: return None
            p,n=pn(s); q0=put(x,p[0],p[1]); q1=put(x,p[0]+n[0]*.01,p[1]+n[1]*.01); v=Vector(q1)-Vector(q0); return Vector(q0)-v.normalized()*.002,v
        buttons(P,name,at,int((tuftend-.06)/(sz/2)),int(length/sx)+1,sx,sz,B)
    yb=D/2-.235; skin('back',W-.30,lambda l,o,z:(l,yb-o,z),70,int((W-.30)/.0125),0)
    for s in(-1,1): skin('arm',D-.10,lambda l,o,z,s=s:(s*(W/2-aw-o),-s*l-.02,z),70,int((D-.10)/.0125),0)
    # the round faces at the front of the arms, with nails around them, and the closed corners at the back
    for s in(-1,1):
        fy=-D/2+.030; pts=[(s*(W/2-aw-a),z) for a,z in PR]; pts=pts+[(s*(W/2-aw),.13)]
        if s<0: pts=pts[::-1]
        P.append(prism('front',pts,.020,L,'y',.006,3,uv=2,center=(0,fy,0)))
        ring=[(s*(W/2-aw-c0[0]+0+ (R-.016)*math.cos(a)),zc+(R-.016)*math.sin(a)) for a in np.linspace(-.9,pi+.9,26)]+[(s*(W/2-aw-c0[0]-(R*.62)*q),z) for q in(1,-1) for z in np.arange(.17,.565,.026)]
        for x,z in ring: P.append(sphere('n',.0052,(x,fy-.012,z),d['nail'],8,5,(1,.6,1)))
        P.append(off(lathe('corner',[(0,0),(.150,0),(.150,.60),(.120,.665),(.05,.69),(0,.69)],L,24),s*(W/2-.150),D/2-.155,.06))
    # seat: a sprung base, three cushions, a front with one row of nails
    iw=W-2*aw+.02; P.append(box('base',(iw,D-.16,.20),(0,-.045,.225),L,.010,3,uv=2)); P.append(box('rail',(iw-.004,.030,.115),(0,-D/2+.052,.190),L,.010,3,uv=2))
    for x in np.arange(-iw/2+.02,iw/2-.01,.027): P.append(sphere('n',.0048,(x,-D/2+.036,.150),d['nail'],8,5,(1,.6,1)))
    cw=iw/cu
    for k in np.arange(cu)-(cu-1)/2:
        def pad(u,v,k=k):
            a=2*pi*u; ca,sa=math.cos(a),math.sin(a); b=(v-.5)*pi; cb,sb=math.cos(b),math.sin(b); e=.22; sg=lambda t,e:math.copysign(abs(t)**e,t); x=(cw/2-.003)*sg(ca,e)*cb**.30; y=.305*sg(sa,e)*cb**.30; z=.066*sg(sb,.75); puff=.018*max(0,1-(x/(cw/2))**2)*max(0,1-(y/.305)**2)*(1 if sb>0 else 0); return (k*cw+x,-.125+y,.385+z+puff)
        P.append(grid('cushion',pad,72,20,L,closedu=True,uv=2,keepuv=False))
    for x in(-1,1):
        for y in(-1,1): P.append(off(lathe('foot',[(0,0),(.020,0),(.032,.018),(.034,.040),(.026,.058),(.030,.066),(.030,.135),(0,.135)],d['wood'],20),x*(W/2-.10),y*(D/2-.11)))
    return join(name,P)

def chair(d,W=.66,H=1.27,name='prop_boss_chair'):
    """a high leather chair with buttons, for the boss. The sitter faces -Y. Origin: on the floor, under the seat"""
    L,B=d['brown'],d['brownb']; P=[]; sx,sz=.150,.150; z0=.46; yb=.27
    t_=lambda v:max(0.,(v-.66)/.34); hw=lambda v:(W/2)*(.93+.07*math.sin(pi*min(1,v/.66)))*max(0.,1-t_(v)**2.5)**(1/2.1); lean=lambda z: yb+(z-z0)*.16      # half as wide as the back at height v: a soft arch at the top
    def edge(u,v):                                                       # the padded front: x along u, z along v
        v=1-(1-v)**1.6*1.; v=min(v,.9995); z=z0+(H-z0)*v; w=hw(v); x=(u-.5)*2*w; ex=1-abs(u-.5)*2; dist=min(1,ex*w/.09)*min(1,(1-v)*(H-z0)/.07); fade=min(1,max(0,dist-.35)/.4)*min(1,v/.05); h=.047*(1-(1-dist)**2)**.5+tuft(x,z-.62,sx,sz,.020)*fade; return (x,lean(z)-h,z)
    P.append(grid('pad',edge,72,110,L,uv=2,keepuv=False)); buttons(P,'b',lambda x,z:(None if z+.62>H-.09 or abs(x)>hw((z+.62-z0)/(H-z0))-.075 else (Vector((x,lean(z+.62)-.043,z+.62)),Vector((0,-1,.1)))),9,5,sx,sz,B)
    def rear(u,v): v=min(1-(1-v)**1.6,.9995); z=z0+(H-z0)*v; w=hw(v); x=(.5-u)*2*w; ex=1-abs(u-.5)*2; return (x,lean(z)+.050+.030*min(1,ex/.2)**.5*min(1,(1-v)/.1+.01)**.5,z)
    P.append(grid('rear',rear,32,40,L,uv=2,keepuv=False)); vs=list(np.linspace(.0,.66,8))+[.66+.34*math.sin(q) for q in np.linspace(.08,pi/2,30)]; R_=[(hw(min(v,.99999))-.010,lean(z0+(H-z0)*v)+.024,z0+(H-z0)*v-.010*t_(v)) for v in vs]; P.append(tube('round',R_[:-1]+[(0,R_[-1][1],R_[-1][2])]+[(-x,y,z) for x,y,z in R_[:-1][::-1]],.034,L,16,uv=2)); P.append(prism('seat',rrect(W-.06,.56,.09,8),.13,L,'z',.035,5,uv=2,center=(0,-.03,.43)))
    for s in(-1,1):
        P.append(tube('arm',bez([(s*(W/2+.005),yb-.02,.66),(s*(W/2+.015),.08,.685),(s*(W/2+.015),-.14,.680),(s*(W/2+.010),-.24,.655),(s*(W/2+.005),-.26,.60)]),.036,L,16,uv=2)); P.append(box('armpost',(.045,.40,.24),(s*(W/2-.002),-.03,.54),L,.012,3,uv=2))
    P.append(lathe('stem',[(.03,.05),(.03,.36),(.10,.37),(0,.37)],d['gap'],20))
    for k in range(5): a=2*pi*k/5+.3; P.append(tube('leg',[(0,0,.115),(.16*math.cos(a),.16*math.sin(a),.09),(.31*math.cos(a),.31*math.sin(a),.055)],[.030,.026,.018],d['wood'],10)); P.append(sphere('wheel',.027,(.31*math.cos(a),.31*math.sin(a),.027),d['gap'],14,8))
    return join(name,P)

# ---------- shelves, windows, walls ----------
def panel(P,x0,x1,z0,z1,y,m,st=.050,t=.020):
    """a wooden frame with a raised field in it, on a wall or a door that looks to -Y"""
    w,h=x1-x0,z1-z0; cx,cz=(x0+x1)/2,(z0+z1)/2; P.append(box('field',(w-.004,.006,h-.004),(cx,y+.004,cz),m,0,1,uv=2))
    for s in(-1,1): P.append(box('st',(st,t,h),(cx+s*(w-st)/2,y-t/2+.004,cz),m,.003,2,uv=2)); P.append(box('rl',(w-2*st,t,st),(cx,y-t/2+.004,cz+s*(h-st)/2),m,.003,2,uv=2))
    iw,ih=w-2*st-.030,h-2*st-.030; a,b=.022,.010; v=[(cx+sx*iw/2,y,cz+sz*ih/2) for sx,sz in((-1,-1),(1,-1),(1,1),(-1,1))]+[(cx+sx*(iw/2-a),y-b,cz+sz*(ih/2-a)) for sx,sz in((-1,-1),(1,-1),(1,1),(-1,1))]
    P.append(_finish(new('raise',v,[(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7),(4,5,6,7)]),m,0,angle=20,uv=2))
BOOKC=['#70382F','#54443A','#3C4E5E','#64553E','#484A4D','#704839','#405848','#655A4F']
def lea():
    return [mat('ShelfBook%d'%k,tex=texset('mo_book2_%d'%k,c,.10,.62,.08,bump=.22,seed=330+k,mottle=2.1,n=256),nstr=.5) for k,c in enumerate(BOOKC)]
def book(t,h,dp,m,band=None):
    v=[]; n=5
    for z in(0,h): v+=[(-math.cos(pi*k/n)*t/2,-dp/2-.006*math.sin(pi*k/n),z) for k in range(n+1)]+[(t/2,dp/2,z),(-t/2,dp/2,z)]
    q=n+3; o=_finish(new('book',v,[(i,(i+1)%q,q+(i+1)%q,q+i) for i in range(q)]+[tuple(range(q))[::-1],tuple(range(q,2*q))]),m,0,uv=3)
    if band is None: return o
    Q=[o]
    for z in(.15,.83): Q.append(grid('g',lambda u,v_,z=z:(-math.cos(.1+(pi-.2)*u)*(t/2+.0003),-dp/2-.0065*math.sin(.1+(pi-.2)*u),(z+.010*v_)*h),6,1,band,keepuv=False))
    return join('book',Q)
def bookcase(d,W=1.08,H=2.42,B=.36,seed=5,name='prop_tall_bookcase'):
    """a tall dark bookcase: two doors below, four shelves full of old books above. Front at -Y, origin: on the floor, middle of the back"""
    w,wv=d['wood'],d['woodv']; P=[]; f=-B; rg=np.random.default_rng(seed); ls=lea(); gold=mat('ShelfGold',color='#5E5031',rough=.5,metal=.4); zl=.80; bo=.07                      # the lower part is deeper
    P.append(box('back',(W-.02,.012,H-.10),(0,-.007,H/2),d['in'],0)); P.append(box('low',(W,B+bo-.02,zl-.09),(0,-(B+bo-.02)/2,.09+(zl-.09)/2),wv,.003,2,uv=2)); P.append(box('plinth',(W+.03,B+bo+.012,.10),(0,-(B+bo+.012)/2,.05),w,.008,3,uv=2)); P.append(box('ledge',(W+.030,B+bo+.022,.034),(0,-(B+bo+.022)/2,zl+.017),w,.010,3,uv=2))
    for s in(-1,1): panel(P,s*W/4-W/4+.014,s*W/4+W/4-.014,.115,zl-.014,-(B+bo-.02),wv); P.append(off(lathe('k',[(0,0),(.010,0),(.005,.004),(.005,.014),(.012,.020),(.011,.027),(0,.029)],d['brass'],16),s*.040,-(B+bo)-.0,.50,rx=90))
    zt=H-.16
    for s in(-1,1): P.append(box('side',(.050,B-.004,zt-zl),(s*(W/2-.025),-(B-.004)/2,(zl+zt)/2),wv,.004,2,uv=2)); P.append(box('pil',(.036,.010,zt-zl-.08),(s*(W/2-.025),f-.002,(zl+zt)/2),wv,.004,2,uv=2))
    P.append(box('frieze',(W+.004,B+.004,.10),(0,-(B+.004)/2,zt+.05),w,.003,2,uv=2))
    for q,(o,h) in enumerate(((.022,.022),(.042,.022),(.060,.020))): P.append(box('crown',(W+2*o,B+o,h),(0,-(B+o)/2,zt+.10+.011+.021*q),w,.006,3,uv=2))
    n=4; z0=zl+.034; step=(zt-z0)/n
    for k in range(n):
        z=z0+step*k
        if k: P.append(box('shelf',(W-.10,B-.03,.022),(0,-(B-.03)/2,z-.011),w,.002,2,uv=2))
        x=-W/2+.056; end=W/2-.056; mode=rg.permutation(4)[0]
        while x<end-.03:
            if rg.random()<.045 and x<end-.26:                               # a few that lie
                zz=z
                for i in range(int(rg.integers(2,5))): t=.026+.018*rg.random(); o=book(t,.20+.03*rg.random(),.150,ls[int(rg.integers(8))]); off(o,ry=90); off(o,x+.005,f+.115,zz+t/2,rz=float(rg.normal(0,3))); P.append(o); zz+=t+.0006
                x+=.245; continue
            if rg.random()<.04: x+=.03+.05*rg.random(); continue             # a gap
            t=.024+.024*rg.random(); h=min(step-.045,(.225+.055*rg.random())); dp=.17+.03*rg.random(); lean=float(rg.normal(0,.6)); o=book(t,h,dp,ls[int(rg.choice([0,0,1,1,2,3,4,5,6,7]))],gold if rg.random()<.45 else None)
            if x+t>end: break
            P.append(off(o,x+t/2,f+.040+dp/2+.012*rg.random(),z,ry=lean)); x+=t+.0010
    return join(name,P)
def window(d,W=1.06,H=1.72):
    """a tall window with a dark wooden frame and half-closed wooden blinds. Origin: middle of the lower edge of the opening, on the wall. The room is at -Y.
    The picture outside is a part of its own (WindowOutside), so the game can light it"""
    w,wv=d['wood'],d['woodv']; P=[]; c=.105
    for s in(-1,1): P.append(box('case',(c,.034,H+.02),(s*(W/2+c/2),-.017,H/2),wv,.006,3,uv=2)); P.append(box('case2',(.030,.050,H+.02),(s*(W/2+c-.015),-.025,H/2),wv,.006,3,uv=2)); P.append(box('jamb',(.022,.12,H),(s*(W/2-.011),.045,H/2),wv,.002,1,uv=2))
    P.append(box('head',(W+2*c+.04,.050,.130),(0,-.025,H+.065),w,.008,3,uv=2)); P.append(box('head2',(W+2*c+.09,.080,.030),(0,-.040,H+.140),w,.008,3,uv=2)); P.append(box('sill',(W+2*c+.08,.110,.036),(0,-.052,-.018),w,.008,3,uv=2)); P.append(box('apron',(W+2*c-.01,.026,.095),(0,-.013,-.083),w,.005,2,uv=2)); P.append(box('topj',(W,.12,.022),(0,.045,H-.011),w,.002,1,uv=2))
    for s in(-1,1): P.append(box('sash',(.045,.030,H-.02),(s*(W/2-.044),.075,H/2),wv,.003,2,uv=2))
    for z in(.030,H/2,H-.04): P.append(box('sashr',(W-.05,.030,.050),(0,.075,z),w,.003,2,uv=2))
    P.append(box('sashm',(.026,.024,H-.05),(0,.078,H/2),wv,.002,1,uv=2))
    n=int((H-.10)/.0405); a=math.radians(31); y=.020                                                   # the blinds
    P.append(box('rail',(W-.030,.056,.046),(0,y,H-.035),d['slat'],.006,2))
    for k in range(n):
        z=.045+.0405*k; o=box('slat',(W-.036,.0480,.0026),(0,0,0),d['slat'],0,1); P.append(off(o,0,y,z,rx=-math.degrees(a)))
    P.append(box('bot',(W-.036,.050,.016),(0,y,.018),d['slat'],.004,2))
    for x in(-W/2+.14,0,W/2-.14):
        for q in(-1,1): P.append(tube('cord',[(x,y+q*.023,.02),(x,y+q*.023,H-.05)],.0011,d['cord'],4))
        P.append(tube('tape',[(x+.006,y,.02),(x+.006,y,H-.05)],.0011,d['cord'],4))
    P.append(tube('pull',[(W/2-.075,y-.030,H-.06),(W/2-.075,y-.032,H*.52)],.0018,d['cord'],5)); P.append(off(lathe('drop',[(0,0),(.007,.004),(.005,.030),(0,.034)],d['wood'],12),W/2-.075,y-.032,H*.52-.034))
    im=Image.new('RGB',(512,832)); r=np.random.default_rng(17); yy=np.linspace(0,1,832)[:,None]; top,bot=np.array([112,140,162.]),np.array([150,172,186.]); im=Image.fromarray(np.broadcast_to((top+(bot-top)*yy)[:,None],(832,512,3)).astype(np.uint8)); g=ImageDraw.Draw(im)      # a cold early morning over other houses
    for lay,(cnt,lo,hi,col) in enumerate(((7,.18,.50,(104,128,147)),(6,.38,.68,(82,104,122)),(5,.60,.86,(60,80,97)))):
        x=-20
        while x<520:
            bw=int(r.integers(60,130)); h=int(832*(1-r.uniform(lo,hi))); g.rectangle([x,832-h,x+bw,832],fill=col); cc=tuple(int(q*.86) for q in col); lit=tuple(min(255,int(q*1.5)) for q in col)
            for wy in range(832-h+14,832,26):
                for wx in range(x+9,x+bw-12,19): g.rectangle([wx,wy,wx+9,wy+14],fill=lit if r.random()<.07 else cc)
            x+=bw+int(r.integers(0,14))
    im=im.filter(ImageFilter.GaussianBlur(5)); p=f'{TEX}/mo_outside.png'; im.save(p); om=mat('OutsideMorning',color='#000000',rough=1,emis_tex=p,emis='#FFFFFF',estr=1.0,spec=0)
    out=grid('WindowOutside',lambda u,v:(-W/2+W*u,.100,H*v),1,1,om); return [join('prop_window_blinds',P),out]
def wainscot(d,W=.80,H=.98):
    """one field of the wooden wall. Origin: on the floor, left end of it on the wall"""
    w,wv=d['wood'],d['woodv']; P=[]; panel(P,0,W,.15,H-.05,-.012,wv,.060,.018); P.append(box('skirt',(W,.030,.15),(W/2,-.015,.075),w,.004,2,uv=2)); P.append(box('skirt2',(W,.038,.018),(W/2,-.019,.150),w,.006,2,uv=2)); P.append(box('rail',(W,.046,.030),(W/2,-.023,H-.015),w,.008,3,uv=2)); P.append(box('rail2',(W,.032,.050),(W/2,-.016,H-.050),w,.005,2,uv=2)); return join('prop_wall_panel',P)
def crown(d,W=1.0):
    """one metre of the moulding under the ceiling. Origin: upper edge at the wall, left end"""
    w=d['wood']; prof=[(0,-.170),(-.020,-.170),(-.022,-.140),(-.030,-.128),(-.040,-.095),(-.070,-.055),(-.098,-.040),(-.104,-.022),(-.116,-.018),(-.116,0),(0,0)]; return prism('prop_ceiling_moulding',prof,W,w,'x',0,1,uv=2,center=(W/2,0,0))

# ---------- the desk and small things ----------
def desk(d,W=2.10,D=1.05,HT=.86,name='prop_boss_desk'):
    """a wide old desk, dark polished wood, with panels. The visitor is at -Y. Origin: on the floor, middle"""
    t=mat('DeskTopWood',tex=texset('mo_desk3','#54362A',.11,.34,.06,grain=(20,1),bump=.07,seed=341,mottle=1.4,n=1024),nstr=.35); w,wv=d['wood'],d['woodv']; P=[]
    P.append(box('top',(W,D,.034),(0,0,HT-.017),t,.0085,4,uv=.8)); P.append(box('top2',(W-.030,D-.030,.022),(0,0,HT-.045),w,.007,3,uv=2)); P.append(box('body',(W-.12,D-.12,HT-.15),(0,0,.095+(HT-.15)/2),wv,.002,1,uv=2)); P.append(box('plinth',(W-.08,D-.08,.095),(0,0,.0475),w,.008,3,uv=2))
    n=max(3,round(W/.75)); pw=(W-.16)/n
    for k in range(n): x=-(W-.16)/2+pw*k; panel(P,x+.01,x+pw-.01,.115,HT-.075,-(D-.12)/2-.001,wv,.060)
    for s in(-1,1):
        Q=[]; panel(Q,-(D-.18)/2,(D-.18)/2,.115,HT-.075,0,wv,.060); [off(o,s*((W-.12)/2+.001),0,0,rz=90*s) for o in Q]; P+=Q
    return join(name,P)
def deskset(d):
    """what lies before the visitor: a leather pad with a few pages, and a wooden paper tray on the left. Origin: on the desk, middle of the pad"""
    lea_=mat('PadLeather',tex=texset('mo_pad2','#4A3226',.08,.46,.06,bump=.18,seed=351,mottle=1.2),nstr=.5); seam=mat('PadSeam',color='#6A5238',rough=.7); P=[]; rg=np.random.default_rng(3); w=d['wood']
    P.append(prism('pad',rrect(.78,.50,.018,5),.006,lea_,'z',.002,2,uv=3,center=(0,0,.003)))
    for s in(-1,1):
        P.append(prism('strip',rrect(.075,.502,.012,4),.004,lea_,'z',.0015,2,uv=3,center=(s*.335,0,.0078)))
        for y in np.arange(-.235,.238,.0125): P.append(box('stitch',(.0011,.0070,.0008),(s*.335-s*.031,y,.0100),seam,0))
    def page(x,y,z,rz,lines):
        o=[box('page',(.210,.290,.0007),(0,0,.0004),d['paper'],0)]
        if lines:
            for k in range(15):
                if k in(3,9): continue
                l=.165*(1 if k%5!=4 else rg.uniform(.3,.8)); x0=-.082
                while x0<-.082+l: q=float(rg.uniform(.010,.030)); o.append(box('ln',(min(q,-.082+l-x0+.004),.0022,.0002),(x0+q/2,.105-.0145*k,.0009),d['ink'],0)); x0+=q+.0045
        return [off(a,x,y,z,rz=rz) for a in o]
    P+=page(.045,-.02,.0062,-9,False)+page(.030,-.01,.0069,-5,False)+page(.040,-.015,.0076,4,True)
    tx,ty=-.83,.52                                                                                                # the tray
    P.append(box('t0',(.262,.350,.008),(tx,ty,.010),w,.002,2,uv=2)); P.append(box('tb',(.262,.010,.062),(tx,ty+.170,.036),w,.002,2,uv=2))
    for s in(-1,1): P.append(box('ts',(.010,.350,.062),(tx+s*.126,ty,.036),w,.002,2,uv=2))
    z=.0145
    for k in range(9): P+= [off(box('sh',(.214,.296,.0022),(0,0,0),d['paper'],0),tx+float(rg.normal(0,.004)),ty-.008+float(rg.normal(0,.004)),z,rz=float(rg.normal(0,1.3)))]; z+=.0026
    return join('prop_boss_desk_set',P)
def teatable(d):
    """a low table that stands in front of the sofa (two thirds as long as the sofa), bent legs, a tea pot and two cups. The sofa is at +Y. Origin: on the floor, middle"""
    w=d['wood']; P=[]; W,D,H=1.30,.54,.45; q_=H/.62; c=d['china']; b=d['chinab']
    P.append(prism('top',rrect(W,D,.030,5),.022,w,'z',.007,3,uv=2,center=(0,0,H-.011))); P.append(box('apron',(W-.10,D-.10,.085),(0,0,H-.065),w,.004,2,uv=2)); P.append(box('drawer',(.30,.010,.055),(0,-(D-.10)/2-.004,H-.063),w,.004,2,uv=2)); P.append(off(lathe('k',[(0,0),(.007,0),(.004,.004),(.009,.014),(.008,.019),(0,.020)],d['brass'],14),0,-(D-.10)/2-.009,H-.063,rx=90))
    for sx in(-1,1):
        for sy in(-1,1):
            g=lambda o,z:(sx*(W/2-.075+o),sy*(D/2-.075+o),z); P.append(tube('leg',bez([g(0,H-.03),g(.022,H-.10*q_),g(.026,H-.17*q_),g(.004,H-.30*q_),g(-.014,.16*q_),g(-.008,.07*q_),g(.012,.025),g(.022,.010)],5),[float(q) for q in np.interp(np.linspace(0,1,36),[0,.12,.25,.5,.75,.88,.95,1],[.027,.031,.028,.019,.014,.014,.021,.018])],w,12,uv=2))
    def cup(x,y,rz):
        o=[lathe('saucer',[(0,.004),(.030,.004),(.034,.0025),(.048,.006),(.0705,.0130),(.0715,.0150),(.0480,.0085),(.030,.0068),(0,.0068)],c,40),lathe('cup',[(0,.0085),(.021,.0085),(.022,.012),(.030,.024),(.0375,.044),(.0415,.0600),(.0405,.0604),(.0360,.0440),(.028,.026),(0,.018)],c,40),lathe('teain',[(0,.049),(.0370,.049)],d['tea'],32),lathe('line',[(.0408,.0565),(.0417,.0590)],b,40),lathe('line2',[(.0660,.0124),(.0700,.0140)],b,40),tube('h',bez([(.0385,0,.050),(.056,0,.053),(.063,0,.040),(.052,0,.026),(.0335,0,.026)],5),.0026,c,8)]
        for a in o: P.append(off(a,x,y,H,rz=rz))
    cup(-.260,.130,20); cup(.270,.130,160)
    pot=[(0,.004),(.045,.004),(.048,.010),(.044,.016),(.066,.032),(.082,.060),(.083,.086),(.070,.112),(.048,.128),(.044,.134),(.050,.139),(.046,.143),(.030,.152),(.012,.159),(.006,.164),(.011,.172),(.012,.178),(.006,.185),(0,.186)]; q=[lathe('pot',pot,c,56),lathe('pl',[(.0835,.078),(.0838,.083)],b,56),lathe('pl2',[(.0495,.1372),(.0512,.1392)],b,48),tube('spout',bez([(.070,0,.056),(.100,0,.066),(.118,0,.096),(.140,0,.130)],6),[float(k) for k in np.linspace(.019,.0085,19)],c,14),tube('hd',bez([(-.066,0,.112),(-.104,0,.126),(-.126,0,.096),(-.108,0,.058),(-.074,0,.046)],6),.0056,c,10)]
    for a in q: P.append(off(a,.010,-.050,H,rz=200))
    s=[lathe('sug',[(0,.003),(.022,.003),(.034,.018),(.036,.034),(.030,.046),(.032,.049),(.020,.056),(.005,.060),(.007,.066),(0,.070)],c,32)]; [P.append(off(a,.200,-.080,H)) for a in s]; return join('prop_tea_table',P)
def lamptable(d):
    """a round side table and a table lamp that is off. Origin: on the floor, middle"""
    w=d['wood']; P=[lathe('t',[(0,.60),(.215,.60),(.222,.606),(.222,.616),(.214,.622),(0,.622)],w,48,uvs=(2,1)),lathe('p',[(0,.10),(.060,.10),(.045,.14),(.026,.20),(.034,.30),(.022,.40),(.026,.55),(.060,.60),(0,.60)],w,28,uvs=(2,1))]
    for k in range(3): a=2*pi*k/3+.5; P.append(tube('leg',bez([(.02*math.cos(a),.02*math.sin(a),.16),(.10*math.cos(a),.10*math.sin(a),.13),(.17*math.cos(a),.17*math.sin(a),.05),(.215*math.cos(a),.215*math.sin(a),.012)],5),.017,w,10,uv=2))
    z=.622; P.append(off(lathe('lb',[(0,0),(.078,0),(.080,.008),(.060,.018),(.028,.030),(.016,.060),(.034,.110),(.040,.150),(.026,.200),(.012,.230),(.010,.330),(0,.330)],d['brass'],36),0,0,z)); sh=[(.158,.255),(.105,.470)]
    P.append(off(lathe('sh',sh,d['shade'],64),0,0,z)); P.append(off(lathe('shr',[(.1575,.254),(.1605,.254),(.1590,.262),(.1560,.262)],d['shade'],64),0,0,z)); P.append(off(lathe('fin',[(.004,.33),(.004,.485),(.010,.492),(0,.502)],d['brass'],14),0,0,z)); return join('prop_table_lamp_off',P)
def honour(d,W=.56,H=.64):
    """a framed honour with a medal, on the wall. Its glass is made in the game, because it can crack. Origin: middle of the back"""
    P=[]; w=d['wood']; gold=mat('HonourGold',color='#8A7345',rough=.40,metal=.7); velvet=mat('HonourCloth',tex=texset('mo_velvet','#27323D',.08,.95,.02,bump=.2,seed=361,mottle=1.),nstr=.4); rib=mat('HonourRibbon',color='#7A171C',rough=.7); rib2=mat('HonourRibbonLight',color='#A9AEB0',rough=.7); b=.040
    P.append(grid('back',lambda u,v:(-W/2+.02+(W-.04)*u,-.010,-H/2+.02+(H-.04)*v),1,1,velvet,keepuv=False)); 
    for sx,sz,ww,h in((0,1,W,b),(0,-1,W,b),(1,0,b,H-2*b),(-1,0,b,H-2*b)): P.append(box('rail',(ww,.030,h),(sx*(W-b)/2,-.016,sz*(H-b)/2),w,.006,3,uv=3)); P.append(box('gold',((W-2*b+.006) if sx==0 else .005,.006,.005 if sx==0 else h),(sx*(W/2-b-.001),-.024,sz*(H/2-b-.001)),gold,.001,1))
    P.append(box('paper',(.330,.002,.250),(0,-.0125,.115),d['paper'],0)); r=np.random.default_rng(6)
    for k,(z,l,t) in enumerate(((.200,.17,.0070),(.165,.24,.0030),(.140,.22,.0026),(.122,.24,.0026),(.104,.20,.0026),(.040,.09,.0022))):
        x=-l/2
        while x<l/2: q=float(r.uniform(.012,.034)); P.append(box('ln',(min(q,l/2-x),.0004,t),(x+q/2,-.0138,z),d['ink'],0)); x+=q+.006
    P.append(off(disc('seal',.019,.002,(0,0,0),gold,'y-',28),.105,-.0135,.040)); P.append(box('r1',(.046,.002,.080),(0,-.013,-.090),rib,0)); P.append(box('r2',(.012,.0024,.080),(0,-.013,-.090),rib2,0)); P.append(off(disc('m',.036,.005,(0,0,0),gold,'y-',40),0,-.013,-.165)); P.append(off(disc('m2',.025,.0065,(0,0,0),gold,'y-',32),0,-.013,-.165)); return join('prop_framed_honour',P)
def rug(d,W=3.0,L=2.1):
    """a dark woven rug. The pattern is computed: a border, a field of small stars, a middle"""
    n=1024; m=int(n*L/W); x,y=np.meshgrid(np.linspace(-1,1,n)*W/2,np.linspace(-1,1,m)*L/2); e=np.minimum(W/2-abs(x),L/2-abs(y)); C=lambda h:np.array([int(h[i:i+2],16) for i in(1,3,5)],float); im=np.zeros((m,n,3))+C('#3A1418')
    s=lambda k:np.cos(2*pi*x*k)+np.cos(2*pi*y*k); f=s(4)+.7*np.cos(2*pi*(x+y)*4)+.7*np.cos(2*pi*(x-y)*4); im[f>1.5]=C('#8A7A5C'); im[(f>.6)&(f<=1.5)]=C('#23303C'); im[f<-1.55]=C('#5A4A3A')
    r=np.hypot(x/.95,y/.62); a=np.arctan2(y/.62,x/.95); md=r*(1+.10*np.cos(8*a)); im[md<1.0]=C('#1E2A36'); im[(md<.96)&(md>.92)]=C('#8A7A5C'); g=np.cos(16*a)*np.cos(2*pi*r*5); im[(md<.90)&(g>.35)]=C('#5C1C20'); im[(md<.90)&(g<-.55)]=C('#7E7056'); im[md<.22]=C('#6A2226')
    b=e<.26; im[b]=C('#1F2B37'); q=np.where(abs(x)*L>abs(y)*W,y,x); w_=np.cos(2*pi*q*5.5)+.8*np.cos(2*pi*(e-.13)/.26*1.0); im[b&(w_>1.05)]=C('#7E7056'); im[b&(w_<-1.0)]=C('#5C1C20')
    for lo,hi,c in((.245,.262,'#7E7056'),(.018,.032,'#7E7056'),(0,.012,'#14181C')): im[(e>=lo)&(e<hi)]=C(c)
    im*=(1+.05*fnoise(n,1.4,71)[:m]+.06*fnoise(n,.3,72)[:m])[...,None]; im=Image.fromarray(im.clip(0,255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(.9)); p=f'{TEX}/mo_rug.png'; im.save(p); rm=bpy.data.materials.new('RugCloth'); rm.use_nodes=True; bs=next(k for k in rm.node_tree.nodes if k.type=='BSDF_PRINCIPLED'); t=rm.node_tree.nodes.new('ShaderNodeTexImage'); t.image=img(p); rm.node_tree.links.new(t.outputs[0],bs.inputs['Base Color']); bs.inputs['Roughness'].default_value=.96
    P=[grid('rug',lambda u,v:(-W/2+W*u,-L/2+L*v,.010),1,1,rm)]; P.append(box('edge',(W,L,.009),(0,0,.0045),d['gap'],0)); return join('prop_woven_rug',P)
def parquet():
    """dark wooden floor, laid as a fishbone. Three pictures that repeat: colour, roughness, normal"""
    n=1024; k=8; u=n//(2*k)                                                                                        # one board is 1 x 4 fields
    lab=np.zeros((n,n),int); along=np.zeros((n,n)); yy,xx=np.mgrid[0:n,0:n]; gx,gy=xx//u,yy//u; d_=(gx-gy)%8; hor=d_<4                                      # herringbone from a diagonal step
    lab=np.where(hor,((gx-d_)%16)*31+gy*7,((gy-(7-d_))%16)*17+gx*13+1000); fx,fy=xx%u,yy%u; lx=np.where(hor,d_*u+fx,(7-d_)*u+fy); ly=np.where(hor,fy,fx); edge=np.minimum(np.minimum(ly,u-1-ly),np.minimum(lx,4*u-1-lx)); r=np.random.default_rng(5); ton=r.uniform(.78,1.22,4000)[lab%4000]; g1=fnoise(n,1.0,81,stretch=(14,1)); g2=fnoise(n,1.0,82,stretch=(1,14)); gr=np.where(hor,g1,g2)
    base=srgb('#4A352C')[None,None]*(ton*(1+.10*gr))[...,None]*np.where(edge<1.5,.42,1.)[...,None]; save(base,'mo_parquet_albedo'); rr=.46+.05*gr+np.where(edge<1.5,.25,0); save(np.stack([np.ones_like(rr),rr,0*rr],-1),'mo_parquet_orm'); hg=np.minimum(edge,3)/3.*.6+.05*gr; save(normal_from(hg,.9),'mo_parquet_normal'); print('OK parquet')

def crackmap():
    """red lines of broken glass for the framed honour. R line, G the hole, B how far from the hole"""
    n=1024; S=2; N=n*S; r=np.random.default_rng(23); hx,hy=.58*N,.36*N; li=Image.new('L',(N,N),0); d=ImageDraw.Draw(li); rays=[]
    def ray(a,l,w,x=hx,y=hy):
        pts=[(x,y)]; s=0
        while s<l: q=float(r.uniform(.035,.075))*N; a+=float(r.normal(0,.13)); x+=q*math.cos(a); y+=q*math.sin(a); s+=q; pts.append((x,y))
        for i in range(len(pts)-1): f=1-i/len(pts); d.line([pts[i],pts[i+1]],fill=int(255*(.45+.55*f)),width=max(2,int(w*S*(.35+.65*f))))
        return pts,a
    for k in range(11):
        a=2*pi*k/11+float(r.normal(0,.13)); l=float(r.uniform(.28,.75))*N; p,a2=ray(a,l,15 if k%2 else 10); rays.append(p)
        if r.random()<.75: q=p[min(len(p)-1,int(r.integers(2,5)))]; ray(a2+float(r.choice([-1,1]))*.55,l*.45,7,*q)
    for ring in(2,4):                                                             # a few pieces that join two rays
        for k in range(len(rays)):
            if r.random()<.55: p,q=rays[k],rays[(k+1)%len(rays)]; i=min(ring,len(p)-1); j=min(ring,len(q)-1); d.line([p[i],q[j]],fill=210,width=12)
    ho=Image.new('L',(N,N),0); m=26; ImageDraw.Draw(ho).polygon([(hx+math.cos(2*pi*k/m)*N*.040*(1.35 if k%2 else .75)*float(r.uniform(.8,1.2)),hy+math.sin(2*pi*k/m)*N*.042*(1.35 if k%2 else .75)*float(r.uniform(.8,1.2))) for k in range(m)],fill=255)
    y,x=np.mgrid[0:n,0:n]; b=np.hypot(x*S-hx,y*S-hy)/(.95*N); g=lambda i:np.asarray(i.resize((n,n),Image.LANCZOS),float)/255; save(np.stack([np.maximum(g(li)*(1-g(ho)),0),g(ho),b.clip(0,1)],-1),'mo_crack'); print('OK crack')

def powder():
    """glowing powder for one sleeve: a few soft spots and many tiny grains, thick in the middle. Black where there is none"""
    n=512; r=np.random.default_rng(31); a=np.zeros((n,n)); y,x=np.mgrid[0:n,0:n]
    for k in range(1500):
        q=r.normal(0,1,2)*[.17,.135]; q[0]+=.10*q[1]
        if abs(q[0])>.46 or abs(q[1])>.46: continue
        cx,cy=(q+.5)*n; s=float(r.uniform(.8,2.3))*(1+1.1*(r.random()<.05)); lo=lambda v:max(0,int(v-10)); Y,X=y[lo(cy):int(cy)+11,lo(cx):int(cx)+11],x[lo(cy):int(cy)+11,lo(cx):int(cx)+11]; a[lo(cy):int(cy)+11,lo(cx):int(cx)+11]+=float(r.uniform(.25,1))*np.exp(-((X-cx)**2+(Y-cy)**2)/(2*s*s))
    h=np.asarray(Image.fromarray((a.clip(0,1)*255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(20)),float)/255; e=np.minimum.reduce([x,y,n-1-x,n-1-y])/40.; al=((a*.90+h*.55).clip(0,1)*np.clip(e,0,1)); w=(a.clip(0,1)**2)[...,None]; c=np.array([.10,.80,.56])*(1-w)+np.array([.62,1.,.86])*w; save(c*al[...,None],'mo_powder'); print('OK powder')

L={'sofa':sofa,'chair':chair,'bookcase':bookcase,'bookcase2':lambda d:bookcase(d,seed=11,name='prop_tall_bookcase_b'),'window':window,'wainscot':wainscot,'crown':crown,'desk':desk,'deskset':deskset,'teatable':teatable,'lamptable':lamptable,'honour':honour,'rug':rug}
if __name__=='__main__':
    if not only or 'parquet' in only: parquet()
    if not only or 'crack' in only: crackmap()
    if not only or 'powder' in only: powder()
    for n,f in L.items():
        if only and n not in only: continue
        reset(); r=f(M()); rs=r if isinstance(r,list) else [r]; r=rs[0]; fn=r.name+'.glb'
        bpy.ops.export_scene.gltf(filepath=f'{OUT}/{fn}',export_format='GLB',export_yup=True,export_apply=True,export_tangents=False,export_image_format='AUTO',export_animations=False)
        print('OK',fn,dict(tris=sum(tris(o) for o in rs),size=[round(x,3) for x in r.dimensions],kb=os.path.getsize(f'{OUT}/{fn}')//1024),flush=True)
