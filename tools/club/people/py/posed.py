from person import *; import json
def poses(path=f'/tmp/poses_{WHO}.json'):
    d=json.load(open(path)); o={}
    for k,b in d.items():
        o[k]={}
        for n,m in b.items():
            if n=='blade': o[k][n]=np.array(m); continue
            m=np.array(m).reshape(4,3); M=np.eye(4); M[:3,:4]=m.T; o[k][n]=M
    return o
def move(V,W,R,P):
    """bend points with their bones: the same sum as in the game"""
    M=np.stack([P[b]@np.linalg.inv(R[b]) for b in BODY]); A=np.einsum('vb,bij->vij',W,M); return np.einsum('vij,vj->vi',A[:,:3,:3],V)+A[:,:3,3]
def rod(a,b,r,n=10):
    M=seg(a,b,(0.1,1,.2)); L=np.linalg.norm(np.subtract(b,a)); t=np.linspace(0,2*np.pi,n,endpoint=False); c=np.stack([np.cos(t)*r,0*t,np.sin(t)*r],1); v=np.concatenate([c,c+[0,L,0]])@M[:3,:3].T+M[:3,3]
    return v,[(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)]
Bl=lambda v:np.stack([v[:,0],-v[:,2],v[:,1]],-1)
if __name__=='__main__':
    import look,sys; p=Person(**FENCER); R=rest(p); Q=poses(); look.clear(); look.light(); f=[a for a in p.faces('helper-tights')]; b=[a for a in p.faces('body')]
    for i,k in enumerate(sys.argv[1:] or ['lunge','guard']):
        V=move(p.V,p.W,R,Q[k]); o=np.array([i*1.7,0,0]); look.mesh('a'+k,Bl(V+o),b,(.72,.55,.45)); look.mesh('t'+k,Bl(V+o),f,(.8,.82,.85)); h,d=Q[k]['blade'][:3],Q[k]['blade'][3:]; v,g=rod(h,h+d*.95,.006); look.mesh('s'+k,Bl(v+o),g,(.3,.3,.3)); v,g=rod(h,h+d*.05,.06); look.mesh('g'+k,Bl(v+o),g,(.5,.5,.5))
    n=len(sys.argv[1:] or [1,2]); look.mesh('floor',np.array([[-2,-3,0],[6,-3,0],[6,3,0],[-2,3,0]]),[(0,1,2,3)],(.35,.4,.45)); c=(n-1)*.85+.35
    look.shot([((c,-8,1.0),(c,0,.8),-(n*1.7+.4)),((c-1,8,1.6),(c,0,.8),-(n*1.7+.4))],'/tmp/p.jpg',(900,480),10)
