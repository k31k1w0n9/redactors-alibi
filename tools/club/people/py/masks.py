"""fencing masks. Frame of the head: x = right, y = up, -z = where the face looks. Origin = the head joint. Metres.
What I saw on photos of real masks is in look/club-masks.md: one egg of wire that bulges forward, a thick black edge
around it in one upright plane, a band of the same wire that goes back to the ears, and a soft thick bib below."""
from shapes import *
from mathutils.bvhtree import BVHTree; from mathutils import Vector
A,B,K,CY=.1035,.142,.13,.030       # half width, half height, how much wider the egg is above, the middle of the egg
DEEP=.098; MID=.046; BACK=.052   # how far the front bulges, its middle, where the band ends behind
flat=lambda y:np.interp(y,[-.112,.172],[-.078,-.060])   # the plane of the black edge: it leans a little
def rim(psi,big=0.):
    """the egg from the front. psi: 0 = right ear, 90 = crown, -90 = chin"""
    y=CY+(B+big)*np.sin(psi); return np.stack([(A+big)*np.cos(psi)*(1+K*np.sin(psi)),y,flat(y)],-1)
_a=np.linspace(-np.pi,np.pi,721); _q=rim(_a); _phi=np.arctan2(_q[:,1]-MID,_q[:,0]); _o=np.argsort(_phi); _rho=np.hypot(_q[:,0],_q[:,1]-MID)
def front(x,y,out=0.):
    """the depth of the wire front at a place"""
    r=np.hypot(x,y-MID)/np.interp(np.arctan2(y-MID,x),_phi[_o],_rho[_o],period=2*np.pi); r=np.clip(r,0,1)
    return flat(y)-(DEEP+out)*(1-r**2.25)**.56-.007*np.exp(-(x/.030)**2)*(1-r**2)
def dome(nr=40,na=112,out=0.,small=1.):
    r=np.sin(np.linspace(0,np.pi/2,nr))[:,None]; psi=np.linspace(-np.pi/2,1.5*np.pi,na)[None,:]; q=rim(psi); x=r*q[...,0]*small; y=MID+r*(q[...,1]-MID)*small; z=front(x,y,out); P=np.stack([x,y,z],-1); t=np.linspace(0,1,40)
    def way(f,a0,a1): a=a0[...,None]+(a1-a0)[...,None]*t; d=np.diff(f(a),axis=-1); s=np.diff(a,axis=-1); return (np.sign(s)*np.hypot(d,s)).sum(-1)
    u=way(lambda a:front(a,np.broadcast_to(y[...,None],a.shape)),0*x,x); v=way(lambda a:front(np.broadcast_to(x[...,None]*0,a.shape),a),MID+0*y,y); return grid(P)+(np.stack([u,v],-1).reshape(-1,2),)
def behind(psi):
    """how far back the band goes: upright behind the ears, then the lower edge slants forward to the chin"""
    q=rim(psi); low=np.clip((q[...,1]+.112)/(.004+.112),0,1); return q[...,2]+(BACK-q[...,2])*np.where(low<1,low**.85,1.)
def band(psi,s,out=0.):
    q=rim(psi); z=q[...,2]+(behind(psi)-q[...,2])*s; k=1+.014*np.sin(np.pi*np.clip(s,0,1))-.014*s; n=np.stack([np.cos(psi)*B,np.sin(psi)*A,0*psi],-1); n=norm3(n); P=np.stack([q[...,0]*k,CY+(q[...,1]-CY)*k,z],-1); return P+n*np.asarray(out)[...,None],n
def rivet(c,n,r,h):
    n=norm3(np.asarray(n,float)); u=norm3(np.cross(n,[0,1,.1])); w=np.cross(n,u); a=np.linspace(0,2*np.pi,14,endpoint=False); f=lambda q,k:c+q*(np.cos(a)[:,None]*u+np.sin(a)[:,None]*w)+n*k; return grid(np.array([f(r,-.0005),f(r,h*.4),f(r*.72,h*.85),f(.0001,h)]),True,False)
class Mask:
    """kind: 'club' = the normal one, 'own' = the special one of Corinne Sterling. jacket, head: (points, triangles) in the frame of the head"""
    def __init__(s,kind='club',jacket=None,head=None,scale=(1,1,1)):
        s.kind=kind; s.own=kind=='own'; s.ear=.034 if s.own else .027; s.k=np.array(scale); s.c=np.array([0,.030,0]); s.jacket=jacket; s.uv={}; s.parts=[]; s.make(head)
    def put(s,name,V,F,uv=None): s.parts.append((name,((V-s.c)*s.k+s.c,F))); s.uv[name]=np.stack([V[:,0],V[:,1]-.4*V[:,2]],1) if uv is None else uv
    def bib(s):
        """soft thick cloth. a: 0 = chin, 1 = ear. k: 0 = at the black edge, 1 = the free edge that lies on the jacket"""
        na,nk=161,44; EAR=s.ear; a=np.linspace(-1,1,na); m=np.abs(a); sg=np.where(a<0,-1.,1.); end=np.arcsin((EAR-CY)/B); ps=-np.pi/2+(end+np.pi/2)*sm(0,1,m)*.35+(end+np.pi/2)*m*.65
        T,_=band(ps,.05+.05*m,.0040); T[:,0]*=sg; T[np.abs(a)<1e-9,0]=0
        way=[[0,-.177,-.086],[.041,-.164,-.067],[.0755,-.137,-.026],[.0955,-.096,.019],[.1035,-.046,.0465],[.1055,EAR,BACK-.001]] if s.own else [[0,-.163,-.084],[.040,-.151,-.064],[.0700,-.126,-.022],[.0905,-.090,.020],[.1025,-.046,.0465],[.1055,EAR,BACK-.001]]; from scipy.interpolate import CubicSpline
        E=CubicSpline([0,.2,.4,.6,.8,1.],np.array(way),bc_type=((1,(.21,0,0)),'not-a-knot'))(m); E[:,0]*=sg; k=np.linspace(0,1,nk)[:,None,None]; P=T*(1-k)+E*k
        out=np.stack([P[...,0],0*P[...,0],(P[...,2]-.005)*.95],-1); out=norm3(out); out[...,1]-=.25*(1-m)**2; out=norm3(out); belly=.0085*np.sin(np.pi*k[...,0]**.8)*(1-.75*sm(.55,.95,m)); P=P+out*belly[...,None]
        # rows of soft folds that run around the neck
        h=P[...,1]-.16*(P[...,2]+.08)*sm(.05,.6,m)+.0030*np.sin(a*4.1+1.3)+.0020*np.sin(a*9.7+k[...,0]*2.); kk=k[...,0]; pitch=.0250; f=np.abs(np.sin(np.pi*h/pitch))**.95; side=sm(.50,.72,m)
        free=np.clip(np.minimum(kk/.10,(1-kk)/.12),0,1); size=(.0021*(1-.30*side) if s.own else .0024*(1-side)); up=size*(f-.35)*free*sm(1.,.94,m)
        up=up+(.0012 if s.own else .0026)*np.exp(-((kk-.95)/.040)**2)-(.0008 if s.own else .0016)*np.exp(-((kk-.885)/.012)**2)     # the rolled edge and its row of stitches
        if not s.own: # the smooth white piece at the side, with a line of stitches inside its edge
            y=P[...,1]; inside=np.minimum(np.minimum((EAR-y)/.0095,(kk-.10)/.10),(.80-kk)/.10); up=up-.0013*np.exp(-((inside-1)/.22)**2)*side+.0010*sm(1.05,1.6,inside)*side
        ou=P+out*(.0035+up)[...,None]; inn=P-out*.0035; rows=[inn[0]]+list(ou)+[(ou[-1]+inn[-1])/2+(E-T)*.02]+list(inn[::-1][:-1])
        V,F=grid(np.array(rows),False,True); lipf=[]
        for c in (0,na-1): # close the two straight ends at the ears
            r=len(rows); o_=[c+i*na for i in range(1,nk+1)]; i_=[c]+[c+i*na for i in range(r-1,nk+1,-1)]; i_=i_[:nk]
            for x in range(nk-1): q=(o_[x],o_[x+1],i_[x+1],i_[x]); q=q if c==0 else q[::-1]; lipf+=[(q[0],q[1],q[2]),(q[0],q[2],q[3])]
        F=np.concatenate([F,np.array(lipf)])
        if s.jacket is not None: # it lies on the jacket, it doesn't go through it
            jv=(s.jacket[0]-s.c)/s.k+s.c; t=BVHTree.FromPolygons(jv.tolist(),[tuple(map(int,q)) for q in s.jacket[1]]); push=np.zeros((nk,na)); L=ou-out*.007
            for i in range(nk):
                for j in range(na):
                    if L[i,j,1]>-.075: continue
                    p0=Vector(L[i,j]); d=Vector(out[i,j]); hit=t.ray_cast(p0+d*.05,-d,.05); 
                    if hit[3] is not None and hit[1].dot(d)>0: push[i,j]=.05-hit[3]+.0015
            from scipy.ndimage import maximum_filter,gaussian_filter; push=gaussian_filter(maximum_filter(push,(5,9)),(5,8)); s.pushed=push.max()
            push=np.minimum(push,.022 if s.own else .014); push=gaussian_filter(push,(3,6)); add=out*push[...,None]; full=[add[0]]+list(add)+[add[-1]]+list(add[::-1][:-1]); V=V+np.array(full).reshape(-1,3)
        s.inner=V.reshape(len(rows),na,3)[nk+2:][::-1]; s.top=T; return V,F
    def make(s,head):
        own=s.own; V,F,uv=dome(); s.put('wire',V,F,uv); turn=np.linspace(-np.pi/2,1.5*np.pi,129)
        k=np.linspace(0,1,12)[:,None]; P,_=band(turn[None,:],k,.0004); d=np.r_[0,np.cumsum(np.linalg.norm(np.diff(rim(turn),axis=0),axis=1))]; V,F=grid(P,False,True); s.put('shell' if own else 'band',V,F,np.stack([np.broadcast_to(d,P.shape[:2]),P[...,2]],-1).reshape(-1,2))
        edge=[]; c,n=band(turn,0*turn,-.0005); c[:,2]-=.0015; edge.append(tube(c,.0080,16,False)); c,_=band(turn,0*turn+1,.0004); edge.append(tube(c,.0040,12,False)); s.put('frame' if own else 'trim',*join(*edge))
        bib=s.bib(); I,_=band(turn[None,:],k,-.0065); J=s.inner-np.array([0,0,0]); lin=[grid(I,False,False)]; q=J[::3,::2]; q=q-norm3(np.stack([q[...,0],0*q[...,0],q[...,2]-.005],-1))*.0022; lin.append(grid(q,False,False)); 
        ring=[]
        for t,f in ((.10,.985),(.13,.90),(.22,.84),(.40,.81),(.62,.82),(.80,.88),(.88,.985)): P,_=band(turn,0*turn+t,-.0060); f=f if not own or f>.95 else f*.93; ring.append(np.stack([P[:,0]*f,MID+(P[:,1]-MID)*f,P[:,2]],1)) # the black cushion around the face
        lin.append(grid(np.array(ring),False,False)); s.put('lining',*join(*lin))
        if head is not None: s.put('dark',(head[0]-s.c)/s.k+s.c,head[1])
        s.put('bib',*bib); riv=[]
        for sg in (0,1):
            for y,z,r in ((s.ear+.023,-.026,.0026),(s.ear+.023,.026,.0026)): p=np.arcsin((y-CY)/B); p=np.pi-p if sg else p; zz=rim(p)[2]; c,n=band(np.array(p),np.array((z-zz)/(BACK-zz)),.0010); riv.append(rivet(c,n,r,.0016))
            for y,z in ((s.ear-.0100,-.044),(s.ear-.0100,.036)): p=np.arcsin((y-CY)/B); p=np.pi-p if sg else p; zz=rim(p)[2]; c,n=band(np.array(p),np.array((z-zz)/(BACK-zz)),.0090); riv.append(rivet(c,n,.0034,.0016))
        s.put('silver' if own else 'rivets',*join(*riv))
        if not own: # the white strap across, and the short soft tongue that lies on the head
            q=rad(np.linspace(100,260,41)); hy=.033; pa=np.stack([np.sin(q)*.0945,hy+.003*np.cos(2*q),-.002-np.cos(q)*.0995],1); s.put('strap',*ribbon(pa,np.stack([np.sin(q)/.089,0*q,-np.cos(q)/.100],1),.038,.0024))
            pa=spline([[0,.1590,.018],[0,.1520,.043],[0,.1360,.0665],[0,.1120,.0835],[0,.0850,.0950],[0,.0620,.1010],[0,.0440,.1030]],36); T_=norm3(np.gradient(pa,axis=0)); nn=np.stack([0*T_[:,0],T_[:,2],-T_[:,1]],1); nn*=np.sign((nn*(pa-[0,.05,0])).sum(1))[:,None]; w=np.interp(np.linspace(0,1,36),[0,.3,.6,.86,.94,.98,1],[.058,.066,.072,.070,.060,.044,.022]); s.put('tongue',*pad(pa,nn,w,.0085))
        else: s.back()
    def back(s):
        """a plate that follows the back of the head, held by straps: one from the top, two from each side"""
        el=lambda u,v:np.stack([.0955*np.sin(u)*np.cos(v)**.5,.040+.125*np.sin(v),-.002+.1040*np.cos(u)*np.cos(v)**.75],-1); nrm=lambda u,v:norm3(np.stack([np.sin(u)*np.cos(v),.75*np.sin(v),np.cos(u)*np.cos(v)],-1)); r=np.linspace(0,1,9)[:,None]; a=np.linspace(0,2*np.pi,64,endpoint=False)[None,:]; e=2/3.2; U=.56*r*np.sign(np.cos(a))*np.abs(np.cos(a))**e; W=.36*r*np.sign(np.sin(a))*np.abs(np.sin(a))**e
        P=el(U,W); N=nrm(U,W); top=P+N*(.0062+.0016*sm(1.,.86,r[...,None])*0)[...] if False else P+N*(.0062-.0022*sm(.88,1.,r))[...,None]; low=P+N*.0018; s.put('plate',*grid(np.concatenate([top,low[::-1]]),True,False)); L=[]
        def lead(p0,u1,v1,wide,n=20):
            """from the band to the plate, close to the head"""
            u0=np.arctan2(p0[0]/.0955,(p0[2]+.002)/.1040); v0=np.arcsin(np.clip((p0[1]-.040)/.125,-1,1)); t=np.linspace(0,1,n); u=u0+(u1-u0)*t; v=v0+(v1-v0)*t; q=el(u,v); w=(1-sm(0,.45,t))[:,None]; q=q+(np.asarray(p0)-q[0])*w; L.append(ribbon(q,nrm(u,v),wide,.0022))
        for sg in (-1,1): lead((sg*.099,.098,.042),sg*.45,.16,.018); lead((sg*.100,.004,.042),sg*.45,-.16,.018)
        lead((0,.163,.030),0.,.30,.022,26); s.put('straps',*join(*L))
def pad(P,nrm,wide,thick):
    """a soft cushion along a path"""
    T=norm3(np.gradient(P,axis=0)); S=norm3(np.cross(T,nrm)); u=np.linspace(-1,1,13); e=np.interp(np.linspace(0,1,len(P)),[0,.06,.94,1],[.5,1,1,.25]); up=np.array([P+S*(wide*q/2)[:,None]+nrm*(thick*e*(1-abs(q)**3.5)**.5)[:,None] for q in u]).transpose(1,0,2); lo=np.array([P+S*(wide*q/2)[:,None] for q in u[::-1]]).transpose(1,0,2); return grid(np.concatenate([up,lo],1),True,False)
