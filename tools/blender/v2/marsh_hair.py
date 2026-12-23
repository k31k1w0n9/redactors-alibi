"""faceted bob: long flat locks from a side parting. original geometry"""
from marsh_skin import *
def hair(head,seed=3):
    c=head['co']; g=np.random.default_rng(seed)
    top=c[:,2].max(); ztip0=1.452; zeq=1.590                    # equator of the skull, hair tips
    C=np.array([0,-.030,zeq]); q=c[(c[:,2]>zeq-.01)&(c[:,2]<zeq+.012)]; ax=.086; ay_f=.112; ay_b=.100; az=top-zeq
    d2=np.pi/180
    def skull(ph,el,off):
        ay=ay_f if math.cos(ph)>0 else ay_b; k=1+off/.1
        return C+np.array([math.sin(ph)*math.cos(el)*(ax+off),-math.cos(ph)*math.cos(el)*(ay+off),math.sin(el)*(az+off)])
    ell=np.array([ax,ay_f,az]); nd=lambda D:D/np.linalg.norm(D)
    def rootdir(px_):      # direction of a point of the picture on the skull, in ellipsoid space
        o=(t3.CAM-C)/(ell+.012); d=t3.ray(np.array(px(*px_)))/(ell+.012); A=d@d; Bq=2*o@d; Cq=o@o-1; t=(-Bq-math.sqrt(max(0,Bq*Bq-4*A*Cq)))/(2*A); return nd(o+t*d)
    R_front=rootdir((492,236)); R_crown=nd(np.array([-.12,.42,.90]))
    def rd(s):
        k=np.clip(s,0,1); m=nd(np.array([-.30,-.35,.90])); q=R_front*(1-k)**2+2*m*k*(1-k)*1.15+R_crown*k*k; return nd(q)
    def path(l,v,u,lift):
        """l lock, v 0..1 root to tip, u -1..1 across"""
        fa,fb,s,tip,bul=l['fa']+u*l['w'],l['fb']+u*l['w'],l['s'],l['tip'],l['bulge']; ve=.50; off=l.get('o0',.008)+.011*smooth(0,.30,v)+lift
        if v<ve:
            t=v/ve; E=np.array([math.sin(fa*d2),-math.cos(fa*d2),0]); r0=rd(s+u*l['sw']); w=math.acos(np.clip(r0@E,-1,1)); D=(r0*math.sin((1-t)*w)+E*math.sin(t*w))/math.sin(w)
            D=nd(D+np.array([0,0,l.get('h',.30)*math.sin(math.pi*t)**1.0])); ay=ay_f if D[1]<0 else ay_b; off2=off+.013*max(0,D[2])**1.5; return C+D*np.array([ax+off2,ay+off2,az+off2])
        t=(v-ve)/(1-ve); ph=(fa+(fb-fa)*smooth(0,l.get('kb',.45),t))*d2; z=zeq+(tip-zeq)*t; w=bul*math.sin(math.pi*min(1,t*1.12)**1.25)-.016*smooth(.80,1,t)
        B=skull(ph,0,off+w); B[2]=z; return B
    L=[]
    add=lambda fa,fb,s,w_,tip,b,sw=.10,rl=0,**k:L.append(dict(fa=fa,fb=fb,s=s,w=w_+2,tip=tip,bulge=b,sw=sw,rl=rl,**k))
    # her left side (right in the picture): sweeps over the forehead and frames the cheek
    add(47,62,.00,12,1.440,.006,.04,.001,h=.10); add(62,74,.08,13,1.436,.010,.06,.005,h=.22); add(80,88,.22,14,1.444,.014,.08,.002); add(100,106,.40,15,1.448,.016,.08,.004); add(124,126,.58,15,1.452,.016,.08,.000); add(147,147,.75,15,1.450,.014,.08,.003)
    # her right side (left in the picture): combed behind the ear
    add(-66,-104,.03,12,1.470,.010,.04,.000,h=.06,o0=.004,kb=.55); add(-80,-108,.12,13,1.456,.012,.06,.004,h=.16,o0=.004); add(-96,-116,.27,14,1.450,.014,.08,.001,o0=.005); add(-114,-126,.44,15,1.450,.014,.08,.003); add(-132,-139,.62,15,1.450,.014,.08,.000); add(-153,-154,.80,15,1.450,.014,.08,.003)
    add(170,170,.95,15,1.448,.012,.05,.001); add(192,190,.97,14,1.450,.012,.05,.004)
    V=[];F=[];S=[]; vs=[0,.07,.15,.24,.33,.42,.50,.60,.71,.82,.92,1.0]; us=[-1,-.42,.25,1]; ul=[-.0042,.0022,.0030,-.0042]
    def shade(P): return g.uniform(.80,1.25)
    for li,l in enumerate(L):
        b=len(V); jit=g.uniform(-.0010,.0010,(len(vs),len(us)))
        for i,v in enumerate(vs):
            nar=1-.35*smooth(.80,1,v)
            for j,u in enumerate(us): V.append(path(l,v,u*nar,l['rl']+ul[j]*(.35+.65*smooth(0,.3,v))+jit[i,j]*smooth(.1,.4,v)))
        n=len(us); col=[g.uniform(.86,1.16) for _ in range(n-1)]
        for i in range(len(vs)-1):
            for j in range(n-1): a=b+i*n+j; F.append((a,a+1,a+n+1,a+n)); S.append(col[j]*g.uniform(.97,1.03))
        m=len(vs)-1; F.append(tuple(b+m*n+j for j in range(n))[::-1]); S.append(.6)
    nl=len(F); 
    # inner shell, closes the gaps
    b=len(V); ph=np.linspace(44,360-64,30); NV=9
    for f in ph:
        ff=f if f<=180 else f-360; l=dict(fa=ff,fb=ff if ff>0 else ff-40*smooth(-125,-60,ff),s=np.clip(abs(ff)/170,0,1),w=0,tip=1.462,bulge=.006,sw=0)
        for i in range(NV): V.append(path(l,i/(NV-1),0,-.003-.005*smooth(.3,.6,i/(NV-1))))
    for i in range(len(ph)-1):
        for j in range(NV-1): a=b+i*NV+j; F.append((a,a+1,a+NV+1,a+NV)); S.append(.45)
    V=np.array(V); fn=[]
    for f in F: q=V[list(f)]; v=np.cross(q[2]-q[0],q[3]-q[1]); fn.append(v/max(np.linalg.norm(v),1e-12))
    fn=np.array(fn); N=[]; n=len(us)-1; rows=len(vs)-1; per=n*rows+1
    for fi,f in enumerate(F):
        if fi>=nl or fi%per==per-1: N+=[fn[fi]]*4; continue
        k=fi%per; i,j=k//n,k%n; base=fi-k; g_=lambda r:fn[base+min(max(r,0),rows-1)*n+j]
        up=norm(g_(i-1)+g_(i)*1.2+.35*g_(i-2)); dn=norm(g_(i+1)+g_(i)*1.2+.35*g_(i+2)); N+=[up,up,dn,dn]
    return dict(co=V,F=F,shade=np.array(S),N=np.array(N))
def shade_uv(p,cols=16):
    """each face reads one square of a small shade strip"""
    uv=[]; lo,hi=.45,1.30
    for f,s in zip(p['F'],p['shade']): x=(np.clip((s-lo)/(hi-lo),0,.999)*cols//1+.5)/cols; uv+=[(x,.5)]*len(f)
    p['uv']=np.array(uv); return p
def strip(name,col,cols=16,lo=.45,hi=1.30):
    a=np.stack([srgb(col)*(lo+(hi-lo)*(i+.5)/cols) for i in range(cols)]); a=np.repeat(np.repeat(a[None],16,0),16,1); f=f'/home/user/work/tex/{name}.png'; Image.fromarray((np.clip(a,0,1)*255+.5).astype(np.uint8)).save(f); return f
def texmat(name,f,rough=.6,double=False,spec=.5):
    from lib import mat,img
    m=mat(name,color='#FFFFFF',rough=rough,double=double,spec=spec); nt=m.node_tree; t=nt.nodes.new('ShaderNodeTexImage'); t.image=img(f); nt.links.new(t.outputs[0],next(x for x in nt.nodes if x.type=='BSDF_PRINCIPLED').inputs['Base Color']); return m
