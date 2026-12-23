"""Marsh's coat, collars, lapels, shirt and cuffs. The coat is one rounded solid cut to the traced outline; the other pieces are cloth sheets with thickness laid over it.
All cloth is painted by hand on one canvas in picture-3 positions."""
from pv import *; import t3,math; import canvas as cv; from PIL import Image,ImageDraw,ImageFilter; from scipy.ndimage import distance_transform_edt,map_coordinates,gaussian_filter; from scipy.spatial import Delaunay
from skimage.measure import marching_cubes; from mathutils.bvhtree import BVHTree; from mathutils import Vector,Matrix
from hair2 import smax,sm; import scipy.sparse as sp,scipy.sparse.linalg as sla
CB=(316,336,650,640); KH=7
BX=(300,320,680,660); Q=4
smin=lambda a,b,k:-smax(-a,-b,k)
def sdf2(P,curved=False):
    q=cv.curve(P,6,True) if curved else P; im=Image.new('L',((BX[2]-BX[0])*Q,(BX[3]-BX[1])*Q),0); ImageDraw.Draw(im).polygon([((x-BX[0])*Q,(y-BX[1])*Q) for x,y in q],fill=1); a=np.asarray(im)>0; return (distance_transform_edt(~a)-distance_transform_edt(a))/Q
def at2(M,U): return map_coordinates(M,[((U[:,1]-BX[1])*Q).clip(0,M.shape[0]-1),((U[:,0]-BX[0])*Q).clip(0,M.shape[1]-1)],order=1)
# outline of the coat body and arms, right side traced, left side runs on behind the glass
OUTC=[(410,330),(498,330),(500,362),(503,364),(514.7,371.5),(532,377.3),(542.7,382),(546.5,388),(550,394.5),(556,411),(566.7,442.7),(580,477.3),(588.7,494.7),(593.3,502.7),(594.9,507.3),(601.3,512),(614.7,521.3),(621.3,528.7),(629.3,538.7),(640,551),(640,560),(593,561),(581.3,557.3),(570.7,549.3),(557.3,537.3),(553.3,532),(545.3,509.3),(538.2,491.4),(535.8,500),(532.5,512),(529.5,525),(531,541),(536,556),(543,575),(545,660),(360,660),(394,604),(368,596),(340,580),(327,556),(326,528),(339,476),(357,424),(372,390),(380,381),(392,376),(404,372),(410,360)]
GAP=[(398.5,448),(392,470),(383,500),(380,521),(386,533.5),(397,537.4),(405,530),(399,508),(396.5,478)]
VEE=[(442,336),(436.5,346),(428,356),(446,386),(449,400.5),(453,400.5),(465.8,413.7),(480.5,434.7),(490,447.6),(495,423),(496.3,407.4),(509,398.5),(512,380),(500,364),(492,350),(492,336)]
def cap(P,a,b,ra,rb):
    a,b=np.array(a,float),np.array(b,float); d=b-a; t=((P-a)@d/(d@d)).clip(0,1); return np.linalg.norm(P-a-t[:,None]*d,axis=1)-(ra+(rb-ra)*t)
ARMS=dict(l=((.158,.008,1.325),(.212,-.095,1.115),(.137,-.354,1.077)),r=((-.158,.008,1.325),(-.268,-.085,1.090),(-.148,-.298,1.041)))
def solid(h=.0052):
    ax=[np.arange(-.40,.34,h),np.arange(-.40,.19,h),np.arange(.955,1.445,h)]; G=np.stack(np.meshgrid(*ax,indexing='ij'),-1); P=G.reshape(-1,3); X,Y,Z=P.T; U=t3.proj(P); px=((P-t3.CAM)@t3.F)/t3.f
    zz=[.95,1.02,1.062,1.10,1.16,1.24,1.30,1.345,1.38,1.41,1.44]; aa=[.215,.186,.150,.154,.168,.178,.182,.160,.110,.074,.060]; bf=[.165,.140,.112,.118,.132,.128,.108,.082,.062,.052,.05]; bb=[.17,.135,.105,.105,.112,.118,.118,.105,.085,.072,.066]
    a=np.interp(Z,zz,aa); b=np.where(Y<0,np.interp(Z,zz,bf),np.interp(Z,zz,bb)); r=(np.abs(X/a)**2.4+np.abs(Y/b)**2.4)**(1/2.4); f=(r-1)*np.minimum(a,b)*.85
    bust=np.minimum(np.linalg.norm((P-[.068,-.070,1.225])/[1.05,1,1.15],axis=1),np.linalg.norm((P-[-.068,-.070,1.225])/[1.05,1,1.15],axis=1))-.078; f=smin(f,bust,.035)
    for s in 'lr':
        S,E,Wr=ARMS[s]; up=cap(P,S,E,.066,.055); lo=cap(P,E,np.array(Wr)+(np.array(E)-Wr)/np.linalg.norm(np.array(E)-Wr)*.050,.054,.0405); arm=smin(up,lo,.018); sh=cap(P,(S[0]*.55,.012,1.352),S,.046,.058); f=smin(f,sh,.035); f=smin(f,arm,.016)
        # cloth folds: soft ridges round the elbow and the upper arm
        u=(np.array(Wr)-E); u/=np.linalg.norm(u); t=(P-E)@u; near=np.exp(-((t-.02)/.075)**2)*sm(.03,.0,np.abs(arm)-.02); f=f+near*.0032*np.sin(t/.0135+3.2*np.sin((P@np.array([31.,17.,-22.]))*.5))
    waist=np.exp(-((Z-1.064)/.007)**2)*(np.abs(X)<.18)*(Y>-.2); f=f+.0035*waist*sm(.02,.0,np.abs(f))                      # waist seam in place of the belt
    f=f+.0028*sm(1.06,1.02,Z)*np.sin(np.arctan2(X,-Y)*13)                                                                       # skirt folds
    o=at2(sdf2(OUTC),U)*px; f=smax(f,o+.0006,.007); f=smax(f,-at2(sdf2(GAP),U)*px,.006)
    w=at2(sdf2(VEE),U)*px; tc=((np.array([0,.012,1.33])-t3.CAM)@t3.F); dp=(P-t3.CAM)@t3.F-tc; f=smax(f,-np.maximum(w,dp),.003); f=smax(f,.965-Z,.004)
    f=gaussian_filter(f.reshape(G.shape[:3]),.6); v,F,_,_=marching_cubes(f,0); return np.array([q[0] for q in ax])+v*h,F
def bvh(objs): 
    V=[];F=[]
    for o in objs:
        n=len(V); M=o.matrix_world; V+=[M@v.co for v in o.data.vertices]; F+=[tuple(n+i for i in p.vertices) for p in o.data.polygons]
    return BVHTree.FromPolygons(V,F)
def sheet(name,poly,bv,off,thick,step=2.4,lam=6.,curved=0,lift=None,edge=.55,noborder=None):
    """cloth sheet: traced outline, laid on what is below it, smoothed so that it stays one clean surface, rounded rim"""
    P=np.array(cv.curve(poly,5,True) if curved else poly,float); B=[]
    for a,b in zip(P,np.roll(P,-1,0)): n=max(1,int(round(np.linalg.norm(b-a)/step))); B+=[a+(b-a)*i/n for i in range(n)]
    B=np.array(B); nb=len(B); lo,hi=B.min(0),B.max(0); gx,gy=np.meshgrid(np.arange(lo[0],hi[0],step),np.arange(lo[1],hi[1],step*.87)); gx=gx+(np.arange(gx.shape[0])%2)[:,None]*step/2; G=np.c_[gx.ravel(),gy.ravel()]
    im=Image.new('L',(int((hi[0]-lo[0]+4)*8),int((hi[1]-lo[1]+4)*8)),0); ImageDraw.Draw(im).polygon([((x-lo[0]+2)*8,(y-lo[1]+2)*8) for x,y in B],fill=1); In=np.asarray(im)>0; D=distance_transform_edt(In)/8; look_=lambda q:D[((q[:,1]-lo[1]+2)*8).astype(int).clip(0,D.shape[0]-1),((q[:,0]-lo[0]+2)*8).astype(int).clip(0,D.shape[1]-1)]
    G=G[look_(G)>step*.55]; Qp=np.vstack([B,G]); T=Delaunay(Qp).simplices; T=T[look_(Qp[T].mean(1))>.05]; N=len(Qp); d=t3.ray(Qp); dep=np.full(N,np.nan)
    for i in range(N):
        h=bv.ray_cast(Vector(t3.CAM),Vector(d[i])); 
        if h[0] is not None: dep[i]=h[3]
    ok=~np.isnan(dep); med=np.median(dep[ok]); ok&=np.abs(dep-med)<.16
    # smooth depth: stay on or in front of the body, bend little
    E=np.unique(np.sort(np.vstack([T[:,[0,1]],T[:,[1,2]],T[:,[2,0]]]),1),axis=0); A=sp.coo_matrix((np.ones(len(E)),(E[:,0],E[:,1])),(N,N)); A=A+A.T; L=sp.diags(np.asarray(A.sum(1)).ravel())-A; L=sp.diags(1/np.maximum(np.asarray(A.sum(1)).ravel(),1))@L; tgt_=np.where(ok,dep,med); w=np.where(ok,1.,0.); x=tgt_
    for _ in range(7): x=sla.spsolve((sp.diags(w)+lam*L.T@L*4).tocsc(),w*tgt_); w=np.where(ok,np.where(x>tgt_-.0,3.,.35),0.)
    x=np.minimum(x-off,tgt_-off*.45); dg=np.asarray(A.sum(1)).ravel()
    for _ in range(3): x=np.minimum(x,.4*x+.6*(A@x)/dg)
    if lift is not None: x=x-lift(Qp)
    P3=t3.CAM+d*x[:,None]; n=np.zeros_like(P3)
    for a,b,c in T: k=np.cross(P3[b]-P3[a],P3[c]-P3[a]); k*=np.sign(-(k@t3.F)) or 1; n[a]+=k;n[b]+=k;n[c]+=k
    n/=np.linalg.norm(n,axis=1)[:,None]; bd=look_(Qp)*.0019; bd[:nb]=0; rim=np.clip(bd/(thick*1.1),0,1); prof=np.sqrt(1-(1-rim)**2); top=P3+n*thick*(prof*(1-edge)+edge-.5)[:,None]; bot=P3-n*thick*(.5*(edge+(1-edge)*prof))[:,None]
    V=np.vstack([top,bot]); F=[]
    for a,b,c in T: k=np.cross(P3[b]-P3[a],P3[c]-P3[a]); f=(a,b,c) if k@n[a]>0 else (a,c,b); F.append(f); F.append(tuple(i+N for i in f[::-1]))
    for i in range(nb): j=(i+1)%nb; F.append((i,j,j+N,i+N))
    o=mesh(name,V,F); me=o.data; import bmesh; bm=bmesh.new(); bm.from_mesh(me); bmesh.ops.recalc_face_normals(bm,faces=bm.faces); bm.to_mesh(me); bm.free(); return o
def cuff(name,c,u,r0,r1,L,t=.0035,seg=40,roll=.004,sq=(1.,1.),up=(0,0,1)):
    """a turned-back cuff: open tube with a rolled rim, along u, front end at c"""
    u=np.array(u,float); u/=np.linalg.norm(u); e1=np.cross(u,up); e1/=np.linalg.norm(e1); e2=np.cross(e1,u); pr=[(-L,r0-.004),(-L,r0+t),(-L*.94,r0+t+.0012),(-L*.5,(r0+r1)/2+t),(-roll,r1+t+.0006),(-roll*.3,r1+t*.8),(0,r1+t*.2),(-roll*.4,r1-t*.4),(-L*.55,r1-t*.9)]; V=[];F=[]
    for s_,r in pr:
        for k in range(seg): a=2*math.pi*k/seg; V.append(np.array(c)+u*s_+e1*math.cos(a)*r*sq[0]+e2*math.sin(a)*r*sq[1])
    for i in range(len(pr)-1): F+=[(i*seg+k,i*seg+(k+1)%seg,(i+1)*seg+(k+1)%seg,(i+1)*seg+k) for k in range(seg)]
    o=mesh(name,V,F); import bmesh; bm=bmesh.new(); bm.from_mesh(o.data); bmesh.ops.recalc_face_normals(bm,faces=bm.faces); bm.to_mesh(o.data); bm.free(); return o
SH=dict(leafL=[(444,336),(436.8,338),(430.5,349.5),(426.8,361),(425.8,376.8),(424.7,394.2),(432,392.6),(442.6,387.9),(450,386.1),(455.4,386.6),(459.5,387.2),(456.3,382),(449,367.4),(442.6,349.5)],
 leafR=[(486.6,349.5),(491,354.2),(500.5,364.2),(509,375.8),(520.5,391.6),(514.2,390.5),(501.6,385.3),(496.8,388.4),(486.6,389.5),(487.4,380),(487.6,361)],
 frontL=[(447,378),(456.3,382),(465.8,397.9),(474.2,408.4),(481,416.4),(489,423),(494.5,440),(491.5,450),(477.4,434.5),(462,414),(448,402),(446,392)],
 frontR=[(486.4,384),(497,386),(504,395.8),(500,404),(499,424),(494,449),(489.5,449),(487,431.6),(481.5,419),(484.5,404)])
CO=dict(collL=[(439,337),(431,345.5),(420.5,358.5),(409.8,368),(407.4,372),(407,390),(407.4,407.6),(416.3,406.3),(427,402),(436.3,399.4),(446.8,400.2),(453.5,398),(456.5,391),(455,386),(448,384),(432,389),(428,392),(428,360),(436,346)],
 collR=[(499,361),(503,364),(514.7,371.8),(520.5,377.2),(527,388),(537.4,403.4),(526,399.6),(515.3,395.6),(508.6,398.6),(502.5,396.4),(496,389),(500,383.5),(512,386),(518,388),(508,374)],
 lapL=[(449,400.3),(436,415),(423.6,429.3),(426,431.2),(460,455.6),(487.5,475.6),(502.5,487.6),(512.5,499.2),(516.4,507.5),(516.8,502),(514.8,493),(511,484),(503.4,468.6),(490,447.2),(480.5,434.4),(465.8,413.4),(453.2,400.2)],
 lapR=[(503.4,395.6),(509,398.8),(522,410),(536.6,422),(529,434),(520.5,445.3),(504.8,469.6),(497,456),(490.4,446.6),(493.5,430),(494.8,415),(496,407.4)],
 strapL=[(386,376),(397,374.4),(406,371.6),(409.5,372.5),(410,379.6),(398,381.8),(386,384.6)],
 strapR=[(515,372.8),(530,376.6),(541.5,381.8),(545.6,387.8),(542.6,389),(530,384.6),(518.6,380.4)])
def paint_canvas():
    """coat, shirt and collars as flat painted planes with seams and folds"""
    ox=(cv.X0,cv.Y0,cv.X1,cv.Y1,cv.K,cv.W,cv.H); cv.X0,cv.Y0,cv.X1,cv.Y1=CB; cv.K=KH; cv.W,cv.H=(CB[2]-CB[0])*KH,(CB[3]-CB[1])*KH; m=cv.mask; st=cv.stroke
    c=cv.C('#26323E'); p=c.put
    # body: lit chest, darker below the bust line and to her right side
    p('#354351',m([(500,355),(560,370),(570,440),(541,472),(505,474),(495,440)],5)); p('#3D4B59',m([(520,372),(545,382),(548,400),(541,470),(525,472),(530,430)],3),.8); p('#2F3C49',m([(392,410),(430,432),(470,466),(490,482),(440,480),(420,478),(412,452)],3)); p('#33414E',m([(414,440),(428,445),(455,461),(476,478),(442,478),(434,455)],1.6),.8)
    p('#1D2731',m([(420,478),(441,477.6),(484,478.4),(492,492),(503,512),(516,532),(456,536),(447,520),(441,496),(436,480)],1.4)); p('#222D38',m([(441,478.6),(480,478.6),(492,496),(497,515),(470,532),(455,530),(448,505)],2.5),.7); p('#141D27',m([(420,478),(440,478),(444,500),(452,536),(430,536),(412,500),(408,478)],1.2))
    p('#0A1018',m([(400,428),(410,446),(421,480),(414,496),(424,520),(434,540),(400,545),(394,505),(399,470)],1.6)); p('#05090F',m([(400,440),(404,452),(408,480),(410,505),(420,528),(402,532),(395,505),(399,470)],1.4),.8)
    p('#27333E',m([(505,474),(541,471.4),(539,486),(531,515),(528,528),(516,532),(517,505),(511,486)],1.2)); p('#1C2630',m([(520,490),(534,486),(530,515),(522,531),(515,532),(517,506)],2.5),.6)
    p('#0B1118',m([(418,437),(423.5,430.6),(460,456.4),(487.5,476.4),(502.5,488.4),(512.5,500),(516.6,508),(516,528),(507,519),(498,503),(489,487),(480,476.4),(466,465),(450,455),(428.8,444)],.6),.95)
    p('#0D131A',stroke_(st,[(409,528),(430,535),(460,537.5),(490,536.5),(515,532),(529.5,526.5)],1.5),.8); p('#2F3B47',stroke_(st,[(409,530.4),(430,537.4),(460,540),(490,539),(515,534.5),(530,529)],.9),.55)      # waist seam
    p('#1B252F',m([(405,536),(530,530),(545,600),(400,610)],2),.85); 
    for x0,x1 in ((440,434),(462,460),(486,488),(505,511),(521,532)): p('#0F161E',stroke_(st,[(x0,541),((x0+x1)/2,560),(x1,590)],1.3),.6); p('#2C3844',stroke_(st,[(x0+3,541),((x0+x1)/2+3.4,560),(x1+4,590)],1.1),.45)
    # collar shadow on the shoulder and chest
    p('#0A0F16',m([(405,412.4),(405.2,372),(409,371),(409,406),(427,401),(447,399),(441,405.4),(430,406.2),(418,409)],.6),.95); p('#080C12',m([(508.6,398.4),(515.3,395.4),(537,403.2),(532,407.6),(523,404.6),(515.3,403.4)],.35),.97); p('#0B1118',m([(519,376.8),(531,380.4),(543,386),(545,388.8),(541.5,388.6),(530,384.4),(521.5,381)],.35),.95)
    # her left sleeve
    p('#3B4856',m([(543,384),(550,392),(558,415),(568,444),(582,480),(594,503),(596,508),(580,498),(568,492),(560,478),(552,455),(544,440),(541,415)],1.2)); p('#445262',m([(548,392),(556,412),(568,446),(583,482),(588,493),(576,490),(566,470),(556,440),(549,415)],1.8),.7); p('#2E3A46',stroke_(st,[(546.4,390),(546.6,402),(545,418),(544,436),(543,452)],1.2),.8)
    p('#212C36',m([(543,441),(546,445.6),(553.6,453.4),(551,462),(548,470.8),(543,473)],.7)); p('#17202A',m([(543,472),(548.6,470.6),(557.6,477),(565.6,489.2),(565.8,495.4),(557,495.6),(549,494.8),(545,484)],.6)); p('#2C3843',m([(549,495),(557,495.8),(566,495.6),(566,489),(574,496),(583,499.6),(572,504),(562,511),(556.5,519),(556,508)],.9))
    p('#070C12',m([(541,468),(545,474),(549,494),(556,508.6),(556.5,520),(560,524.6),(567,521.4),(572,530),(582,535.4),(590.5,538),(592,548),(595,562),(570,550),(553,533),(537,492)],.8)); p('#0E151C',m([(561.6,519),(562.8,509.4),(570.5,503.4),(578.7,499.6),(592.4,498.4),(589,500.6),(582.6,502),(572.4,507.2)],.4),.97); p('#2A3541',m([(583,502),(592.6,499),(595.4,507.2),(586,506.6),(574,509.6),(566,515),(560.6,520),(562,518),(572.4,507.4)],.5))
    p('#3F4D5B',m([(566,516),(574,510.4),(586,507.4),(596,508.4),(615,521.6),(608,527),(600,529.6),(590,524),(572,517)],.9)); p('#323E4A',m([(571,517.4),(590,524.4),(600,530),(594,537.4),(582,535),(572,529)],.9)); p('#141C25',stroke_(st,[(561.4,519.6),(566,515),(574,509.8),(585,506.8),(594.6,507.4)],.7),.7)
    # turned-back cuff of that sleeve
    p('#2F3B47',m([(592,547),(593,539),(598.6,532),(610.7,527.6),(621.3,531.6),(630,540),(640,552),(626,540),(614.7,536),(606.7,540),(601,548),(602,562),(596,562)],.5)); p('#10171F',m([(588,540),(600,560),(604,566),(590,566)],2),.6); p('#0A0F15',stroke_(st,[(593,560),(591.6,547),(593.2,538.6),(598.6,531.8),(610.7,527.6),(621.3,531.4),(630.5,540.6)],.9),.95)
    # her right upper arm, mostly behind the glass
    p('#26323D',m([(408,372),(388,376),(372,388),(356,424),(338,476),(322,528),(322,600),(394,604),(394,537),(381,524),(384,498),(394,462),(402,440),(406,412)],.8)); p('#33404D',m([(396,379),(378,388),(364,420),(350,466),(338,512),(344,540),(360,532),(366,504),(378,462),(392,424)],1.4),.95); p('#3C4A58',m([(392,379),(378,388),(367,412),(372,420),(388,398)],2),.7)
    p('#131B24',m([(380,470),(388,456),(400,440),(395,470),(384,500),(381,524),(394,536),(380,540),(368,532),(370,505)],1.6),.9); p('#0F161E',m([(346,520),(356,511),(372,508),(364,514),(352,524),(346,534)],.5),.9); p('#0F161E',m([(338,496),(350,486),(362,484),(352,490),(341,502)],.5),.8); p('#121A22',m([(326,556),(350,560),(380,574),(394,590),(394,606),(350,600)],2.2),.85)
    # her right forearm and cuff (left in the picture)
    p('#25303B',m([(366,532),(394,536),(410,543),(423,547),(452,551),(462,556.5),(466,562),(440,580),(436,602),(330,602)],1)); p('#303D4A',m([(380,536),(410,543),(424,546.4),(414,552),(394,551),(380,548)],1.2)); p('#0E151D',m([(380,586),(414,584),(437,592),(437,604),(380,604)],2.5),.9); p('#2B3743',m([(424,548),(441,548.4),(453,552),(463,557),(450,561),(438,574),(426,572),(419,570),(420,558)],.8)); p('#141C25',m([(418.6,571),(434,573),(434,592),(437,602),(415,602),(414,585)],.8),.9)
    p('#0A0F15',stroke_(st,[(413,600),(414,585),(417,571),(421,560),(430,552.6),(441,551),(452,552.6)],.8),.95); p('#0A0F15',m([(403,568),(418,571),(415,585.6),(402,580)],.4),.5); p('#26313C',m([(404,569.6),(416,572),(413.4,583.6),(403,579)],.4),.9); p('#3A4753',stroke_(st,[(404,568),(418,571.4)],.8),.6)
    # shirt fronts
    p('#B4BDC1',m(grow(SH['frontL'],1.5),.3)); p('#C3CBCE',m(grow(SH['frontR'],1.5),.3))
    p('#6D7A7E',m([(453,398),(459,403),(470,409.6),(483,422.6),(476,420.6),(466,414),(457,408)],.45)); p('#98A3A7',m([(483,423),(487,431),(490,446),(486.6,434),(481,424)],.5),.8); p('#A3ADB0',m([(486,390),(494,389),(488,412),(483,418),(484,405)],.9),.8); p('#8B9699',stroke_(st,[(495,403),(489,411),(484.6,418)],.45),.8)
    # coat collar and lapels: base tone, lighter rim, seam line
    p('#2A3643',m(grow(CO['collL'],2),.3)); p('#0D141C',m([(439,334),(430,345),(420.5,358),(409,368),(409,373),(427,372),(427,360),(432,350)],.8)); p('#18222C',m([(408,369),(427,369),(426.6,377),(408,378)],2.2),.9); p('#33404D',m([(412,404),(428,396),(446,389.6),(455,390),(452,399),(440,398),(426,402)],1.5),.7); p('#121920',seam(st,[(411.4,374),(411.2,390),(411.4,403),(420,400.8),(430,396.8),(440,394),(449,394.6)],.55),.75); p('#0B1016',stroke_(st,[(425,395),(433,393.6),(443,388.8),(450,387),(455,387.6),(456.6,391),(453.6,397)],1.5),.85)
    p('#3B4957',m(grow(CO['collR'],2),.3)); p('#47566A',m([(503,364),(515,372),(521,378),(536,402),(524,398),(514,382)],1.6),.55); p('#252F3A',stroke_(st,[(520.4,377.6),(526,387.6),(534.6,402)],.45),.6); p('#10171E',m([(495,389),(501.6,385),(514,390.2),(520,391.6),(512,391.6),(502.6,388),(499,392)],.4),.95)
    p('#34414E',m(grow(CO['lapL'],2),.3)); p('#3C4A58',m([(449,401),(454,401),(481,435),(503,469),(508,480),(480,458),(452,432),(436,416)],3),.7); p('#2B3743',m([(424,430),(436,417),(446,434),(480,462),(508,486),(516,505),(500,486),(460,456)],2),.7)
    p('#141C24',seam(st,[(451.6,403.6),(440,416.6),(430.4,428.4),(462,450.4),(489,470),(504,482.4),(512,492.6)],.55),.8); p('#4A5968',stroke_(st,[(453.6,400.8),(465.8,414),(480.5,435),(490,447.8),(503.4,469.2),(511,484.6),(515.4,496)],.8),.6); p('#121920',stroke_(st,[(439,429.3),(446.8,421.3)],1.0),.95); p('#4B5B6A',seam(st,[(448.6,401),(424.4,429)],.7),.5)
    p('#3E4C5A',m(grow(CO['lapR'],2),.3)); p('#495868',m([(504,397),(518,408),(535,422),(526,436),(512,446),(503,430),(499,410)],3),.7); p('#313D49',m([(491,447),(494,425),(497,408),(500,425),(502,445),(504,468)],1.6),.7); p('#1A232C',seam(st,[(505.4,401),(517.4,411.4),(531.4,422.8),(518.4,441.2),(503.4,462.6)],.5),.75); p('#151D25',seam(st,[(537,422),(529.4,434),(520.8,445.6),(505,470)],.8),.9)
    # shirt collar, lies on the coat collar
    ns=1-np.maximum(m(grow(SH['frontL'],1.5),.4),m(grow(SH['frontR'],1.5),.4)); p('#0B1016',m(grow(SH['leafL'],1.3),.35)*ns); p('#0B1016',m(grow(SH['leafR'],1.0),.3)*ns,.9)
    p('#B4BDC1',m(grow(SH['leafL'],.1),.18)); p('#C3CBCE',m(grow(SH['leafR'],.1),.18)); a_=m(grow(SH['leafL'],.1),.18); b_=m(grow(SH['leafR'],.1),.18)
    p('#5A676B',a_*m([(428,330),(450,330),(449.8,369.4),(420,369.8),(420,350)],.6)); p('#A6B0B5',a_*m([(420,370),(444,370),(441,388),(420,398)],2),.7); p('#C4CCD0',a_*m([(443,371.5),(452,371.5),(462,388),(446,388)],1.2),.8); p('#D5DCDF',a_*stroke_(st,[(425,393.6),(433,391.8),(442.6,387.2),(450,385.4)],.7),.6)
    p('#8D9899',b_*m([(484,349),(491,352),(497,361),(494,372),(490,386),(484,391),(487,376),(486,362)],.8)); p('#D3D9DB',b_*m([(493,361),(502,362),(510,374),(522,392),(502,386),(494,378)],.9),.9); p('#E2E7E8',b_*stroke_(st,[(501,365),(509,376.4),(519.6,391)],.7),.5)
    # shoulder straps
    p('#2C3844',m(grow(CO['strapL'],1),.3)); p('#0E151C',stroke_(st,[(386,385),(398,382.4),(409,380)],.9),.9); p('#4A5969',m(grow(CO['strapR'],1),.3)); p('#0B1118',stroke_(st,[(518.4,379.6),(530,383.8),(543,388.8)],1.1),.9)
    r=c.a.copy(); cv.X0,cv.Y0,cv.X1,cv.Y1,cv.K,cv.W,cv.H=ox; return r
def stroke_(st,P,w,straight=False): return st(P,(w*.6,w,w,w*.7),.22,straight)
def seam(st,P,w): return stroke_(st,P,w,True)
def grow(P,d):
    P=np.array(P,float); c=P.mean(0); a=np.roll(P,-1,0)-np.roll(P,1,0); n=np.c_[a[:,1],-a[:,0]]; n/=np.maximum(np.linalg.norm(n,axis=1),1e-6)[:,None]; s=np.sign(((P-c)*n).sum()); return P+n*s*d
def picuv(o,back=(.02,.02)):
    """texture position = position in the picture. Faces turned away use a plain patch"""
    me=o.data; co=np.array([v.co for v in me.vertices]); U=t3.proj(co); u=np.c_[(U[:,0]-CB[0])/(CB[2]-CB[0]),1-(U[:,1]-CB[1])/(CB[3]-CB[1])]; 
    if not me.uv_layers: me.uv_layers.new(name='UVMap')
    ul=me.uv_layers[0].data
    for p in me.polygons:
        w_=t3.CAM-np.array(p.center); fr=np.array(p.normal)@w_/np.linalg.norm(w_)>-.45
        for l in p.loop_indices: ul[l].uv=tuple(u[me.loops[l].vertex_index].clip(.002,.998)) if fr else back
    return o
def build(skin,hands,tex='/home/user/work/tex/m2_coat.png'):
    O={}; v,F=solid(); o=mesh('MarshCoat',v,F); bpy.context.view_layer.objects.active=o; md=o.modifiers.new('d','DECIMATE'); md.ratio=min(1,24000/len(F)); bpy.ops.object.modifier_apply(modifier='d'); import bmesh; bm=bmesh.new(); bm.from_mesh(o.data); bmesh.ops.recalc_face_normals(bm,faces=bm.faces); bm.to_mesh(o.data); bm.free(); o.data.polygons.foreach_set('use_smooth',[True]*len(o.data.polygons)); O['coat']=o; print('coat faces',len(F))
    bs=bvh([o]+skin); bc=bvh([o])
    O['frontL']=sheet('MarshShirtFrontL',SH['frontL'],bs,.0035,.0022,lam=30); O['frontR']=sheet('MarshShirtFrontR',SH['frontR'],bs,.0055,.0022,lam=30)
    b1=bvh([o,O['frontL'],O['frontR']]+skin); O['collL']=sheet('MarshCollarL',CO['collL'],b1,.006,.005,lam=40); O['collR']=sheet('MarshCollarR',CO['collR'],b1,.006,.005,lam=40)
    b2=bvh([o,O['collL'],O['collR'],O['frontL'],O['frontR']]+skin); O['leafL']=sheet('MarshShirtLeafL',SH['leafL'],b2,.007,.0032,lam=120); O['leafR']=sheet('MarshShirtLeafR',SH['leafR'],b2,.005,.0032,lam=40)
    b3=bvh([o,O['frontL'],O['frontR']]); O['lapR']=sheet('MarshLapelR',CO['lapR'],b3,.006,.005,lam=60); b4=bvh([o,O['frontL'],O['frontR'],O['lapR']]); O['lapL']=sheet('MarshLapelL',CO['lapL'],b4,.007,.0055,lam=80)
    for k in 'LR': O['strap'+k]=sheet('MarshStrap'+k,CO['strap'+k],bc,.004,.004,lam=20)
    a=paint_canvas(); a[-30:,:30]=cv.rgb('#1C2630'); tt=np.linspace(0,1,190)[:,None,None]; a[:190,-30:]=cv.rgb('#ADB4B6')*(1-tt)**.8+cv.rgb('#4E5A63')*(1-(1-tt)**.8); Image.fromarray(a.clip(0,255).astype(np.uint8)).save(tex)
    for s,h in zip('rl',hands):
        w=np.array(h['wrist']); f=np.array(h['fore']); sd=dict(r=.010,l=.010)[s]; c=w+f*sd+np.array(dict(r=(0,0,.002),l=(0,0,.001))[s]); O['cuff'+s]=cuff('MarshCuffBand_'+s,c+f*.010,-f,.0425,.0440,.050,.0042,sq=(1.0,.95)); pass
    for s,h in zip('rl',hands):
        w=np.array(h['wrist']); f=np.array(h['fore']); X=np.array([v.co for v in h.data.vertices]); O['white'+s]=wristcuff('MarshShirtCuff_'+s,X,w,f,dict(r=(-.012,.050),l=(-.026,.034))[s],.0030,.0017); bpy.data.objects.remove(O['cuff'+s]); O['cuff'+s]=wristcuff('MarshCuffBand_'+s,X,w,f,dict(r=(.002,.066),l=(-.012,.050))[s],.0120,.0044,.95)
    for q in O.values(): picuv(q,(.01,.01))
    # white cuffs use a light-to-dark strip in the canvas corner
    for s in 'rl':
        me=O['white'+s].data; z=np.array([v.co[2] for v in me.vertices]); z=(z-z.min())/(z.max()-z.min())
        for p in me.polygons:
            for l in p.loop_indices: me.uv_layers[0].data[l].uv=(1-12/a.shape[1],1-(1-(20+150*(1-z[me.loops[l].vertex_index]))/a.shape[0]) if False else (1-(20+150*(1-z[me.loops[l].vertex_index]))/a.shape[0]))
    return O,tex
def wristcuff(name,X,w,f,span,gap,t,round_=.55,seg=44,n=9):
    """cloth band round the arm: same shape as the arm there, a little wider, with a rolled front edge"""
    e1=np.cross(f,[0,0,1.]); e1/=np.linalg.norm(e1); e2=np.cross(e1,f); d=X-w; a=d@f; P=np.c_[d@e1,d@e2]; ang=np.linspace(-np.pi,np.pi,seg,endpoint=False); s0,s1=span; C=[];RR=[]
    for s in np.linspace(s0,s1,n):
        k=np.abs(a-max(s,.012))<.007; q=P[k]; c=(q.min(0)+q.max(0))/2; q=q-c; th=np.arctan2(q[:,1],q[:,0]); r=np.hypot(*q.T); R=np.array([r[np.abs(np.angle(np.exp(1j*(th-z))))<.42].max(initial=0) for z in ang]); R[R==0]=R[R>0].mean(); m=R.max(); R=R*(1-round_)+m*round_; R=(np.roll(R,1)+2*R+np.roll(R,-1))/4; C.append(c); RR.append(R)
    C=np.array(C).mean(0)+(np.array(C)-np.array(C).mean(0))*.6; RR=np.array(RR); RR=RR*.5+RR.mean(0)*.5; V=[]; rows=[]; st=np.linspace(s0,s1,n)
    def row(s,c,R): rows.append([w+f*s+e1*(c[0]+R[k]*math.cos(z))+e2*(c[1]+R[k]*math.sin(z)) for k,z in enumerate(ang)])
    for i in range(n-1,-1,-1): row(st[i],C[i],RR[i]+gap+t)
    row(s0-.0022,C[0],RR[0]+gap+t*.85); row(s0-.0032,C[0],RR[0]+gap+t*.35); row(s0-.0022,C[0],RR[0]+gap)
    for i in range(0,n): row(st[i],C[i],RR[i]+gap)
    V=np.array(rows).reshape(-1,3); F=[(i*seg+k,i*seg+(k+1)%seg,(i+1)*seg+(k+1)%seg,(i+1)*seg+k) for i in range(len(rows)-1) for k in range(seg)]; o=mesh(name,V,F); import bmesh; bm=bmesh.new(); bm.from_mesh(o.data); bmesh.ops.recalc_face_normals(bm,faces=bm.faces); bm.to_mesh(o.data); bm.free(); return o
def button(p,n,r,h,m,name='MarshButton',seg=24):
    from lib import lathe
    o=lathe(name,[(0,0),(r,0),(r,h*.7),(r*.88,h),(r*.72,h*.66),(0,h*.58)],m,seg); M=Vector(n).to_track_quat('Z','Y').to_matrix().to_4x4(); M.translation=Vector(p); o.data.transform(M); return o
