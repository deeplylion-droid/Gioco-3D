# riduce le texture di un GLB (per le prove su llvmpipe): python3 riduci_glb.py in.glb out.glb lato
import json,struct,io,sys
from PIL import Image
src,dst,lato=sys.argv[1],sys.argv[2],int(sys.argv[3])
b=open(src,'rb').read()
l=struct.unpack('<I',b[12:16])[0]; j=json.loads(b[20:20+l]); off=20+l; bl=struct.unpack('<I',b[off:off+4])[0]; B=b[off+8:off+8+bl]
imgbv={im['bufferView']:k for k,im in enumerate(j.get('images',[]))}
out=bytearray(); nbv=[]
for i,bv in enumerate(j['bufferViews']):
    d=B[bv.get('byteOffset',0):bv.get('byteOffset',0)+bv['byteLength']]
    if i in imgbv:
        im=Image.open(io.BytesIO(d)); a=im.mode in('RGBA','LA','P') and j['images'][imgbv[i]].get('mimeType')=='image/png'
        im.thumbnail((lato,lato),Image.LANCZOS); o=io.BytesIO()
        if a: im.convert('RGBA').save(o,'PNG'); j['images'][imgbv[i]]['mimeType']='image/png'
        else: im.convert('RGB').save(o,'JPEG',quality=88); j['images'][imgbv[i]]['mimeType']='image/jpeg'
        d=o.getvalue()
    while len(out)%4: out.append(0)
    n=dict(bv); n['byteOffset']=len(out); n['byteLength']=len(d); nbv.append(n); out+=d
while len(out)%4: out.append(0)
j['bufferViews']=nbv; j['buffers'][0]['byteLength']=len(out)
js=json.dumps(j,separators=(',',':')).encode()
while len(js)%4: js+=b' '
open(dst,'wb').write(struct.pack('<4sII',b'glTF',2,12+8+len(js)+8+len(out))+struct.pack('<I4s',len(js),b'JSON')+js+struct.pack('<I4s',len(out),b'BIN\0')+bytes(out))
print(dst,len(out)//1024,'KB')
