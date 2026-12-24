from head import *; from preview_clothes import vmat; from mview import setup; from lib import mat,box; import mathutils,sys
bpy.ops.wm.read_factory_settings(use_empty=True); V,X,F,G,T,FT,B,names,W,D=make(); full='full' in sys.argv
O=build(X,F,G,D,B,W,names) if full else []; hr=hair(X,F,G,W,names); O+=[hr,pencil()]; [o.data.materials.append(vmat(o.name)) for o in O]; hr.data.materials[0].node_tree.nodes['Principled BSDF'].inputs['Roughness'].default_value=.6
face('/tmp/leah/face_tex.png'); eye('/tmp/leah/eye_tex.png'); eyes(X,F,G,'/tmp/leah/eye_tex.png')
hands=[i for i,n in enumerate(names) if n.startswith(('hand','index','middle','ring','pinky','thumb'))]; keep=lambda f:(X[f][:,2].min()>1.30) or W[f][:,hands].sum(1).min()>.25
o=mesh('LeahFace',X[:13380],[f for f,g in zip(F,G) if g=='body' and keep(f)]); [setattr(f,'use_smooth',True) for f in o.data.polygons]; frontuv(o,lambda q:np.c_[np.where(q[:,2]>1.40,(q[:,0]+S/2)/S,.62),np.where(q[:,2]>1.40,(q[:,2]-Z0)/S+.5,.62)]); o.data.materials.append(tmat('LeahFace','/tmp/leah/face_tex.png',.7)); sb=o.modifiers.new('s','SUBSURF'); sb.levels=sb.render_levels=1
if full: b=box('book',BOOK['size'],(0,0,0),mat('b',color='#20262E',rough=.6),.002); b.data.transform(mathutils.Matrix.Translation(tuple(BOOK['c']))@mathutils.Matrix.Rotation(math.radians(BOOK['tilt']),4,'X'))
for v,cam in dict(pov=((0,-1.45,1.18),(0,0,1.24),44),face=((0.10,-.75,1.52),(0,-.05,1.555),25)).items(): [bpy.data.objects.remove(o) for o in list(bpy.data.objects) if o.type in('LIGHT','CAMERA')]; setup(cam=cam,res=(900,900),samples=16,out=f'/tmp/leah/{v}.png')
o=Image.new('RGB',(1800,900)); o.paste(Image.open('/tmp/leah/pov.png').convert('RGB'),(0,0)); o.paste(Image.open('/tmp/leah/face.png').convert('RGB'),(900,0)); o.save('/tmp/leah/a.png')
