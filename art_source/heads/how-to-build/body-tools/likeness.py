"""Mr. Varga's head gets the line of the man in Keiki's picture 01: python3 likeness.py. Writes varga_face.npz, how far every point of the head moves.
The lines are traced by hand in points of the picture (1344 x 756). The camera is the one of the game in the same moment."""
import sys; from teacher import *; from scipy.optimize import least_squares; from scipy.interpolate import RBFInterpolator
FACE=np.array([(1093.6,358.4),(1091,361.5),(1089.7,364.5),(1088.8,368),(1087.9,371),(1087.2,374),(1087.4,375.6),(1088.4,377.6),(1089.2,379.6),(1089.3,380.6),(1088.8,382.5),(1087.7,385),(1086.7,387.5),(1085.8,389.5),(1085.4,390.8),(1086,392),(1087.5,392.9),(1089.5,393.),(1091.3,393.4),(1092,394.3),(1092,396),(1092.2,397.3),(1092.8,398.2),(1093.2,398.7),(1093.6,399.8),(1094.4,401.),(1095.5,402.6),(1095.2,403.8),(1095.1,405),(1095.8,406.6),(1097.5,407.8),(1100,408.6),(1103,408.6),(1107,408.7),(1110,409.6),(1114,411.2),(1117,412.7),(1119.3,414.)])
HAIR=np.array([(1093.8,357.6),(1094,354),(1096,351.2),(1100,348.8),(1104,347),(1110,345.7),(1116,345),(1122,345.1),(1127,346.5),(1132,348.9),(1136,351.5),(1140,355),(1143.5,360),(1146,366),(1147,371),(1146,377),(1144,382),(1142,386),(1141.2,389.4),(1136,390),(1133.3,388)])
HAIRLINE=np.array([(1093.8,357.6),(1098,355.8),(1102,353.9),(1107,353.7),(1112,354.6),(1114.6,357.2),(1113.6,361),(1112,366),(1111.6,370),(1113.4,373.6),(1114.6,378),(1117,381.6),(1120.2,381)])
EAR=np.array([(1121.6,379),(1121.8,376.4),(1124,374.3),(1126.6,373.7),(1130,374.8),(1132,378),(1132,382),(1130.6,386.4),(1128,390),(1125,392),(1122.4,391),(1121.4,388)])
# points of the body data on the middle line and at the ear, and where they are in the picture
MARKS=[(7122,(1099.1,399.4)),(11760,(1094.4,390.3)),(983,(1090.3,363.2)),(251,(1088.6,368.6)),(244,(1088.0,370.8)),(5320,(1087.2,374.2)),(227,(1088.3,377.6)),(136,(1089.3,380.5)),(131,(1088.2,383.8)),(164,(1087.1,386.4)),(291,(1086.0,389.2)),(5134,(1085.4,390.7)),(302,(1086.0,392.1)),(307,(1087.4,392.9)),(312,(1089.5,393.1)),(343,(1091.8,394.0)),(5342,(1092.0,395.7)),(362,(1092.1,396.9)),(466,(1092.7,397.9)),(474,(1093.4,398.7)),(513,(1093.5,399.5)),(496,(1093.9,400.4)),(492,(1094.4,401.1)),(491,(1095.4,402.7)),(733,(1095.1,404.8)),(5162,(1095.5,406.2)),(5171,(1097.0,407.6)),(732,(1099.3,408.5)),(780,(1103.,408.6)),(783,(1107.5,408.9)),(12012,(1126.6,373.9)),(12072,(1126.0,391.4)),(12329,(1123.6,392.4)),(12349,(1121.8,391.5)),(12040,(1132.1,381.))]
CR=np.array([[0.469470649957657,0.0,0.882948100566864],[0.0308143980801105,0.999390840530396,-0.0163842644542456],[-0.882410228252411,0.0348994471132755,0.469184637069702]]).T; CO=np.array([-4.1,1.25,2.62]); FOC=378/np.tan(np.radians(44.3/2)); DEPTH=3.62   # in the measure of the club
def proj(W): q=(W-CO)@CR; return np.stack([672+FOC*q[...,0]/-q[...,2],378-FOC*q[...,1]/-q[...,2]],-1)
def ray(px,depth): return CO+CR@np.array([(px[0]-672)/FOC*depth,(378-px[1])/FOC*depth,-depth])
rx=lambda a:np.array([[1,0,0],[0,np.cos(a),-np.sin(a)],[0,np.sin(a),np.cos(a)]]); ry=lambda a:np.array([[np.cos(a),0,np.sin(a)],[0,1,0],[-np.sin(a),0,np.cos(a)]]); rz=lambda a:np.array([[np.cos(a),-np.sin(a),0],[np.sin(a),np.cos(a),0],[0,0,1]])
def fit(p):
    h=p.J['head']; f=[g for g in p.faces('body') if all(p.V[i,1]>h[1]-.17 and abs(p.V[i,0])<.12 for i in g)]; near=np.unique([i for g in f for i in g]); V=p.V-h; idx=np.array([a for a,_ in MARKS]); tg=np.array([b for _,b in MARKS],float)
    pose=lambda x:(ry(x[0])@rx(x[1])@rz(x[2]),ray((x[3],x[4]),DEPTH),x[5]); res=lambda x:((proj(V[idx]*x[5]@pose(x)[0].T+pose(x)[1])-tg)).ravel().tolist()+[(x[0]-.40)*20,(x[2]+.0)*60]
    r=least_squares(res,[.39,-.12,0,1118,390,1.]); R,T,s=pose(r.x); print('he looks',np.degrees(r.x[:3]).round(1),'the head is',s.round(3),'as big; first miss in points',np.abs(np.array(res(r.x)[:-2])).mean().round(2)); C=R.T@CR
    base=V*(1+(s-1)*sm(-.17,-.07,V[:,1]))[:,None]; W=base.copy(); deep=lambda P:-((P@R.T+T-CO)@CR)[:,2]; quads=np.array([g for g in p.faces('body') if len(g)==4]); E=np.concatenate([quads[:,[a,(a+1)%4]] for a in range(4)]); E=np.concatenate([E,E[:,::-1]]); import scipy.sparse as sp; n=len(V); A=sp.csr_matrix((np.ones(len(E)),(E[:,0],E[:,1])),(n,n)); A=sp.diags(1/np.maximum(np.asarray(A.sum(1)).ravel(),1))@A
    calm=lambda D,k:D if k==0 else calm(.4*D+.6*(A@D),k-1)
    face=lambda y:np.interp(y,FACE[:9,1],FACE[:9,0])
    used=np.unique([i for g in f for i in g]); spot=np.searchsorted(used,idx); soft_=lambda W:subdiv(W,f,np.ones((n,1)),2)[0][spot]      # where these points are on the smooth skin that the game shows
    for it in range(18):
        P0=soft_(W); d=tg-proj(P0@R.T+T); m=d*[1,-1]*deep(P0)[:,None]/FOC; S=np.zeros((len(idx),3)); side=np.abs(P0[:,0])>.01
        for i in range(len(idx)):
            B=C[:,:2].T if side[i] else C[:,:2].T[:,1:]; q=np.linalg.lstsq(B,m[i],rcond=None)[0]; S[i]=q if len(q)==3 else [0,*q]
        a=[P0,P0[side]*[-1,1,1]]; b=[S,S[side]*[-1,1,1]]
        if it>3: # the forehead: what the camera sees as its edge lies beside the middle line
            P=proj(W[near]@R.T+T); o=[]
            for y in np.arange(359.5,379,1.6): k=np.abs(P[:,1]-y)<1.1; j=np.argmin(P[k,0]); o.append((near[k][j],P[k,0].min()-face(P[k][j,1])))
            j=np.array([q for q,_ in o]); e=np.array([q for _,q in o]); D=np.zeros((len(j),3)); D[:,2]=-e*deep(W[j])/FOC/C[2,0]*.7; a+=[W[j],W[j]*[-1,1,1]]; b+=[D,D]
        still=np.array([(x,y,z) for x in (-.13,0,.13) for y in (-.17,.20) for z in (-.02,.12)]+[(q*.078,.09,.03) for q in (-1,1)]+[(q*.06,.0,.05) for q in (-1,1)]+[(q*.055,-.06,-.02) for q in (-1,1)]+[(0,.15,.02),(0,.08,.10)]); a=np.concatenate(a+[still]); b=np.concatenate(b+[np.zeros((len(still),3))]); a,k=np.unique(a.round(5),axis=0,return_index=True)
        step=RBFInterpolator(a,b[k],kernel='thin_plate_spline',smoothing=2e-6)(W); step=np.clip(step,-.02,.02)*sm(-.14,-.08,W[:,1])[:,None]; W=W+calm(step,4 if it<8 else 1)
        if it in (0,3,7,13,17): print(it,'miss in points',np.abs(d).mean().round(3),np.abs(d).max().round(2))
    return h,f,near,V,W,(R,T)
def on_head(px,W,f,R,T):
    """points of the picture on the skin of the head, in the frame of the head"""
    from mathutils.bvhtree import BVHTree; from mathutils import Vector; u=np.unique([i for g in f for i in g]); k={int(a):b for b,a in enumerate(u)}; t=BVHTree.FromPolygons(W[u].tolist(),[[k[int(i)] for i in g] for g in f]); o=(CO-T)@R; out=[]
    for q in px:
        d=norm((ray(q,1.)-CO)@R); g=t.ray_cast(Vector(o),Vector(d)); 
        if g[0] is None: g=t.find_nearest(Vector(o+d*np.dot(-o,d)))
        out.append(np.array(g[0]))
    return np.array(out)
if __name__=='__main__':
    p=Person(**VARGA); h,f,near,V,W,(R,T)=fit(p); line=on_head(HAIRLINE,W,f,R,T); o_=(CO-T)@R; u=np.nonzero(np.linalg.norm(W-V,axis=1)>1e-5)[0]; np.savez_compressed('varga_face.npz',at=u.astype(np.int32),move=(W-V)[u].astype(np.float32),hairline=line,hair=HAIR,eye=o_,turn=R,at_=T); print('hairline',[(q*1000).round(0).astype(int).tolist() for q in line]); print('points moved',len(u))
