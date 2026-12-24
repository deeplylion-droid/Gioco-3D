# prova severa: 60 fotogrammi, girata veloce (1500 px/s) con grana o senza, 2,5 e 6 Mbit; confronto per correlazione dei blocchi
import subprocess,os,numpy as np
from PIL import Image
def run(c): subprocess.run(c,check=True,stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL)
def lum(p):
    a=np.asarray(Image.open(p).convert('RGB')).astype(np.float32)/255; return (0.2126*a[...,0]+0.7152*a[...,1]+0.0722*a[...,2])*100
def B(L,t=16):
    h,w=L.shape[0]//t*t,L.shape[1]//t*t
    return L[:h,:w].reshape(h//t,t,w//t,t).transpose(0,2,1,3).reshape(-1,t*t)
for n in ('acq_bimbo','corr_fiume','lei_incombe'):
  for grana in (0,1):
    src=f'repo/{n}.jpg'; ref=f'video/{n}_g{grana}_ref.mp4'
    noise=",noise=alls=9:allf=t" if grana else ""
    # mezzo secondo di girata avanti e indietro: la camera scorre sull'immagine allargata
    vf=f"scale=2560:1440,crop=1280:720:x='640+600*sin(2*PI*t/1.6)':y='360+120*sin(2*PI*t/1.1)',fps=60{noise},format=yuv420p"
    run(['nice','-n','15','ffmpeg','-y','-loop','1','-framerate','60','-i',src,'-vf',vf,'-frames:v','180','-c:v','libx264','-preset','ultrafast','-qp','0',ref])
    T='2.1'
    run(['ffmpeg','-y','-ss',T,'-i',ref,'-frames:v','1','video/r.png']); R=B(lum('video/r.png')); m=R.mean(1); s=R.std(1)
    out=f"{n:12s} grana{grana}"
    for kb in (6000,2500):
        run(['nice','-n','15','ffmpeg','-y','-i',ref,'-c:v','libx264','-preset','veryfast','-b:v',f'{kb}k','-maxrate',f'{kb}k','-bufsize',f'{2*kb}k','-pix_fmt','yuv420p','video/o.mp4'])
        run(['ffmpeg','-y','-ss',T,'-i','video/o.mp4','-frames:v','1','video/c.png']); C=B(lum('video/c.png'))
        R0=R-R.mean(1,keepdims=True); C0=C-C.mean(1,keepdims=True)
        cor=(R0*C0).sum(1)/np.maximum(np.sqrt((R0**2).sum(1)*(C0**2).sum(1)),1e-6)
        out+=f" | {kb}k"
        for lo,hi in ((0.5,4),(4,10),(10,30),(30,100)):
            k=(m>=lo)&(m<hi)&(s>0.45)
            out+="    -" if k.sum()<25 else f" {cor[k].mean()*100:4.0f}"
    print(out,flush=True)
