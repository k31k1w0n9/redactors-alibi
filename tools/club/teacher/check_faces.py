"""Checks which way every face of Mr. Varga looks: the first number must be near 0 for each part, or you see him from inside."""
import numpy as np,struct,sys
def parts(p):
    b=open(p,'rb').read(); i=0
    while i<len(b):
        nm,n,f=struct.unpack_from('<16s2i',b,i); i+=24; o=[]
        for c,t in ((3,'<f4'),(3,'<f4'),(4,'<f4'),(2,'<f4'),(2,'<f4'),(4,'<i4'),(4,'<f4')): o.append(np.frombuffer(b,t,n*c,i).reshape(n,c)); i+=n*c*4
        o.append(np.frombuffer(b,'<i4',f*3,i).reshape(f,3)); i+=f*12; yield nm.rstrip(b'\0').decode(),o
if __name__=='__main__':
    for nm,o in parts(sys.argv[1]):
        v,n,f=o[0],o[1],o[-1]; c=np.cross(v[f[:,1]]-v[f[:,0]],v[f[:,2]]-v[f[:,0]]); s=(c*n[f].mean(1)).sum(1); vol=(c*v[f].mean(1)).sum()/6
        print(f'{nm:16s} same way as normal {100*(s>0).mean():5.1f} %   volume {vol*1000:8.3f} l')
