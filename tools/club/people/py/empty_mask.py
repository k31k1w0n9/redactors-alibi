"""a mask with nobody in it: its bib is soft and thick, so on a shelf it gets pushed together under the weight, and on a hook it hangs down. empty_mask.py <shelf|hook> <out.npz>"""
from bcloth import *; import masks as MK; from shapes import grid,ribbon,norm3; from gear import MASK
LEAN=np.radians(float(os.environ.get('LEANS',11))); CHIN=float(os.environ.get('CHIN',.048))    # how far it leans back against the wall, and how high the chin stays above the shelf
def tilt(b): c,s=np.cos(b),np.sin(b); return np.array([[1,0,0],[0,c,-s],[0,s,c]])
NA,NK=201,56
def layers(V):
    R=V.reshape(-1,NA,3); return R[1:NK+1],np.concatenate([R[:1],R[NK+2:][::-1]])   # outside, inside (row 0 = at the net)
def press(how,steps=40,rest_=12,**k):
    M=MK.Mask('club',None,None,MASK['hale']); P=dict(M.parts); V,F=P['bib']; ou,inn=layers(V); mid=(ou+inn)/2; B=tilt(LEAN if how=='shelf' else np.radians(-8.)); sj,si=5,4; jj=np.arange(0,NA,sj); ii=np.r_[np.arange(0,NK-1,si),NK-1]; G=mid[np.ix_(ii,jj)]@B.T; g,f=grid(G,False,False); nr,nc=len(ii),len(jj)
    look_clear(); s=bpy.context.scene; n=steps+rest_; s.frame_start=1; s.frame_end=n; s.gravity=(0,0,-9.8); s.render.fps=30
    def put(nm,v,t): m=bpy.data.meshes.new(nm); m.from_pydata([tuple(map(float,q)) for q in Bl(v)],[],[tuple(int(i) for i in q) for q in t]); m.update(); o=bpy.data.objects.new(nm,m); s.collection.objects.link(o); return o
    def hit(o,inner): o.modifiers.new('hit','COLLISION'); o.collision.thickness_outer=.002; o.collision.thickness_inner=inner; o.collision.cloth_friction=4; o.collision.damping=.6; o.collision.use_culling=True
    o=put('bib',g,f); chin=(np.array([0,-.112,-.078])*MASK['hale']@B.T)[1]; low=g[:,1].min(); floor=chin-CHIN
    if how=='shelf':
        q=put('shelf',np.array([[-.5,0,-.5],[.5,0,-.5],[.5,0,.5],[-.5,0,.5]]),[(0,3,2,1)]); hit(q,.05); q.location=(0,0,low-.004); q.keyframe_insert('location',frame=1); q.location=(0,0,floor); q.keyframe_insert('location',frame=steps); print('shelf from',round(low,3),'to',round(floor,3))
    w,wf=P['wire']; c=np.array([0,MK.MID,-.03]); nn=normals(w,wf); wf=wf if ((w-c)*nn).sum()>0 else wf[:,::-1]; (hit(put('wire',(c+(w-c)*.975)@B.T,wf),.01) if k.get('wire',1) else None)
    vg=o.vertex_groups.new(name='pin'); m=np.abs(np.linspace(-1,1,nc))
    for a in range(nr):
        for b in range(nc):
            p=max(sm(2.2,.8,a),sm(.975,1.,m[b])*.0); 
            if p>0: vg.add([a*nc+b],float(p),'REPLACE')
    c=o.modifiers.new('cloth','CLOTH'); a=c.settings; a.quality=7; a.mass=k.get('mass',.9); a.air_damping=3.; a.bending_model='ANGULAR'; a.tension_stiffness=a.compression_stiffness=k.get('stiff',60.); a.shear_stiffness=k.get('shear',20.); a.bending_stiffness=k.get('bend',30.); a.tension_damping=a.compression_damping=a.shear_damping=15.; a.bending_damping=4.; a.vertex_group_mass='pin'; a.pin_stiffness=1.; a.effector_weights.gravity=1.
    b=c.collision_settings; b.use_collision=True; b.distance_min=.0035; b.collision_quality=5; b.use_self_collision=bool(k.get('own',1)); b.self_distance_min=.0050 if how=='shelf' else .003; b.self_friction=6; c.point_cache.frame_start=1; c.point_cache.frame_end=n; t0=time.time()
    for x in range(1,n+1):
        s.frame_set(x)
        if x%13==0: print(x,round(time.time()-t0,1),flush=True)
    e=o.evaluated_get(bpy.context.evaluated_depsgraph_get()); me=e.to_mesh(); v=np.empty(len(me.vertices)*3,np.float32); me.vertices.foreach_get('co',v); e.to_mesh_clear(); v=v.reshape(-1,3); v=np.stack([v[:,0],v[:,2],-v[:,1]],1).astype(float); print(how,'seconds',round(time.time()-t0,1),'lowest',v[:,1].min().round(4),flush=True)
    # back to all points, and thick again
    from scipy.interpolate import RectBivariateSpline as Sp; Q=v.reshape(nr,nc,3); new=np.stack([Sp(ii,jj,Q[...,d],kx=3,ky=3)(np.arange(NK),np.arange(NA)) for d in range(3)],-1); nrm=norm3(np.cross(np.gradient(new,axis=0),np.gradient(new,axis=1))); old=norm3(np.cross(np.gradient(mid,axis=0),np.gradient(mid,axis=1))); hi,lo=((ou-mid)*old).sum(-1,keepdims=True),((inn-mid)*old).sum(-1,keepdims=True); keep=sm(3.5,1.,np.arange(NK))[:,None,None]
    O=(new+nrm*hi)*(1-keep)+(ou@B.T)*keep; I=(new+nrm*lo)*(1-keep)+(inn@B.T)*keep; edge=(O[-1]+I[-1])/2+norm3(new[-1]-new[-2])*.0012; rows=np.concatenate([I[:1],O,edge[None],I[::-1][:-1]]); out=rows.reshape(-1,3)
    if how=='shelf': out[:,1]=np.maximum(out[:,1],floor+.0004)
    return out@B,F,floor,M
def slack(M):
    """the rubber strap has nothing to hold: it hangs down a little. The soft tongue springs forward, because no head pushes it back"""
    k=np.array(MASK['hale']); c=np.array([0,.030,0]); t=np.linspace(-1,1,41); pa=np.stack([t*.0955,.030-.036*(1-np.abs(t)**2.2),.012+.060*(1-np.abs(t)**2.4)],1); T=norm3(np.gradient(pa,axis=0)); up=np.array([0,1,0.])-.15*np.stack([0*t,0*t,(1-t**2)],1); n=norm3(np.cross(T,up)); n*=np.sign((n*np.array([0,0,1.])).sum(1).mean()); S=ribbon(pa,n,.030,.0024)
    V,F=dict(M.parts)['tongue']; V=(V-c)/k+c; h=np.array([0,.157,.022]); d=np.clip((h[1]-V[:,1])/.125,0,1); a=np.radians(30.)*d**.8; z,y=V[:,2]-h[2],V[:,1]-h[1]; V2=V.copy(); V2[:,2]=h[2]+z*np.cos(a)+y*np.sin(a); V2[:,1]=h[1]+y*np.cos(a)-z*np.sin(a); return ((S[0]-c)*k+c,S[1]),((V2-c)*k+c,F)
if __name__=='__main__':
    e=lambda n,d: float(os.environ.get(n,d)); V,F,floor,M=press(sys.argv[1],bend=e('BEND',30),stiff=e('STIFF',60),shear=e('SHEAR',20),wire=e('WIRE',1),own=e('OWN',0)); S,T=slack(M); np.savez(sys.argv[2],V=V,F=F,floor=floor,strap=S[0],strapF=S[1],tongue=T[0],tongueF=T[1])
