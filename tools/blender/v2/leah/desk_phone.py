"""The phone on Hale's own desk: the same phone as in Office 304 without the damage, and the receiver can be lifted."""
import bpy,sys,os
SRC,OUT=sys.argv[-2:]
bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=SRC)
o=[o for o in bpy.data.objects if o.type=='MESH'][0]; [bpy.data.objects.remove(e) for e in list(bpy.data.objects) if e!=o and e.type!='MESH' and False]
bpy.context.view_layer.objects.active=o; o.select_set(True); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.mesh.remove_doubles(threshold=1e-5); bpy.ops.mesh.separate(type='LOOSE'); bpy.ops.object.mode_set(mode='OBJECT')
import numpy as np
hand,base=[],[]
for p in [o for o in bpy.data.objects if o.type=='MESH']:
    v=np.array([p.matrix_world@v.co for v in p.data.vertices]); m={p.data.materials[f.material_index].name for f in p.data.polygons}
    if m&{'ChippedBakelite','DarkGap'}: bpy.data.objects.remove(p); continue
    (hand if v[:,2].min()>.097 and abs(v[:,0]).max()>.08 and 'IvoryBakelite' in m else base).append(p)
def join(n,O):
    bpy.ops.object.select_all(action='DESELECT'); [o.select_set(True) for o in O]; bpy.context.view_layer.objects.active=O[0]; bpy.ops.object.join(); q=O[0]; bpy.ops.object.parent_clear(type='CLEAR_KEEP_TRANSFORM'); bpy.ops.object.transform_apply(location=True,rotation=True,scale=True); q.name=q.data.name=n; bpy.ops.object.shade_smooth_by_angle(angle=.7); return q
b=join('PhoneBase',base); h=join('PhoneHandset',hand); c=sum((v.co for v in h.data.vertices),__import__('mathutils').Vector())/len(h.data.vertices); h.data.transform(__import__('mathutils').Matrix.Translation(-c)); h.location=c
for e in list(bpy.data.objects):
    if e not in (b,h): bpy.data.objects.remove(e)
bpy.ops.object.select_all(action='SELECT'); bpy.ops.export_scene.gltf(filepath=OUT,export_format='GLB',use_selection=True,export_animations=False,export_yup=True); print(OUT,os.path.getsize(OUT),tuple(c),len(hand),len(base))
