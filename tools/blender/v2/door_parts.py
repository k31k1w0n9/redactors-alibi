"""The parts that a hand touches on every City Hall door: a round knob on a long plate, and a small round cylinder lock above it.
American doors of old office houses had knobs, levers came with the law for disabled people in the early 1990s. A master key (MK-3) needs a
cylinder lock. This lock is a "classroom lock": only a key from the hall locks it, there is no button and no key hole inside. Original work."""
from lib import *

KNOB, LOCK, PLATE_W, PLATE_H, PLATE_Z = 1.000, 1.088, .070, .270, 1.045      # heights over the lower edge of the door

def plates(lx, T, m, dark, face=None):
    """both long plates with their screws, and the lock at the side of the hall (-Y)"""
    P = []; f = T/2 + .0065
    for s in (-1, 1):
        P += [box('plate', (PLATE_W, .007, PLATE_H), (lx, s*(T/2+.0030), PLATE_Z), m, .003, 3)]
        for z in (PLATE_Z-PLATE_H/2+.014, PLATE_Z+PLATE_H/2-.014):
            q = lathe('screw', [(0,.0016),(.0026,.0013),(.0040,0),(.0040,-.0006)], m, 18); q.data.transform(Matrix.Translation((lx, s*f, z)) @ Matrix.Rotation(-s*math.pi/2, 4, 'X')); P.append(q)
            P.append(box('slot', (.0052,.0004,.0009), (lx, s*(f+.0014), z), dark, 0, 1))
    q = lathe('cylinder', [(0,.0046),(.0064,.0046),(.0066,.0040),(.0068,.0030),(.0080,.0030),(.0084,.0050),(.0148,.0050),(.0162,.0036),(.0165,.0020),(.0165,-.0008)], face or m, 40)
    q.data.transform(Matrix.Translation((lx, -f, LOCK)) @ Matrix.Rotation(math.pi/2, 4, 'X')); P.append(q)
    for w, h, dx, dz in ((.0015,.0092,0,0),(.0026,.0018,.0008,-.0012),(.0024,.0016,-.0007,.0022)): P.append(box('keyway', (w,.0006,h), (lx+dx, -f-.0048, LOCK+dz), dark, 0, 1))
    return P

def knob(T, m):
    """both knobs on one spindle, their middle at the origin"""
    hs = []
    for s in (-1, 1):
        r = lathe('knob', [(0,0),(.0225,0),(.0225,.0022),(.0190,.0044),(.0120,.0062),(.0102,.0110),(.0102,.0220),(.0140,.0262),(.0222,.0322),(.0272,.0400),(.0284,.0476),(.0268,.0556),(.0214,.0618),(.0120,.0650),(0,.0658)], m, 48)
        r.data.transform(Matrix.Translation((0, s*(T/2+.0060), 0)) @ Matrix.Rotation(-s*math.pi/2, 4, 'X')); hs.append(r)
    return hs

def key_marks(lx, T, fresh, oil):
    """clue P-06: somebody was in a hurry. A fresh scratch beside the key hole, and a drop of yellow oil that ran down"""
    f = -T/2 - .0068; z = LOCK; P = []
    for pts, r in (([(.0075,-.0020,.0050),(.0140,.0030,.0050),(.0180,.0065,.0006),(.0290,.0170,.0004)], .0011), ([(.0170,-.0040,.0012),(.0230,.0000,.0004),(.0300,.0040,.0003)], .0008), ([(.0050,-.0085,.0050),(.0110,-.0125,.0050),(.0160,-.0165,.0005)], .0007)):
        P.append(tube('scr', [(lx+a, f-c, z+b) for a, b, c in pts], r, fresh, 6))
    # it comes out of the key hole, runs over the edge of the lock and down the plate
    run = [(0,.0050,-.0046,.0018),(-.0006,.0052,-.0090,.0030),(-.0011,.0052,-.0136,.0036),(-.0013,.0036,-.0166,.0040),(-.0013,.0008,-.0186,.0046),(-.0012,0,-.0222,.0042),(-.0014,0,-.0310,.0023),(-.0011,0,-.0420,.0021),(-.0011,0,-.0482,.0030)]
    P.append(tube('run', [(lx+x, f-d, z+h) for x, d, h, r in run], [r for x, d, h, r in run], oil, 14)); P.append(sphere('oil2', .0039, (lx-.0011, f-.0002, z-.0494), oil, 18, 12, (1,.6,1.2)))
    return P
