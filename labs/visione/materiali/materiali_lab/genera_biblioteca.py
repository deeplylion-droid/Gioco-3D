# Biblioteca di prova: texture piastrellabili fatte solo con numpy (sintesi spettrale), 1024x1024.
# A = rgb colore (sRGB), a altezza. B = rg normale OpenGL, b ruvidita', a cavita' (occlusione fine).
import numpy as np, os, sys
from PIL import Image
N=1024
U='prog/tex'
os.makedirs(U,exist_ok=True)
fy=np.fft.fftfreq(N)[:,None]*N; fx=np.fft.fftfreq(N)[None,:]*N
def rum(seme,k0,k1,pend=1.0,sx=1.0,sy=1.0):
    """rumore periodico in banda k0..k1 (cicli per texture); sx, sy stirano."""
    r=np.random.default_rng(seme)
    k=np.sqrt((fx*sx)**2+(fy*sy)**2)
    a=np.where((k>=k0)&(k<=k1),1.0/np.maximum(k,1e-6)**pend,0.0)
    f=np.fft.ifft2(np.fft.fft2(r.standard_normal((N,N)))*a).real
    f-=f.mean(); f/=f.std()+1e-9
    return f
def liscia(a,b,x):
    t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def sfoca(x,s):
    k2=(fx**2+fy**2); return np.fft.ifft2(np.fft.fft2(x)*np.exp(-2*(np.pi*s/N)**2*k2)).real
def normale(h_m,lato):
    """h in metri, lato della texture in metri -> normale OpenGL (y in su: la riga 0 e' in alto)."""
    p=lato/N
    dx=(np.roll(h_m,-1,1)-np.roll(h_m,1,1))/(2*p)
    dy=(np.roll(h_m,-1,0)-np.roll(h_m,1,0))/(2*p)
    nx=-dx; ny=dy; nz=np.ones_like(h_m); l=np.sqrt(nx*nx+ny*ny+nz*nz)
    return nx/l,ny/l,nz/l
def cavita(h,s1=3,s2=14):
    c=(h-sfoca(h,s1)); d=(h-sfoca(h,s2)); c=c/(c.std()+1e-9)*0.5+d/(d.std()+1e-9)*0.5
    return np.clip(1.0+np.minimum(c,0)*0.22,0.25,1.0)
def salva(i,nome,rgb,h01,h_m,lato,ruv,cav=None):
    nx,ny,nz=normale(h_m,lato)
    inc=np.degrees(np.arccos(np.clip(nz,-1,1)))
    cav=cavita(h_m) if cav is None else cav
    A=np.dstack([np.clip(rgb,0,1),np.clip(h01,0,1)])
    B=np.dstack([nx*0.5+0.5,ny*0.5+0.5,np.clip(ruv,0,1),np.clip(cav,0,1)])
    Image.fromarray((A*255+0.5).astype('uint8'),'RGBA').save(f'{U}/A_{i:02d}.png')
    Image.fromarray((B*255+0.5).astype('uint8'),'RGBA').save(f'{U}/B_{i:02d}.png')
    L=rgb@np.array([.2126,.7152,.0722]); 
    m=(sfoca(L,4)-sfoca(L,32)).std()/L.mean()
    print(f'{i:02d} {nome:18s} pendenza media {inc.mean():4.1f} gradi, contrasto medio {m:.3f}, fine {(L-sfoca(L,4)).std()/L.mean():.3f}')
def norm01(h): return (h-h.min())/(h.max()-h.min())
def tinta(c): return np.array(c)[None,None,:]

# 0 vernice navale: data a rullo su lamiera. Buccia d'arancia 3-8 mm, passate di rullo, qualche goccia. Lato 1 m.
buccia=rum(1,110,330,0.6); rullo=rum(2,3,60,0.8,sx=1.0,sy=14.0); onda=rum(3,1,7,1.0)
h=buccia*0.000030+rullo*0.000045+onda*0.00020
gr=np.random.default_rng(4); gocce=np.zeros((N,N))
yy,xx=np.mgrid[0:N,0:N]
for _ in range(26):   # colature di vernice fresca: rilievo sottile che finisce in una goccia
    x0,y0,l,w=gr.integers(N),gr.integers(N),gr.integers(60,260),gr.uniform(2.5,5)
    dx=(xx-x0+N/2)%N-N/2; dy=(yy-y0)%N
    c=np.exp(-(dx/w)**2)*liscia(0,20,dy)*(1-liscia(l-8,l+4,dy))*(0.45+0.55*liscia(l*0.6,l,dy))
    gocce=np.maximum(gocce,c)
h+=gocce*0.00055
v=0.5+0.012*rum(5,1,6)+0.010*rum(6,20,120,0.8)-0.02*liscia(1.4,2.6,rum(7,40,200,0.4))
rgb=np.repeat(v[...,None],3,2)
ruv=0.42+0.045*rum(8,2,30,1.0)+0.03*rullo-0.05*gocce
salva(0,'vernice',rgb,0.55+0.10*norm01(rum(9,6,90,0.9))+0.35*0,h,1.0,ruv)
np.save('/tmp/claude-0/s/039842774802/scratchpad/materiali_lab/altezza_vernice.npy',h)

# 1 ferro arrugginito: crosta, crateri, scaglie. Lato 1 m.
base=rum(11,2,40,1.0); cr=rum(12,30,260,0.7); scaglia=np.abs(rum(13,6,70,1.0))
h=base*0.0006+cr*0.00022-liscia(1.2,2.4,rum(14,25,140,0.5))*0.0012
t=norm01(0.55*base+0.45*cr+0.4*rum(15,1,8))
c1,c2,c3=np.array([.115,.062,.045]),np.array([.30,.135,.06]),np.array([.46,.245,.10])
a=liscia(.25,.62,t)[...,None]; b=liscia(.66,.92,t)[...,None]
rgb=(c1*(1-a)+c2*a)*(1-b)+c3*b
ruv=0.80+0.07*cr*0.5
salva(1,'ruggine',rgb,norm01(h),h,1.0,ruv)

# 2 antiruggine (minio grigio-verde): il fondo che si vede quando la vernice si stacca. Lato 1 m.
g=rum(21,2,40,1.0); gra=rum(22,60,300,0.4,sx=9.0,sy=1.0)
h=rum(23,60,300,0.6)*0.00003+g*0.0001-liscia(1.9,2.8,gra)*0.0002
v=0.36+0.03*g*0.5
rgb=np.dstack([v*1.02,v*0.86,v*0.74])
salva(2,'antiruggine',rgb,norm01(h),h,1.0,0.68+0.04*g)

# 3 cemento lisciato: calmo nel colore, vivo nel rilievo. Lato 2 m.
g=rum(31,1,9,1.1); f=rum(32,40,400,0.7); bolle=liscia(2.1,2.9,rum(33,60,220,0.3))
h=g*0.0009+f*0.00010-bolle*0.0022
v=0.36*(1+0.03*rum(34,2,20,1.0)+0.012*f-0.10*bolle)
rgb=np.dstack([v*1.0,v*0.985,v*0.95])
salva(3,'cemento',rgb,norm01(h),h,2.0,0.82+0.03*f)

# maschere (R8): 0 colature, 1 rumore largo, 2 fili di lei (distanza), 3 impronte e strisciate
def salva1(i,x): Image.fromarray((np.clip(x,0,1)*255+0.5).astype('uint8'),'L').save(f'{U}/M_{i:02d}.png')
fili=rum(41,10,240,0.75,sx=1.0,sy=38.0)
larghi=rum(42,3,40,1.0,sx=1.0,sy=18.0)
salva1(0,0.5+0.20*fili+0.12*larghi)
salva1(1,norm01(rum(43,1,200,1.25)))
