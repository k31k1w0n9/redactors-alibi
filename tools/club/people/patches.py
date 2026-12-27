"""names and badges for the jackets: our own simple forms. patches.py <folder>"""
import sys, math; from PIL import Image, ImageDraw
OUT=sys.argv[1]
BLUE=(24,38,84)
# The letters are our own, drawn with one even stroke. The American rules of September 2005 (t.45): capital letters, dark blue, 8 to 10 cm high.
WIDE=.350; STROKE=.128
def bend(P,r=.115):
    """a line with round corners. P: points, the ends stay"""
    out=[P[0]]
    for a,b,c in zip(P,P[1:],P[2:]):
        u=[(a[k]-b[k]) for k in (0,1)]; v=[(c[k]-b[k]) for k in (0,1)]; lu,lv=math.hypot(*u),math.hypot(*v); q=min(r,lu*.5 if a is not P[0] else lu,lv*.5 if c is not P[-1] else lv); p0=[b[k]+u[k]/lu*q for k in (0,1)]; p1=[b[k]+v[k]/lv*q for k in (0,1)]
        out+=[tuple((1-t)**2*p0[k]+2*t*(1-t)*b[k]+t*t*p1[k] for k in (0,1)) for t in [i/12 for i in range(13)]]
    return out+[P[-1]]
def lines(ch,w):
    h=STROKE/2; a,b,t,d,m=h,w-h,h,1-h,.5
    if ch=='I': return [[(w/2,0),(w/2,1)]]
    return {'S':[bend([(b,.27),(b,t),(a,t),(a,m),(b,m),(b,d),(a,d),(a,.73)])],'G':[bend([(b,.28),(b,t),(a,t),(a,d),(b,d),(b,.54)]),[(b,.54),(w*.50,.54)]],'U':[bend([(a,0),(a,d),(b,d),(b,0)],.16)],'T':[[(0,t),(w,t)],[(w/2,t),(w/2,1)]],'E':[[(a,0),(a,1)],[(a,t),(w,t)],[(a,m),(w*.90,m)],[(a,d),(w,d)]],'L':[[(a,0),(a,1)],[(a,d),(w,d)]],'N':[[(a,0),(a,1)],[(b,0),(b,1)],[(a+.012,.03),(b-.012,.97)]],'R':[[(a,0),(a,1)],bend([(a,t),(b,t),(b,m+.02),(a,m+.02)]),[(w*.50,m+.02),(b+.004,1)]],'A':[[(h*.95,1),(w/2-.022,.03)],[(w-h*.95,1),(w/2+.022,.03)],[(w*.24,.70),(w*.76,.70)]]}[ch]
def word(mask,text,x,y,high,stencil=False):
    """x: the middle of the word, y: its top. All in points"""
    K=2; ws=[STROKE if c=='I' else WIDE for c in text]; gap=.074; full=sum(ws)+gap*(len(text)-1); at=x-full*high/2; d=ImageDraw.Draw(mask)
    for c,w in zip(text,ws):
        cell=Image.new('L',(int(w*high)*K+8*K,int(high)*K+8*K)); e=ImageDraw.Draw(cell); o=4*K; z=high*K
        for L in lines(c,w):
            q=[(o+u*z,o+v*z) for u,v in L]; e.line(q,fill=255,width=int(STROKE*z),joint='curve')
            for u,v in q[1:-1]: e.ellipse((u-STROKE*z/2,v-STROKE*z/2,u+STROKE*z/2,v+STROKE*z/2),fill=255)
        e.rectangle((0,0,cell.width,o-1),fill=0); e.rectangle((0,o+int(z),cell.width,cell.height),fill=0)
        if stencil and c in 'GUS': e.rectangle((o+w*z*.5-.022*z,0,o+w*z*.5+.022*z,o+STROKE*z*1.3),fill=0) if c!='U' else None; e.rectangle((o+w*z*.5-.022*z,o+z-STROKE*z*1.3,o+w*z*.5+.022*z,cell.height),fill=0)
        c2=cell.resize((cell.width//K,cell.height//K),Image.LANCZOS); mask.paste(255,(int(at)-4,int(y)-4),c2); at+=(w+gap)*high
    return full*high
def name(file,wide,high,rows,ink,worn=0.,stencil=False):
    """wide, high: the size of the patch in metres, as in build.py. rows: (text, its top, its height) in metres"""
    k=4800; m=Image.new('L',(int(wide*k),int(high*k)))
    for text,top,size in rows: print(file,text,'%.1f cm high, %.1f cm wide'%(size*100,word(m,text,m.width/2,top*k,size*k,stencil)/k*100))
    if worn:
        import random; from PIL import ImageChops; n=Image.effect_noise((44,16),36).resize(m.size,Image.BICUBIC).point(lambda v:max(190,min(255,int(v*1.8)))); m=ImageChops.multiply(m,n).point(lambda v:int(v*(1-worn)))
    im=Image.new('RGBA',m.size,ink+(0,)); im.putalpha(m); im.resize((m.width//2,m.height//2),Image.LANCZOS).save(f'{OUT}/{file}.png')
def badge(file,draw):
    S=1024; im=Image.new('RGBA',(S,S),BLUE+(0,)); draw(ImageDraw.Draw(im),S); im.resize((256,256),Image.LANCZOS).save(f'{OUT}/{file}.png')
def shield(d,S):
    def form(k,c):
        p=[(-.40,-.44),(.40,-.44),(.40,.02)]+[(.40*math.cos(a),.02+.44*math.sin(a)**.9) for a in [i*math.pi/2/12 for i in range(1,13)]]; q=p+[(-x,y) for x,y in reversed(p[2:])]; d.polygon([(S/2+x*S*k,S/2+y*S*k) for x,y in q],fill=c)
    form(1.,(205,210,220,255)); form(.93,BLUE+(255,)); d.rectangle((S*.20,S*.40,S*.80,S*.52),fill=(222,226,233,255))
def swords(d,S):
    d.ellipse((S*.03,S*.03,S*.97,S*.97),fill=(196,201,210,255)); d.ellipse((S*.065,S*.065,S*.935,S*.935),fill=BLUE+(255,)); c=(215,219,227,255)
    for k in (-1,1):
        p=lambda t,o:(S*(.5+k*(t*.62-.31)+k*o*.7),S*(.5-(t*.62-.31)+o*.7)); d.line([p(.0,0),p(1.,0)],fill=c,width=int(S*.022)); d.line([p(.22,-.075),p(.22,.075)],fill=c,width=int(S*.05)); d.line([p(-.02,0),p(.20,0)],fill=c,width=int(S*.045))
def mended(d,S):
    """a piece of newer cloth on an old elbow, with small stitches around it"""
    d.ellipse((S*.03,S*.03,S*.97,S*.97),fill=(190,182,166,255)); d.ellipse((S*.055,S*.055,S*.945,S*.945),fill=(247,244,237,255))
    for i in range(34): a=2*math.pi*i/34; c=(S*(.5+.405*math.cos(a)),S*(.5+.405*math.sin(a))); t=(-math.sin(a)*S*.020,math.cos(a)*S*.020); d.line([(c[0]-t[0],c[1]-t[1]),(c[0]+t[0],c[1]+t[1])],fill=(132,124,110,255),width=int(S*.014))
name('patch_sterling',.300,.215,[('STERLING',.010,.084),('USA',.121,.084)],BLUE); name('patch_guest',.260,.110,[('GUEST',.014,.082)],(58,62,76),.45,True); badge('patch_shield',shield); badge('patch_club',swords); badge('patch_elbow',mended)
