import json,struct,sys,numpy as np,os
def leggi(p):
    if p.endswith('.glb'):
        b=open(p,'rb').read()
        assert b[:4]==b'glTF'
        o=12; js=None; binc=None
        while o<len(b):
            l,t=struct.unpack('<II',b[o:o+8]); o+=8
            c=b[o:o+l]; o+=l
            if t==0x4E4F534A: js=json.loads(c)
            elif t==0x004E4942: binc=c
        return js,[binc]
    js=json.load(open(p)); d=os.path.dirname(p)
    return js,[open(os.path.join(d,x['uri']),'rb').read() for x in js['buffers']]
CT={5120:np.int8,5121:np.uint8,5122:np.int16,5123:np.uint16,5125:np.uint32,5126:np.float32}
NC={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}
def acc(js,bufs,i):
    a=js['accessors'][i]; bv=js['bufferViews'][a['bufferView']]
    dt=np.dtype(CT[a['componentType']]); n=NC[a['type']]
    off=bv.get('byteOffset',0)+a.get('byteOffset',0); st=bv.get('byteStride',0)
    buf=bufs[bv.get('buffer',0)]
    if st and st!=dt.itemsize*n:
        r=np.lib.stride_tricks.as_strided(np.frombuffer(buf,np.uint8,offset=off,count=st*(a['count']-1)+dt.itemsize*n),(a['count'],dt.itemsize*n),(st,1)).copy()
        r=np.frombuffer(r.tobytes(),dt).reshape(a['count'],n)
    else:
        r=np.frombuffer(buf,dt,count=a['count']*n,offset=off).reshape(a['count'],n)
    r=r.astype(np.float64)
    if a.get('normalized'): r/= {5120:127,5121:255,5122:32767,5123:65535}[a['componentType']]
    return r
def mat(n):
    if 'matrix' in n: return np.array(n['matrix']).reshape(4,4).T
    T=np.eye(4); 
    s=np.array(n.get('scale',[1,1,1])); q=n.get('rotation',[0,0,0,1]); t=n.get('translation',[0,0,0])
    x,y,z,w=q
    R=np.array([[1-2*(y*y+z*z),2*(x*y-z*w),2*(x*z+y*w)],[2*(x*y+z*w),1-2*(x*x+z*z),2*(y*z-x*w)],[2*(x*z-y*w),2*(y*z+x*w),1-2*(x*x+y*y)]])
    T[:3,:3]=R*s; T[:3,3]=t
    return T
def triangoli(p):
    js,b=leggi(p); out=[]
    def vai(i,M,padre):
        n=js['nodes'][i]; W=M@mat(n); nome=n.get('name','')
        if 'mesh' in n:
            for pr in js['meshes'][n['mesh']]['primitives']:
                if pr.get('mode',4)!=4: continue
                P=acc(js,b,pr['attributes']['POSITION'])
                P=(W[:3,:3]@P.T).T+W[:3,3]
                I=acc(js,b,pr['indices']).astype(int).ravel() if 'indices' in pr else np.arange(len(P))
                m=js['materials'][pr['material']]['name'] if 'material' in pr else ''
                out.append((nome,m,P[I].reshape(-1,3,3)))
        for c in n.get('children',[]): vai(c,W,nome)
    for r in js['scenes'][js.get('scene',0)]['nodes']: vai(r,np.eye(4),'')
    return js,out
if __name__=='__main__':
    js,out=triangoli(sys.argv[1])
    print(js.get('extensionsUsed'),len(out))
    for n,m,t in out:
        a=t.reshape(-1,3); print(f"{n:38s} {m:26s} {len(t):7d}  min {a.min(0).round(2)} max {a.max(0).round(2)}")
