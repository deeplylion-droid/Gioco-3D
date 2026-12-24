# Aggiunge al GLB di Jilly la posa di riposo (CUSTOM0 = x,y,y,z) e i dati cotti (CUSTOM1) senza toccare niente altro.
import json, struct, numpy as np, sys
src='/home/user/Gioco-3D/assets_src/medusa/medusa.glb'; dst=sys.argv[1]
raw=open(src,'rb').read()
l,_=struct.unpack('<II',raw[12:20]); j=json.loads(raw[20:20+l]); o=20+l
l2,_=struct.unpack('<II',raw[o:o+8]); b=bytearray(raw[o+8:o+8+l2])
CT={5121:np.uint8,5123:np.uint16,5125:np.uint32,5126:np.float32}; NC={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}
def leggi(i):
    a=j['accessors'][i]; bv=j['bufferViews'][a['bufferView']]; off=bv.get('byteOffset',0)+a.get('byteOffset',0)
    n=NC[a['type']]; dt=np.dtype(CT[a['componentType']]); st=bv.get('byteStride',0) or n*dt.itemsize
    if st==n*dt.itemsize: return np.frombuffer(bytes(b[off:off+a['count']*st]),dt).reshape(-1,n).copy()
    r=np.frombuffer(bytes(b[off:off+(a['count']-1)*st+n*dt.itemsize]),np.uint8)
    out=np.zeros((a['count'],n),dt)
    for k in range(a['count']): out[k]=np.frombuffer(bytes(b[off+k*st:off+k*st+n*dt.itemsize]),dt)
    return out
def vista(dati, tipo):
    while len(b)%4: b.append(0)
    off=len(b); b.extend(dati.astype(np.float32).tobytes())
    j['bufferViews'].append({'buffer':0,'byteOffset':off,'byteLength':dati.size*4,'target':34962})
    j['accessors'].append({'bufferView':len(j['bufferViews'])-1,'componentType':5126,'count':len(dati),'type':tipo})
    return len(j['accessors'])-1
extra=np.load(sys.argv[2],allow_pickle=True).item() if len(sys.argv)>2 else {}
for n in j['nodes']:
    if 'mesh' not in n: continue
    for i,pr in enumerate(j['meshes'][n['mesh']]['primitives']):
        if pr.get('_fatto'): continue
        a=pr['attributes']; P=leggi(a['POSITION']).astype(np.float32)
        a['TEXCOORD_2']=vista(P[:,[0,1]],'VEC2'); a['TEXCOORD_3']=vista(P[:,[1,2]],'VEC2')
        k=(n['name'],i)
        if k in extra:
            E=extra[k].astype(np.float32)
            a['TEXCOORD_4']=vista(E[:,[0,1]],'VEC2'); a['TEXCOORD_5']=vista(E[:,[2,3]],'VEC2')
j['buffers'][0]['byteLength']=len(b)
while len(b)%4: b.append(0)
js=json.dumps(j,separators=(',',':')).encode()
while len(js)%4: js+=b' '
out=struct.pack('<4sII',b'glTF',2,12+8+len(js)+8+len(b))+struct.pack('<II',len(js),0x4E4F534A)+js+struct.pack('<II',len(b),0x004E4942)+bytes(b)
open(dst,'wb').write(out); print('scritto',dst,round(len(out)/1e6,2),'MB, prima',round(len(raw)/1e6,2))
