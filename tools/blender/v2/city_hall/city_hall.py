"""The City Hall set: what every room of the building shares. A window with the frame of the office doors, and the better versions of two things that
Victor has too: his bookcase with five shelves, his chair with leather. Original models, CC0.
Run: OUT=<folder> TEX=<folder> python city_hall.py [names]. Units: metres, Z up, front faces -Y."""
import sys, os; HERE=os.path.dirname(os.path.abspath(__file__)); sys.path[:0]=[os.path.join(HERE,'..'),os.path.join(HERE,'..','office90s'),os.path.join(HERE,'..','lived304')]
from lib import *
import office90s as o9, lived304 as l3
from office90s import off
OUT=os.environ.get('OUT','/home/user/work/glb'); only=sys.argv[1:]; pi=math.pi

def window(W=1.06,H=1.36):
    """a plain office window: a frame like the doors, grey blinds that are nearly shut. Origin: middle of the lower edge of the opening, on the wall. The room is at -Y"""
    f=mat('WindowFrame',tex=texset('door304_frame','#2F3D49',.05,.48,.05,bump=.10,seed=19),nstr=.5); sl=mat('BlindGrey',color='#5E6C76',rough=.6); co=mat('BlindCord',color='#4A555E',rough=.8); P=[]; c=.075
    for s in(-1,1): P.append(box('p',(c,.040,H+2*c),(s*(W/2+c/2),-.014,H/2),f,.004,2,uv=2)); P.append(box('j',(.020,.13,H),(s*(W/2-.010),.045,H/2),f,.002,1,uv=2)); P.append(box('sash',(.042,.030,H-.02),(s*(W/2-.042),.082,H/2),f,.003,2,uv=2))
    P.append(box('h',(W+.004,.040,c),(0,-.014,H+c/2),f,.004,2,uv=2)); P.append(box('sill',(W+2*c+.05,.105,.030),(0,-.046,-.015),f,.005,3,uv=2)); P.append(box('ap',(W+2*c,.024,.060),(0,-.008,-.060),f,.003,2,uv=2))
    for z in(.028,H/2,H-.028): P.append(box('r',(W-.05,.030,.044),(0,.082,z),f,.003,2,uv=2))
    P.append(box('rail',(W-.030,.050,.040),(0,.022,H-.026),sl,.005,2)); n=int((H-.070)/.0335)
    for k in range(n): P.append(off(box('s',(W-.036,.0400,.0014),(0,0,0),sl,0,1),0,.022,.030+.0335*k,rx=-44))
    P.append(box('bot',(W-.036,.040,.012),(0,.022,.010),sl,.003,2))
    for x in(-W/2+.16,W/2-.16): P.append(tube('cord',[(x,.000,.01),(x,.000,H-.04)],.0012,co,4))
    P.append(tube('rod',[(-W/2+.075,-.010,H-.045),(-W/2+.078,-.014,H*.42)],.0035,co,6))
    om=mat('OutsideMorning',color='#000000',rough=1,emis='#A9C2D4',estr=1.0,spec=0); return [join('prop_window_grey_blinds',P),grid('WindowOutside',lambda u,v:(-W/2+W*u,.100,H*v),1,1,om)]
def bookcase(): return o9.bookcase(None,W=.98,B=.36,H=1.92,tall=True)
def chair(): return [l3.armchair(l3.M(),leather=mat('ChairLeatherDark',tex=texset('ch_leather','#5A3B28',.10,.40,.07,bump=.16,seed=501,mottle=1.5),nstr=.5))]

L={'window':window,'bookcase':bookcase,'chair':chair}
if __name__=='__main__':
    for n,f in L.items():
        if only and n not in only: continue
        reset(); rs=f(); fn=rs[0].name+'.glb'
        bpy.ops.export_scene.gltf(filepath=f'{OUT}/{fn}',export_format='GLB',export_yup=True,export_apply=True,export_tangents=False,export_image_format='AUTO',export_animations=False)
        print('OK',fn,dict(tris=sum(tris(o) for o in rs),size=[round(x,3) for x in rs[0].dimensions],kb=os.path.getsize(f'{OUT}/{fn}')//1024),flush=True)
