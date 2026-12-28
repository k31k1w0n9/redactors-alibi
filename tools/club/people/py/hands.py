"""hands: a bare one with loose fingers, and one in a glove that holds the grip"""
from garment import *
FING=('thumb','index','middle','ring','pinky')
def rot(axis,a):
    x,y,z=norm(axis); c,s=np.cos(a),np.sin(a); C=1-c; return np.array([[c+x*x*C,x*y*C-z*s,x*z*C+y*s],[y*x*C+z*s,c+y*y*C,y*z*C-x*s],[z*x*C-y*s,z*y*C+x*s,c+z*z*C]])
class Hand:
    def __init__(s,p,q):
        """q = '_r' or '_l'. everything in the quiet pose"""
        s.p,s.q=p,q; J=p.J; s.o=J['hand'+q]; s.y=norm(J['middle_01'+q]-s.o); a=J['index_01'+q]-J['pinky_01'+q]; s.palm=norm(np.cross(s.y,a))*(1 if q=='_l' else -1); s.x=norm(a-s.y*np.dot(a,s.y))  # x: to the thumb side
        ids=[i for i,n in enumerate(p.fine) if n.endswith(q) and (n.startswith('hand') or n.startswith(FING))]; s.names=[p.fine[i] for i in ids]; w=p.Wf[:,ids].sum(1); fo=p.fine.index('lowerarm'+q); L=np.linalg.norm(J['hand'+q]-J['lowerarm'+q]); u=norm(J['hand'+q]-J['lowerarm'+q]); t=(p.V-J['lowerarm'+q])@u
        near=(w>.01)|((p.Wf[:,fo]>.5)&(t>L-.07)); F=[f for f in p.faces('body') if all(near[i] for i in f)]
        W=np.concatenate([p.Wf[:,ids],p.Wf[:,[fo]]],1); W/=np.maximum(W.sum(1,keepdims=True),1e-9); s.V,s.F,s.W=subdiv(p.V,F,W,1); s.L=L
    def pose(s,curl,spread=0.,thumb=(0,0,0,0),wrist=None):
        """curl[finger] = 3 bends in degrees. thumb = in, across, bend 2, bend 3"""
        p,q=s.p,s.q; J,E=p.J,p.E; M={'hand'+q:np.eye(4)}
        def turn(o,R): m=np.eye(4); m[:3,:3]=R; m[:3,3]=o-R@o; return m
        for k,f in enumerate(FING):
            m=np.eye(4)
            for i in (1,2,3):
                n=f'{f}_0{i}{q}'
                if n not in J: continue
                o=J[n]; e=J.get(f'{f}_0{i+1}{q}',E[n]); d=norm(e-o)
                if f=='thumb':
                    ax=norm(np.cross(d,s.palm)); R=(rot(s.y,np.radians(thumb[1]))@rot(ax,np.radians(thumb[0]))) if i==1 else rot(norm(np.cross(d,norm(s.palm*.35-s.x))),np.radians(thumb[i]))
                else:
                    ax=norm(np.cross(d,s.palm)); R=rot(ax,np.radians(curl[k-1][i-1]))
                    if i==1: R=rot(s.palm,np.radians(spread*(2.5-k) if np.isscalar(spread) else spread[k-1])*(1 if q=='_r' else -1))@R
                m=m@turn(o,R); M[n]=m
        T=np.stack([M.get(n,np.eye(4)) for n in s.names]+[np.eye(4)]); A=np.einsum('vb,bij->vij',s.W,T); return np.einsum('vij,vj->vi',A[:,:3,:3],s.V)+A[:,:3,3]
    def frame(s): return s.p and rest(s.p)['hand'+s.q]
LOOSE=((8,14,8),(14,22,12),(20,26,14),(24,28,14))
GRIP=((62,78,40),(76,82,45),(80,84,46),(84,80,42)); THUMB=(-52,8,63,24.5) # the thumb lies on the first finger and points at the guard, the other fingers close around the bar of the grip
FLAT=((6,8,5),(8,10,6),(9,11,6),(10,12,7))
OPEN=((-11.7, -10.4, -5.8), (-16.9, -3.7, -2.4), (-13.2, -2.9, -4.4), (-14.0, -6.6, 1.8)); OPEN_SIDE=(17.0, -0.7, -12.9, -22.0); OPEN_THUMB=(-48,-19,40,-8) # a referee's flat, open hand: the fingers are straight and lie together, the thumb lies beside them
if __name__=='__main__':
    import look; look.clear(); look.light(); p=Person(**FENCER); H={q:Hand(p,q) for q in ('_r','_l')}; k=0
    for q,c,sp,th in (('_l',LOOSE,3,(6,0,8,6)),('_r',GRIP,0,(20,-25,18,14)),('_r',FLAT,2,(4,0,6,4))):
        h=H[q]; V=h.pose(c,sp,th); R=np.stack([h.x,h.y,h.palm],1); v=(V-h.o)@R; o=np.array([k*.24,0,0]); look.mesh('h%d'%k,np.stack([v[:,0],-v[:,2],v[:,1]],1)+o,h.F,(.72,.55,.45) if k==0 else (.8,.8,.78)); k+=1
    look.shot([((.24,-3,.05),(.24,0,.05),-.75),((.24,3,.05),(.24,0,.05),-.75),((3,-.6,.3),(.24,0,.05),-.75)],'/tmp/p.jpg',(700,300),12)
