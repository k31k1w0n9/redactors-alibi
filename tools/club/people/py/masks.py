"""fencing masks. Frame of the head: x = right, y = up, -z = where the face looks. Origin = the head joint. Metres.
What I saw on photos of real masks is in look/club-masks.md: one egg of wire that bulges forward, a thick black edge
around it in one upright plane, a band of the same wire that goes back to the ears, and a soft thick bib below."""
from shapes import *
from mathutils.bvhtree import BVHTree; from mathutils import Vector
A,B,K,CY=.1035,.142,.13,.030       # half width, half height, how much wider the egg is above, the middle of the egg
DEEP=.098; MID=.046; BACK=.052   # how far the front bulges, its middle, where the band ends behind
flat=lambda y:np.interp(y,[-.112,.172],[-.078,-.060])   # the plane of the black edge: it leans a little
def window(turn):
    """how large the hole in the cushion is, 1 = as large as the mask"""
    return .60-.17*np.clip(np.sin(turn),0,1)**1.5+.05*np.clip(-np.sin(turn),0,1)**2
def rim(psi,big=0.):
    """the egg from the front. psi: 0 = right ear, 90 = crown, -90 = chin"""
    y=CY+(B+big)*np.sin(psi); tip=np.clip((-np.sin(psi)-.72)/.28,0,1); return np.stack([(A+big)*np.cos(psi)*(1+K*np.sin(psi))*(1-.40*tip**2),y,flat(y)],-1)
_a=np.linspace(-np.pi,np.pi,721); _q=rim(_a); _phi=np.arctan2(_q[:,1]-MID,_q[:,0]); _o=np.argsort(_phi); _rho=np.hypot(_q[:,0],_q[:,1]-MID)
def front(x,y,out=0.):
    """the depth of the wire front at a place"""
    r=np.hypot(x,y-MID)/np.interp(np.arctan2(y-MID,x),_phi[_o],_rho[_o],period=2*np.pi); r=np.clip(r,0,1)
    return flat(y)-(DEEP+out)*(1-r**2.25)**.56-.0095*np.exp(1-np.sqrt((x/.017)**2+1))*(1-r**2)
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
        s.kind=kind; s.own=kind=='own'; s.ear=.034 if s.own else .027; s.k=np.array(scale); s.c=np.array([0,.030,0]); s.jacket=jacket; s.uv={}; s.seams={}; s.parts=[]; s.make(head)
    def put(s,name,V,F,uv=None): s.parts.append((name,((V-s.c)*s.k+s.c,F))); s.uv[name]=np.stack([V[:,0],V[:,1]-.4*V[:,2]],1) if uv is None else uv
    def bib(s):
        """one flat, thick white cloth, wider than the mask, with a soft point in front. a: 0 = chin, 1 = ear. k: 0 = at the net, 1 = the free edge that lies on the jacket"""
        na,nk=201,56; EAR=s.ear; a=np.linspace(-1,1,na); m=np.abs(a); sg=np.where(a<0,-1.,1.); end=np.arcsin((EAR-CY)/B); ps=-np.pi/2+(end+np.pi/2)*sm(0,1,m)*.35+(end+np.pi/2)*m*.65
        T,_=band(ps,.10+.04*m,.0012); T[:,0]*=sg; T[np.abs(a)<1e-9,0]=0
        way=[[0,-.206,-.118],[.049,-.193,-.098],[.0905,-.160,-.051],[.1105,-.112,.004],[.1105,-.048,.043],[.1062,EAR,BACK-.001]] if s.own else [[0,-.197,-.116],[.047,-.184,-.096],[.0820,-.143,-.040],[.0930,-.102,.018],[.1020,-.045,.046],[.1052,EAR,BACK-.001]]; from scipy.interpolate import CubicSpline
        E=CubicSpline([0,.2,.4,.6,.8,1.],np.array(way),bc_type=((1,(.20,.030,0)),'not-a-knot'))(m); E[:,0]*=sg; k=np.linspace(0,1,nk)[:,None,None]; P=T*(1-k)+E*k
        side_=np.stack([P[...,0],0*P[...,0]-.02,(P[...,2]-.005)],-1); out=np.cross(np.gradient(P,axis=0),np.gradient(P,axis=1)); out=norm3(out); out*=np.sign((out*side_).sum(-1,keepdims=True)); c=np.array([np.convolve(np.pad(out[...,i].mean(0),9,mode='edge'),np.ones(19)/19,'valid') for i in range(3)]).T; out=norm3(.5*out+.5*norm3(c)[None]); kk=k[...,0]; belly=.0060*np.sin(np.pi*kk**.8)*(1-.6*sm(.55,.95,m)); P=P+out*belly[...,None]
        # few sewn lines: one down the middle, two that run around, one at each side, and the hem. Between them the cloth is a little thicker
        long=np.linalg.norm(E-T,axis=1)[None,:]*np.ones((nk,1)); run=np.r_[0,np.cumsum(np.linalg.norm(np.diff(P[nk//2],axis=0),axis=1))]; run=run-run[na//2]; S=np.full((nk,na,8),.06); S[...,0]=run[None,:]; S[...,1]=(kk-(.36 if s.own else .40))*long; S[...,2]=(kk-(.68 if s.own else .72))*long; S[...,4]=(kk-1)*long+.0075; d=np.abs(S[...,:5]).min(-1); up=.0008*(1-np.exp(-(d/.0085)**2))-.0003*np.exp(-(d/.0020)**2); s.sewn=S
        ou=P+out*(.0024+up)[...,None]; inn=P-out*.0024; rows=[inn[0]]+list(ou)+[(ou[-1]+inn[-1])/2+(E-T)*.012]+list(inn[::-1][:-1])
        V,F=grid(np.array(rows),False,True); lipf=[]
        for c in (0,na-1): # close the two straight ends at the ears
            r=len(rows); o_=[c+i*na for i in range(1,nk+1)]; i_=[c]+[c+i*na for i in range(r-1,nk+1,-1)]; i_=i_[:nk]
            for x in range(nk-1): q=(o_[x],o_[x+1],i_[x+1],i_[x]); q=q if c==0 else q[::-1]; lipf+=[(q[0],q[1],q[2]),(q[0],q[2],q[3])]
        F=np.concatenate([F,np.array(lipf)]); full=np.full((len(rows),na,8),.06); full[1:nk+1]=S; s.seams['bib']=full.reshape(-1,8)
        if s.jacket is not None: # it lies on the jacket, it doesn't go through it
            jv=(s.jacket[0]-s.c)/s.k+s.c; t=BVHTree.FromPolygons(jv.tolist(),[tuple(map(int,q)) for q in s.jacket[1]]); push=np.zeros((nk,na)); L=ou-out*.0048
            for i in range(nk):
                for j in range(na):
                    if L[i,j,1]>-.075: continue
                    p0=Vector(L[i,j]); d=Vector(out[i,j]); hit=t.ray_cast(p0+d*.05,-d,.05); 
                    if hit[3] is not None and hit[1].dot(d)>0: push[i,j]=.05-hit[3]+.0015
            from scipy.ndimage import maximum_filter,gaussian_filter; push=gaussian_filter(maximum_filter(push,(5,9)),(5,8)); s.pushed=push.max()
            push=np.minimum(push,.040-.036*sm(.22,.50,m)[None]); push=gaussian_filter(push,(4,8)); add=out*push[...,None]; full=[add[0]]+list(add)+[add[-1]]+list(add[::-1][:-1]); V=V+np.array(full).reshape(-1,3)
        s.inner=V.reshape(len(rows),na,3)[nk+2:][::-1]; s.top=T; return V,F
    def make(s,head):
        own=s.own; V,F,uv=dome(); s.put('wire',V,F,uv); turn=np.linspace(-np.pi/2,1.5*np.pi,129)
        k=np.linspace(0,1,12)[:,None]; low_=.30+.70*sm(s.ear-.030,s.ear-.008,rim(turn)[:,1])[None,:]; P,_=band(turn[None,:],k*low_,.0004); high=np.linspace(np.arcsin((s.ear-.012-CY)/B),np.pi-np.arcsin((s.ear-.012-CY)/B),81); d=np.r_[0,np.cumsum(np.linalg.norm(np.diff(rim(turn),axis=0),axis=1))]; V,F=grid(P,False,True); s.put('shell' if own else 'band',V,F,np.stack([np.broadcast_to(d,P.shape[:2]),P[...,2]],-1).reshape(-1,2))
        edge=[]; c,n=band(turn,0*turn,-.0004); c[:,2]-=.0008; edge.append(tube(c,.0027,12,False)); c,_=band(high,0*high+1,.0004); edge.append(tube(c,.0034,12,False)) # the black edge behind ends at the ears, the bib goes on from there
        kk=np.linspace(0,1,9)[:,None]; wide=.030/np.maximum(behind(turn)-rim(turn)[:,2],.031)[None,:]; P,n=band(turn[None,:],kk*wide*(.45+.55*sm(s.ear-.030,s.ear-.008,rim(turn)[:,1])[None,:]),.0006+.0017*np.clip(np.minimum(kk,1-kk)/.12,0,1)**.5+0*turn[None,:]); edge.append(grid(P,False,True)); s.put('frame' if own else 'trim',*join(*edge)) # a flat band of cloth lies behind the net
        bib=s.bib(); I,_=band(high[None,:],k,-.0065); J=s.inner; n_=J.shape[1]; J=J[:int(len(J)*.26):2,int(n_*.13):int(n_*.87)+1:2]; J=J-norm3(np.stack([J[...,0],0*J[...,0],J[...,2]-.005],-1))*.0022; lin=[grid(I,False,False),grid(J,False,False)]+[grid(band(np.linspace(*((np.arcsin((s.ear-.075-CY)/B),high[0]+.03) if g_ else (np.pi-high[0]-.03,np.pi-np.arcsin((s.ear-.075-CY)/B))),21)[None,:],k*.62,-.0065)[0],False,False) for g_ in (0,1)] # black cloth behind the lower part of the net, where nobody sees it from behind
        deg=np.degrees(turn); f_in=window(turn); ring=[]; R0=rim(turn); up_=np.clip(np.sin(turn),0,1)
        for t in np.linspace(0,1,11): # a thick black cushion frames the face: broad above the eyes, a point below. In the middle there is a window
            f=.985+(f_in-.985)*t; x=R0[:,0]*f; y=MID+(R0[:,1]-MID)*f; z=R0[:,2]+.004-(.030+.012*up_)*t**.8-.004*np.sin(np.pi*t); z=np.maximum(z,front(x,y)+.013); ring.append(np.stack([x,y,z],1))
        lin.append(grid(np.array(ring),False,False)); s.put('lining',*join(*lin)); s.shade=np.ones(sum(len(v) for v,_ in lin)); t_=np.repeat(np.linspace(0,1,11),len(turn)); s.shade[-len(t_):]=.60*(1-sm(0.,.88,t_)) # the cushion gets lost in the dark towards the face: no second egg inside the egg
        if head is not None: s.put('dark',(head[0]-s.c)/s.k+s.c,head[1])
        s.put('bib',*bib); riv=[]
        for sg in (0,1):
            for y,z,r in ((s.ear+.023,-.026,.0026),(s.ear+.023,.026,.0026)): p=np.arcsin((y-CY)/B); p=np.pi-p if sg else p; zz=rim(p)[2]; c,n=band(np.array(p),np.array((z-zz)/(BACK-zz)),.0010); riv.append(rivet(c,n,r,.0016))
            for y,z in ((s.ear-.0100,-.044),(s.ear-.0100,.036)): p=np.arcsin((y-CY)/B); p=np.pi-p if sg else p; zz=rim(p)[2]; c,n=band(np.array(p),np.array((z-zz)/(BACK-zz)),.0090); riv.append(rivet(c,n,.0034,.0016))
        s.put('silver' if own else 'rivets',*join(*riv))
        if not own: # the white strap across, and the short soft tongue that lies on the head
            q=rad(np.linspace(100,260,41)); hy=.033; pa=np.stack([np.sin(q)*.0960,hy+.003*np.cos(2*q),-.002-np.cos(q)*(.0995+.0082*np.exp(-((q-np.pi)/.52)**4))],1); s.put('strap',*ribbon(pa,np.stack([np.sin(q)/.089,0*q,-np.cos(q)/.100],1),.038,.0024))
            pa=spline([[0,.1590,.018],[0,.1520,.043],[0,.1360,.0665],[0,.1120,.0835],[0,.0850,.0950],[0,.0560,.0985],[0,.0320,.0975]],36); T_=norm3(np.gradient(pa,axis=0)); nn=np.stack([0*T_[:,0],T_[:,2],-T_[:,1]],1); nn*=np.sign((nn*(pa-[0,.05,0])).sum(1))[:,None]; w=np.interp(np.linspace(0,1,36),[0,.3,.6,.86,.94,.98,1],[.050,.052,.052,.050,.046,.036,.018]); s.put('tongue',*pad(pa,nn,w,.0052))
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
