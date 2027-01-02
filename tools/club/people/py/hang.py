"""an empty jacket on a hanger: nobody is inside, so it falls flat and heavy from the two ends of the hanger. hang.py <out.npz>"""
from bcloth import *; from drape import around; from shapes import grid,spline,tube,ribbon,join
norm3=lambda a:a/np.maximum(np.linalg.norm(a,axis=-1,keepdims=True),1e-9)
WIDE,DROP,BOW=.200,float(os.environ.get('DROP',.072)),1.25     # half the hanger, and how much its ends are lower than its middle
def hanger(y,z):
    """plain wooden hanger with a steel hook. y: the top of its middle"""
    t=np.linspace(-1,1,61); m=np.abs(t); x=t*WIDE; top=y-DROP*m**BOW; thick=.0070+.0030*m; high=.0125+.0060*(1-m)**.5; back=.016*m**2; rows=[]
    a=np.linspace(0,2*np.pi,20,endpoint=False); e=lambda q,k:np.sign(q)*np.abs(q)**k
    for i in range(61):
        k=1. if 0<i<60 else .55; rows.append(np.stack([np.full(20,x[i]),top[i]-high[i]+high[i]*k*e(np.sin(a),.75),z+back[i]+thick[i]*k*e(np.cos(a),.75)],1))
    V,F=grid(np.array(rows),True,False); n=len(V); V=np.concatenate([V,[rows[0].mean(0),rows[-1].mean(0)]]); cap=[(n,(j+1)%20,j) for j in range(20)]+[(n+1,60*20+j,60*20+(j+1)%20) for j in range(20)]; return V,np.concatenate([F,np.array(cap)])[:,::-1]
def hook(y,z):
    """the steel wire that hangs on the locker's hook. gives its middle line: up, a round bend to the left and back"""
    r=.019; a=np.linspace(-.5*np.pi,np.pi*1.02,40); up=np.array([[0,y-.006,z],[0,y+.012,z],[0,y+.030,z]]); c=np.array([0,y+.030+r,z]); bow=np.stack([np.cos(a)*r,np.sin(a)*r,0*a],1)+c; return spline(np.concatenate([up,bow[2:]]),90)
def quiet(s,part=1.):
    """the start: arms straight down, and already rather flat"""
    R=s.R; P={k:v.copy() for k,v in R.items()}; from scipy.spatial.transform import Rotation as Ro
    for q,sg in (('_r',1),('_l',-1)):
        o=R['upperarm'+q][:3,3]; d=norm(R['hand'+q][:3,3]-o); to=norm(np.array([.075,-1,-.07]) if q=='_r' else np.array([-.045,-1,.03])); ax=np.cross(d,to); M=np.eye(4); M[:3,:3]=Ro.from_rotvec(norm(ax)*np.arcsin(np.linalg.norm(ax))*part).as_matrix(); M[:3,3]=o-M[:3,:3]@o
        for b in ('upperarm','lowerarm','hand'): P[b+q]=M@R[b+q]
    return P
def drop(V,F,G,H,stiffer,steps=80,still=None,every=0,**k):
    """V: how the cloth was cut. G: where it starts. H: the hanger. stiffer: 0..1 for each point, 1 = collar and other double cloth"""
    look_clear(); s=bpy.context.scene; s.frame_start=1; s.frame_end=steps; s.gravity=(0,0,-9.8); s.render.fps=30
    def put(n,v,f): m=bpy.data.meshes.new(n); m.from_pydata([tuple(map(float,q)) for q in Bl(v)],[],[tuple(int(i) for i in q) for q in f]); m.update(); o=bpy.data.objects.new(n,m); s.collection.objects.link(o); return o
    hv,hf=H; c=hv.mean(0); q=put('hanger',hv,hf); nn=normals(hv,hf); print('hanger normals look out:',round(float(((hv-np.c_[hv[:,0],hv[:,1]*0+np.interp(hv[:,0],np.linspace(-WIDE,WIDE,61),[hv[abs(hv[:,0]-x)<.005][:,1].mean() for x in np.linspace(-WIDE,WIDE,61)]),hv[:,2]*0+c[2]])*nn).sum(1).mean()*1000),2))
    q.modifiers.new('hit','COLLISION'); q.collision.thickness_outer=.002; q.collision.thickness_inner=.006; q.collision.cloth_friction=k.get('friction',20); q.collision.damping=.5; q.collision.use_culling=True
    o=put('g',G,F); o.shape_key_add(name='Basis'); r=o.shape_key_add(name='rest'); r.data.foreach_set('co',Bl(V).astype(np.float32).ravel()); r.value=0.
    g=o.vertex_groups.new(name='stiff'); [g.add([i],float(x),'REPLACE') for i,x in enumerate(stiffer) if x>0]
    c=o.modifiers.new('cloth','CLOTH'); a=c.settings; a.rest_shape_key=r; a.quality=k.get('quality',10); a.mass=k.get('mass',.4); a.air_damping=k.get('air',1.5); a.bending_model='ANGULAR'; a.tension_stiffness=a.compression_stiffness=k.get('stiff',80.); a.shear_stiffness=k.get('shear',30.); a.bending_stiffness=k.get('bend',10.); a.vertex_group_bending='stiff'; a.bending_stiffness_max=k.get('hard',200.); a.tension_damping=a.compression_damping=a.shear_damping=15.; a.bending_damping=3.
    b=c.collision_settings; b.use_collision=True; b.distance_min=.003; b.collision_quality=k.get('hits',5); b.use_self_collision=k.get('own',.003)>0; b.self_distance_min=max(.001,k.get('own',.003)); b.self_friction=3
    c.point_cache.frame_start=1; c.point_cache.frame_end=steps; t0=time.time(); last=None
    def now(): e=o.evaluated_get(bpy.context.evaluated_depsgraph_get()); m=e.to_mesh(); v=np.empty(len(m.vertices)*3,np.float32); m.vertices.foreach_get('co',v); e.to_mesh_clear(); v=v.reshape(-1,3); return np.stack([v[:,0],v[:,2],-v[:,1]],1).astype(float)
    for f in range(1,steps+1):
        s.frame_set(f)
        if f%50==0: v=now(); print(f,'seconds',round(time.time()-t0,1),'mm in the last 20',None if last is None else round(np.linalg.norm(v-last,axis=1).mean()*1000,1),flush=True); last=v
    return now()
def slit(V,F,X,low=1.335):
    """the zip is open from the collar down to y = low: cuts the cloth along the line of the zip. Gives new points, triangles and, for each point, the old one it comes from"""
    import heapq; x,_,z=V.T; y=X[3][:,0]; arm=X[0][:,[ix(b+q) for b in ('upperarm','lowerarm') for q in ('_r','_l')]].sum(1); ph=np.arctan2(x/.135,-(z+.02)/.10); line=lambda y:-(.07+.95*np.clip((1.475-y)/(1.475-.90),0,1.2)**.9); d=np.where((arm<.5)&(np.abs(ph)<1.9)&(z<.02),(ph-line(y))*.112,9.)
    n=len(V); A=around(F,n); E=np.concatenate([F[:,[0,1]],F[:,[1,2]],F[:,[2,0]]]); E=np.concatenate([E,E[:,::-1]]); near=[[] for _ in range(n)]; [near[a].append(b) for a,b in E]
    rim=border(F,n); start=np.nonzero(rim&(y>1.45)&(np.abs(d)<.05))[0]; start=start[np.argmin(np.abs(d[start]))]; best={start:0.}; came={}; q=[(0.,start)]; end=None
    while q:
        c,a=heapq.heappop(q)
        if c>best[a]: continue
        if y[a]<low: end=a; break
        for b in near[a]:
            if rim[b] or abs(d[b])>.05: continue
            w=c+np.linalg.norm(V[a]-V[b])*(.05+(d[a]**2+d[b]**2)*4e4*.02)
            if w<best.get(b,1e9): best[b]=w; came[b]=a; heapq.heappush(q,(w,b))
    way=[end]
    while way[-1]!=start: way.append(came[way[-1]])
    way=np.array(way); g=np.stack([np.cos(ph)*.135,0*ph,np.sin(ph)*.10],1); g=norm3(g); V=V.copy(); move_=np.zeros_like(V); move_[way]=-g[way]*d[way][:,None]; fix=np.zeros(n,bool); fix[way]=True
    for _ in range(12): m=A@move_; move_=np.where(fix[:,None],move_,np.where(np.abs(d)[:,None]<.06,m*.9,0))
    V+=move_; on=set(way[1:].tolist()); new={a:n+k for k,a in enumerate(way[1:])}; of=np.concatenate([np.arange(n),way[1:]]); d2=d.copy(); d2[way]=0; F=F.copy()
    for k,f in enumerate(F):
        if any(int(a) in on for a in f):
            rest_=[a for a in f if int(a) not in on and a!=end]; side=np.mean([d2[a] for a in rest_]) if rest_ else ((np.arctan2(V[f][:,0].mean()/.135,-(V[f][:,2].mean()+.02)/.10)-line(y[f].mean())))
            if side>0: F[k]=[new.get(int(a),a) for a in f]
    return V[of],F,of,way
def settle(V,F,G,H,stiffer,parts=(24,16,16,16,14),**k):
    """stops the swinging again and again, so that the cloth comes to rest soon"""
    for i,n in enumerate(parts): a=G; G=drop(V,F,G,H,stiffer,steps=n,**k); print('part',i,'moved mm',round(np.linalg.norm(G-a,axis=1).mean()*1000,1),flush=True)
    return G
if __name__=='__main__':
    e=lambda n,d: float(os.environ.get(n,d)); p=Person(**FENCER); calm=lambda V,r,a,fix: smooth(V[:n0],F0,r,a,fix=fix[:n0])[of]; s=Suit(p); V,F0,X=s.jacket; V,F,of,way=slit(V,F0,X); n0=of.max()+1; X=[a[of] for a in X]; W=X[0]; R=s.R; print('slit',len(way),'points'); P=quiet(s); G=move(V,W,R,P); z0=np.median(G[:,2]); top=p.J['upperarm_r'][1]
    near=np.maximum(*[sm(.15,.07,np.linalg.norm(G-R['upperarm'+q][:3,3]-np.array([0,-.05,0]),axis=1)) for q in ('_r','_l')]); G=calm(G,14,.6,1-near); G[:,2]=z0+(G[:,2]-z0)*.58
    for q in ('_r','_l'): # the sleeves are nearly flat from the start
        w=W[:,[ix(b+q) for b in ('upperarm','lowerarm','hand')]].sum(1)*sm(.06,.22,1.45-G[:,1]); o=P['upperarm'+q][:3,3]; m=o+np.maximum((G-o)@norm(P['hand'+q][:3,3]-o),0)[:,None]*norm(P['hand'+q][:3,3]-o); G[:,2]+=w*(m[:,2]-G[:,2])*.55
    chest=sm(.21,.15,np.abs(V[:,0]))*sm(1.08,1.18,V[:,1])*sm(1.49,1.43,V[:,1])*sm(.6,.25,W[:,[ix('upperarm_r'),ix('upperarm_l')]].sum(1)); H_=quiet(s,e('CUT',.85)); C=calm(move(V,W,R,H_),10,.5,1-near); C=calm(C,200,.6,1-chest); G=calm(G,120,.6,1-chest) # cloth is cut flat: no chest in it
    print('joint',p.J['upperarm_r'],'neck',p.J['neck_01'],'box',G.min(0).round(3),G.max(0).round(3),'z0',round(z0,3))
    # the hanger starts inside, a little lower than the shoulders, and the cloth falls down on it
    xs=np.linspace(.085,WIDE-.008,18); tops=[];mid=[]
    for x in xs:
        o=(np.abs(np.abs(G[:,0])-x)<.011)&(G[:,1]>1.25); t=G[o][:,1].max(); tops.append(t); mid.append(np.median(G[o&(G[:,1]>t-.012)][:,2]))
    hy=min(t+DROP*(x/WIDE)**BOW for x,t in zip(xs,tops))-.013; zc=np.mean(mid[-8:])-.006; H=hanger(hy,zc); print('tops',np.round(tops,3),'mid',np.round(mid,3),'hanger top',round(hy,3),'z',round(zc,3))
    y=X[3][:,0]; collar=sm(1.475,1.50,y)*(X[0][:,[ix('lowerarm_r'),ix('lowerarm_l'),ix('upperarm_r'),ix('upperarm_l')]].sum(1)<.3)
    from scipy.spatial import cKDTree; tape=cKDTree(V[way]).query(V)[0]; collar=np.maximum(collar,np.maximum(e('TAPE',.15)*sm(.022,.006,tape),e('HEM',.15)*border(F,len(V)))) # the zip has a stiff tape on both sides, a hem is double cloth
    for A_ in (C,G): # both edges of the open zip are one clean line
        for _ in range(8): q=A_[way]; q=np.concatenate([q[:1],(q[:-2]+2*q[1:-1]+q[2:])/4,q[-1:]]); k2=np.nonzero(of>=0)[0]; A_[way]=q; A_[n0:]=q[1:]
    j=np.load(os.environ['FROM'])['j'] if os.environ.get('FROM') else settle(C,F,G,H,collar,stiff=e('STIFF',60),shear=e('SHEAR',15),bend=e('BEND',5),hard=e('HARD',250),air=e('AIR',1.5),mass=e('MASS',.4),friction=e('FRICTION',80)); np.savez(sys.argv[1]+('.rough.npz' if e('FINE',0) else ''),j=j,F=F,HV=H[0],HF=H[1],V=V,at=np.array([hy,zc]),y=y,of=of,way=way,C=C)
    for _ in range(7): # small dents beside the zip come from the cutting, not from the cloth
        q=smooth(j,F,1,.6); w=(sm(.055,.035,tape)*sm(.003,.012,tape)*(1-border(F,len(V))))[:,None]; j=j+(q-j)*w
    print('box',j.min(0).round(3),j.max(0).round(3))
    if e('FINE',0): # four times as many points, a limp cloth: the small folds
        S,F2=loop(F,len(V)); j2=settle(S@C,F2,S@j,H,S@collar,parts=(7,),stiff=e('STIFF2',140),shear=e('SHEAR2',60),bend=e('BEND2',6),hard=160,air=3.,mass=.35,friction=80,quality=8,own=e('OWN2',0)); np.savez(sys.argv[1],j=j2,F=F2,HV=H[0],HF=H[1],V=S@V,at=np.array([hy,zc]),of=of,way=way)
