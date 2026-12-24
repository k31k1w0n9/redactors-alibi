"""Leah's cardigan, blouse and skirt: soft solids grown from the posed body. Colours go on the vertices."""
from body import *; import bpy; from pv import mesh; from mathutils.bvhtree import BVHTree; from mathutils import Vector
from scipy.ndimage import gaussian_filter,map_coordinates; from skimage.measure import marching_cubes; from scipy.spatial import cKDTree
sm=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((np.asarray(x,float)-a)/(b-a),0,1))
def smax(a,b,k): h=np.clip(.5+.5*(a-b)/k,0,1); return b*(1-h)+a*h+k*h*(1-h)
smin=lambda a,b,k:-smax(-a,-b,k)
rgb=lambda h:np.array([int(h[i:i+2],16) for i in (1,3,5)],float)/255
def grid(lo,hi,h): ax=[np.arange(l,q,h) for l,q in zip(lo,hi)]; return ax,np.stack(np.meshgrid(*ax,indexing='ij'),-1)
def field(X,fs,P,near=.05):
    """signed distance to the body, only computed near it"""
    bv=BVHTree.FromPolygons([Vector(v) for v in X],[tuple(f) for f in fs]); d0,_=cKDTree(X[np.unique(np.concatenate(fs))]).query(P,distance_upper_bound=near+.03); f=np.full(len(P),near); ix=np.nonzero(np.isfinite(d0))[0]
    for i in ix:
        c,n,_,d=bv.find_nearest(Vector(P[i])); f[i]=d if (Vector(P[i])-c).dot(n)>0 else -d
    # far points inside the body
    return f
def boxsdf(P,b):
    R=Ro.from_euler('x',b['tilt'],degrees=True).as_matrix(); q=np.abs((P-b['c'])@R)-np.array(b['size'])/2; return np.linalg.norm(np.maximum(q,0),axis=1)+np.minimum(q.max(1),0)
def surf(name,f,ax,h,col,ratio=1.,gain=None):
    v,F,_,_=marching_cubes(f,0); P=np.array([a[0] for a in ax])+v*h; o=mesh(name,P,F[:,::-1]); bpy.context.view_layer.objects.active=o; o.select_set(True)
    if ratio<1: md=o.modifiers.new('d','DECIMATE'); md.ratio=ratio; bpy.ops.object.modifier_apply(modifier='d')
    me=o.data; me.polygons.foreach_set('use_smooth',[True]*len(me.polygons)); co=np.array([v.co for v in me.vertices]); no=np.array([v.normal for v in me.vertices]); occ=gaussian_filter((f<0).astype('f4'),5); q=(co-[a[0] for a in ax])/h; ao=map_coordinates(occ,q.T,order=1); c=col(co,no,ao); paint(o,c); print(name,len(me.vertices)); return o
def paint(o,c):
    """c: colours as you see them (sRGB), one per vertex"""
    me=o.data; a=me.color_attributes.new('Col','FLOAT_COLOR','POINT'); l=np.where(c<=.04045,c/12.92,((np.maximum(c,1e-6)+.055)/1.055)**2.4); a.data.foreach_set('color',np.c_[l,np.ones(len(l))].astype('f4').ravel())
def mix(a,b,t): return a*(1-t[...,None])+b*t[...,None]
def part(F,G,W,names,want):
    """body faces that mostly belong to these bones"""
    ix=[i for i,n in enumerate(names) if n in want]; w=W[:,ix].sum(1); return [f for f,g in zip(F,G) if g=='body' and w[f].mean()>.35]
def bfield(X,fs,ax,Gd,near=.045): return field(X,fs,Gd.reshape(-1,3),near)
MU,ML,MD,MR=rgb('#C08A2E'),rgb('#D9A548'),rgb('#6E4A1C'),rgb('#9C6C20')
def wool(p,n,ao,border):
    c=mix(np.tile(MU,(len(p),1)),ML,sm(.25,.85,n[:,2]*.75+.25)*.55); c=mix(c,MD,sm(.52,.74,ao)*.7); c=mix(c,MD,sm(.1,-.8,n[:,2])*.35); return mix(c,MR,border)
VE=lambda z:.44*np.maximum(0,z-1.200)
def seg(P,A,B): d=B-A; t=np.clip((P-A)@d/(d@d),0,1); return np.linalg.norm(P-A-t[:,None]*d,axis=1),t
def frontbox(P,b,g=0.):
    # the book and everything in front of it: soft things lie flat against it
    R=Ro.from_euler('x',b['tilt'],degrees=True).as_matrix(); q=(P-b['c'])@R; hs=np.array(b['size'])/2+g; return np.maximum(np.maximum(np.abs(q[:,0])-hs[0],np.abs(q[:,2])-hs[2]),q[:,1]-hs[1])
def build(X,F,G,D,B,W,names):
    O=[]; at=lambda b:(D[b]@np.append(B[b]['h'],1))[:3]; tor=part(F,G,W,names,('pelvis','spine_01','spine_02','spine_03','clavicle_l','clavicle_r','neck_01','thigh_l','thigh_r','upperarm_l','upperarm_r'))
    # body of the cardigan
    h=.0045; ax,Gd=grid((-.27,-.23,.79),(.27,.17,1.42),h); sh=Gd.shape[:3]; x,y,z=Gd.reshape(-1,3).T; P=Gd.reshape(-1,3); tf=bfield(X,tor,ax,Gd); tf=np.where((np.abs(x)<.085)&(np.abs(y+.02)<.05)&(z<1.34)&(tf>=.045),-.05,tf); bk=frontbox(P,BOOK)
    ease=.013+.007*sm(1.25,1.05,z); f=gaussian_filter((tf-ease).reshape(sh),2.).ravel()
    for q in 'lr':
        S,E=at('upperarm_'+q),at('lowerarm_'+q); d,t=seg(P,S+(E-S)*.30,E+(E-S)*.06); f=smax(f,-(d-.046-.018*t),.006)
    f=smax(f,np.abs(x)-np.interp(z,[.85,.95,1.02,1.20,1.30],[.190,.172,.156,.158,.205]),.012)
    v=np.where(y<.01,np.abs(x)-VE(z),1.); f=smax(f,-v*.92,.0035); f=smax(f,-(np.linalg.norm((P-[0,-.005,1.40])/[1.,1.,2.2],axis=1)-.080),.004); f=smax(f,z-1.398,.004); f=smax(f,.805-z,.005); f=np.where(z<.862,f-.0030*sm(.866,.858,z),f); f=smax(f,-(bk-.0015),.002); f=smax(f,-(tf-.0035+.03*sm(.034,.012,bk)),.003)
    O.append(surf('LeahCardigan',f.reshape(sh),ax,h,lambda p,n,ao:wool(p,n,ao,.55*((np.abs(p[:,0])-VE(p[:,2])<.017)&(p[:,1]<.0)&(p[:,2]>1.19)|(p[:,2]<.862)).astype(float)),.5))
    for s in 'lr':
        E,Wr,S=at('lowerarm_'+s),at('hand_'+s),at('upperarm_'+s); fs=part(F,G,W,names,('upperarm_'+s,'lowerarm_'+s,'hand_'+s,'clavicle_'+s)); Q=np.array([E,Wr,S]); h=.0042; ax,Gd=grid(Q.min(0)-.10,Q.max(0)+.10,h); sh=Gd.shape[:3]; P=Gd.reshape(-1,3); a=bfield(X,fs,ax,Gd)
        u=Wr-E; L=np.linalg.norm(u); u/=L; t=(P-E)@u; up=E-S; Lu=np.linalg.norm(up); up/=Lu; tu=(P-S)@up; f=gaussian_filter((a-.0115-.004*sm(L-.05,L-.12,t)*(t>-.05)+.0020*sm(L-.075,L-.03,t)).reshape(sh),1.6).ravel(); low=sm(-.03,.03,t)
        f=f+low*.0030*np.sin(t/.0115+2.4*np.sin(P@np.array([25.,17,-22])))*np.exp(-((t-.05)/.06)**2)+(1-low)*.0022*np.sin(tu/.017+3*np.sin(P@np.array([19.,31,-9])))*sm(.03,.09,tu)
        f=np.where(t>L-.062,f+.0035*sm(L-.066,L-.058,t),f); f=smax(f,t-(L-.016),.003); f=smax(f,-(tu+.035),.02); f=smax(f,np.minimum(seg(P,S,E)[0],seg(P,E,Wr)[0])-.074,.012); f=smax(f,-(boxsdf(P,BOOK)-.0012),.002); f=smax(f,-(a+.002),.002)
        O.append(surf('LeahSleeve_'+s,f.reshape(sh),ax,h,lambda p,n,ao:wool(p,n,ao,.55*((p-E)@u>L-.062).astype(float)*(np.linalg.norm(p-E-((p-E)@u)[:,None]*u,axis=1)<.07)),.5))
    # blouse and round collar, finer
    h=.0024; ax,Gd=grid((-.125,-.17,1.16),(.125,.08,1.425),h); sh=Gd.shape[:3]; P=Gd.reshape(-1,3); x,y,z=P.T; b=bfield(X,tor,ax,Gd,.035); nk=np.linalg.norm((P-[0,-.012,1.44])/[1.,1.05,1.25],axis=1)
    fb=smax(b-.0062,z-1.412,.003); fb=smax(fb,-(nk-.070),.002); fb=smax(fb,1.17-z,.003); fb=smax(fb,(np.abs(x)-VE(z)-.018),.004); fb=gaussian_filter(fb.reshape(sh),.8)
    WH,WS=rgb('#D3DADC'),rgb('#6F7F8B'); lin_=lambda p,n,ao:mix(np.tile(WH,(len(p),1)),WS,np.clip(sm(.50,.74,ao)*.8+.45*sm(.004,.0,np.abs(np.abs(p[:,0])-.002))*0,0,1)); O.append(surf('LeahBlouse',fb,ax,h,lin_,.35))
    # collar: a ring on the shoulders of the neck, cut into two rounded leaves in front
    dn=np.sqrt(x**2+((y+.012)*.92)**2); dist=np.sqrt(np.maximum(0,(nk-.070))**2); ang=np.arctan2(np.abs(x),-(y+.012)); wid=.034*sm(.0,.35,ang)**.5+.006*sm(.9,.2,ang); fc=np.abs(b-.0150)-.0034; fc=smax(fc,(nk-.0665-wid)*1.,.004); fc=smax(fc,-(nk-.0640),.002); fc=smax(fc,.0022-np.abs(x)-np.maximum(0,y)*9,.003); fc=smax(fc,1.27-z,.003); fc=smax(fc,z-1.398-.10*np.maximum(0,y+.02),.004); fc=gaussian_filter(fc.reshape(sh),1.25)
    O.append(surf('LeahCollar',fc,ax,h,lambda p,n,ao:mix(np.tile(rgb('#E6EBEB'),(len(p),1)),WS,sm(.45,.72,ao)*.55),.35))
    # skirt
    h=.006; ax,Gd=grid((-.26,-.24,.49),(.26,.20,.93),h); sh=Gd.shape[:3]; x,y,z=Gd.reshape(-1,3).T
    a=np.interp(z,[.5,.80,.90,1.0],[.210,.168,.142,.12]); bb=np.interp(z,[.5,.80,.90,1.0],[.160,.112,.095,.085]); r=np.sqrt((x/a)**2+((y+.005)/bb)**2); fk=(r-1)*bb*.9+.0028*np.sin(np.arctan2(x,-y)*16)*sm(.88,.70,z); fk=smax(fk,z-.90,.004); fk=smax(fk,.505-z,.003)
    BL,BD=rgb('#33404F'),rgb('#121A24'); O.append(surf('LeahSkirt',gaussian_filter(fk.reshape(sh),.6),ax,h,lambda p,n,ao:mix(np.tile(BL,(len(p),1)),BD,sm(.5,.7,ao)*.7),.3))
    return O
