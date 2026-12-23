"""builds Marsh from parts and keeps finished parts on disk, so that one part can be changed without the others"""
from pv import *; import os,sys,pickle
PD='/tmp/mm/parts/'; os.makedirs(PD,exist_ok=True)
def store(name,obs):
    L=[]
    for o in obs:
        me=o.data; L.append(dict(name=o.name,co=np.array([o.matrix_world@v.co for v in me.vertices]),F=[tuple(p.vertices) for p in me.polygons],uv=np.array([d.uv for d in me.uv_layers[0].data]) if me.uv_layers else None,vg=[(g.name,g.index) for g in o.vertex_groups],w=[[(q.group,q.weight) for q in v.groups] for v in me.vertices] if len(o.vertex_groups) else None,smooth=[p.use_smooth for p in me.polygons],prop={k:list(o[k]) for k in ('wrist','fore') if k in o},mat=me.materials[0].name if len(me.materials) and me.materials[0] else None))
    pickle.dump(L,open(PD+name+'.pkl','wb'))
def fetch(name):
    R=[]
    for d in pickle.load(open(PD+name+'.pkl','rb')):
        o=mesh(d['name'],d['co'],d['F'],None,d['uv']); o.data.polygons.foreach_set('use_smooth',d['smooth']); o['mat']=d['mat'] or ''
        if d['w']:
            gs=[o.vertex_groups.new(name=n) for n,_ in d['vg']]
            for i,ws in enumerate(d['w']):
                for g,x in ws: gs[g].add([i],x,'REPLACE')
        for k,v in d['prop'].items(): o[k]=v
        R.append(o)
    return R
def make(which):
    import head2 as h,hair2,hands2,coat2
    if 'head' in which:
        bpy.ops.wm.read_factory_settings(use_empty=True); hd,eyes,V,B=h.build(); h.bake(hd,h.TEX+'m2_skin.png'); h.eye_tex(h.TEX+'m2_eye.png'); store('head',[hd]+[h.eyeball(e,None) for e in eyes])
    if 'hair' in which: bpy.ops.wm.read_factory_settings(use_empty=True); o,_=hair2.build(); store('hair',[o])
    if 'hands' in which: bpy.ops.wm.read_factory_settings(use_empty=True); import extras2 as x; x.hand_canvas(h.TEX+'m2_hands.png'); store('hands',[x.picuv(o,x.HB) for o in hands2.build()])
    if 'coat' in which:
        bpy.ops.wm.read_factory_settings(use_empty=True); hd=[o for o in fetch('head') if 'Head' in o.name]; H=fetch('hands'); O,_=coat2.build(hd,H); store('coat',list(O.values()))
    if 'case' in which:
        import extras2 as x; bpy.ops.wm.read_factory_settings(use_empty=True); x.folder_canvas(h.TEX+'m2_case.png'); store('case',[x.picuv(o,x.FB) for o in x.folder()])
if __name__=='__main__': make(sys.argv[1:])
