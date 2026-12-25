import json,collections,re
import numpy as np
from PIL import Image
D='/home/user/lettura/scatti/fasce/'
import glob,os
def tiles():
    for f in sorted(glob.glob(D+'*.jpg')):
        im=np.asarray(Image.open(f).convert('RGB'))
        for r in range(im.shape[0]//270):
            for c in range(3):
                t=im[r*270:(r+1)*270,c*480:(c+1)*480]
                et=t[:14,:190].astype(int)
                if not ((et[...,0]>150)&(et[...,1]>150)&(et[...,2]<120)).any(): continue
                yield os.path.basename(f)[:-4].rsplit('_',1)[0],t
def m(t):
    H,W=t.shape[:2]; a=t.astype(np.float32)/255; L=(a*[0.2126,0.7152,0.0722]).sum(-1)*100
    k=np.ones((H,W),bool); k[:14,:190]=False; k[H//2-3:H//2+3,W//2-3:W//2+3]=False
    v=L[k]; mx=a.max(-1); mn=a.min(-1); sat=np.where(mx>.02,(mx-mn)/np.maximum(mx,1e-4),0)
    yy,xx=np.mgrid[0:H,0:W]; fr=(yy>H*.6)&(abs(xx-W/2)<W*(.10+.30*(yy-H*.6)/(H*.4)))&k
    vis=(L>5)&k
    piatto=((sat>.85)&(L>3)&k).sum()/k.sum()*100
    return dict(n4=(v<4).mean()*100,p95=np.percentile(v,95),p99=np.percentile(v,99),st=np.median(L[fr]),piatto=piatto,cielo=0)
g=collections.defaultdict(list)
for z,t in tiles(): g[z].append(m(t))
tot=[0,0,0]
print('zona                 n | leggibile(N4<=45,p95>=22,p99>=45,strada>=7) | buia(N4<=60,p95>=14,p99>=30,strada>=4) | saturo piatto medio')
for z,l in g.items():
    a=sum(x['n4']<=45 and x['p95']>=22 and x['p99']>=45 and x['st']>=7 for x in l)
    b=sum(x['n4']<=60 and x['p95']>=14 and x['p99']>=30 and x['st']>=4 for x in l)
    tot[0]+=a;tot[1]+=b;tot[2]+=len(l)
    print('%-20s %3d | %3d | %3d | %4.1f'%(z,len(l),a,b,np.mean([x['piatto'] for x in l])))
print(tot)
