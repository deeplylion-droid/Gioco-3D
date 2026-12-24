import glob,os,json,numpy as np
from PIL import Image
from griglia_misure import misura
W,H=640,360
out={}
# riquadri che nello scatto guardano fuori dal mondo (cielo a strisce): li escludo, sono vani aperti del banco di scatto
def e_cielo(r,p):
    a=np.asarray(p).astype(np.float32); 
    m=a.mean((0,1)); return r['sotto4']<25 and r['p95']<30 and 12<r['med']<24 and m[2]>m[0]*1.25 and r['p99']<34 and r['piatti']<6
for f in sorted(glob.glob('/home/user/lettura/scatti/occhi_*.jpg')):
    im=Image.open(f).convert('RGB'); z=os.path.basename(f)[6:-4]; L=[]; cielo=0; i=0
    for y in range(0,im.size[1]-H+1,H):
        for x in range(0,im.size[0]-W+1,W):
            p=im.crop((x,y,x+W,y+H)); a=np.asarray(p)
            if a[:22,:260].max()<60: continue
            r=misura(p,True); i+=1
            if e_cielo(r,p): cielo+=1; continue
            r['pos']=(y//H,x//W); L.append(r)
    out[z]=L
    g=lambda k:np.array([r[k] for r in L],float)
    classeL=(g('sotto4')<=53)&(g('med')>=3.5)&(g('p95')>=25)&(g('p99')>=40)
    classeB=(g('sotto4')<=65)&(g('med')>=2.5)&(g('p95')>=14)&(g('p99')>=30)
    ciechi=g('sotto6')>=90
    mono=(g('dom')>85)&(g('colorati')>30)
    mini=g('mini_stacca')>=40
    print(f"{z:20s} n{len(L):3d} cielo{cielo} | <4 {g('sotto4').mean():3.0f}% med {np.median(g('med')):4.1f} P95 {g('p95').mean():3.0f} P99 {g('p99').mean():3.0f} | passa L {classeL.mean()*100:3.0f}% B {(classeL|classeB).mean()*100:3.0f}% | ciechi {ciechi.mean()*100:3.0f}% | una tinta {mono.mean()*100:3.0f}% | miniatura {mini.mean()*100:3.0f}% | piatti {g('piatti').mean():3.0f}%")
tot=sum(out.values(),[])
g=lambda k:np.array([r[k] for r in tot],float)
cL=(g('sotto4')<=53)&(g('med')>=3.5)&(g('p95')>=25)&(g('p99')>=40); cB=(g('sotto4')<=65)&(g('med')>=2.5)&(g('p95')>=14)&(g('p99')>=30)
print('TUTTE',len(tot),'L',round(cL.mean()*100),'B',round((cL|cB).mean()*100),'ciechi',round((g('sotto6')>=90).mean()*100),'mini',round((g('mini_stacca')>=40).mean()*100),'tutte e tre', round((((cL|cB))&(g('mini_stacca')>=40)&~((g('dom')>85)&(g('colorati')>30))).mean()*100))
json.dump({k:[{a:(float(b) if not isinstance(b,tuple) else b) for a,b in r.items()} for r in v] for k,v in out.items()},open('zone.json','w'))
