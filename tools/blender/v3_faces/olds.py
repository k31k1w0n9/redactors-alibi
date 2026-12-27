from old import *
A='/root/work/faces/orig/'; S=A; T=np.array([-1,1,-1.])
FILES=dict(reyes=A+'char_reyes_1968_v2.glb',sterling=A+'char_marsh_office.glb',leah=A+'char_leah_1968.glb',victor=S+'char_victor_photo.glb',novak=S+'char_novak_photo.glb')
HEAD=dict(reyes='ReyesHead',sterling='MarshHead',leah='LeahFace',victor='VictorHead',novak='NovakHead')
if __name__=='__main__':
    for n,f in FILES.items(): R,B,j=parts(f); h=B['head'][:3,3]; v=R[HEAD[n]]; np.savez(f'/tmp/old_{n}.npz',V=(v['V']-h)*T,F=v['F'],N=v['N']*T,UV=v['UV'],h=h)
    R,B,j=parts('/root/work/mh/dh/square.glb'); print({k:len(v['V']) for k,v in R.items()}); v=R['Head']; np.savez('/tmp/old_varga.npz',V=v['V'],F=v['F'],N=v['N'],UV=v['UV'],h=np.zeros(3))
