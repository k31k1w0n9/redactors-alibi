import json,struct,numpy as np,sys,io
CT={5120:'i1',5121:'u1',5122:'i2',5123:'u2',5125:'u4',5126:'f4'}; NC={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}
def load(f):
    b=open(f,'rb').read(); n=struct.unpack('<I',b[12:16])[0]; j=json.loads(b[20:20+n]); bn=b[20+n+8:]
    def acc(i):
        a=j['accessors'][i]; v=j['bufferViews'][a['bufferView']]; o=v.get('byteOffset',0)+a.get('byteOffset',0); t=np.dtype(CT[a['componentType']]); c=NC[a['type']]; st=v.get('byteStride',0) or t.itemsize*c
        if st==t.itemsize*c: return np.frombuffer(bn,t,a['count']*c,o).reshape(a['count'],c).copy()
        return np.stack([np.frombuffer(bn,t,c,o+k*st) for k in range(a['count'])])
    def img(i):
        v=j['bufferViews'][j['images'][i]['bufferView']]; from PIL import Image; return Image.open(io.BytesIO(bn[v.get('byteOffset',0):v.get('byteOffset',0)+v['byteLength']]))
    return j,acc,img
if __name__=='__main__':
    for f in sys.argv[1:]:
        j,acc,img=load(f); print(f)
        for m in j['meshes']:
            for p in m['primitives']: a=j['accessors'][p['attributes']['POSITION']]; print('  ',m['name'],a['count'],np.round(a['min'],3),np.round(a['max'],3),j['accessors'][p['indices']]['count']//3,'mat',p.get('material'),list(p['attributes']))
        print('  mats',[m.get('name') for m in j.get('materials',[])],'bones',[len(s['joints']) for s in j.get('skins',[])])
