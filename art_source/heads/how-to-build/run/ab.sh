cd ~/work/faces; [ -f bones.npz ] || python3 -c "from reyes2 import *; bone_basis()" > /tmp/bb.log 2>&1
(python3 reyes2_glb.py A > /tmp/r2A.log 2>&1 & python3 reyes2_glb.py B > /tmp/r2B.log 2>&1 & wait); grep -h "Error" -B3 /tmp/r2A.log /tmp/r2B.log | head
python3 - <<'P'
from PIL import Image; R=[Image.open(f'/tmp/v/r2_{k}.jpg') for k in 'AB']; W=Image.new('RGB',(R[0].width,960)); W.paste(R[0],(0,0)); W.paste(R[1],(0,480)); W.save('/tmp/v/r2.jpg',quality=93)
o=Image.open('/tmp/bay_old/reyes_0.png').convert('RGB').crop((80,20,360,430)).resize((700,1025),3); Q=Image.new('RGB',(2150,1025)); Q.paste(o,(0,0))
for i,r in enumerate(R): Q.paste(r.crop((70,15,355,430)).resize((716,1042),3),(706+i*722,0))
Q.save('/tmp/v/cmp.jpg',quality=92)
P
