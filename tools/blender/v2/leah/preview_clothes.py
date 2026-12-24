from cloth import *; from mview import setup; from lib import mat,box; import mathutils
def vmat(name,rough=.85):
    m=bpy.data.materials.new(name); m.use_nodes=True; nt=m.node_tree; b=next(x for x in nt.nodes if x.type=='BSDF_PRINCIPLED'); a=nt.nodes.new('ShaderNodeVertexColor'); a.layer_name='Col'; nt.links.new(a.outputs[0],b.inputs['Base Color']); b.inputs['Roughness'].default_value=rough; return m
if __name__=='__main__':
    bpy.ops.wm.read_factory_settings(use_empty=True); V,X,F,G,T,FT,B,names,W,D=make(); O=build(X,F,G,D,B,W,names); [o.data.materials.append(vmat(o.name)) for o in O]
    keep=lambda f:(X[f][:,2].min()>1.30) or W[f][:,[i for i,n in enumerate(names) if n.startswith(('hand','index','middle','ring','pinky','thumb'))]].sum(1).min()>.25
    fs=[f for f,g in zip(F,G) if g=='body' and keep(f)]; mesh('L',X[:13380],fs,mat('s',color='#C9A48C',rough=.7)); b=box('book',BOOK['size'],(0,0,0),mat('b',color='#20262E',rough=.6),.002); b.data.transform(mathutils.Matrix.Translation(tuple(BOOK['c']))@mathutils.Matrix.Rotation(math.radians(BOOK['tilt']),4,'X'))
    for v,cam in dict(pov=((0,-1.45,1.18),(0,0,1.18),44),face=((0,-.75,1.50),(0,-.05,1.515),24)).items(): [bpy.data.objects.remove(o) for o in list(bpy.data.objects) if o.type in('LIGHT','CAMERA')]; setup(cam=cam,res=(900,900),samples=12,out=f'/tmp/leah/{v}.png')
    from PIL import Image
    o=Image.new('RGB',(1800,900)); o.paste(Image.open('/tmp/leah/pov.png').convert('RGB'),(0,0)); o.paste(Image.open('/tmp/leah/face.png').convert('RGB'),(900,0)); o.save('/tmp/leah/a.png')
