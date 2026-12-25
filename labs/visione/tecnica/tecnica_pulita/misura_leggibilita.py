# Metriche di leggibilita sugli scatti a fasce (6 riquadri 480x270 per immagine)
import sys, glob, os, re
import numpy as np
from PIL import Image
base='/home/user/lettura/scatti/fasce'
rows={}
allv=[]
for f in sorted(glob.glob(base+'/*.jpg')):
    im=np.asarray(Image.open(f).convert('RGB')).astype(np.float32)
    h,w,_=im.shape
    zona=re.sub(r'_\d+$','',os.path.basename(f)[:-4])
    for r in range(h//270):
        for c in range(w//480):
            t=im[r*270:(r+1)*270,c*480:(c+1)*480]
            if t.shape[:2]!=(270,480): continue
            if t.max()<1: continue
            m=np.ones((270,480),bool); m[:16,:170]=False
            lum=(0.2126*t[...,0]+0.7152*t[...,1]+0.0722*t[...,2])
            mx=t.max(axis=2)
            L=lum[m]; M=mx[m]
            nero=(M<13).mean()*100   # canale piu forte sotto 13/255 (~5%)
            nerissimo=(M<6).mean()*100
            bruc=(lum[m]>245).mean()*100
            # strada: trapezio centrale basso (dove si cammina)
            road=lum[165:262,130:350]
            p10,p50,p90,p99=np.percentile(L,[10,50,90,99])
            rp5,rp95=np.percentile(road,[5,95])
            # contrasto centrale: std in blocchi
            allv.append((zona,os.path.basename(f),r*3+c,nero,nerissimo,p50,p90,p99,road.mean(),rp95-rp5,bruc))
import collections
d=collections.defaultdict(list)
for a in allv: d[a[0]].append(a)
print('%-22s %4s %6s %6s %6s %6s %6s %6s %8s %8s %9s'%('zona','n','nero%','<6%','p50','p90','p99','strada','contr','>60%nero','strada<8'))
for z,v in d.items():
    A=np.array([x[3:] for x in v],float)
    print('%-22s %4d %6.1f %6.1f %6.1f %6.1f %6.1f %6.1f %8.1f %8d%% %8d%%'%(z,len(v),A[:,0].mean(),A[:,1].mean(),A[:,2].mean(),A[:,3].mean(),A[:,4].mean(),A[:,5].mean(),A[:,6].mean(),round((A[:,0]>60).mean()*100),round((A[:,5]<8).mean()*100)))
A=np.array([x[3:] for x in allv],float)
print('TUTTI',len(allv),A.mean(axis=0).round(1), 'riquadri >60%% nero: %d%%'%round((A[:,0]>60).mean()*100), 'strada <8: %d%%'%round((A[:,5]<8).mean()*100))
