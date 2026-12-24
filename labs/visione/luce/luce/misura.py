import sys, os, glob
import numpy as np
from PIL import Image
D='/home/user/lettura/scatti/fasce'
# griglia 3x2 di 480x270 con etichetta gialla in alto a sinistra
def lum(img):
    a=img.astype(np.float32)/255.
    return 0.2126*a[...,0]+0.7152*a[...,1]+0.0722*a[...,2]   # luma sul segnale (0..1), quello che si legge in uno scatto
def stat(t):
    # toglie l'etichetta (prime 14 righe, fino a x 170) e il mirino
    m=np.ones(t.shape[:2],bool); m[:14,:190]=False
    L=lum(t); H,W=L.shape
    m[H//2-3:H//2+3,W//2-3:W//2+3]=False
    v=L[m]*100
    a=t.astype(np.float32)/255.
    mx=a.max(-1); mn=a.min(-1)
    sat=np.where(mx>0.02,(mx-mn)/np.maximum(mx,1e-4),0)
    vis=(L*100>5)&m
    # quota di pixel visibili dominati dal rosso
    R,G,B=a[...,0],a[...,1],a[...,2]
    rosso=((R>1.8*G)&(R>1.8*B)&vis).sum()/max(vis.sum(),1)*100
    # strada: trapezio in basso al centro
    yy,xx=np.mgrid[0:H,0:W]
    fr=(yy>H*0.60)&(abs(xx-W/2)<W*(0.10+0.30*(yy-H*0.60)/(H*0.40)))&m
    st=L[fr]*100
    return dict(p50=np.percentile(v,50),p5=np.percentile(v,5),p95=np.percentile(v,95),p99=np.percentile(v,99),media=v.mean(),
      nero2=(v<2).mean()*100,nero4=(v<4).mean()*100,sopra10=(v>10).mean()*100,sopra25=(v>25).mean()*100,sopra60=(v>60).mean()*100,rosso=rosso,strada_med=np.median(st),strada_p90=np.percentile(st,90),sat=np.median(sat[vis]) if vis.any() else 0)
rows=[]
for f in sorted(glob.glob(D+'/*.jpg')):
    im=np.asarray(Image.open(f).convert('RGB'))
    H,W=im.shape[:2]
    n=0
    for r in range(H//270):
        for c in range(3):
            t=im[r*270:(r+1)*270,c*480:(c+1)*480]
            if t.shape[1]<480: continue
            if t.max()<12: continue
            # riquadro vuoto (senza etichetta)
            et=t[:14,:190].astype(int); 
            if not ((et[...,0]>150)&(et[...,1]>150)&(et[...,2]<120)).any(): continue
            s=stat(t); s['f']=os.path.basename(f)[:-4]; s['i']=r*3+c; rows.append(s)
import json
json.dump([{k:(float(v) if not isinstance(v,(str,int)) else v) for k,v in r.items()} for r in rows],open('/tmp/claude-0/s/039842774802/scratchpad/luce/misure.json','w'))
import collections
g=collections.defaultdict(list)
for r in rows: g[r['f'].rsplit('_',1)[0]].append(r)
print('%-20s %4s | %5s %5s %5s %5s | %6s %6s %6s %6s | %5s | %6s %6s'%('zona','n','p5','p50','p95','p99','<2%','<4%','>10%','>25%','rosso','strMed','strP90'))
for z,rs in g.items():
    f=lambda k:np.mean([r[k] for r in rs])
    print('%-20s %4d | %5.1f %5.1f %5.1f %5.1f | %6.1f %6.1f %6.1f %6.1f | %5.1f | %6.1f %6.1f'%(z,len(rs),f('p5'),f('p50'),f('p95'),f('p99'),f('nero2'),f('nero4'),f('sopra10'),f('sopra25'),f('rosso'),f('strada_med'),f('strada_p90')))
    print('     riquadri con oltre il 60%% di pixel sotto 4: %d su %d; oltre il 90%%: %d; picco p99<20: %d'%(sum(r['nero4']>60 for r in rs),len(rs),sum(r['nero4']>90 for r in rs),sum(r['p99']<20 for r in rs)))
