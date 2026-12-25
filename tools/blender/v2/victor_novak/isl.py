import sys; sys.path.insert(0,'/home/user/work/src3')
from build3 import *
arm,B,P,D=posed(); s=P['toigo_male_suit_tie_and_jacket']; s=M.pick(s,s['co'][:,2]>.99); L=M.islands(s); L=np.asarray(L); c=s['co']
for i in np.unique(L):
    k=L==i; u=t3.proj(c[k]); print(i,k.sum(),'z',c[k][:,2].min().round(3),c[k][:,2].max().round(3),'x',c[k][:,0].min().round(3),c[k][:,0].max().round(3),'y',c[k][:,1].min().round(3),'px',u.min(0).round(),u.max(0).round())
