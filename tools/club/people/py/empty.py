"""everything that has nobody in it: the jacket on its hanger and the mask on its shelf. First hang.py <jacket.npz> and empty_mask.py shelf/hook <mask.npz>, then empty.py <out.bin> <jacket.npz> <shelf.npz> <hook.npz>"""
from build import *; import hang as HG,empty_mask as EM,masks as MK,tidy as TD
def noise(P,size,seed=3):
    """soft clouds, 0..1"""
    r=np.random.default_rng(seed); G=r.random((24,24,24)); from scipy.ndimage import gaussian_filter,map_coordinates; G=gaussian_filter(G,1.,mode='wrap'); G=(G-G.min())/(G.max()-G.min()); return map_coordinates(G,(P/size%24).T,order=1,mode='wrap')
def jacket(o,z,s,p):
    R=s.R; z=dict(z); of=z['of']; z['j']=TD.tidy(z,s.jacket[2][0][of],p); S,F=loop(z['F'],len(of)); q=S@z['j']; V=S@z['V']; n=len(q); X=[S@a[of] for a in s.jacket[2]]; W=X[0]; y=X[3][:,0]; h=X[1][:,0]; x,_,zz=V.T; arm=W[:,[ix(b+k) for b in ('upperarm','lowerarm','hand') for k in ('_r','_l')]].sum(1); t=arm<.5
    far=rim_far(V,F); limb=lambda b:np.where((x>0)[:,None],(V-R[b+'_r'][:3,3])@R[b+'_r'][:3,:3],(V-R[b+'_l'][:3,3])@R[b+'_l'][:3,:3]); ua,fa=limb('upperarm'),limb('lowerarm'); la=np.where((fa[:,1]>0)[:,None],fa,ua); ph=np.arctan2(x/.135,-(zz+.02)/.10); front=np.cos(ph); sx=abs(p.J['upperarm_r'][0]); k=y-1.37
    Z=np.full((n,8),.06); Z[:,0]=np.where(t&(front<-.35),np.abs(x)-(.046+.044*sm(1.05,1.42,y)),.06); Z[:,2]=np.where((y>1.29)|~t,np.abs(x)-(sx-.006+.10*k-.9*k*k),-.06); Z[:,4]=np.where(~t&(la[:,2]>0),la[:,0],.06); Z[:,5]=far-.0095
    zip_=np.where(t&(y<1.325)&(np.abs(ph)<1.9),(ph+.07+.95*np.clip((1.475-y)/(1.475-.90),0,1.2)**.9)*.112,.06); Z[:,3]=zip_; Z[:,6]=np.where(np.abs(zip_)<.05,zip_-.019,.06); Z[:,1]=np.where(t&(y>1.47),y-1.482,.06)
    F2,edge=thick(F,n); N=normals(q,F); ex=lambda A:np.concatenate([A,A[edge]]); q2=np.concatenate([q,q[edge]-calm_rim(N,F,edge)*.0032]); N2=ex(N)
    A=around(F,n); L=q.copy()
    for _ in range(5): L=.3*L+.7*(A@L)
    dent=((L-q)*N).sum(1)/.0016; dent=A@(A@dent) # the cloth is a little darker deep in a fold
    hy,hz=z['at']; c=np.array([0,hy,hz]); turn=lambda v:np.stack([-(v[:,0]-c[0]),v[:,1]-c[1],-(v[:,2]-c[2])],1) # the front looks to +z, and the zero point is the middle of the hanger
    # the colour of cloth that hung in a locker for months: yellow at the collar and under the arms, grey at the cuffs and the hem
    a=noise(q,.035); b=noise(q,.011,5); col=np.ones((n,3)); mix=lambda w,cc: col*(1-w[:,None])+col*np.array(cc)*w[:,None]; pit=np.minimum(np.linalg.norm(V-R['upperarm_r'][:3,3]-np.array([-.02,-.10,0]),axis=1),np.linalg.norm(V-R['upperarm_l'][:3,3]-np.array([.02,-.10,0]),axis=1))
    col=mix(np.clip(1.0*sm(1.445,1.495,y)*t*(.72+.5*a),0,1),(1.,.88,.64)); col=mix(.42*sm(.105,.03,pit)*(.5+a),(1.,.94,.79)); col=mix(.60*sm(.030,.002,far)*(~t)*(.35+b),(.84,.83,.80)); col=mix(.34*sm(.020,.001,far)*t*(.25+b),(.88,.86,.81)); col=mix(.16*sm(.50,.85,a),(1.,.965,.88)); col=mix(.10*sm(.55,.9,b),(.93,.93,.92))
    col=col*(1-.30*np.clip(dent,0,1)**.8*sm(.004,.012,far)-.05*np.clip(-dent,0,1)*0)[:,None]
    Q=turn(q2); NN=np.stack([-N2[:,0],N2[:,1],-N2[:,2]],1); HV=turn(z['HV']); HF=z['HF']
    hp,hf=tube(HG.hook(0,0),.0017,10,False); tab=tabs(q,V,y,z,turn); steel=join((hp,hf),tab)
    stuff=[(Q,F2,NN),(HV,HF,normals(HV,HF))]; ao=shade(stuff,26,.12); o.put('jacket_hung',Q,F2,NN,None,ex(Z),np.clip(ao[0],0,1),np.stack([ex(x+.35*zz),ex(V[:,1])],1),ex(col)); o.put('hanger',HV,HF,None,None,None,ao[1],np.stack([HV[:,1]*3.,HV[:,0]],1)); o.put('hanger_hook',*steel); print('hung jacket cm',np.round(np.ptp(Q,0)*100,1),Q.min(0).round(3),Q.max(0).round(3))
def tabs(q,V,y,z,turn):
    """the slider of the open zip hangs where the zip begins"""
    i=int(np.argmin(np.linalg.norm(V-V[z['way'][0]],axis=1))); a=turn(q[i:i+1])[0]+np.array([0,-.002,.0042]); P=np.array([[w*.0032*(1 if y_<.7 else .6),-.021*y_,0.0005*k] for y_ in (0,.25,.5,.75,1.) for w,k in ((-1,0),(1,0))]); G=grid(np.stack([np.array([[-.0032,-.022*u,.0],[-.0030,-.022*u,.0012],[.0030,-.022*u,.0012],[.0032,-.022*u,0.]])*np.array([1.-.35*u,1,1]) for u in np.linspace(0,1,6)]),True,False); b=grid(np.stack([np.array([[-.0042,.004-.008*u,0],[-.0040,.004-.008*u,.0034],[.0040,.004-.008*u,.0034],[.0042,.004-.008*u,0]]) for u in np.linspace(0,1,4)]),True,False); V_,F_=join(G,b); return V_+a,F_
def mask(o,name,z,M):
    """the bib, the strap and the tongue of a mask with no head in it. All other parts stay the same"""
    V,F=z['V'],z['F']; N=normals(V,F); rows=len(V)//EM.NA; r=np.repeat(np.arange(rows),EM.NA); out_=(r>=1)&(r<=EM.NK); kk=np.where(out_,(r-1)/(EM.NK-1),.5); a=noise(V,.030,8); b=noise(V,.009,2); col=np.ones((len(V),3)); mix=lambda w,cc: col*(1-w[:,None])+col*np.array(cc)*w[:,None]
    m=np.abs(np.tile(np.linspace(-1,1,EM.NA),rows)); col=mix(.55+.30*a,(1.,.965,.875)); col=mix(.70*sm(.93,1.,kk)*out_*(.25+b),(.80,.77,.70)); col=mix(.55*sm(.22,.02,kk)*out_*(.3+a),(.90,.84,.70)); col=mix(.45*sm(.45,.05,m)*sm(.55,.95,kk)*(.3+b)*out_,(.88,.84,.76))
    col=col*np.where(out_|(r==EM.NK+1),1.,.16)[:,None] # its inner side is dark: nobody sees a light spot through the wire
    rest=[(v,f) for n,(v,f) in M.parts if n not in ('bib','strap','tongue')]; floor=[]
    if name=='shelf': B=EM.tilt(EM.LEAN); f=float(z['floor']); g=np.array([[-.5,f,-.5],[.5,f,-.5],[.5,f,.5],[-.5,f,.5]])@B; floor=[(g,np.array([[0,2,1],[0,3,2]]))]; print('mask on the shelf: the shelf is',round(-f,4),'below its middle')
    sol=[(z['strap'],z['strapF']),(z['tongue'],z['tongueF'])]; ao=shade([(V,F,N)]+[(v,f,normals(v,f)) for v,f in sol+rest+floor],26,.14)
    o.put('empty_bib_'+name,V,F,N,None,M.seams['bib'],ao[0],M.uv['bib'],col)
    if name=='shelf': o.put('empty_strap',*sol[0],None,None,None,ao[1],None,np.ones((len(sol[0][0]),3))*np.array([.90,.87,.78])); o.put('empty_tongue',*sol[1],None,None,None,ao[2])
if __name__=='__main__':
    p=Person(**FENCER); s=Suit(p); o=Out(sys.argv[1]); jacket(o,np.load(sys.argv[2]),s,p); M=MK.Mask('club',None,None,MASK['hale']); mask(o,'shelf',np.load(sys.argv[3]),M); mask(o,'hook',np.load(sys.argv[4]),M); o.f.close(); print(o.sum)
