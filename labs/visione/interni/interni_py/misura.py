import sys, numpy as np
from PIL import Image
D='/home/user/lettura/scatti/fasce/'
nomi={'interni_00.jpg':['g000_e','g000_n','g000_o','g000_s','g001_e','g001_n'],
'interni_01.jpg':['g001_o','g001_s','g002_e','g002_n','g002_o','g002_s'],
'interni_02.jpg':['g003_e','g003_n','g003_o','g003_s','g004_e','g004_n'],
'interni_03.jpg':['g004_o','g004_s']}
tot=[]
for f,l in nomi.items():
    im=np.asarray(Image.open(D+f).convert('RGB')).astype(float)
    for i,n in enumerate(l):
        r,c=divmod(i,3)
        t=im[r*270:(r+1)*270,c*480:(c+1)*480]
        t=t[16:]  # via l'etichetta
        Y=0.2126*t[...,0]+0.7152*t[...,1]+0.0722*t[...,2]
        nero=(Y<8).mean()*100
        # dominanza rossa: pixel con R > 2*max(G,B) e R>20
        ros=((t[...,0]>2*np.maximum(t[...,1],t[...,2]))&(t[...,0]>20)).mean()*100
        # dettaglio locale: energia del gradiente
        gy,gx=np.gradient(Y)
        det=np.hypot(gx,gy).mean()
        blu=((t[...,2]>1.15*t[...,0])&(Y>8)).mean()*100
        tot.append((n,Y.mean(),nero,ros,blu,det))
        print(f'{n:8s} lum {Y.mean():6.1f}  nero<8 {nero:5.1f}%  rosso {ros:5.1f}%  freddo {blu:5.1f}%  dettaglio {det:4.2f}')
a=np.array([x[1:] for x in tot]); print('media', a.mean(0).round(1))
