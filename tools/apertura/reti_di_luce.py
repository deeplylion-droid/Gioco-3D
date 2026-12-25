# Le reti di luce della traversata: raggi rifratti da 40 onde vere, raccolti sul fondo.
import numpy as np, sys
from PIL import Image
from scipy.ndimage import gaussian_filter
rng=np.random.default_rng(1997); N=1024; L=1.0; S=3
g=(np.arange(N*S)+.5)/(N*S); X,Y=np.meshgrid(g,g)
dx=np.zeros_like(X); dy=np.zeros_like(X)
for i in range(40):
    k=rng.integers(5,24); a=rng.uniform(0,2*np.pi); kx,ky=round(k*np.cos(a)),round(k*np.sin(a))
    kk=max(np.hypot(kx,ky),1); A=0.0052/kk**1.15; f=rng.uniform(0,2*np.pi)
    c=np.cos(2*np.pi*(kx*X+ky*Y)+f)*A*2*np.pi
    dx+=kx*c; dy+=ky*c
px=((X+dx)%1*N).astype(int).ravel(); py=((Y+dy)%1*N).astype(int).ravel()
H=np.bincount(py*N+px,minlength=N*N).reshape(N,N).astype(float)/S**2
H=gaussian_filter(H,0.8,mode='wrap'); print(H.min(),H.max(),np.percentile(H,[5,50,95,99]))
v=np.clip((H/ np.percentile(H,99.3)),0,1)**0.8
v=0.10+0.90*v
yy,xx=np.mgrid[-1:1:N*1j,-1:1:N*1j]; v*=np.clip((1-np.hypot(xx,yy))/0.06,0,1)
rgb=np.stack([v**1.25,v**1.0,v**0.95],-1)
Image.fromarray((rgb*255).astype('uint8')).save(sys.argv[1],quality=92)
# La stessa rete senza fondo, solo i fili: per le proiezioni sulle piastrelle (niente velo chiaro sulle zone buie).
if len(sys.argv)>2:
    w=np.clip((H/np.percentile(H,99.5)-0.36)/0.64,0,1)**1.35*np.clip((1-np.hypot(xx,yy))/0.25,0,1)
    Image.fromarray((np.stack([w**1.3,w,w**0.92],-1)*255).astype('uint8')).save(sys.argv[2],quality=92)
