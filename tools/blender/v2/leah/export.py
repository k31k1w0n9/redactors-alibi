"""Leah for the game: char_leah_1968.glb (she stands and holds the case book) and prop_leah_hands.glb (her arms, putting the book down)."""
from head import *; from preview_clothes import vmat; import mathutils,os,sys
OUT='/home/user/leah/glb'; os.makedirs(OUT,exist_ok=True); face(OUT+'/leah_face.png'); eye(OUT+'/leah_eye.png'); NB=13380
hand_names=('hand','index','middle','ring','pinky','thumb')
def biggest(o):
    """keeps the largest piece of a sleeve. A crumb of wool can stay on the other side of the book"""
    import bmesh; bm=bmesh.new(); bm.from_mesh(o.data); todo=set(bm.verts); parts=[]
    while todo:
        q=[todo.pop()]; part=[]
        while q:
            v=q.pop(); part.append(v)
            for e in v.link_edges:
                w=e.other_vert(v)
                if w in todo: todo.discard(w); q.append(w)
        parts.append(part)
    parts.sort(key=len); print(o.name,'pieces',[len(x) for x in parts]); [bmesh.ops.delete(bm,geom=x,context='VERTS') for x in parts[:-1]]; bm.to_mesh(o.data); bm.free()
def cut(o,r):
    md=o.modifiers.new('d','DECIMATE'); md.ratio=r; bpy.context.view_layer.objects.active=o; bpy.ops.object.modifier_apply(modifier='d')
def join(name,O):
    bpy.ops.object.select_all(action='DESELECT'); [o.select_set(True) for o in O]; bpy.context.view_layer.objects.active=O[0]; bpy.ops.object.join(); O[0].name=O[0].data.name=name; return O[0]
def skinmesh(name,X,F,G,W,names,keep,shapes=()):
    fs=[f for f,g in zip(F,G) if g=='body' and keep(f)]; ix=np.unique(np.concatenate(fs)); re=np.full(len(X),-1); re[ix]=np.arange(len(ix)); o=mesh(name,X[ix],[tuple(re[f]) for f in fs]); [setattr(f,'use_smooth',True) for f in o.data.polygons]
    frontuv(o,lambda q:np.c_[np.where(q[:,2]>1.32,(q[:,0]+S/2)/S,.62),np.where(q[:,2]>1.32,np.clip((q[:,2]-Z0)/S+.5,.012,.99),.62)])
    if shapes:
        o.shape_key_add(name='Basis')
        for n,d in shapes: k=o.shape_key_add(name=n); k.data.foreach_set('co',(X[ix]+d[ix]).astype('f4').ravel())
    return o
def book(pose=None):
    """the case book: dark cloth, red spine, a paper label"""
    w,t,h=BOOK['size']; O=[]
    def bx(n,s,c,col): bpy.ops.mesh.primitive_cube_add(size=1); o=bpy.context.object; o.name=n; o.data.transform(mathutils.Matrix.Diagonal((*s,1))); o.data.transform(mathutils.Matrix.Translation(c)); bv=o.modifiers.new('b','BEVEL'); bv.width=.0012; bv.segments=2; bpy.context.view_layer.objects.active=o; bpy.ops.object.modifier_apply(modifier='b'); paint(o,np.tile(rgb(col),(len(o.data.vertices),1))); O.append(o)
    bx('a',(w,.0032,h),(0,-t/2+.0016,0),'#1D2A36'); bx('b',(w,.0032,h),(0,t/2-.0016,0),'#1D2A36'); bx('c',(w-.012,t-.0064,h-.012),(.003,0,0),'#CDBE9F'); bx('d',(.034,t+.0012,h+.0008),(-w/2+.0165,0,0),'#7E1F20'); bx('e',(.112,.0006,.066),(.014,-t/2-.0002,.052),'#D8CBAE'); bx('f',(.090,.0006,.0026),(.014,-t/2-.0006,.062),'#1B1B1E'); bx('g',(.062,.0006,.0026),(.014,-t/2-.0006,.050),'#1B1B1E'); bx('h',(.040,.0006,.0026),(.014,-t/2-.0006,.038),'#7E1F20')
    o=join('CaseBook',O); o.data.materials.append(vmat('CaseBook',.7)); o.data.transform(pose if pose is not None else mathutils.Matrix()); return o
def bones(D,B):
    a=bpy.data.armatures.new('LeahRig'); r=bpy.data.objects.new('LeahRig',a); bpy.context.scene.collection.objects.link(r); bpy.context.view_layer.objects.active=r; bpy.ops.object.mode_set(mode='EDIT')
    hp=(D['head']@np.append(B['head']['h'],1))[:3]
    for n,h,t,p in (('root',(0,0,0),(0,0,.3),None),('chest',(0,0,.98),(0,0,1.30),'root'),('head',tuple(hp),tuple(hp+[0,0,.15]),'chest'),('eye_l',tuple(EC[0]),tuple(EC[0]+[0,0,.02]),'head'),('eye_r',tuple(EC[1]),tuple(EC[1]+[0,0,.02]),'head')):
        b=a.edit_bones.new(n); b.head=h; b.tail=t; b.roll=0; b.parent=a.edit_bones[p] if p else None
    bpy.ops.object.mode_set(mode='OBJECT'); return r
def weigh(o,r,fn):
    co=np.array([v.co for v in o.data.vertices])
    for n,w in fn(co).items():
        g=o.vertex_groups.new(name=n)
        for i,k in enumerate(np.broadcast_to(w,len(co))):
            if k>.001: g.add([i],float(k),'REPLACE')
    o.parent=r; m=o.modifiers.new('Armature','ARMATURE'); m.object=r
def save(f,**k):
    [o.data.validate() for o in bpy.data.objects if o.type=='MESH' and not o.data.shape_keys]
    bpy.ops.object.select_all(action='SELECT'); bpy.ops.export_scene.gltf(filepath=f,export_format='GLB',use_selection=True,export_animations=False,export_yup=True,export_tangents=False,export_image_format='AUTO',export_vertex_color='MATERIAL',**k); print(f,round(os.path.getsize(f)/1e6,2),'MB','tris',sum(len(o.data.loop_triangles) if o.data.calc_loop_triangles() is None else 0 for o in bpy.data.objects if o.type=='MESH'))
def clothes(X,F,G,D,B,W,names): return build(X,F,G,D,B,W,names)
if 'stand' in sys.argv:
    bpy.ops.wm.read_factory_settings(use_empty=True); V,X,F,G,T,FT,B,names,W,D=make(); ch=[i for i,n in enumerate(names) if n.startswith(hand_names)]
    O=build(X,F,G,D,B,W,names); [biggest(o) for o in O if o.name.startswith('LeahSleeve')]; [cut(o,r) for o,r in zip(O,(.28,.35,.35,.25,.5,.3))]; cl=join('LeahClothes',O); cl.data.materials.clear(); cl.data.materials.append(vmat('LeahClothes',.85))
    hr=hair(X,F,G,W,names); cut(hr,.75); hr=join('LeahHair',[hr,pencil()]); hr.data.materials.clear(); hr.data.materials.append(vmat('LeahHair',.55))
    s=H/1.6054; RH=D['head'][:3,:3]; dl=lambda L:sum(tgt(n)*k for n,k in L)*s@RH.T; sh=[('blink',dl([(E+'eye-left-closure',1.),(E+'eye-right-closure',1.)])),('talk',dl([(E+'mouth-open',.22)])),('smile',dl([(E+'mouth-corner-puller',.45)]))]
    keepf=lambda f:X[f][:,2].min()>1.30; arm=W[:,ch].sum(1)>.2
    for s_ in 'lr':                      # the skin goes 5 cm into the sleeve, so that no gap shows in the cuff
        E_,Wr_=((D[n]@np.append(B[n]['h'],1))[:3] for n in('lowerarm_'+s_,'hand_'+s_)); u_=norm(Wr_-E_); arm|=(W[:,[names.index('lowerarm_'+s_)]+ch].sum(1)>.5)&((X[:len(W)]-Wr_)@u_>-.055)&(np.linalg.norm(X[:len(W)]-Wr_,axis=1)<.12)
    keeph=lambda f:arm[f].all() and X[f][:,2].max()<1.30
    fc=skinmesh('LeahFace',X[:NB],F,G,W,names,keepf,sh); fc.data.materials.append(tmat('LeahFace',OUT+'/leah_face.png',.72)); hn=skinmesh('LeahHands',X[:NB],F,G,W,names,keeph); hn.data.materials.append(bpy.data.materials['LeahFace'])
    ey=eyes(X,F,G,OUT+'/leah_eye.png'); EC=[np.array(o.location) for o in ey]
    for o in ey: o.data.transform(mathutils.Matrix.Translation(o.location)); o.location=(0,0,0)
    bk=book(mathutils.Matrix.Translation(tuple(BOOK['c']))@mathutils.Matrix.Rotation(math.radians(BOOK['tilt']),4,'X')); bk.name='LeahBook'
    r=bones(D,B); hw=lambda c:sm(1.375,1.445,c[:,2]-.25*np.maximum(0,-.09-c[:,1])*(c[:,2]<1.46)); hd=lambda c:dict(head=np.where(c[:,2]>1.43,1.,hw(c)),chest=1-np.where(c[:,2]>1.43,1.,hw(c)))
    weigh(fc,r,hd); weigh(hr,r,lambda c:dict(head=1.)); weigh(ey[0],r,lambda c:dict(eye_l=1.)); weigh(ey[1],r,lambda c:dict(eye_r=1.)); up=lambda c:dict(chest=sm(.90,1.02,c[:,2]),root=1-sm(.90,1.02,c[:,2])); weigh(cl,r,up); weigh(hn,r,up); weigh(bk,r,up)
    save(OUT+'/char_leah_1968.glb',export_skins=True,export_morph=True,export_morph_normal=True)
if 'book' in sys.argv:
    bpy.ops.wm.read_factory_settings(use_empty=True); book(); save(OUT+'/prop_case_book.glb')
