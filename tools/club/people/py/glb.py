"""reads the meshes and the pictures of a .glb"""
import json,struct,numpy as np
def read(path):
    b=open(path,'rb').read(); n=struct.unpack('<I',b[12:16])[0]; g=json.loads(b[20:20+n]); d=b[28+n:]; T={5120:np.int8,5121:np.uint8,5123:np.uint16,5125:np.uint32,5126:np.float32}; C={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}
    def acc(i): a=g['accessors'][i]; v=g['bufferViews'][a['bufferView']]; o=v.get('byteOffset',0)+a.get('byteOffset',0); c=C[a['type']]; return np.frombuffer(d,T[a['componentType']],a['count']*c,o).reshape(a['count'],c) if c>1 else np.frombuffer(d,T[a['componentType']],a['count'],o)
    img=[(i['name'],d[(v:=g['bufferViews'][i['bufferView']]).get('byteOffset',0):v.get('byteOffset',0)+v['byteLength']]) for i in g['images']]; out={}
    for m in g['meshes']: p=m['primitives'][0]; A=p['attributes']; mat=g['materials'][p['material']]; t=mat['pbrMetallicRoughness'].get('baseColorTexture',{}).get('index'); out[m['name']]=dict(V=acc(A['POSITION']).astype(float),N=acc(A['NORMAL']).astype(float),UV=acc(A['TEXCOORD_0']).astype(float),F=acc(p['indices']).reshape(-1,3).astype(int),picture=None if t is None else img[g['textures'][t]['source']][1])
    return out
