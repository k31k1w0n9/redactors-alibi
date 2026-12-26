import sys; sys.path[:0]=['/home/user/work/src6','/home/user/work/src','/home/user/work/src2']
from parts import *; import hair_up
bpy.ops.wm.read_factory_settings(use_empty=True); o,_=hair_up.build(); store('hairup',[q for q in bpy.data.objects if q.name.startswith('MarshHair')]); print('stored',[q.name for q in bpy.data.objects])
