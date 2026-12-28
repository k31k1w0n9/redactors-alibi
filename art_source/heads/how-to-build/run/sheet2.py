from PIL import Image,ImageDraw,ImageFont
import glob,sys
F=lambda s,b=True:ImageFont.truetype([f for f in glob.glob('/usr/share/fonts/**/*.ttf',recursive=True) if ('DejaVuSans-Bold.ttf' if b else 'DejaVuSans.ttf') in f][0],s)
BG=(24,28,36); INK=(236,236,232); DIM=(160,168,180); YEL=(240,206,120)
O=lambda f:Image.open(f).convert('RGB')
class S:
    def __init__(s,W,H): s.im=Image.new('RGB',(W,H),BG); s.d=ImageDraw.Draw(s.im); s.y=24; s.W=W
    def text(s,t,size=34,col=INK,bold=True,gap=10): s.d.text((24,s.y),t,font=F(size,bold),fill=col); s.y+=size+gap+6
    def tag(s,x,y,t,size=30): f=F(size); b=s.d.textbbox((0,0),t,font=f); s.d.rectangle((x,y,x+b[2]+22,y+size+18),fill=(12,14,20)); s.d.text((x+11,y+7),t,font=f,fill=INK)
    def row(s,P,L=None,size=30):
        x=24
        for k,p in enumerate(P):
            s.im.paste(p,(x,s.y))
            if L and L[k]: s.tag(x,s.y,L[k],size)
            x+=p.width+8
        s.y+=max(p.height for p in P)+8
    def save(s,f): s.im.crop((0,0,s.W,s.y+16)).save(f,quality=92); print(f,s.W,s.y)
def reyes(out):
    w=620; W=3*w+16+48; s=S(W,6000)
    s.text('Reyes: old face, A and B',44); s.text('Real game, same scene, same light. A = light bones. B = stronger cheekbones, eyes and chin.',26,DIM,False,14)
    B=['/tmp/bay_old2/reyes_bay1.png','/tmp/bayA/reyes_bay1.png','/tmp/bayB/reyes_bay1.png']; C=['/tmp/bay_old/reyes_%d.png','/tmp/closeA/reyes_%d.png','/tmp/closeB/reyes_%d.png']
    s.row([O(f).crop((530,350,840,735)).resize((w,770),3) for f in B],['Old','A','B'],38)
    for i,t in ((0,'Front'),(2,'Half side'),(3,'Side')): s.row([O(c%i).crop((10,0,430,475)).resize((w,701),3) for c in C],[t,'A','B'],26)
    s.y+=14; s.text('Small, as in the talk scene from far: can you follow the jaw from ear to chin?',30); y=s.y
    for k,(f,t) in enumerate(zip(B,('Old: no, it melts into the neck','A: yes','B: yes'))):
        p=O(f).crop((560,390,810,690)).resize((150,180),1); x=24+k*(w+8); s.im.paste(p,(x,y)); s.d.text((x+166,y+72),t,font=F(24),fill=YEL)
    s.y=y+196
    s.text('The new glasses',34); g=O('/tmp/v/g_reyes.jpg'); v=O('/tmp/v/g_victor.jpg'); q=(W-48-24)//4
    a=lambda im,b:im.crop(b).resize((q,int(q*(b[3]-b[1])/(b[2]-b[0]))),1)
    top=(20,100,500,300); half=(560,100,1040,300)
    h=O('/tmp/closeA/reyes_2.png').crop((60,170,360,295)).resize((q,int(q*125/300)),3)
    s.row([a(g,top),a(g,half),h,a(v,top)],['Reyes','','On his head','Victor (his face comes later)'],22)
    s.row([a(g,(1080,100,1560,300)),a(g,(1080,500,1560,700)),a(v,half),a(v,(560,505,1040,705))],['Side','Arm lies on the ear','','On a plain head'],22)
    s.text('Real photos I looked at:  Reyes = zennioptical.com, frame 125815.  Victor = commons.wikimedia.org, Rush Holt, US Congress, 2005.',22,DIM,False,4)
    s.save(out)
def varga(out):
    w=560; W=3*w+16+48; s=S(W,4000); s.text('Mr. Varga: before and now',44); s.text('Real game, same place, same light. The coat stays as it is.',26,DIM,False,14); c=lambda f:O(f).crop((0,0,440,520)).resize((w,662),3)
    R=[('/tmp/famB/square_%d.png','Head 3, as you picked it'),('/tmp/famD/varga_%d.png','First test'),('/tmp/famV/varga_%d.png','Now')]
    for f,t in R: s.row([c(f%i) for i in (0,2,3)],[t,'',''],28)
    s.save(out)
if __name__=='__main__': reyes('/tmp/v/sheet_reyes.jpg'); varga('/tmp/v/sheet_varga.jpg')
