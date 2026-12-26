"""names and badges for the jackets: our own simple forms. patches.py <folder>"""
import sys, math; from PIL import Image, ImageDraw, ImageFont, ImageFilter
OUT=sys.argv[1]; FONT='/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf'
BLUE=(24,38,84)
def word(d,text,box,ink,fontsize=600):
    f=ImageFont.truetype(FONT,fontsize); b=f.getbbox(text); m=Image.new('L',(b[2]-b[0],b[3]-b[1])); ImageDraw.Draw(m).text((-b[0],-b[1]),text,font=f,fill=255); x0,y0,x1,y1=box; m=m.resize((x1-x0,y1-y0),Image.LANCZOS); d.paste(Image.new('RGBA',m.size,ink+(255,)),(x0,y0),m)
def name(file,big,small,ink,worn=0.):
    im=Image.new('RGBA',(1200,620),ink+(0,)); w=min(1160,int(126*len(big))) if small else int(120*len(big)); word(im,big,(600-w//2,20,600+w//2,380 if small else 250),ink)
    if small: word(im,small,(600-150,430,600+150,600),ink)
    if worn:
        import random; random.seed(3); n=Image.effect_noise((60,31),70).resize(im.size,Image.BICUBIC).point(lambda v:max(150,min(255,int((v-20)*1.6)))); a=im.getchannel('A'); from PIL import ImageChops; im.putalpha(ImageChops.multiply(a,n).point(lambda v:int(v*(1-worn))))
    im.resize((600,310),Image.LANCZOS).save(f'{OUT}/{file}.png')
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
name('patch_sterling','STERLING','USA',BLUE); name('patch_guest','GUEST','',(58,62,76),.45); badge('patch_shield',shield); badge('patch_club',swords)
