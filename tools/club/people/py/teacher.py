"""Mr. Varga: the body, the face and the hair"""
from gear import *
def mask(name): d=np.linalg.norm(tgt(name),axis=1); return d/max(np.percentile(d[d>1e-6],96),1e-9)
VARGA=dict(high=1.735,fem=0.,old=.90,thin=.46,muscle='averagemuscle',extra=[('nose/nose-scale-vert-incr',.35),('nose/nose-hump-incr',.45),('nose/nose-scale-horiz-incr',.25),('head/head-rectangular',.35),('head/head-fat-decr',.25),('chin/chin-width-incr',.25),('mouth/mouth-lowerlip-volume-decr',.3),('mouth/mouth-upperlip-volume-decr',.3),('neck/neck-double-incr',.12),('torso/torso-muscle-pectoral-decr',.4)]+both('eyes/*-eye-bag-incr',.40)+both('ears/*-ear-scale-incr',.25)+both('cheek/*-cheek-volume-decr',.35)+both('cheek/*-cheek-bones-incr',.25)+both('arms/*-upperarm-scale-vert-incr',.25)+both('arms/*-lowerarm-scale-vert-incr',.25))
class Head:
    """everything in the frame of the head: x = right, y = up, -z = the face"""
    def __init__(s,p):
        s.p=p; h=p.J['head']; f=[f for f in p.faces('body') if all(p.V[i,1]>h[1]-.17 and abs(p.V[i,0])<.12 for i in f)]
        lips=np.clip(mask('mouth/mouth-lowerlip-volume-incr')+mask('mouth/mouth-upperlip-volume-incr'),0,1); nose=np.clip(mask('nose/nose-point-width-incr'),0,1); bag=np.clip(mask('eyes/l-eye-bag-incr')+mask('eyes/r-eye-bag-incr'),0,1); cheek=np.clip(mask('cheek/l-cheek-volume-incr')+mask('cheek/r-cheek-volume-incr'),0,1); brow=np.clip(mask('eyebrows/eyebrows-trans-up'),0,1); ear=np.clip(mask('ears/l-ear-scale-incr')+mask('ears/r-ear-scale-incr'),0,1)
        A=np.concatenate([p.W,np.stack([lips,nose,bag,cheek,brow,ear],1)],1); k=A.sum(1,keepdims=True); V,F,W=subdiv(p.V,f,np.concatenate([p.W],1),2); 
        # masks go through the same smooth subdivision, one at a time
        M=[]; 
        for m in (lips,nose,bag,cheek,brow,ear): q=subdiv(p.V,f,np.stack([m+1e-3,1.001-np.clip(m,0,1)],1),2)[2]; M.append(q[:,0])
        s.V=V-h; s.F=F; s.W=W; s.lips,s.nose,s.bag,s.cheek,s.brow,s.ear=[np.clip(m,0,1) for m in M]; s.N=normals(s.V,F); g=groups(); s.eyes=[p.V[g[f'helper-{q}-eye']]-h for q in 'rl']
        s.eye=[(e.mean(0),np.linalg.norm(e-e.mean(0),axis=1).max()) for e in s.eyes]
    def paint(s):
        V,N=s.V,s.N; n=len(V); c=np.tile(np.array([.50,.285,.195]),(n,1)); mix=lambda c,to,k:c*(1-k[:,None])+np.asarray(to)*k[:,None]
        r=np.random.default_rng(1); from scipy.spatial import cKDTree; P=r.uniform(V.min(0),V.max(0),(260,3)); T=cKDTree(P); d,i=T.query(V); spot=r.uniform(-1,1,260)[i]*np.exp(-(d/.012)**2)
        c=mix(c,(.66,.36,.30),.55*s.cheek*sm(-.02,.03,V[:,1])); c=mix(c,(.68,.34,.28),.55*s.nose); c=mix(c,(.68,.36,.31),.45*s.ear); c=mix(c,(.55,.28,.25),.75*sm(.35,.9,s.lips)); c=mix(c,(.50,.33,.30),.55*s.bag)
        c=mix(c,(.60,.47,.40),.35*sm(-.035,-.075,V[:,1])*(V[:,2]<0)); c*=(1+.05*spot)[:,None]
        for e,k in s.eye: d=np.linalg.norm(V-e,axis=1); c=mix(c,(.45,.28,.24),.55*sm(k*1.65,k*1.10,d))
        return np.clip(c,0,1)
    def eyeballs(s):
        out=[]
        for (e,k) in s.eye:
            a=np.linspace(0,np.pi,24); b=np.linspace(0,2*np.pi,28,endpoint=False); A,B=np.meshgrid(a,b,indexing='ij'); d=np.stack([np.sin(A)*np.cos(B),np.sin(A)*np.sin(B),-np.cos(A)],-1); V,F=grid(d,True); t=np.arccos(np.clip(-V[:,2],-1,1)); c=np.where((t<.17)[:,None],(.012,.012,.014),np.where((t<.42)[:,None],np.array([.20,.24,.27])*(1-.4*sm(.30,.42,t))[:,None],(.66,.62,.58))); out.append((e+[0,0,.0006],V*k*.985,F,c))
        return out
    def strands(s,seed=7):
        """white hair, thick, combed from the left side over to the right and back"""
        from scipy.spatial import cKDTree; V,N=s.V,s.N; top=V[:,1].max(); T=cKDTree(V); r=np.random.default_rng(seed); x,y,z=V.T; front=-.066+.018*sm(.035,.065,np.abs(x))      # the edge of the hair on the forehead
        line=np.minimum(z-front+.0*x,1); low=np.where(z>.005,y+.020-.02*sm(.0,.05,z),y-.058-1.1*np.clip(.004-z,0,1)*0); ok=(line>0)&(low>0)&(s.ear<.25)&(y>-.03)&((y>.085)|(z>-.045)); s.hairy=ok
        c=np.nonzero(ok)[0]; w=np.ones(len(c)); L=[]; shade=[]
        part=lambda a:sm(-.030,-.050,a)      # the parting is on his left
        for i in r.choice(c,3000):
            p=V[i]+N[i]*.002; up=max(0,(p[1]-.07)/(top-.07)); side=p[0]; pa=[p.copy()]; long=r.uniform(.055,.095)*(.45+.65*up); n=8; lift=r.uniform(.003,.0135)*(.55+.75*up)+.0015
            for k in range(1,n+1):
                left=part(p[0]); comb=np.array([1.0,.10,.55])*(1-left)+np.array([-.75,-.35,.65])*left; down=np.array([.12*np.sign(side),-1.,.42]); g=np.clip((p[1]-.085)/.045,0,1); way=comb*g+down*(1-g)+r.normal(0,.10,3); d,j=T.query(p); nn=N[j]; way=norm(way-nn*np.dot(way,nn)); p=p+way*long/n; d,j=T.query(p); u=k/n; p=V[j]+N[j]*(lift*np.sin(np.pi*min(1,u*.72+.10))+.001)
                if p[1]<-.034: p[1]=-.034
                pa.append(p.copy())
            pa=np.array(pa); nn=np.array([N[T.query(a)[1]] for a in pa]); L.append(ribbon(pa,nn,np.interp(np.linspace(0,1,n+1),[0,.15,.7,1],[.0022,.0042,.0036,.0006],),.0008,True)); shade.append(r.uniform(.70,1.06))
        V2,F2=join(*L); col=np.repeat(shade,(n+1)*3)[:,None]*np.array([[.66,.68,.71]]); u=np.unique(s.F[np.all(ok[s.F],1)]); new=-np.ones(len(V),int); new[u]=np.arange(len(u)); base=(V[u]+N[u]*.0035,new[s.F[np.all(ok[s.F],1)]]); return (V2,F2,col),base
    def brows(s,seed=5):
        V,N=s.V,s.N; r=np.random.default_rng(seed); L=[]
        for e,k in s.eye:
            sg=np.sign(e[0])
            for _ in range(150):
                u=r.uniform(-1,1); x=e[0]+sg*(.004+.019*u); y=e[1]+.0195-.0040*u*u+.0015*(1-u)+r.normal(0,.0014); m=(np.abs(V[:,0]-x)<.006)&(np.abs(V[:,1]-y)<.006)&(V[:,2]<e[2]); 
                if not m.any(): continue
                j=np.nonzero(m)[0][np.argmin((V[m,0]-x)**2+(V[m,1]-y)**2)]; p=V[j]+N[j]*.0008; d=np.array([sg*(.75+.2*u),.45-.5*u,.12])+r.normal(0,.15,3); d=norm(d-N[j]*np.dot(d,N[j])*.8); pa=np.stack([p+d*t*.0095+N[j]*.0018*np.sin(t*2.4) for t in np.linspace(0,1,4)]); L.append(ribbon(pa,np.tile(N[j],(4,1)),[.0011,.0013,.0010,.0002],.0004,True))
        return join(*L)
    def glasses(s):
        out=[]; E=[e for e,k in s.eye]; zf=min(V for V in [e[2] for e in E])-.0225; c=[]
        for e in E:
            t=np.linspace(0,2*np.pi,37); q=np.stack([e[0]+np.sign(e[0])*.002+np.cos(t)*.0225,e[1]-.003+np.sin(t)*.0205,np.full(37,zf)+np.abs(e[0]+np.cos(t)*.0225)*.14-.004],1); out.append(tube(q,.0019,8,False)); c.append(q)
            sg=np.sign(e[0]); a=q[np.argmax(q[:,0]*sg)]; out.append(tube(spline([a,[sg*.066,e[1]+.002,zf+.035],[sg*.077,e[1]+.002,-.010],[sg*.079,e[1]-.004,.012],[sg*.078,e[1]-.020,.022]],20),.0018,8))
        b=sorted([c[0][np.argmin(np.abs(c[0][:,0]))].tolist(),c[1][np.argmin(np.abs(c[1][:,0]))].tolist()]); out.append(tube(spline([b[0],[0,b[0][1]+.004,b[0][2]-.003],b[1]],10),.0019,8)); return join(*out)
if __name__=='__main__':
    import look; look.clear(); look.light(); p=Person(**VARGA); H=Head(p); Z=lambda V:np.stack([V[:,0],-V[:,2],V[:,1]],1); print('joints',{k:p.J[k].round(3).tolist() for k in ('pelvis','neck_01','head','upperarm_r','hand_r','calf_r','foot_r')})
    m=bpy.data.materials.new('skin'); m.use_nodes=True; b=next(n for n in m.node_tree.nodes if n.type=='BSDF_PRINCIPLED'); a=m.node_tree.nodes.new('ShaderNodeVertexColor'); a.layer_name='c'; m.node_tree.links.new(a.outputs[0],b.inputs['Base Color']); b.inputs['Roughness'].default_value=.55
    def cm(n,V,F,c): o=look.mesh(n,Z(V),F,mat=m); L=o.data.color_attributes.new('c','FLOAT_COLOR','POINT'); L.data.foreach_set('color',np.concatenate([c,np.ones((len(c),1))],1).astype(np.float32).ravel()); return o
    cm('head',H.V,H.F,H.paint())
    for i,(e,V,F,c) in enumerate(H.eyeballs()): cm('eye%d'%i,V+e,F,c)
    (v,f,c),(bv,bf)=H.strands(); cm('hair',v,f,c); look.mesh('base',Z(bv),bf,(.55,.56,.58)); v,f=H.brows(); look.mesh('brow',Z(v),f,(.62,.62,.62)); v,f=H.glasses(); look.mesh('gl',Z(v),f,(.02,.02,.025),rough=.3)
    look.shot([((-.35,1.5,.13),(0,0,.045),-.36),((-1.5,.35,.13),(0,0,.045),-.36),((1.1,1.1,.2),(0,0,.045),-.36),((.4,-1.5,.3),(0,0,.045),-.36)],'/tmp/p.jpg',(500,560),24)
