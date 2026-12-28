cd ~/work/faces; (python3 varga_glb.py > /tmp/vg.log 2>&1 && cp /tmp/faces/varga.glb ~/work/mh/dh/varga.glb; grep -i "error" /tmp/vg.log; R=440x520 bash /tmp/shot.sh fam2.gd /tmp/famV 115 varga) & 
(CLOSE=1 bash ~/work/faces/game.sh) & wait
python3 - <<'P'
from PIL import Image; import os
W=Image.new('RGB',(1760,1560))
for j,d in enumerate(('closeA/reyes','closeB/reyes','famV/varga')):
    for i in range(4):
        p=f'/tmp/{d}_{i}.png'
        if os.path.exists(p): W.paste(Image.open(p).convert('RGB').resize((440,520)),(i*440,j*520))
W.save('/tmp/v/all.jpg',quality=92)
P
