import sys, math
sys.path.insert(0,'/tmp/claude-0/s/039842774802/scratchpad/racconto_foto')
import figure as F
from figure import *
from componi import g
import os
H,W=720,1280; CV=62.0; KV=math.tan(math.radians(CV/2))
if not os.path.exists(O+'largo.npy'):
    o,d=raggi(H,CV,W/H,SU); v,t,obj=colore(o,d,False); np.save(O+'largo.npy',v); np.save(O+'largo_t.npy',t)
v=np.load(O+'largo.npy'); t=np.load(O+'largo_t.npy')
def pr2(p):
    q=np.array(p,float)-OCCHI; u=q[0]/q[2]; w=q[1]/q[2]-SU
    return ((u/(2*KV)*H+W/2),(0.5-w/(2*KV))*H)
F.pr=pr2; F.scala=lambda z: H/(z*2*KV)
y,x=np.mgrid[0:H,0:W]; u0,v0=pr2(LANT); u1,v1=pr2(OBLO); r=H/1024*F.K/KV*1.0*1024/720
sc=(H/(2*KV))/(1024/(2*F.K))
gg=1.15*np.exp(-(((x-u0)/(360*sc))**2+((y-v0)/(300*sc))**2))+0.95*np.exp(-(((x-u1)/(250*sc))**2+((y-v1)/(250*sc))**2))+0.35*np.exp(-(((x-W/2)/(330*sc))**2+((y-H*0.62)/(230*sc))**2))
v=v*np.clip(gg*0.85+0.05,0,1.25)[...,None]
def metti2(base,nome,x,z):
    im=F.FIG[nome]; bb=im.getchannel('A').point(lambda q:255 if q>60 else 0).getbbox(); im=im.crop(bb)
    hh=F.ALT[nome]*F.scala(z); ww=im.width*hh/im.height; im=im.resize((max(2,int(ww)),max(2,int(hh))),Image.LANCZOS)
    a=F.luce(im,x,z,-1 if x<0 else 1); u,vv=pr2((x,0.0,z)); X=int(u-ww/2); Y=int(vv-hh); h,w=a.shape[:2]
    xs=slice(max(0,X),min(W,X+w)); ys=slice(max(0,Y),min(H,Y+h))
    if xs.start>=xs.stop or ys.start>=ys.stop: return
    pa=a[ys.start-Y:ys.stop-Y, xs.start-X:xs.stop-X]; al=pa[...,3:4]/255*(t[ys,xs][...,None]>z-0.02)
    base[ys,xs]=base[ys,xs]*(1-al)+pa[...,:3]/255*al
for n,xx,z in [('ombrello',-1.40,4.8),('delfino',1.40,4.8),('secchiello',-1.34,4.1),('coccodrillo',1.34,4.1),('cubo',-1.20,3.45),('agnello',1.18,3.45)]: metti2(v,n,xx,z)
fondo=Image.fromarray((g(v)*255).astype('uint8'))
from sviluppo import foto, carta
lato=int(round(H*F.K/KV)); print('lato immagine px',lato, 'quota', lato/H)
im,m,(x0,y0)=carta(foto(1.0)); s=lato/1024
im=im.resize((int(im.width*s),int(im.height*s)),Image.LANCZOS); m=m.resize(im.size,Image.LANCZOS)
cx,cy=W/2,H/2
for nome,dx,dy in (('combacia.jpg',0,0),):
    q=fondo.copy(); 
    om=Image.new('L',q.size,0); om.paste(m,(int(cx-lato/2-x0*s)+10,int(cy-lato/2-y0*s)+16)); om=om.filter(ImageFilter.GaussianBlur(14)).point(lambda p:int(p*0.6))
    q.paste(Image.new('RGB',q.size,(0,0,0)),(0,0),om)
    q.paste(im,(int(round(cx-lato/2-x0*s))+dx,int(round(cy-lato/2-y0*s))+dy),m); q.save(O+nome,quality=90)
fondo.save(O+'senza_foto.jpg',quality=90)
