from people import *; import clay,look,glasses as G,math
def show(who,style,out,ear):
    O,_=old_parts(who); h=next(v for k,v in O.items() if k.endswith('Head')); e=next(v for k,v in O.items() if k.endswith('Eye_r')); c=(e['V'].min(0)+e['V'].max(0))/2; c[0]=abs(c[0]); m=((np.abs(h['V'][:,0])>.066)&(h['V'][:,1]>-.02)&(h['V'][:,1]<.07)&(np.abs(h['V'][:,2])<.035)).astype(float); g,L=G.build(style,h['V'],h['F'],c,m)
    R=[]
    for head in (0,1):
        look.clear(); clay.light()
        if head: look.mesh('b',clay.Z(h['V']),h['F'],(.62,.56,.52)); [look.mesh(k,clay.Z(v['V']),v['F'],(.85,.85,.85)) for k,v in O.items() if 'Eye' in k]
        for k,v in g.items():
            if isinstance(v,tuple) and 'Lens' not in k: look.mesh(k,clay.Z(v[0]),v[1],(.03,.03,.04) if style=='reyes' else (.45,.42,.38))
        C=[((2*math.sin(math.radians(d)),2*math.cos(math.radians(d)),.045+e_),(0,0 if d<60 else .03,.035),-.20) for d,e_ in ((0,0),(42,.05),(90,0),(0,1.9))]; look.shot(C,f'/tmp/_g{os.getpid()}.png',(520,400),14); from PIL import Image; R.append(Image.open(f'/tmp/_g{os.getpid()}.png').convert('RGB'))
    W=Image.new('RGB',(R[0].width,800)); W.paste(R[0],(0,0)); W.paste(R[1],(0,400)); W.save(out,quality=92)
show(sys.argv[1],sys.argv[1],f'/tmp/v/g_{sys.argv[1]}.jpg',None)
