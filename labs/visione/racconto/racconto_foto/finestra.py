import sys, math
sys.path.insert(0,'/tmp/claude-0/s/039842774802/scratchpad/racconto_foto')
from PIL import Image, ImageFilter, ImageDraw
import numpy as np
from sviluppo import foto, rumore, O
H,W=720,1280; KV=math.tan(math.radians(31)); K=math.tan(math.radians(44.7/2)); KF=math.tan(math.radians(24.7/2))
fondo=Image.open(O+'senza_foto.jpg').convert('RGB')
fin=Image.fromarray((np.clip(foto(1.0)*1.12,0,1)*255).astype('uint8'))
s=(H*K/KV)/1024.0                                   # pixel di schermo per pixel della foto vecchia, allineata al mondo
grande=fin.resize((int(1024*s),)*2,Image.LANCZOS); gx,gy=W/2-grande.width/2,H/2-grande.height/2
lato=int(H*KF/KV); print('lato finestra',lato,lato/H)
def carta_px(l):
    w,h=int(l/0.896),int(l/0.738); sp=rumore((h,w),40,4)[...,None]; c=np.ones((h,w,3))*np.array([206,198,176])*(0.86+0.2*sp)
    yy,xx=np.mgrid[0:h,0:w]; e=np.minimum(np.minimum(xx,w-xx),np.minimum(yy,h-yy)); c*=(0.66+0.34*np.clip(e/16,0,1))[...,None]
    im=Image.fromarray(np.clip(c*0.86,0,255).astype('uint8')); m=Image.new('L',(w,h),0); ImageDraw.Draw(m).rounded_rectangle((0,0,w-1,h-1),9,fill=255); return im,m,int(w*0.051),int(h*0.061)
def tieni(cx,cy,ang=0):
    q=fondo.copy(); im,m,x0,y0=carta_px(lato); X,Y=int(cx-lato/2),int(cy-lato/2)
    # dentro il bordo bianco, il mondo di allora, fermo rispetto alla stanza
    cr=grande.crop((int(X-gx),int(Y-gy),int(X-gx)+lato,int(Y-gy)+lato)); im.paste(cr,(x0,y0))
    om=Image.new('L',q.size,0); om.paste(m,(X-x0+8,Y-y0+12)); om=om.filter(ImageFilter.GaussianBlur(10)).point(lambda p:int(p*0.65)); q.paste((0,0,0),(0,0),om)
    q.paste(im,(X-x0,Y-y0),m); return q
a=tieni(640,372); b=tieni(792,440); c=tieni(486,440)
sh=Image.new('RGB',(W*2+10,H*2+10),(20,20,20)); sh.paste(fondo,(0,0)); sh.paste(a,(W+10,0)); sh.paste(c,(0,H+10)); sh.paste(b,(W+10,H+10)); sh.resize((1600,int(1600*(H*2+10)/(W*2+10))),Image.LANCZOS).save(O+'finestra.jpg',quality=90)
