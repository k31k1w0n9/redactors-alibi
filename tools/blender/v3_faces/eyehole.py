"""finds the edge of the eye opening as seen from the front: the place for the dark line of the lid"""
import numpy as np; from mathutils.bvhtree import BVHTree; from mathutils import Vector
def opening(V,F,eye,q=.00025):
    c,r=eye; T=BVHTree.FromPolygons(V.tolist(),F.tolist()); X=np.arange(c[0]-.021,c[0]+.021,q); Y=np.arange(c[1]-.014,c[1]+.014,q); M=np.zeros((len(Y),len(X)),bool)
    for i,y in enumerate(Y):
        for j,x in enumerate(X):
            d2=(x-c[0])**2+(y-c[1])**2
            if d2>=r*r: continue
            ze=c[2]-np.sqrt(r*r-d2); h=T.ray_cast(Vector((x,y,-.3)),Vector((0,0,1)),.6)[0]; M[i,j]=h is None or h[2]>ze+.0002
    from scipy.ndimage import label,binary_opening; l,n=label(binary_opening(M,iterations=1)); 
    if not n: return None
    M=l==np.argmax(np.bincount(l.ravel())[1:])+1; ok=np.nonzero(M.any(0))[0]; up=np.array([Y[np.nonzero(M[:,j])[0].max()] for j in ok]); lo=np.array([Y[np.nonzero(M[:,j])[0].min()] for j in ok]); k=np.ones(9)/9; f=lambda a:np.convolve(np.pad(a,4,'edge'),k,'valid'); return X[ok],f(up),f(lo)
