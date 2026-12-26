from body import *; import sys,pickle,time
COL=dict(shirt=A(.62,.645,.66),vest=A(.150,.160,.180),trousers=A(.175,.170,.160),shoes=A(.150,.098,.070),skin=A(.73,.565,.465))
def pose(name,vox):
    C=Clothes(SIT if name=='sit' else STAND,name=='sit'); lo,hi=((-.34,0,-.68),(.34,1.16,.22)) if name=='sit' else ((-.32,0,-.24),(.32,1.56,.22)); fs=dict(shirt=C.shirt,vest=C.vest,trousers=C.trousers,shoes=C.shoes,collar=C.collar); out={}
    if name=='sit': f0=C.shirt
    B=dict(shirt=(lo if name=='sit' else (-.32,1.0,-.24),hi,vox),vest=((-.26,.45 if name=='sit' else .84,-.36 if name=='sit' else -.2),(.26,1.12 if name=='sit' else 1.52,.2),vox*.8),trousers=(lo,(.34,.80 if name=='sit' else 1.08,.22),vox),shoes=(lo,(.34,.13,.22),vox*.55),collar=((-.13,.98 if name=='sit' else 1.38,-.30 if name=='sit' else -.14),(.13,1.13 if name=='sit' else 1.53,.02 if name=='sit' else .12),min(vox*.42,.0021)))
    for k,(a,b,h) in B.items():
        v,n,f=surface(fs[k],a,b,h); over=dict(shirt=['vest','trousers'],trousers=['vest','shoes'],shoes=['trousers'],vest=[],collar=[])[k]; hid=np.zeros(len(v),bool)
        for o in over: hid|=fs[o](v)<-.004
        v,n,f=drop(v,n,f,hid); ao=shade(v,n,list(fs.values())); c=np.repeat(COL['shirt' if k=='collar' else k][None],len(v),0)
        if k=='shoes': c=np.where((v[:,1]<.0215)[:,None],c*.45,c)
        out[k]=(v,n,f,c,ao); print(name,k,len(v),len(f))
    return out,C,fs
def uvs(name,k,v,C):
    """the knitted pattern goes around the body: x, z and height in the measure of the body"""
    J=C.J
    if k!='vest': return np.zeros((len(v),2)),np.zeros((len(v),2))
    a=Frame(J['pel'],J['chest'])(v); return a[:,[0,2]],np.c_[a[:,1],np.zeros(len(v))]
def leg_weights(v):
    """hips, right thigh, left thigh, the shin of its own side"""
    x,y=v[:,0],v[:,1]; r=sm(-.022,.022,x); leg=sm(.945,.80,y); shin=sm(.545,.455,y); W=np.c_[1-leg,leg*r*(1-shin),leg*(1-r)*(1-shin),leg*shin]; B=np.c_[np.zeros(len(v)),np.ones(len(v)),np.full(len(v),2),np.where(x>0,3,4)]; return B.astype(int),W
def arm(k):
    """a straight sleeve along y with its cuff. It bends at the elbow"""
    C=Clothes(dict(sho=A(0,0,0),elb=A(0,.29,0),wri=A(0,.56,0)),True); r=1.7 if k>0 else 5.1; f=lambda P: C.sleeve(P*[k,1,1],1) if k>0 else C.sleeve(P+0*k,1)
    v,n,q=surface(f,(-.09,-.06,-.09),(.09,.59,.09),.0055); return v,n,q,shade(v,n,[f],((.006,.8),(.015,.6)))
def write(o,name,v,n,rgba,uv,uv2,b,w,f):
    c=np.cross(v[f[:,1]]-v[f[:,0]],v[f[:,2]]-v[f[:,0]]); f=f[:,::-1] if ((c*n[f].mean(1)).sum(1)>0).mean()>.5 else f # Godot wants the front of a face clockwise
    import struct; o.write(struct.pack('<16s2i',name.encode(),len(v),len(f)))
    for a,t in ((v,'<f4'),(n,'<f4'),(rgba,'<f4'),(uv,'<f4'),(uv2,'<f4'),(b,'<i4'),(w,'<f4'),(f,'<i4')): o.write(np.ascontiguousarray(a.astype(t)).tobytes())
def everything(out,vox):
    Z=lambda n: (np.zeros((n,2)),np.zeros((n,2)),np.zeros((n,4),int),np.tile([1.,0,0,0],(n,1)))
    with open(out,'wb') as o:
        for nm in ('sit','stand'):
            D,C,fs=pose(nm,vox)
            if nm=='sit': hands(D,fs)
            pickle.dump(D,open(f'body_{nm}.pkl','wb'))
            for k,(v,n,f,c,ao) in D.items():
                u,u2=uvs(nm,k,v,C); _,_,b,w=Z(len(v))
                if nm=='stand' and k=='trousers': b,w=leg_weights(v)
                if nm=='stand' and k=='shoes':
                    for s,t in ((1,'shoe_r'),(-1,'shoe_l')): vv,nn,ff=drop(np.c_[v,c,ao],n,f,v[:,0]*s<0); write(o,t,vv[:,:3],nn,vv[:,3:],*Z(len(vv)),ff)
                    continue
                write(o,nm+'_'+k,v,n,np.c_[c,ao],u,u2,b,w,f)
        for k,s in (('r',1),('l',-1)):
            v,n,f,ao=arm(s); w=sm(.245,.335,v[:,1]); _,_,b,_=Z(len(v)); b[:,1]=1; write(o,'arm_'+k,v,n,np.c_[np.repeat(COL['shirt'][None],len(v),0),ao],*Z(len(v))[:2],b,np.c_[1-w,w,0*w,0*w],f); print('arm',len(v))
            v,f=hand(k,(9,12,8),3,(4,6,4)); n=normals(v,f); n=-n if (np.cross(v[f[:,1]]-v[f[:,0]],v[f[:,2]]-v[f[:,0]])*(v[f[:,0]]-v.mean(0))).sum()<0 else n; write(o,'hand_'+k,v,n,np.c_[np.repeat(COL['skin'][None],len(v),0),np.ones(len(v))],*Z(len(v)),f)
        H=np.load('varga_head.npz'); t=lambda v: (v-[0,1.385,.02])*[-1,1,-1]; m=np.array([-1,1,-1.]); co=H['co']; z=Z(len(co)); write(o,'head',t(H['v']),H['n']*m,np.c_[H['c'],np.ones(len(co))],np.c_[(co[:,0]*1000+90)/180,(240-(co[:,1]-1.4)*1000)/290],np.c_[co[:,2],0*co[:,2]],z[2],z[3],H['f'])
        z=Z(len(H['hv'])); write(o,'hair',t(H['hv']),H['hn']*m,np.c_[H['hc'],np.ones(len(H['hv']))],H['huv'],z[1],z[2],z[3],H['hf']); z=Z(len(H['gv'])); write(o,'glasses',t(H['gv']),normals(H['gv'],H['gf'])*m,np.ones((len(H['gv']),4)),*z,H['gf'])
        from head import ball
        for k,s in (('r',-1),('l',1)): c,r,V,F_=ball(s,24); z=Z(len(V)); write(o,'eye_'+k,V*r*m,V*m,np.ones((len(V),4)),np.c_[V[:,0]*.5+.5,.5-V[:,1]*.5],np.c_[V[:,2],0*V[:,2]],z[2],z[3],F_); print('eye',k,'at',t(c[None])[0].round(4))
def hands(o,fs):
    J=SIT
    for k,s,cu,th,al,bk,off in (('r',1,(34,46,28),(18,16,12),(-.70,-.26,-.62),(.22,.86,-.46),A(-.006,.012,-.004)),('l',-1,(30,40,26),(10,12,10),(.58,-.50,-.62),(-.40,.62,-.67),A(.006,-.014,.002))):
        v,f=hand(k,cu,2,th); w=mir(J['wri'],s)+off; v=place(v,w,al,bk); n=normals(v,f); n=-n if (np.cross(v[f[:,1]]-v[f[:,0]],v[f[:,2]]-v[f[:,0]])*(v[f[:,0]]-v.mean(0))).sum()<0 else n; o['hand_'+k]=(v,n,f,np.repeat(COL['skin'][None],len(v),0),shade(v,n,[fs['trousers'],fs['shirt']]))
if __name__=='__main__': t=time.time(); everything(sys.argv[1],float(sys.argv[2])); print(round(time.time()-t,1),'s')
