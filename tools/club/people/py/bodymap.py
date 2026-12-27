"""heights of the first body and of this one: the cut of the clothes was drawn on the first body"""
from person import *
OLD=[0,.0721,.4826,.8953,.9046,1.1374,1.3916,1.4652,1.5750,1.72]
def heights(p): J=p.J; return [0,J['foot_r'][1],J['calf_r'][1],J['thigh_r'][1],J['pelvis'][1],J['spine_03'][1],J['clavicle_r'][1],J['neck_01'][1],J['head'][1],p.high]
def old_y(p,y): return np.interp(y,heights(p),OLD)
def new_y(p,y): return np.interp(y,OLD,heights(p))
if __name__=='__main__':
    p=Person(**FENCER); print(np.round(heights(p),4))
