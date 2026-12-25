import subprocess,sys,os,numpy as np
from PIL import Image
imgs=sys.argv[1:]
def run(c): subprocess.run(c,check=True,stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL)
VF="scale=2560:-2,zoompan=z='1.02+0.0010*on':x='iw/2-(iw/zoom/2)+on*1.2':y='ih/2-(ih/zoom/2)':d=120:s=1280x720:fps=30,format=yuv420p"
def lum(p): 
    a=np.asarray(Image.open(p).convert('RGB')).astype(np.float32)/255; return (0.2126*a[...,0]+0.7152*a[...,1]+0.0722*a[...,2])*100
def blocchi(L,t=16):
    h,w=L.shape[0]//t*t,L.shape[1]//t*t
    return L[:h,:w].reshape(h//t,t,w//t,t).transpose(0,2,1,3).reshape(-1,t*t)
for n in imgs:
    src=f'repo/{n}.jpg' if os.path.exists(f'repo/{n}.jpg') else n
    b=os.path.basename(src)[:-4]
    ref=f'video/{b}_ref.mp4'
    run(['nice','-n','15','ffmpeg','-y','-loop','1','-i',src,'-vf',VF,'-frames:v','120','-c:v','libx264','-preset','ultrafast','-qp','0',ref])
    run(['ffmpeg','-y','-ss','3.2','-i',ref,'-frames:v','1',f'video/{b}_ref.png'])
    R=blocchi(lum(f'video/{b}_ref.png'))
    m=R.mean(1); s=R.std(1)
    riga=f"{b:22s}"
    for kb in (6000,3000,1500):
        o=f'video/{b}_{kb}.mp4'
        run(['nice','-n','15','ffmpeg','-y','-i',ref,'-c:v','libx264','-preset','veryfast','-b:v',f'{kb}k','-maxrate',f'{kb}k','-bufsize',f'{2*kb}k','-pix_fmt','yuv420p',o])
        run(['ffmpeg','-y','-ss','3.2','-i',o,'-frames:v','1',f'video/{b}_{kb}.png'])
        C=blocchi(lum(f'video/{b}_{kb}.png')); sc=C.std(1)
        riga+=f" | {kb}k:"
        for lo,hi in ((0.5,4),(4,10),(10,30),(30,100)):
            k=(m>=lo)&(m<hi)&(s>0.35)
            if k.sum()<25: riga+="   -"; continue
            riga+=f" {np.minimum(sc[k]/s[k],1.0).mean()*100:3.0f}"
    print(riga+f"   (blocchi scuri con dettaglio {((m<4)&(s>0.35)).mean()*100:.0f}%)",flush=True)
