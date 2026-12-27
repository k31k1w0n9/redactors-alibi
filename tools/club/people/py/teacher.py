"""Mr. Varga: the body, the face and the hair"""
from gear import *
def mask(name): d=np.linalg.norm(tgt(name),axis=1); return d/max(np.percentile(d[d>1e-6],96),1e-9)
VARGA=dict(high=1.735,fem=0.,old=.90,thin=.74,muscle='averagemuscle',extra=[('nose/nose-scale-vert-incr',.35),('nose/nose-hump-incr',.45),('nose/nose-scale-horiz-incr',.25),('head/head-rectangular',.35),('head/head-fat-decr',.25),('chin/chin-width-incr',.25),('mouth/mouth-lowerlip-volume-decr',.3),('mouth/mouth-upperlip-volume-decr',.3),('neck/neck-double-decr',.7),('chin/chin-prominent-incr',.55),('chin/chin-height-incr',.35),('chin/chin-bones-incr',.4),('mouth/mouth-angles-down',.35),('head/head-back-scale-depth-decr',.95),('forehead/forehead-scale-vert-decr',.55),('torso/torso-muscle-pectoral-decr',.6),('torso/torso-muscle-dorsi-decr',.6)]+both('arms/*-upperarm-shoulder-muscle-decr',.7)+both('arms/*-upperarm-muscle-decr',.4)+both('arms/*-upperarm-fat-decr',.5)+both('legs/*-upperleg-fat-decr',.5)+both('eyes/*-eye-bag-incr',.40)+both('ears/*-ear-scale-incr',.25)+both('cheek/*-cheek-volume-decr',.35)+both('cheek/*-cheek-bones-incr',.25)+both('arms/*-upperarm-scale-vert-incr',.25)+both('arms/*-lowerarm-scale-vert-incr',.25))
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
        s.eye=[(e.mean(0),np.linalg.norm(e-e.mean(0),axis=1).max()) for e in s.eyes]; s.groove=np.zeros(len(s.V)); s.lines()
    LINES=[ # (angle from the front in degrees, height) from point to point, deep, wide, on both sides
        ([(-31,.0745),(-18,.0790),(-5,.0765),(7,.0770),(19,.0800),(30,.0750)],.0008,.0019,False),([(-33,.0870),(-20,.0905),(-6,.0885),(8,.0880),(22,.0912),(34,.0860)],.0010,.0020,False),([(-26,.0985),(-12,.1010),(0,.0990),(14,.1012),(25,.0975)],.0005,.0019,False),
        ([(3.0,.0490),(3.8,.0560),(3.2,.0640)],.0011,.0016,True),
        ([(15.6,-.0150),(17.0,-.0200),(18.8,-.0275),(20.8,-.0390),(20.8,-.0490)],.0014,.0030,True),([(13.0,-.0385),(15.5,-.0450),(16.0,-.0560)],.0012,.0022,True),
        ([(42,.0400),(49,.0450),(56,.0520)],.0005,.0014,True),([(42,.0360),(50,.0360),(58,.0370)],.0006,.0015,True),([(41,.0320),(48,.0270),(55,.0235)],.0005,.0014,True),
        ([(27,.0195),(34,.0130),(38,.0040)],.0009,.0028,True),([(31,-.0100),(35,-.0260),(34,-.0430)],.0012,.0050,True)]
    def lines(s):
        """the lines of an old face: forehead, between the brows, beside the nose and the mouth, beside the eyes"""
        from mathutils.bvhtree import BVHTree; from mathutils import Vector; from scipy.spatial import cKDTree; T=BVHTree.FromPolygons(s.V.tolist(),s.F.tolist()); D=np.zeros(len(s.V)); G=np.zeros(len(s.V))
        for pts,deep,wide,two in s.LINES:
            for sg in ((1,-1) if two else (1,)):
                P=spline([[a*sg,y*100,0] for a,y in pts],60); q=[]
                for a,y,_ in P:
                    d=np.array([np.sin(rad(a)),0,-np.cos(rad(a))]); h=T.ray_cast(Vector(np.array([0,y/100,-.02])+d*.25),Vector(-d),.3)[0]
                    if h is not None: q.append(np.array(h))
                q=np.array(q); near=np.nonzero(np.linalg.norm(s.V-q.mean(0),axis=1)<np.linalg.norm(q-q.mean(0),axis=1).max()+.012)[0]; dd,i=cKDTree(q).query(s.V[near]); e=np.sin(np.pi*np.clip(i/(len(q)-1)*.92+.04,0,1))**.6; g=np.exp(-(dd/wide)**2); D[near]+=e*deep*(-g+.45*np.exp(-((dd-2.1*wide)/(1.1*wide))**2)); G[near]=np.maximum(G[near],e*g*min(1,deep/.0013))
        s.V=s.V+s.N*D[:,None]; s.N=normals(s.V,s.F); s.groove=G
    def paint(s):
        V,N=s.V,s.N; n=len(V); c=np.tile(np.array([.560,.350,.250]),(n,1)); mix=lambda c,to,k:c*(1-k[:,None])+np.asarray(to)*k[:,None]; from scipy.spatial import cKDTree; r=np.random.default_rng(1)
        def cloud(size,count,seed): q=np.random.default_rng(seed); P=q.uniform(V.min(0),V.max(0),(count,3)); d,i=cKDTree(P).query(V,k=6); w=np.exp(-(d/size)**2)+1e-9; return ((q.uniform(-1,1,count)[i]*w).sum(1)/w.sum(1))
        big,mid,small=cloud(.022,240,2),cloud(.008,2400,3),cloud(.0028,30000,4); red=np.array([.56,.215,.165]); x,y,z=V.T; front=sm(.03,-.05,z)
        blush=np.exp(-(((np.abs(x)-.052)/.024)**2+((y-.004)/.022)**2))*front; c=mix(c,red,np.clip(.62*blush+.18*mid*blush,0,1)); c=mix(c,(.60,.265,.205),.62*s.nose*front); c=mix(c,(.60,.27,.21),.55*sm(.070,.082,np.abs(x))*(y<.06)); c=mix(c,(.47,.215,.185),.80*sm(.35,.9,s.lips)); c=mix(c,(.44,.245,.215),.55*s.bag)
        c=mix(c,(.50,.36,.29),.30*sm(-.045,-.070,y)*front); c=mix(c,red,np.clip(.16*big+.13*mid,0,1)); c=mix(c,(.44,.36,.24),np.clip(-.12*big-.08*mid,0,1)); c*=(1+.055*small+.035*mid)[:,None]
        for a,h,q,k in ((-38,.094,.0034,.5),(-46,.083,.0024,.45),(-30,.105,.0026,.4),(36,.099,.0030,.45),(48,.072,.0026,.45),(-58,.052,.0030,.4),(55,.010,.0026,.35),(22,.108,.0022,.35)): # spots of age
            d=np.degrees(np.arctan2(x,-(z+.02))); m=np.hypot((d-a)*.0017,y-h); c=mix(c,(.33,.19,.12),k*sm(q*1.5,q*.6,m*(1+.25*mid))*(z<0))
        c=c*(1-np.array([.40,.52,.55])*s.groove[:,None]); 
        for e,k in s.eye: d=np.linalg.norm(V-e,axis=1); c=mix(c,(.40,.225,.185),.60*sm(k*1.65,k*1.10,d))
        return np.clip(c,0,1)
    def eyeballs(s):
        out=[]
        for (e,k) in s.eye:
            a=np.linspace(0,np.pi,24); b=np.linspace(0,2*np.pi,28,endpoint=False); A,B=np.meshgrid(a,b,indexing='ij'); d=np.stack([np.sin(A)*np.cos(B),np.sin(A)*np.sin(B),-np.cos(A)],-1); V,F=grid(d,True); t=np.arccos(np.clip(-V[:,2],-1,1)); c=np.where((t<.17)[:,None],(.012,.012,.014),np.where((t<.42)[:,None],np.array([.20,.24,.27])*(1-.4*sm(.30,.42,t))[:,None],(.66,.62,.58))); out.append((e+[0,0,.0006],V*k*.985,F,c))
        return out
    def strands(s,seed=7):
        """white hair, combed back: one soft shape with fine lines, thin at the hairline, and some loose hairs on it"""
        from scipy.spatial import cKDTree; V,N=s.V,s.N; top=V[:,1].max(); T=cKDTree(V); r=np.random.default_rng(seed); x,y,z=V.T; front=-.066+.018*sm(.035,.065,np.abs(x))      # the edge of the hair on the forehead
        line=np.minimum(z-front,1); low=y-np.interp(z,[-.070,-.046,-.034,-.024,-.004,.012,.06],[.085,.060,.030,.002,-.004,-.026,-.044]); ok=(line>0)&(low>0)&((((z-.006)/.023)**2+((y+.002)/.035)**2>1)|(np.abs(x)<.055))&(y>-.036)&((y>.085)|(z>-.048)); u=np.unique(s.F[np.all(ok[s.F],1)]); new=-np.ones(len(V),int); new[u]=np.arange(len(u)); f=new[s.F[np.all(ok[s.F],1)]]; v,n=V[u],N[u]; de=cKDTree(V[~ok]).query(v)[0]
        up=np.clip((v[:,1]-.05)/(top-.05),0,1); S,F=loop(f,len(v)); v,n,de,up=S@v,norm3(S@n),S@de,S@up; side=np.sign(v[:,0]); g=np.clip((v[:,1]-.075)/.05,0,1)
        # the lines go the way the comb went: back on the top, back and down at the sides
        across=np.where(g>.5,v[:,0]+.10*v[:,2]*0,v[:,1]+.62*v[:,2]); k=r.normal(size=(5,3)); wave=lambda q,w:sum(np.sin(q*f_+a)*b for f_,a,b in zip((95,170,270,390,520),r.uniform(0,6.28,5),(.7,.8,.7,.5,.3)))/1.6; l=wave(v[:,0]*1.+.0,1)*g+wave(v[:,1]+.62*v[:,2],1)*(1-g)
        lift=(.0045+.0085*up)*sm(.0,.026,de)+.0010+.0006*l*sm(.004,.02,de); v=v+n*lift[:,None]; v[:,1]=np.maximum(v[:,1],-.040); tone=np.clip(.95+.020*l,.86,1.02)*(.80+.20*sm(.0,.02,de)); base=(v,F,tone[:,None]*np.array([[.70,.72,.745]])); tb=cKDTree(v); nb=normals(v,F); L=[]; shade=[]
        c=np.nonzero(de>.006)[0]
        for i in r.choice(c,90):
            p=v[i]+nb[i]*.0004; pa=[p.copy()]; long=r.uniform(.030,.060); m=6
            for q in range(1,m+1):
                gg=np.clip((p[1]-.075)/.05,0,1); way=np.array([.05,.0,1.0])*gg+np.array([.03*np.sign(p[0]),-.55,.85])*(1-gg)+r.normal(0,.03,3); nn=nb[tb.query(p)[1]]; way=norm(way-nn*np.dot(way,nn)); p=p+way*long/m; b=tb.query(p)[1]; p=v[b]+nb[b]*(.0004+.0011*np.sin(np.pi*q/m)); pa.append(p.copy())
            pa=np.array(pa); L.append(ribbon(pa,np.array([nb[tb.query(a)[1]] for a in pa]),np.interp(np.linspace(0,1,m+1),[0,.2,.7,1],[.0006,.0022,.0020,.0004]),.0004,True)); shade.append(r.uniform(.90,1.06))
        V2,F2=join(*L); return (V2,F2,np.repeat(shade,(m+1)*3)[:,None]*np.array([[.70,.72,.745]])),base
    def brows(s,seed=5):
        V,N=s.V,s.N; r=np.random.default_rng(seed); L=[]
        for e,k in s.eye:
            sg=np.sign(e[0])
            for _ in range(190):
                u=r.uniform(-1,1); x=e[0]+sg*(.003+.016*u); y=e[1]+.0195-.0040*u*u+.0015*(1-u)+r.normal(0,.0018); m=(np.abs(V[:,0]-x)<.006)&(np.abs(V[:,1]-y)<.006)&(V[:,2]<e[2]); 
                if not m.any(): continue
                j=np.nonzero(m)[0][np.argmin((V[m,0]-x)**2+(V[m,1]-y)**2)]; p=V[j]+N[j]*.0008; d=np.array([sg*(.75+.2*u),.45-.5*u,.12])+r.normal(0,.15,3); d=norm(d-N[j]*np.dot(d,N[j])*.8); pa=np.stack([p+d*t*.0072+N[j]*.0016*np.sin(t*2.4) for t in np.linspace(0,1,4)]); L.append(ribbon(pa,np.tile(N[j],(4,1)),[.0010,.0013,.0010,.0002],.0004,True))
        return join(*L)
    def glasses(s):
        """as thin lines for thin_line.gdshader: normal thin wire breaks into beads when he sits far away. gives points, triangles, the way of the line, [side, half width]"""
        E=[e for e,k in s.eye]; zf=min(e[2] for e in E)-.0262; c=[]; L=[]
        for e in E:
            t=np.linspace(0,2*np.pi,49); q=np.stack([e[0]+np.sign(e[0])*.002+np.cos(t)*.0225,e[1]-.003+np.sin(t)*.0205,np.full(49,zf)+np.abs(e[0]+np.cos(t)*.0225)*.14-.004],1); L.append((q,.0014,True)); c.append(q)
            sg=np.sign(e[0]); a=q[np.argmax(q[:,0]*sg)]; L.append((spline([a,[sg*.066,e[1]+.002,zf+.035],[sg*.077,e[1]+.002,-.010],[sg*.079,e[1]-.004,.012],[sg*.078,e[1]-.020,.022]],28),.0014,False))
        b=sorted([c[0][np.argmin(np.abs(c[0][:,0]))].tolist(),c[1][np.argmin(np.abs(c[1][:,0]))].tolist()]); L.append((spline([b[0],[0,b[0][1]+.004,b[0][2]-.003],b[1]],10),.0014,False)); V=[];N=[];U=[];F=[];k=0
        for P,w,ring in L:
            P=np.asarray(P,float); n=len(P); d=np.gradient(P,axis=0)
            if ring: d[0]=d[-1]=P[1]-P[-2]
            V.append(np.repeat(P,2,0)); N.append(np.repeat(norm3(d),2,0)); U.append(np.tile([[-1.,w],[1.,w]],(n,1))); F+=[[k+2*i,k+2*i+1,k+2*i+2] for i in range(n-1)]+[[k+2*i+1,k+2*i+3,k+2*i+2] for i in range(n-1)]; k+=2*n
        return np.concatenate(V),np.array(F),np.concatenate(N),np.concatenate(U)
if __name__=='__main__':
    import look; look.clear(); look.light(); p=Person(**VARGA); H=Head(p); Z=lambda V:np.stack([V[:,0],-V[:,2],V[:,1]],1); print('joints',{k:p.J[k].round(3).tolist() for k in ('pelvis','neck_01','head','upperarm_r','hand_r','calf_r','foot_r')})
    m=bpy.data.materials.new('skin'); m.use_nodes=True; b=next(n for n in m.node_tree.nodes if n.type=='BSDF_PRINCIPLED'); a=m.node_tree.nodes.new('ShaderNodeVertexColor'); a.layer_name='c'; m.node_tree.links.new(a.outputs[0],b.inputs['Base Color']); b.inputs['Roughness'].default_value=.55
    def cm(n,V,F,c): o=look.mesh(n,Z(V),F,mat=m); L=o.data.color_attributes.new('c','FLOAT_COLOR','POINT'); L.data.foreach_set('color',np.concatenate([c,np.ones((len(c),1))],1).astype(np.float32).ravel()); return o
    cm('head',H.V,H.F,H.paint())
    for i,(e,V,F,c) in enumerate(H.eyeballs()): cm('eye%d'%i,V+e,F,c)
    (v,f,c),(bv,bf)=H.strands(); cm('hair',v,f,c); look.mesh('base',Z(bv),bf,(.55,.56,.58)); v,f=H.brows(); look.mesh('brow',Z(v),f,(.62,.62,.62)); 
    look.shot([((-.35,1.5,.13),(0,0,.045),-.36),((-1.5,.35,.13),(0,0,.045),-.36),((1.1,1.1,.2),(0,0,.045),-.36),((.4,-1.5,.3),(0,0,.045),-.36)],'/tmp/p.jpg',(500,560),24)
