import json, struct, numpy as np
p='/home/user/Gioco-3D/assets_src/medusa/medusa.glb'
f=open(p,'rb'); f.read(12)
l,t=struct.unpack('<II',f.read(8)); j=json.loads(f.read(l))
l2,t2=struct.unpack('<II',f.read(8)); b=f.read(l2)
CT={5120:np.int8,5121:np.uint8,5122:np.int16,5123:np.uint16,5125:np.uint32,5126:np.float32}
NC={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}
def acc(i):
    a=j['accessors'][i]; bv=j['bufferViews'][a['bufferView']]
    off=bv.get('byteOffset',0)+a.get('byteOffset',0); n=NC[a['type']]; dt=CT[a['componentType']]
    st=bv.get('byteStride',0) or n*np.dtype(dt).itemsize
    if st==n*np.dtype(dt).itemsize:
        return np.frombuffer(b,dt,a['count']*n,off).reshape(-1,n)
    raw=np.frombuffer(b,np.uint8,a['count']*st,off).reshape(-1,st)
    return raw[:,:n*np.dtype(dt).itemsize].copy().view(dt).reshape(-1,n)
names=[j['nodes'][k]['name'] for k in j['skins'][0]['joints']]
for n in j['nodes']:
    if 'mesh' not in n: continue
    m=j['meshes'][n['mesh']]
    for i,pr in enumerate(m['primitives']):
        a=pr['attributes']; J=acc(a['JOINTS_0']); W=acc(a['WEIGHTS_0']).astype(float)
        if W.max()>1.01: W=W/W.sum(1,keepdims=True)
        tot={}
        for c in range(4):
            for k in np.unique(J[:,c]):
                w=W[J[:,c]==k,c].sum()
                tot[names[k]]=tot.get(names[k],0)+w
        s=sorted(tot.items(),key=lambda x:-x[1])[:8]
        T=sum(tot.values())
        uv=acc(a['TEXCOORD_0']) if 'TEXCOORD_0' in a else None
        print(m['name'],i,j['materials'][pr['material']]['name'],'ossa',sum(1 for v in tot.values() if v>0.5),[(k,round(v/T,3)) for k,v in s], 'uv',None if uv is None else (uv.min(0).round(2).tolist(),uv.max(0).round(2).tolist()))
