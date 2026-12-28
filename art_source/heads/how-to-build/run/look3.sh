cd ~/work/faces; (python3 reyes2.py A > /tmp/pA.log 2>&1 & python3 reyes2.py B > /tmp/pB.log 2>&1 & [ -n "$V" ] && python3 people.py varga > /tmp/pV.log 2>&1 & wait); grep -h -A3 "Error" /tmp/pA.log /tmp/pB.log /tmp/pV.log
python3 - <<'P'
from PIL import Image
R=[Image.open(f'/tmp/v/{k}.jpg').convert('RGB') for k in ('r2_A','r2_B')]; W=Image.new('RGB',(1680,960+560))
for i,r in enumerate(R): W.paste(r.crop((0,0,1680,480)),(0,480*i)); W.paste(r.crop((1100,180,1200,320)).resize((400,560),3),(420*i,960)); W.paste(r.crop((160,260,260,340)).resize((400,320),3),(850+420*i,960))
W.save('/tmp/v/three.jpg',quality=93)
P
