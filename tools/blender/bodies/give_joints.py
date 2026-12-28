"""gives a person of the talk scenes joints that really lie in the arms, hands and fingers, and clothes that bend with them.
Only joints and weights are new: every point, colour and picture of the model stays the same.
It needs Python 3 with numpy and scipy, and python3.13 with Blender's bpy for the weights of the clothes. From this folder, with A=../../../assets:
python3 give_joints.py reyes $A/characters/char_reyes_1968_v2.glb $A/characters/char_reyes_1968_v3.glb
python3 give_joints.py sterling $A/characters/char_marsh_office.glb $A/characters/char_marsh_office_v2.glb
python3 give_joints.py leah $A/characters/char_leah_1968.glb $A/characters/char_leah_1968_v2.glb $A/environment/props/prop_leah_legs.glb"""
import sys,os,json,struct,subprocess,numpy as np
from glb_read import Glb,CT,NC,normals
from scipy.spatial import cKDTree
from scipy.spatial.transform import Rotation
import fingers as fi
HERE=os.path.dirname(os.path.abspath(__file__)); FING=[f'{x}_0{k}' for x in fi.NAMES for k in(1,2,3)]; BUR=dict(index=39.8/22.4,middle=44.6/26.3,ring=41.4/25.7,pinky=32.7/18.1) # first to second finger bone, Buryanov & Kotiuk 2010
def frame(a,b,side):
    y=np.subtract(b,a).astype(float); y/=np.linalg.norm(y); z=np.asarray(side,float); z=z-y*(z@y); z/=np.linalg.norm(z); M=np.eye(4); M[:3,0]=np.cross(y,z); M[:3,1]=y; M[:3,2]=z; M[:3,3]=a; return M
def at(p,R=None): M=np.eye(4); M[:3,3]=p; M[:3,:3]=np.eye(3) if R is None else R; return M
def step(x,a,b): k=np.clip((x-a)/(b-a),0,1); return k*k*(3-2*k)
class Person:
    def __init__(s,src):
        s.g=Glb(src); s.j=s.g.j; s.blob=bytearray(s.g.b); s.M={a:(V,T) for a,V,T in s.g.meshes()}; s.W=s.g.world(); s.names=s.g.names; s.skin=s.j['skins'][0]; s.bones=[]; s.par={}; s.F={}
    def bone(s,name,parent,F): s.bones.append(name); s.par[name]=parent; s.F[name]=F
    def old(s,n): return s.W[s.names.index(n)]
    def add(s,A,kind,comp):
        A=np.asarray(A).astype(CT[comp]); s.blob+=b'\0'*(-len(s.blob)%4); s.j['bufferViews'].append(dict(buffer=0,byteOffset=len(s.blob),byteLength=A.nbytes)); s.blob+=A.tobytes(); acc=dict(bufferView=len(s.j['bufferViews'])-1,componentType=comp,count=len(A),type=kind)
        if kind=='VEC3': acc['min']=A.min(0).tolist(); acc['max']=A.max(0).tolist()
        s.j['accessors'].append(acc); return len(s.j['accessors'])-1
    # --- the hands
    def hands(s,meshes,sides=None):
        s.hand_w={}
        for m in meshes:
            V,T=s.M[m]; U,F,ix,H=fi.hands(V,T); Q=np.zeros((len(U),32))
            for u,f,sel,ring in H:
                side=(sides or {}).get(m) or ('l' if u[ring].mean(0)[0]>0 else 'r'); W,J,info=fi.fit(u,f,ring,side)
                for x,k in BUR.items(): # the knuckle lies deeper in the hand than the skin between the fingers
                    a,b,c=J[x][:3]; J[x][0]=b+(a-b)/np.linalg.norm(a-b)*np.linalg.norm(c-b)*k
                kn=np.array([J[x][0] for x in ('index','middle','ring','pinky')]); wr=s.wrist[side]; n=np.cross(kn[0]-wr,kn[3]-wr); n/=np.linalg.norm(n); n*=1 if side=='l' else -1 # out of the back of the hand
                if (u[ring].mean(0)-kn.mean(0))@n==0: pass
                for i,x in enumerate(('index','middle','ring','pinky')): # the skin over a knuckle bends too
                    a,b=J[x][0],J[x][1]; L=np.linalg.norm(b-a); y=(b-a)/L; t=(u-a)@y/L; r=np.linalg.norm(np.cross(u-a,y),axis=1); k=step(t,-.25,.55)*(1-step(r,.010,.0165)); give=np.minimum(W[:,0],k*W[:,0]); c=1+fi.NAMES.index(x)*3; W[:,0]-=give; W[:,c]+=give
                H1=(fi.graph(u,f)>0).astype(float); import scipy.sparse as sp; H1=H1+sp.eye(len(u)); H1=sp.diags(1/np.asarray(H1.sum(1)).ravel())@H1; W=H1@W; W/=W.sum(1,keepdims=True)
                o=0 if side=='l' else 16; Q[np.ix_(sel,range(o,o+16))]=W
                hb=frame(wr,kn[1:3].mean(0),n); s.F['hand_'+side]=hb; s.par['hand_'+side]='lowerarm_'+side
                for x in fi.NAMES:
                    P=J[x]
                    for k in range(3):
                        y=P[k+1]-P[k]; nn=n
                        if x=='thumb': nn=np.cross(np.cross(kn[0]-P[0],P[3]-P[0]),P[3]-P[0]); nn=nn/np.linalg.norm(nn); nn=-nn if nn@(P[3]-kn[0])<0 else nn # the thumb bends towards the first finger
                        s.F[f'{x}_0{k+1}_{side}']=frame(P[k],P[k+1],nn); s.par[f'{x}_0{k+1}_{side}']='hand_'+side if k==0 else f'{x}_0{k}_{side}'
                s.tip=getattr(s,'tip',{}); s.tip[side]={x:float(np.linalg.norm(J[x][3]-J[x][2])) for x in J}
            s.hand_w[m]=Q[ix]
        for side in 'lr': s.bones+=['hand_'+side]+[f+'_'+side for f in FING]
    # --- the clothes: Blender finds out how much each joint holds
    def heat(s,U,T,J):
        np.savez('/tmp/jw_in.npz',joints=json.dumps({k:[np.asarray(a).tolist(),np.asarray(b).tolist()] for k,(a,b) in J.items()}),names='x',x_v=U,x_t=T); r=subprocess.run(['python3.13',os.path.join(HERE,'weights_in_blender.py'),'/tmp/jw_in.npz','/tmp/jw_out.npz'],capture_output=True,text=True); print(r.stdout.strip()[-120:])
        D=np.load('/tmp/jw_out.npz'); u=D['x_u']; w=D['x']; d,i=cKDTree(u).query(U); w=w[i]; names=str(D['bones']).split(','); bad=w.sum(1)<1e-4
        if bad.any(): good=np.where(~bad)[0]; w[bad]=w[good[cKDTree(U[good]).query(U[bad])[1]]]
        Q=np.zeros((len(U),len(s.bones))); 
        for k,n in enumerate(names): Q[:,s.bones.index(n)]=w[:,k]
        return Q/Q.sum(1,keepdims=True)
    def I(s,n): return s.bones.index(n)
    def one(s,n,**k):
        q=np.zeros((n,len(s.bones)))
        for b,v in k.items(): q[:,s.I(b)]=v
        return q
    def near(s,V,U,Q,k=6):
        d,i=cKDTree(U).query(V,k=k); q=1/(d+2e-3)**2; q/=q.sum(1,keepdims=True); return (Q[i]*q[...,None]).sum(1)
    def soft(s,U,N,Q,arm,r=.022,times=4):
        """cloth that lies on cloth moves with it: mix with the points around that look the same way"""
        tr=cKDTree(U); nb=tr.query_ball_point(U,r)
        for _ in range(times):
            q=np.zeros_like(Q); far=Q[:,arm].sum(1)
            for i,n in enumerate(nb):
                n=np.array(n); d=np.linalg.norm(U[n]-U[i],axis=1); a=np.exp(-(d/(r*.55))**2)*np.clip((N[n]@N[i])+.2,0,1)*(abs(far[n]-far[i])<.5); a[n==i]+=.2; q[i]=(a[:,None]*Q[n]).sum(0)/a.sum()
            Q=q
        return Q
    # --- writing
    def save(s,out,weights):
        j=s.j; keep=[k for k in s.skin['joints']]; have={s.names[k]:k for k in keep}; js=j['nodes']
        for b in s.bones:
            if b not in have: js.append(dict(name=b)); s.names.append(b); have[b]=len(js)-1
        # the family: every joint hangs on its parent, and the rest keeps its place
        for b in s.bones:
            i=have[b]
            for n in js:
                if i in n.get('children',[]): n['children'].remove(i)
        for n in js:
            if n.get('children')==[]: del n['children']
        order=list(s.skin['joints']); W2={}
        def put(i,L): q=np.linalg.norm(L[:3,:3],axis=0); n=js[i]; n.pop('matrix',None); n['translation']=L[:3,3].tolist(); n['rotation']=Rotation.from_matrix(L[:3,:3]/q).as_quat().tolist(); n['scale']=q.tolist()
        parent_of={c:k for k,n in enumerate(js) for c in n.get('children',[])}
        for b in s.bones:
            i=have[b]; p=s.par[b]; k=have[p] if p in have else s.names.index(p); PW=s.F[p] if p in s.F else s.W[k]; js[k].setdefault('children',[]).append(i); put(i,np.linalg.inv(PW)@s.F[b])
            if i not in order: order.append(i)
        s.skin['joints']=order; F={}
        for i in order: n=s.names[i]; F[i]=s.F.get(n,s.W.get(i))
        s.skin['inverseBindMatrices']=s.add(np.stack([np.linalg.inv(F[i]).T.reshape(-1) for i in order]),'MAT4',5126)
        jn=[order.index(have[b]) for b in s.bones]
        for mesh,Q in weights.items():
            o=np.argsort(-Q,axis=1)[:,:4]; q=np.take_along_axis(Q,o,1); q[q<.004]=0; q/=q.sum(1,keepdims=True); k=np.array(jn)[o]; k[q==0]=0
            p=j['meshes'][js[s.names.index(mesh)]['mesh']]['primitives']; assert len(p)==1; p[0]['attributes']['JOINTS_0']=s.add(k,'VEC4',5121); p[0]['attributes']['WEIGHTS_0']=s.add(q,'VEC4',5126)
        s.write(out)
    def write(s,out):
        """leaves out what nobody uses any more"""
        j=s.j; used=set()
        for m in j['meshes']:
            for p in m['primitives']:
                used|=set(p['attributes'].values())|({p['indices']} if 'indices' in p else set())
                for t in p.get('targets',[]): used|=set(t.values())
        for k in j['skins']: used.add(k['inverseBindMatrices'])
        for a in j.get('animations',[]): raise SystemExit('has animations')
        acc=sorted(used); ra={a:i for i,a in enumerate(acc)}; A=[j['accessors'][a] for a in acc]; bv=sorted({x[k] for a in A for x,k in [(a,'bufferView')] if k in a}|{x['sparse'][w]['bufferView'] for x in A if 'sparse' in x for w in('indices','values')}|{im['bufferView'] for im in j.get('images',[]) if 'bufferView' in im}); rb={b:i for i,b in enumerate(bv)}; new=bytearray(); B=[]
        for b in bv:
            v=dict(j['bufferViews'][b]); o=v.get('byteOffset',0); new+=b'\0'*(-len(new)%4); d=s.blob[o:o+v['byteLength']]; v['byteOffset']=len(new); new+=d; B.append(v)
        for a in A:
            if 'bufferView' in a: a['bufferView']=rb[a['bufferView']]
            if 'sparse' in a:
                for w in('indices','values'): a['sparse'][w]['bufferView']=rb[a['sparse'][w]['bufferView']]
        for im in j.get('images',[]):
            if 'bufferView' in im: im['bufferView']=rb[im['bufferView']]
        for m in j['meshes']:
            for p in m['primitives']:
                p['attributes']={k:ra[v] for k,v in p['attributes'].items()}
                if 'indices' in p: p['indices']=ra[p['indices']]
                if 'targets' in p: p['targets']=[{k:ra[v] for k,v in t.items()} for t in p['targets']]
        for k in j['skins']: k['inverseBindMatrices']=ra[k['inverseBindMatrices']]
        j['accessors']=A; j['bufferViews']=B; new+=b'\0'*(-len(new)%4); j['buffers']=[dict(byteLength=len(new))]; J=json.dumps(j,separators=(',',':')).encode(); J+=b' '*(-len(J)%4)
        open(out,'wb').write(struct.pack('<4sII',b'glTF',2,12+8+len(J)+8+len(new))+struct.pack('<I4s',len(J),b'JSON')+J+struct.pack('<I4s',len(new),b'BIN\0')+bytes(new)); print('wrote',out,round(len(new)/1e6,2),'MB')

def chest_stays(s,U,Q,mid=0.0,shoulder=.85,arms=(.085,.05),reach=(.045,.12)):
    """the middle of the chest stays with the chest. The shoulders pull only what lies over them"""
    c3=s.I('spine_03')
    for side in 'lr':
        c=s.I('clavicle_'+side); k=step(abs(U[:,0]-mid),*reach)*shoulder; give=Q[:,c]*(1-k); Q[:,c]-=give; Q[:,c3]+=give
        for b in ('upperarm','lowerarm','hand'): c=s.I(f'{b}_{side}'); k=step(abs(U[:,0]-mid),arms[0],sum(arms)); give=Q[:,c]*(1-k); Q[:,c]-=give; Q[:,c3]+=give
    return Q
def arms(s,A):
    s.wrist={k:np.array(A[k][3],float) for k in 'lr'}
    for side in 'lr':
        k=1. if side=='l' else -1.; c,u,e,w=[np.array(p,float) for p in A[side]]
        s.bone('clavicle_'+side,'spine_03',frame(c,u,(0,1,0))); s.bone('upperarm_'+side,'clavicle_'+side,frame(u,e,(.55*k,-.45,-.7))); s.bone('lowerarm_'+side,'upperarm_'+side,frame(e,w,(.55*k,-.45,-.7)))
def segs(s,A,up):
    J=dict(up)
    for side in 'lr':
        c,u,e,w=[np.array(p,float) for p in A[side]]; J['clavicle_'+side]=(c,u); J['upperarm_'+side]=(u,e); J['lowerarm_'+side]=(e,w); J['hand_'+side]=(w,s.F['hand_'+side][:3,:3]@np.array([0,.08,0])+w)
    return J
def hand_out(s,meshes):
    o={}
    for m in meshes:
        q=np.zeros((len(s.hand_w[m]),len(s.bones)))
        for a,side in enumerate('lr'):
            for i,b in enumerate(['hand']+FING): q[:,s.I(b+'_'+side)]=s.hand_w[m][:,a*16+i]
        o[m]=q
    return o
def spine(s,names,extra={}):
    for b in names: s.bone(b,s.names[s.g.par[s.names.index(b)]],s.old(b))
def reyes(src,out):
    J=json.load(open(os.path.join(HERE,'reyes_joints.json'))); s=Person(src); spine(s,['spine_01','spine_02','spine_03']); A={k:[J['clavicle_'+k][0],J['upperarm_'+k][0],J['lowerarm_'+k][0],J['hand_'+k][0]] for k in 'lr'}; arms(s,A); s.hands(['ReyesHands'])
    up={b:J[b] for b in('spine_01','spine_02','spine_03')}; V,T=s.M['ReyesSuit']; U,F,ix=fi.weld(V,T); Q=chest_stays(s,U,s.heat(U,F,segs(s,A,up))); arm=[s.I(b+'_'+k) for k in 'lr' for b in('lowerarm','hand')]; Q=s.soft(U,normals(U,F),Q,arm); w={'ReyesSuit':Q[ix],**hand_out(s,['ReyesHands'])}
    for k in 'lr': m='ReyesShirtCuff_'+k; w[m]=s.one(len(s.M[m][0]),**{'lowerarm_'+k:.45,'hand_'+k:.55})
    s.save(out,w)
def sterling(src,out):
    s=Person(src); spine(s,['spine_01','spine_02','spine_03'])
    A=dict(l=[(.045,1.345,.030),(.172,1.322,-.028),(.210,1.095,.085),(.157,1.066,.300)],r=[(.000,1.345,.030),(-.172,1.322,-.018),(-.250,1.088,.072),(-.165,1.046,.262)]); arms(s,A); s.hands(['MarshHand_l','MarshHand_r'],{'MarshHand_l':'l','MarshHand_r':'r'})
    S=[s.old(b)[:3,3] for b in('spine_01','spine_02','spine_03','neck_01')]; up={b:(S[i],S[i+1]) for i,b in enumerate(('spine_01','spine_02','spine_03'))}
    V,T=s.M['MarshCoat']; U,F,ix=fi.weld(V,T); Q=chest_stays(s,U,s.heat(U,F,segs(s,A,up)),.01,reach=(.085,.155)); arm=[s.I(b+'_'+k) for k in 'lr' for b in('lowerarm','hand')]; Q=s.soft(U,normals(U,F),Q,arm); w={'MarshCoat':Q[ix],**hand_out(s,['MarshHand_l','MarshHand_r'])}
    late=[]
    for m,(V,T) in s.M.items():
        if m in w or any(x in m for x in('Eye','Hair','Head')): continue
        if 'Button' in m or 'Pin' in m: w[m]=np.repeat(s.near(V.mean(0,keepdims=True),U,Q,12),len(V),0) # a button never bends
        elif 'ShirtCuff' in m: w[m]=s.one(len(V),**{'lowerarm_'+m[-1]:.45,'hand_'+m[-1]:.55})
        elif 'CuffBand' in m: late.append(m)
        elif 'ShirtFront' in m or 'ShirtLeaf' in m or 'ShirtCollar' in m: w[m]=s.one(len(V),spine_03=1.)
        else: w[m]=s.near(V,U,Q)
    # the end of a sleeve goes with its cuff
    for k in 'lr':
        e=np.array(A[k][3]); d=np.linalg.norm(V_:=s.M['MarshCoat'][0]-e,axis=1); g=1-step(d,.085,.15); fore=w['MarshCoat'][:,[s.I(f'{b}_{k}') for b in('lowerarm','hand')]].sum(1)>.5; g=(g*fore)[:,None]; w['MarshCoat']=w['MarshCoat']*(1-g)+g*s.one(len(V_),**{'lowerarm_'+k:.8,'hand_'+k:.2})
    for m in late+['MarshButton.00%d'%i for i in(2,3,4)]+['MarshButtonRim.00%d'%i for i in(2,3,4)]: V=s.M[m][0]; q=s.near(V,s.M['MarshCoat'][0],w['MarshCoat'],8); w[m]=np.repeat(q.mean(0,keepdims=True),len(V),0) if 'Button' in m else q
    s.save(out,w)
def leah(src,out,legs):
    s=Person(src); R=[]; z=-.030
    for b,p,xyz in (('pelvis','root',(0,.925,-.012)),('spine_01','pelvis',(0,1.00,-.030)),('spine_02','spine_01',(0,1.085,-.034)),('spine_03','spine_02',(0,1.175,-.030)),('neck_01','spine_03',(0,1.385,-.012))): s.bone(b,p,at(xyz))
    A=dict(l=[(.022,1.335,.035),(.160,1.312,-.012),(.202,1.098,.078),(.078,1.153,.216)],r=[(-.022,1.335,.035),(-.160,1.312,-.012),(-.196,1.082,.070),(-.084,1.041,.206)]); arms(s,A); s.hands(['LeahHands'],None)
    for k,x in (('l',.074),('r',-.074)):
        s.bone('thigh_'+k,'pelvis',at((x,.860,0.))); s.bone('calf_'+k,'thigh_'+k,at((x,.470,.004))); s.bone('foot_'+k,'calf_'+k,at((x*1.03,.088,-.010))); s.bone('ball_'+k,'foot_'+k,at((x*1.05,.030,.125)))
    for b in('head',): s.bone(b,'neck_01',s.old(b))
    for b in('eye_l','eye_r'): s.bone(b,'head',s.old(b))
    P=lambda b:s.F[b][:3,3]; up={'pelvis':(P('pelvis'),P('spine_01')),'spine_01':(P('spine_01'),P('spine_02')),'spine_02':(P('spine_02'),P('spine_03')),'spine_03':(P('spine_03'),P('neck_01'))}
    V,T=s.M['LeahClothes']; U,F,ix=fi.weld(V,T); G=fi.graph(U,F); n,lab=fi.connected_components(G); c=np.bincount(lab); big=np.argsort(-c); body=big[0]; sl=[b for b in big[1:5] if abs(U[lab==b][:,0].mean())>.1]; skirt=[b for b in big[1:6] if U[lab==b][:,1].min()<.55][0]
    card=np.isin(lab,[body]+sl); mp=-np.ones(len(U),int); mp[card]=np.arange(card.sum()); f=mp[F[card[F[:,0]]]]; Uc=U[card]; q=s.heat(Uc,f,segs(s,A,up)); lc=lab[card]
    for b in sl: # a sleeve is only an arm, and a chest is no arm
        m=lc==b; k='l' if Uc[m][:,0].mean()>0 else 'r'
        for x in ('spine_01','spine_02','pelvis','lowerarm_'+('r' if k=='l' else 'l'),'hand_'+('r' if k=='l' else 'l'),'upperarm_'+('r' if k=='l' else 'l')): q[m,s.I(x)]=0
    m=lc==body
    for x in ('lowerarm_l','hand_l','lowerarm_r','hand_r'): q[m,s.I(x)]=0
    q+=1e-9; q/=q.sum(1,keepdims=True); q=chest_stays(s,Uc,q); N=normals(Uc,f); q=s.soft(Uc,N,q,[s.I(b+'_'+k) for k in 'lr' for b in('lowerarm','hand')])
    for k in 'lr': # the end of a sleeve goes half with the hand
        w0=np.array(A[k][3]); e0=np.array(A[k][2]); y=(w0-e0)/np.linalg.norm(w0-e0); t=(Uc-w0)@y; d=np.linalg.norm(Uc-w0-np.outer(t,y),axis=1); is_sl=np.isin(lc,[b for b in sl if (U[lab==b][:,0].mean()>0)==(k=='l')]); a=(step(t,-.075,-.005)*(d<.07)*is_sl)[:,None]; q=q*(1-a)+a*s.one(len(Uc),**{'lowerarm_'+k:.45,'hand_'+k:.55}); b=(step(t,-.13,-.07)*(t<.05)*(d<.075)*is_sl)[:,None]*(1-a); q=q*(1-b)+b*s.one(len(Uc),**{'lowerarm_'+k:1.})
    Q=np.zeros((len(U),len(s.bones))); Q[card]=q; rest=~card; tb=Uc[m]; qb=q[m]; Q[rest]=s.near(U[rest],tb,qb)
    k=lab==skirt; y=U[k][:,1]; x=U[k][:,0]; w=.94*(1-step(y,.58,.86)); left=step(x,-.085,.085); S=s.one(k.sum(),pelvis=1.); S[:,s.I('pelvis')]=1-w; S[:,s.I('thigh_l')]=w*left; S[:,s.I('thigh_r')]=w*(1-left); Q[k]=S # the skirt goes with the legs, most at its hem
    out_w={'LeahClothes':Q[ix],**hand_out(s,['LeahHands'])}; HV=s.M['LeahHair'][0]; out_w['LeahHair']=s.one(len(HV),head=1.); 
    for e in 'lr': out_w['LeahEye_'+e]=s.one(len(s.M['LeahEye_'+e][0]),**{'eye_'+e:1.})
    FV=s.M['LeahFace'][0]; y=FV[:,1]; h=step(y,1.415,1.485); nk=step(y,1.345,1.410); q=s.one(len(FV)); q[:,s.I('head')]=h; q[:,s.I('neck_01')]=(1-h)*nk; q[:,s.I('spine_03')]=(1-h)*(1-nk); out_w['LeahFace']=q
    out_w['LeahBook']=s.one(len(s.M['LeahBook'][0]),spine_03=1.)
    # her legs come into the same file
    L=Glb(legs); m0=len(s.j['materials']); s.j['materials']+=L.j['materials']; rig=s.names.index('LeahRig')
    for nm,k in (('LegLeft','l'),('LegRight','r')):
        n=L.j['nodes'][L.names.index(nm)]; t=np.array(n['translation']); pr=[]
        for p in L.j['meshes'][n['mesh']]['primitives']:
            V=L.acc(p['attributes']['POSITION'])+t; y=V[:,1]; zz=V[:,2]; q=np.zeros((len(V),len(s.bones))); V[:,[0,2]]=(V[:,[0,2]]-t[[0,2]])*(1-.22*step(y,.50,.62))[:,None]+t[[0,2]]; kn=step(y,.44,.50); an=step(y,.075,.115); toe=step(zz,.10,.15)*(1-an)
            q[:,s.I('thigh_'+k)]=kn; q[:,s.I('calf_'+k)]=(1-kn)*an; q[:,s.I('foot_'+k)]=(1-an)*(1-toe); q[:,s.I('ball_'+k)]=(1-an)*toe
            o=np.argsort(-q,axis=1)[:,:4]; ww=np.take_along_axis(q,o,1); ww/=ww.sum(1,keepdims=True); s.late=getattr(s,'late',[]); a=dict(POSITION=s.add(V,'VEC3',5126),NORMAL=s.add(L.acc(p['attributes']['NORMAL']),'VEC3',5126)); s.late.append((a,o,ww)); pr.append(dict(attributes=a,indices=s.add(L.acc(p['indices']).reshape(-1),'SCALAR',5123),material=m0+p['material']))
        s.j['meshes'].append(dict(name='Leah'+nm,primitives=pr)); s.j['nodes'].append(dict(name='Leah'+nm,mesh=len(s.j['meshes'])-1,skin=0)); s.names.append('Leah'+nm); s.j['nodes'][rig]['children'].append(len(s.j['nodes'])-1)
    real=s.write
    def write(o):
        order=[s.names[i] for i in s.skin['joints']]; jn=np.array([order.index(b) for b in s.bones])
        for a,i,ww in s.late: k=jn[i]; k[ww==0]=0; a['JOINTS_0']=s.add(k,'VEC4',5121); a['WEIGHTS_0']=s.add(ww,'VEC4',5126)
        real(o)
    s.write=write; s.save(out,out_w)
if __name__=='__main__': {'reyes':reyes,'sterling':sterling,'leah':leah}[sys.argv[1]](*sys.argv[2:])
