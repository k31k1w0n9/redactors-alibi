"""Mr. Varga's clothes and hands. He looks to -z, his right hand is at +x, the floor is y = 0. Two poses: on his bench, and standing without arms (the arms move)."""
from base import *
from skimage.measure import marching_cubes
def sm(a,b,v): t=np.clip((v-a)/(b-a),0,1); return t*t*(3-2*t)
def smin(a,b,k): h=np.clip(.5+.5*(b-a)/k,0,1); return b*(1-h)+a*h-k*h*(1-h)
def smax(a,b,k): return -smin(-a,-b,k)
A=lambda *v: np.array(v,float)
class Frame:
    """a limb from a to b: y runs along it, z is close to "back" """
    def __init__(s,a,b,back=(0,0,1)):
        s.a=np.array(a,float); y=np.array(b,float)-s.a; s.L=np.linalg.norm(y); y/=s.L; z=np.array(back,float); z=z-y*(z@y); z/=np.linalg.norm(z); s.B=np.stack([np.cross(y,z),y,z])
    def __call__(s,P): return (P-s.a)@s.B.T
def tube(rows,q,caps=(1.,1.)):
    r=np.array(rows,float); y=np.clip(q[:,1],r[0,0],r[-1,0]); u=np.linspace(r[0,0],r[-1,0],200); k=np.hanning(17); k/=k.sum()
    rx,rz,ox,oz=(np.interp(y,u,np.convolve(np.pad(np.interp(u,r[:,0],r[:,c]),8,mode='edge'),k,mode='valid')) for c in (1,2,3,4)); o=q[:,1]-y; ra=np.where(o>0,rx*caps[1],rx*caps[0])
    return (np.sqrt(((q[:,0]-ox)/rx)**2+((q[:,2]-oz)/rz)**2+(o/ra)**2)-1)*(rx+rz)*.5
rng=np.random.default_rng(7); LAT=rng.random((32,32,32))
def noise(p):
    i=np.floor(p).astype(int); f=p-i; f=f*f*(3-2*f); g=lambda a,b,c: LAT[(i[:,0]+a)%32,(i[:,1]+b)%32,(i[:,2]+c)%32]
    x=lambda b,c: g(0,b,c)*(1-f[:,0])+g(1,b,c)*f[:,0]; y=lambda c: x(0,c)*(1-f[:,1])+x(1,c)*f[:,1]; return y(0)*(1-f[:,2])+y(1)*f[:,2]
ridge=lambda t: (.5-.5*np.cos(2*np.pi*t))**.7-.55
bell=lambda y,a,w: np.exp(-((y-a)/w)**2)
def folds(q,turns,slant,seed): a=np.arctan2(q[:,2],q[:,0]); return ridge(q[:,1]*turns+slant*np.sin(a+seed)+2.6*(noise(q*[7,5,7]+seed)-.5))
# ------------------------------------------------------------------ the two poses
SIT=dict(hip=.095,pel=A(0,.565,.02),chest=A(0,.835,-.065),neck=A(0,1.055,-.165),sho=A(.178,.995,-.125),elb=A(.232,.722,-.215),wri=A(.062,.668,-.392),hipj=A(.092,.553,.0),kne=A(.128,.535,-.425),ank=(A(.135,.105,-.455),A(.118,.105,-.375)))
STAND=dict(pel=A(0,.92,.012),chest=A(0,1.20,.022),neck=A(0,1.462,-.012),sho=A(.182,1.392,.004),hipj=A(.090,.905,.006),kne=A(.105,.50,-.012),ank=(A(.118,.095,.012),A(.112,.095,.012)))
mir=lambda v,s: v*[s,1,1]
class Clothes:
    def __init__(s,J,arms): s.J=J; s.arms=arms
    def torso(s,P):
        J=s.J; lo=Frame(J['pel'],J['chest']); up=Frame(J['chest'],J['neck']); a,b=lo(P),up(P); H=lo.L; U=up.L
        d1=tube([[-.06,.150,.112,0,0],[.02,.148,.112,0,-.002],[H*.55,.142,.112,0,-.010],[H,.150,.108,0,-.004]],a,(.3,.5)); d2=tube([[-.05,.148,.108,0,-.006],[U*.35,.160,.110,0,.004],[U*.62,.158,.100,0,.012],[U*.82,.112,.076,0,.010],[U*.97,.062,.060,0,.002]],b,(.5,.3)); d=smin(d1,d2,.06)
        sh=np.minimum(*[np.linalg.norm((P-mir(J['sho'],k)-[0,-.012,0])/[1,1.,1.],axis=1)-.062 for k in (1,-1)]); return smin(d,sh,.085),a,b,H,U
    def sleeve(s,P,k):
        J=s.J; u=Frame(mir(J['sho'],k),mir(J['elb'],k)); f=Frame(mir(J['elb'],k),mir(J['wri'],k)); a,b=u(P),f(P); r=1.7 if k>0 else 5.1; L,M=u.L,f.L
        d=tube([[0,.060,.062,0,0],[.08,.062,.064,0,0],[.20,.056,.057,0,0],[L,.052,.052,0,0]],a,(.6,1)); d-=folds(a,13,1.,r)*(.0065*bell(a[:,1],L-.02,.08)+.0032*bell(a[:,1],.06,.06)+.0010)
        e=tube([[0,.052,.052,0,0],[.09,.050,.050,0,0],[M-.055,.043,.042,0,0],[M-.028,.041,.040,0,0]],b,(1,.3)); e-=folds(b,20,.8,r+3)*(.0062*bell(b[:,1],.0,.07)+.0045*bell(b[:,1],M-.07,.045)+.0010)
        c=tube([[M-.036,.0345,.0315,0,0],[M+.006,.0335,.0300,0,0]],b,(.15,.10)); return smin(smin(d,e,.022),c,.006)
    def shirt(s,P):
        d,a,b,H,U=s.torso(P); d=d+.004
        if s.arms: d=smin(smin(d,s.sleeve(P,1),.030),s.sleeve(P,-1),.030)
        return d
    def collar(s,P):
        J=s.J; n=J['neck']; w=J['neck']-J['chest']; w=w/np.linalg.norm(w)*.45+A(0,.60,0); b=Frame(n,n+w)(P); y=b[:,1]; x,z=b[:,0],b[:,2]-.006; phi=np.abs(np.arctan2(x,-z)); r=np.hypot(x,z)                    # phi 0 = in front
        wide=.0585+.004*sm(1.2,2.4,phi); top=.026+.010*sm(.6,2.2,phi); t=top-y; band=np.maximum(np.abs(r-wide+.003-.42*np.clip(t-.034,0,1)+2.4*np.clip(t-.056,0,1)-.0060*sm(1.1,.3,phi)*sm(.05,.01,t))-.0024,np.maximum(-t,t-.044-.055*sm(1.3,.5,phi)))
        low=.036+.026*bell(phi,.52,.30)+.002*bell(phi,3.1,.8); rc=wide+.0022+.30*np.clip(t,0,1)+.35*np.clip(t-.028,0,1); leaf=np.abs(r-rc)/1.08-.0024; leaf=smax(leaf,t-low,.003); leaf=smax(leaf,-t-.001,.003); gap=.07+3.2*np.clip(t,0,1); leaf=smax(leaf,(gap-phi)*r,.004)
        return np.minimum(leaf,band) # closed up to the top button
    def vest(s,P):
        J=s.J; d,a,b,H,U=s.torso(P); x=np.abs(b[:,0]); low=a[:,1]+.055
        w=noise(a*[7,5,7]+3.)-.5; ang=np.arctan2(a[:,2],a[:,0]); f=ridge(a[:,1]*10+.9*np.sin(ang*2+.6)+3*w)*(.0060*bell(a[:,1],.06,.07)+.0010)+ridge(b[:,1]*5+x*9+2.4*w)*.0030*bell(b[:,1],.05,.10); t=.0085+f+(0 if s.arms else .007*sm(.10,-.02,a[:,1]))
        yv=U*.12; v=((b[:,1]-yv)-x*2.35)/2.55; v=np.minimum(v,(.035-b[:,2])*1.); r=np.hypot(b[:,0],(b[:,2]-.004)*1.02); hole=np.minimum(.0815-r,b[:,1]-U*.55); cut=smax(v,hole,.012)            # the opening: a V in front, round behind
        arm=np.full(len(P),-1.)
        for k in (1,-1): c=mir(J['sho'],k)+mir(A(.004,-.020,0),k); n=mir(A(.95,.30,-.02),k); n/=np.linalg.norm(n); arm=np.maximum(arm,(P-c)@n)
        cut=smax(cut,arm,.006); rib=.0022*sm(-.020,-.012,cut)*sm(.004,-.004,cut)+.0022*sm(.052,.044,low); hem=-low
        return smax(smax(d-t-rib,cut,.004),hem,.005)
    def trousers(s,P):
        J=s.J; hips=Frame(J['pel'],J['chest'])(P); sit=s.arms; g=1. if sit else .925; d=tube([[-.105,.10,.092,0,0],[-.06,.150*g,.118*g,0,.004],[.0,.156*g,.120*g,0,.004],[.09,.146*g,.112*g,0,0]],hips,(.8,.4))
        for i,k in enumerate((1,-1)):
            h,n,a=mir(J['hipj'],k),mir(J['kne'],k),mir(J['ank'][i],k); th=Frame(h,n,(0,1,0) if sit else (0,0,1)); sh=Frame(n,a,(0,0,1)); p,q=th(P),sh(P); L,M=th.L,sh.L; r=3.3 if k>0 else 9.2
            t=tube([[0,.092,.090,0,0],[.14,.088,.084,0,0],[.30,.076,.074,0,0],[L,.066,.066,0,0]],p); t-=folds(p,11,1.1,r)*(.0085*bell(p[:,1],.05,.08)+.0065*bell(p[:,1],L-.03,.07)+.0014)
            c=tube([[0,.066,.066,0,0],[.12,.066,.068,0,.004],[.28,.060,.062,0,.003],[M-.035,.058,.062,0,0],[M+.012,.060,.066,0,-.004]],q,(1,.12)); c-=folds(q,12,.9,r+1.7)*(.0060*bell(q[:,1],.02,.07)+.0060*bell(q[:,1],M-.05,.06)+.0012)
            crease=.0022*bell(q[:,0],0,.010)*(q[:,2]<0); d=smin(d,smin(t,c-crease,.035),.05)
        if sit: d=smax(d,.4645-P[:,1]-.6*np.clip(-.22-P[:,2],0,1)*5,.02)                    # flat where he sits
        return d
    def shoes(s,P):
        out=np.full(len(P),9.)
        for i,k in enumerate((1,-1)):
            a=mir(s.J['ank'][i],k); t=.13*k; F=A(np.sin(t),0,-np.cos(t)); R=A(np.cos(t),0,np.sin(t)); q=P-A(a[0],0,a[2]); u=q@F; w=q@R; y=P[:,1]; out=np.minimum(out,shoe(u,w*k,y))
        return out
def shoe(u,w,y):
    """a plain leather lace-up shoe. u = forward from the ankle"""
    t=np.clip((u+.075)/.285,0,1); half=np.interp(t,[0,.12,.30,.48,.68,.86,.97,1],[.022,.033,.031,.035,.047,.044,.030,.012]); mid=np.interp(t,[0,.3,.7,1],[0,.0,.004,-.006]); top=np.interp(t,[0,.10,.30,.45,.62,.80,.95,1],[.070,.088,.092,.076,.056,.050,.041,.026])
    e=np.sqrt(((w-mid)/half)**2+(np.clip(y-.018,0,1)/np.maximum(top-.018,.004))**2.4)-1; b=e*.030; b=smax(b,np.abs(u-.0675)-.1425+.001,.010); up=smax(b,.012-y,.003)
    so=smax((np.abs(w-mid)/(half+.0045)-1)*.030,np.abs(u-.0675)-.1455,.008); so=smax(so,np.abs(y-.011)-.011,.002); arch=np.where((u>-.012)&(u<.045),.004,-1.); return np.minimum(up,smax(so,arch-y,.004))
# ------------------------------------------------------------------ surfaces
def surface(fun,lo,hi,vox,other=None,uv=None):
    lo,hi=np.array(lo,float),np.array(hi,float); n=np.ceil((hi-lo)/vox).astype(int); ax=[lo[i]+vox*np.arange(n[i]) for i in range(3)]; vol=np.empty(n)
    for i in range(0,n[0],16): g=np.stack(np.meshgrid(ax[0][i:i+16],ax[1],ax[2],indexing='ij'),-1).reshape(-1,3); vol[i:i+16]=fun(g).reshape(-1,n[1],n[2])
    v,f,_,_=marching_cubes(vol,0,spacing=(vox,)*3); v+=lo
    for _ in range(2):                                        # onto the real surface, and its real direction
        E=np.eye(3)*vox*.35; g=np.stack([fun(v+E[i])-fun(v-E[i]) for i in range(3)],-1); l=np.linalg.norm(g,axis=1,keepdims=True); nor=g/np.maximum(l,1e-9); v=v-nor*np.clip(fun(v)/np.maximum(l[:,0]/(vox*.7),.3),-vox*.5,vox*.5)[:,None]
    if (np.cross(v[f[:,1]]-v[f[:,0]],v[f[:,2]]-v[f[:,0]])*nor[f[:,0]]).sum()>0: f=f[:,::-1]
    return v,nor,f
def drop(v,n,f,hide):
    """takes away what lies under other clothes"""
    k=~hide[f].all(1); f=f[k]; u=np.unique(f); b=np.zeros(len(v),int); b[u]=np.arange(len(u)); return v[u],n[u],b[f]
def shade(v,n,funs,near=((.006,.8),(.015,.7),(.04,.5),(.09,.35))):
    ao=np.ones(len(v))
    for h,k in near: d=np.min([f(v+n*h) for f in funs],axis=0); ao-=k*np.clip(h-d,0,None)/h*.42
    return np.clip(ao,.18,1)
# ------------------------------------------------------------------ hands: the game's own body, with fingers that bend
def hand(which,curl,spread=0.,thumb=(0,0,0)):
    j,acc,img=load(CHARACTERS+'char_reyes_1968.glb'); m=[m for m in j['meshes'] if m['name']=='base'][0]['primitives'][0]; a=m['attributes']; v=acc(a['POSITION']).astype(float); f=acc(m['indices']).reshape(-1,3).astype(int); J=acc(a['JOINTS_0']); W=acc(a['WEIGHTS_0']).astype(float)
    sk=j['skins'][0]; names=[j['nodes'][i]['name'] for i in sk['joints']]; ib=acc(sk['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1).astype(float); head={n:np.linalg.inv(ib[i])[:3,3] for i,n in enumerate(names)}
    s='_'+which; ids={n:i for i,n in enumerate(names)}; w={n:(W*(J==ids[n])).sum(1) for n in names if n.endswith(s) and n.split('_')[0] in ('hand','index','middle','ring','pinky','thumb','lowerarm')}
    h=head['hand'+s]; tot=sum(w.values()); near=(tot>.5)&(np.linalg.norm(v-h,axis=1)<.24)
    y=head['middle_01'+s]-h; y/=np.linalg.norm(y); x=head['index_01'+s]-head['pinky_01'+s]; x-=y*(x@y); x/=np.linalg.norm(x); z=np.cross(x,y); B=np.stack([x,y,z]); loc=lambda p:(p-h)@B.T; p=loc(v); H={n:loc(head[n]) for n in w}
    if H['middle_03'+s][2]>0: B=B*np.array([[-1],[1],[-1]]); p=loc(v); H={n:loc(head[n]) for n in w}      # z = the back of the hand
    T={}
    def rot(c,ax,deg): a_=np.radians(deg); ax=ax/np.linalg.norm(ax); K=np.array([[0,-ax[2],ax[1]],[ax[2],0,-ax[0]],[-ax[1],ax[0],0]]); R=np.eye(3)+np.sin(a_)*K+(1-np.cos(a_))*K@K; M=np.eye(4); M[:3,:3]=R; M[:3,3]=c-R@c; return M
    for q in ('index','middle','ring','pinky'):
        M=np.eye(4); c=curl[q] if isinstance(curl,dict) else curl; sp={'index':1,'middle':.2,'ring':-.6,'pinky':-1.4}[q]*spread
        for i in (1,2,3):
            n=f'{q}_0{i}{s}'; d=H.get(f'{q}_0{i+1}{s}',None); d=(d if d is not None else H[n]+(H[n]-H[f'{q}_0{i-1}{s}']))-H[n]; ax=np.cross(d,[0,0,-1.]); ax/=np.linalg.norm(ax); M=M@rot(H[n],ax,c[i-1]); 
            if i==1 and sp: M=M@rot(H[n],A(0,0,1.),-sp*np.sign(H['thumb_02'+s][0]))
            T[n]=M
    M=np.eye(4)
    for i in (1,2,3): n=f'thumb_0{i}{s}'; d=(H.get(f'thumb_0{i+1}{s}',H[n]+(H[n]-H.get(f'thumb_0{i-1}{s}',H[n]-[0,1,0])))-H[n]); ax=np.cross(d,[0,0,-1.]); ax=ax/np.linalg.norm(ax); M=M@rot(H[n],ax,thumb[i-1]); T[n]=M
    out=np.zeros_like(p); ph=np.c_[p,np.ones(len(p))]
    for n in w: out+=w[n][:,None]*(ph@T.get(n,np.eye(4)).T)[:,:3]
    out/=np.maximum(tot,1e-6)[:,None]; keep=near&(p[:,1]>-.045); fk=f[keep[f].all(1)]; u=np.unique(fk); b=np.zeros(len(v),int); b[u]=np.arange(len(u)); q=out[u]; fk=b[fk]; i,inv=weld(q,fk); q=q[i]; fk=inv[fk]; fk=fk[(fk[:,0]!=fk[:,1])&(fk[:,1]!=fk[:,2])&(fk[:,2]!=fk[:,0])]
    return subdivide(q,fk)
def subdivide(v,f):
    """one soft step (loop)"""
    E=np.sort(np.concatenate([f[:,[0,1]],f[:,[1,2]],f[:,[2,0]]]),1); u,inv,cnt=np.unique(E,axis=0,return_inverse=True,return_counts=True); inv=inv.ravel(); n=len(v); opp=np.concatenate([f[:,2],f[:,0],f[:,1]]); S=np.zeros((len(u),3)); np.add.at(S,inv,v[opp]); mid=(v[u[:,0]]+v[u[:,1]]); e=np.where(cnt[:,None]==2,mid*.375+S*.125,mid*.5)
    N=np.zeros_like(v); c=np.zeros(n); np.add.at(N,u[:,0],v[u[:,1]]); np.add.at(N,u[:,1],v[u[:,0]]); np.add.at(c,u[:,0],1); np.add.at(c,u[:,1],1); bd=np.zeros(n,bool); bd[u[cnt==1].ravel()]=True; be=np.where(c>3,3/(8*np.maximum(c,1)),3/16)[:,None]; w=v*(1-c[:,None]*be)+N*be; w[bd]=v[bd]
    m=len(f); a,b,d=inv[:m]+n,inv[m:2*m]+n,inv[2*m:]+n; F=np.concatenate([np.c_[f[:,0],a,d],np.c_[f[:,1],b,a],np.c_[f[:,2],d,b],np.c_[a,b,d]]); return np.concatenate([w,e]),F
def place(v,at,along,back):
    """hand to the world: along = where the fingers go, back = where the back of the hand looks"""
    y=np.array(along,float); y/=np.linalg.norm(y); z=np.array(back,float); z-=y*(z@y); z/=np.linalg.norm(z); return v@np.stack([np.cross(y,z),y,z])+np.array(at,float)
