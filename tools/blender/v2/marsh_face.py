"""moves the MakeHuman head to the face in target picture 3. Every feature move is solved as a left-right symmetric 3D move."""
from marsh import *
Z0=1.40
def scale_head(c,S=1.10,down=.017): 
    pv=np.array([0,-.03,Z0]); k=smooth(1.385,1.47,c[:,2])[:,None]; q=pv+(c-pv)*(1+(S-1)*k); q[:,2]-=down*k[:,0]; return q
px=lambda x,y:(380+x/6,215+y/6)
# name: (picture pixel, my pixel) on the 960x900 grid; pairs share a name with l/r (viewer left/right)
LM=dict(
 eo=(((470,470),(528,388)),((778,471),(792,392))), ei=(((585,488),(602,398)),((688,486),(712,400))),
 et=(((525,449),(565,372)),((732,452),(752,376))), eb=(((525,494),(565,405)),((730,494),(752,411))),
 mc=(((552,690),(605,603)),((700,690),(742,605))), wing=(((592,612),(645,512)),None),
 jaw=(((400,735),(400,650)),None), jaw2=(((500,795),(520,728)),None), cheek=(None,((783,500),(810,480))), cheek2=(None,((768,620),(790,600))), jawr=(None,((725,725),(752,690))),
 brow=(((525,400),(545,335)),((735,405),(750,340))))
CE=dict(tip=((690,602),(733,512)),under=((648,628),(690,527)),bridge=((655,470),(690,390)),lipt=((645,664),(695,570)),lipm=((640,692),(690,604)),lipb=((640,724),(690,634)),chin=((628,812),(690,742)),chinf=((640,770),(690,700)))
def lookup(c0,tris_front,q):
    """3D point on the head (before the move) under a pixel of my render"""
    from mathutils.bvhtree import BVHTree
    d=t3.ray(np.array(q)); h=BV.ray_cast(Vector(t3.CAM),Vector(d)); 
    if h[0] is None:
        P=t3.proj(c0); front=(c0[:,1]<-.02); i=np.argmin(((P-q)**2).sum(1)+1e4*~front); return c0[i]
    return np.array(h[0])
BV=None
def solve(c0,F):
    """c0: head as in the grid render (scale 1.12). returns landmark points and moves"""
    global BV
    from mathutils.bvhtree import BVHTree
    BV=BVHTree.FromPolygons([Vector(v) for v in c0],F); A=[];M=[];names=[]
    for n,(l,r) in LM.items():
        eq=[];pt=[];bz=[]
        for s,e in ((-1,l),(1,r)):
            if e is None: continue
            T,Mx=px(*e[0]),px(*e[1]); p=lookup(c0,F,Mx); dep=(p-t3.CAM)@t3.F; a=(T[0]-Mx[0])/t3.f*dep; b=-(T[1]-Mx[1])/t3.f*dep; pt.append((s,p)); eq.append((s*t3.R[0],t3.R[1],a)); bz.append(b/t3.U[2])
        if len(eq)==2: E=np.array(eq); dx,dy=np.linalg.solve(E[:,:2],E[:,2])
        else: dx=eq[0][2]/eq[0][0]*.75; dy=eq[0][2]/eq[0][1]*.25
        q=np.mean([[abs(p[0]),p[1],p[2]] for s,p in pt],0); dz=np.mean(bz); lim=lambda v,m:float(np.clip(v,-m,m))
        for s in (-1,1): A.append([s*q[0],q[1],q[2]]); M.append([s*lim(dx,.025),lim(dy,.03),dz]); names.append(n)
    for n,(T,Mx) in CE.items():
        T,Mx=px(*T),px(*Mx); p=lookup(c0,F,Mx); dep=(p-t3.CAM)@t3.F; a=(T[0]-Mx[0])/t3.f*dep; b=-(T[1]-Mx[1])/t3.f*dep; A.append([0,p[1],p[2]]); M.append([0,float(np.clip(a/t3.R[1],-.05,.05)),b/t3.U[2]]); names.append(n)
    return np.array(A),np.array(M),names
def warp(X,A,M,sig=.030,lam=.02):
    """smooth gaussian warp with a shared average move"""
    g=lambda P,Q:np.exp(-((P[:,None]-Q[None])**2).sum(-1)/(2*sig*sig)); K=g(A,A)+lam*np.eye(len(A)); W=np.linalg.solve(K,M); return X+g(X,A)@W
