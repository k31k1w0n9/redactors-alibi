# both versions into the two game copies, then the real talk scene (big) and the close views
cd ~/work/faces; bash ab.sh
(bash /tmp/inst.sh /home/user/redactors-alibi A & bash /tmp/inst.sh ~/work/raB B & wait)
(G=/home/user/redactors-alibi R=1920x1080 bash /tmp/shot2.sh bayface.gd /tmp/bayA 115 reyes one & G=$HOME/work/raB R=1920x1080 bash /tmp/shot2.sh bayface.gd /tmp/bayB 115 reyes one & wait)
[ -n "$CLOSE" ] && (G=/home/user/redactors-alibi R=1280x720 bash /tmp/shot2.sh bayface.gd /tmp/closeA 115 reyes x & G=$HOME/work/raB R=1280x720 bash /tmp/shot2.sh bayface.gd /tmp/closeB 115 reyes x & wait)
python3 - <<'P'
from PIL import Image
R=[Image.open(f'/tmp/{d}/reyes_bay1.png').convert('RGB') for d in ('bay_old2','bayA','bayB')]
W=Image.new('RGB',(1950,774))
for i,r in enumerate(R): W.paste(r.crop((560,390,810,690)).resize((645,774),3),(i*650,0))
W.save('/tmp/v/bay3.jpg',quality=93)
P
