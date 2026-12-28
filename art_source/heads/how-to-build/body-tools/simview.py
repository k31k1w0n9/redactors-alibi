import look,sys; from garment import *
def view(ks,cams=None,out='/tmp/p.jpg',size=(900,700),sp=20):
    look.clear(); look.light(); p=Person(**FENCER); s=Suit(p); Q=poses()
    for i,k in enumerate(ks):
        o=np.array([i*1.75,0,0]); D={n:np.load(f'/tmp/sim_{k}_{n}.npy') for n in ('jacket','breeches') if __import__('os').path.exists(f'/tmp/sim_{k}_{n}.npy')}
        look.mesh('b'+k,Bl(move(p.V,p.W,s.R,Q[k])+o),p.faces('body'),(.72,.55,.45))
        for nm,g,c in (('socks',s.socks,(.70,.73,.76)),('breeches',s.breeches,(.8,.8,.8)),('jacket',s.jacket,(.82,.82,.81))): look.mesh(nm+k,Bl((D[nm] if nm in D else move(g[0],g[2][0],s.R,Q[k]))+o),g[1],c)
    look.shot(cams or [((.4,-8,1.0),(.4,0,.72),-2.0),((.4,8,1.2),(.4,0,.72),-2.0)],out,size,sp)
if __name__=='__main__': view(sys.argv[1:])
