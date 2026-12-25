import numpy as np
from PIL import Image
SP='/tmp/claude-0/s/039842774802/scratchpad/'
im=Image.open(SP+'interni_img/docs_report_render_grafica_campione_combinato_corridoio.jpg').convert('RGB').resize((1280,720))
A=np.asarray(im).astype(np.float32); H,W,_=A.shape
def torci(fuga, angolo, spinta, fondo=20.0, mezza=1.3, f=0.832, da=4.0):
    yy,xx=np.mgrid[0:H,0:W].astype(np.float32)
    vx=(xx/W-fuga[0])*(W/H); vy=(yy/H-fuga[1])
    r=np.maximum(np.hypot(vx,vy),1e-4); d=f*mezza/r
    w=np.clip((d-da)/(fondo-da),0,1)**1.4
    a=-np.radians(angolo)*w; k=w*f/np.maximum(np.minimum(d,fondo),.1)
    ux=vx-spinta[0]*k; uy=vy-spinta[1]*k
    sx=np.cos(a)*ux-np.sin(a)*uy; sy=np.sin(a)*ux+np.cos(a)*uy
    X=np.clip((fuga[0]+sx*H/W)*W,0,W-1); Y=np.clip((fuga[1]+sy)*H,0,H-1)
    x0=X.astype(int); y0=Y.astype(int); return A[y0,x0], np.hypot(X-xx,Y-yy)
fu=(0.512,0.50)
fogli=[A]
for ang,sp in ((5,(0.25,-0.18)),(-5,(-0.25,0.18))):
    B,s=torci(fu,ang,sp); fogli.append(B); print('angolo',ang,'spinta',sp,'spostamento massimo %.1f px a 720p (%.1f a 1080p)'%(s.max(),s.max()*1.5))
r=[f[210:510,400:880] for f in fogli]
Image.fromarray(np.concatenate(r,1).astype(np.uint8)).save(SP+'interni_torsione.png')
