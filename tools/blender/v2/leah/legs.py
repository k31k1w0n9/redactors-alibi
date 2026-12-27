"""Leah's legs: before test-14 you only saw her behind the desk, now she comes in through the door. Dark stockings and flat black shoes (the sharp heels
of Case 1 belong to somebody else). Two nodes, LegLeft and LegRight, each turns round the hip, so the game can let her walk. Original model, CC0.
Run: OUT=<folder> TEX=<folder> python legs.py. Units: metres, Z up, the front faces -Y. Origin of a leg: the hip, 0.86 m over the floor."""
import sys, os; H0=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,os.path.join(H0,'..'))
from lib import *
OUT=os.environ.get('OUT','/tmp'); HIP=.86
def leg(name,side):
    st=mat('Stocking',color='#2B333D',rough=.62); sh=mat('ShoeBlack',color='#101216',rough=.34); so=mat('ShoeSole',color='#0B0B0C',rough=.8)
    P=[(0,.004,.66,.058),(0,-.002,.56,.053),(0,-.006,.49,.049),(0,.000,.44,.047),(0,.010,.38,.0505),(0,.013,.31,.0500),(0,.010,.23,.0410),(0,.006,.15,.0315),(0,.006,.095,.0290),(0,.004,.050,.031)]
    z=np.linspace(P[0][2],P[-1][2],40); zz=np.array([p[2] for p in P])[::-1]; y=np.interp(z,zz,[p[1] for p in P][::-1]); r=np.interp(z,zz,[p[3] for p in P][::-1])
    o=[tube('l',[(0,float(a),float(b)) for a,b in zip(y,z)],[float(v) for v in r],st,24)]
    def shoe(u,v):                                                                      # u: heel to toe, v: round the foot
        t=u; L=.245; yy=.052-L*t; w=.030+.0165*math.sin(math.pi*min(1,t*.92+.10))**.8-.010*max(0,(t-.86)/.14)**2; h=np.interp(t,[0,.10,.30,.45,.62,.85,1],[.052,.066,.064,.050,.041,.033,.020])
        k=min(1,min(t,1-t)/.045)**.5; a=-2*math.pi*v; c,s=math.cos(a),math.sin(a); sx=math.copysign(abs(c)**.75,c); sz=math.copysign(abs(s)**.75,s)
        return (side*.004*math.sin(math.pi*t)+w*k*sx,yy,.010+(h*.5)*(1+k*sz))
    o.append(grid('s',shoe,40,28,sh))
    n=26; edge=[]
    for q in range(n):
        t=q/(n-1); w=.031+.0165*math.sin(math.pi*min(1,t*.92+.10))**.8-.010*max(0,(t-.86)/.14)**2; k=min(1,min(t,1-t)/.045)**.5; edge.append((side*.004*math.sin(math.pi*t)+w*k,.053-.247*t))
    left=[(2*side*.004*math.sin(math.pi*q/(n-1))-x,yy) for q,(x,yy) in enumerate(edge)]
    o.append(prism('sole',(edge+left[::-1])[::-1],.012,so,'z',.001,1,center=(0,0,.006)))
    g=join(name,o)
    for v in g.data.vertices: v.co.z-=HIP
    g.location=(side*.074,0,HIP); return g
reset(); R=[leg('LegLeft',1),leg('LegRight',-1)]; bpy.context.view_layer.update()
bpy.ops.export_scene.gltf(filepath=f'{OUT}/prop_leah_legs.glb',export_format='GLB',export_yup=True,export_apply=True,export_tangents=False,export_image_format='AUTO',export_animations=False); print('OK',[tris(o) for o in R],[tuple(round(x,3) for x in o.dimensions) for o in R])
