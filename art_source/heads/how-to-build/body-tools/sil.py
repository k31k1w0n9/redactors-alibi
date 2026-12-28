"""the outline of a body in the picture of the still, before any cloth: python3 sil.py hale|sterling"""
import sys,json,importlib; from posed import *; from garment import normals; from PIL import Image,ImageDraw
from bcloth import PAR
D=json.load(open('/tmp/sc/scene.json')); M4=lambda a:np.vstack([np.array(a).reshape(4,3).T,[0,0,0,1]])
CAM=np.linalg.inv(M4(D['cam'])); FY=378/np.tan(np.radians(D['fov'])/2)
def proj(V):
    q=V@CAM[:3,:3].T+CAM[:3,3]; z=-q[:,2]; return np.stack([672+FY*q[:,0]/z,378-FY*q[:,1]/z],1),z
def bones(who,p,old):
    """the old turns with the new joints"""
    P={b:M4(m) for b,m in D[who]['bones'].items()}; R0=rest(old); R=rest(p); O={}
    for b in BODY:
        if b=='pelvis': O[b]=P[b].copy(); O[b][:3,3]=P[b][:3,3]; continue
        a=PAR[b]; l=np.linalg.inv(R0[a])@R0[b]; now=np.linalg.inv(P[a])@P[b]; turn=now[:3,:3]@l[:3,:3].T; n=np.linalg.inv(R[a])@R[b]; m=np.eye(4); m[:3,:3]=turn@n[:3,:3]; m[:3,3]=n[:3,3]; O[b]=O[a]@m
    return O
def draw(who,p,P,out=.007,s=3,box=None):
    R=rest(p); V=move(p.V,p.W,R,P); F=[f for f in p.faces('helper-tights')]; H=[f for f in p.faces('body')]; T=np.array([t for f in F for t in ((f[0],f[1],f[2]),(f[0],f[2],f[-1]))]); N=normals(V,T); V1=V+N*out; A=M4(D[who]['at']); w=lambda v:proj(v@A[:3,:3].T+A[:3,3])
    im=Image.new('RGB',(1344*s,756*s),(40,50,60)); d=ImageDraw.Draw(im); a,z=w(V1); n=norm3(N@A[:3,:3].T); L=np.array([.35,.75,.55]); L=L/np.linalg.norm(L)
    todo=[(z[t].mean(),t,a,n) for t in T]; ah,zh=w(V); todo+=[(zh[f].mean(),f,ah,None) for f in H if all(k<.0 for k in [0])]
    for q,t,a_,n_ in sorted(todo,key=lambda x:-x[0]): c=int(110+130*max(0,float(n_[t].mean(0)@L))); d.polygon([tuple(a_[i]*s) for i in t],fill=(c,c,c))
    return im
norm3=lambda n:n/np.maximum(np.linalg.norm(n,axis=-1,keepdims=True),1e-12)
REF=Image.open('/mnt/project-files/redactors-alibi/look/keiki-pictures-dec-26/01_fencing-club-hall.jpg').convert('RGB')
def grid_on(im,b,s):
    d=ImageDraw.Draw(im)
    for x in range((b[0]//20+1)*20,b[2],20): d.line([((x-b[0])*s,0),((x-b[0])*s,im.size[1])],fill=(120,60,60)); d.text(((x-b[0])*s+1,0),str(x),fill=(255,255,0))
    for y in range((b[1]//20+1)*20,b[3],20): d.line([(0,(y-b[1])*s),(im.size[0],(y-b[1])*s)],fill=(120,60,60)); d.text((0,(y-b[1])*s+1),str(y),fill=(255,255,0))
    return im
if __name__=='__main__':
    import person; who=sys.argv[1]; s=2; old=Person(**person.FENCER_3); K={'hale':((260,290,620,710),(215,300,575,720)),'sterling':((610,250,900,588),(540,245,830,583))}[who]
    new=Person(**getattr(person,who.upper())); L=[grid_on(REF.crop(K[0]).resize(((K[0][2]-K[0][0])*s,(K[0][3]-K[0][1])*s),3),K[0],s)]
    for p in (old,new): L.append(grid_on(draw(who,p,bones(who,p,old),s=s).crop([k*s for k in K[1]]),K[1],s))
    o=Image.new('RGB',(sum(i.size[0] for i in L),L[0].size[1])); x=0
    for i in L: o.paste(i,(x,0)); x+=i.size[0]
    o.save(f'/tmp/sil_{who}.png')
