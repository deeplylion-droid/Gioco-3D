# soffitto come proiezione (vetrata tremolante) invece che somma diffusa: ingrandimento, bordi morbidi, tremolio da caustica
import numpy as np
from PIL import Image
N=5; PASSO=1.1; ALTA=3.6; MEZZA=4.0
COL=np.array([[1.0,.42,.02],[1.0,.45,.70],[.5,.12,.85],[0.0,.78,.72],[.94,.92,.84]])
LIN=COL**2.2
S=300
g=np.linspace(-MEZZA,MEZZA,S); X,Z=np.meshgrid(g,g)
rng=np.random.default_rng(3)
def onde(x,z,t):
    h=np.zeros_like(x)
    for k in range(14):
        a=rng.uniform(0,2*np.pi); f=rng.uniform(1.6,5.0); p=rng.uniform(0,6.28)
        h+=np.sin((x*np.cos(a)+z*np.sin(a))*f+p+t)/f
    return h
H=onde(X,Z,0.0)
gx=np.gradient(H,g,axis=1); gz=np.gradient(H,g,axis=0)
lap=np.gradient(gx,g,axis=1)+np.gradient(gz,g,axis=0)
def soffitto(tolti,ingr=1.32,trem=0.10,morb=0.16):
    x=X/ingr+gx*trem*0.35; z=Z/ingr+gz*trem*0.35
    out=np.zeros((S,S,3))
    for r in range(N):
        for c in range(N):
            k=(c+2*r)%N
            if k in tolti: continue
            dx=np.abs(x-(c-2)*PASSO); dz=np.abs(z-(r-2)*PASSO)
            m=(1-np.clip((dx-0.5+morb)/(2*morb),0,1))*(1-np.clip((dz-0.5+morb)/(2*morb),0,1))
            m=m*m*(3-2*m)
            out+=m[...,None]*LIN[k]
    ca=np.clip(1.0+0.16*lap,0.25,3.0)**1.6
    return out*ca[...,None]
def tone(x): return np.clip((x/(x+0.5))*1.35,0,1)**(1/2.2)
im=Image.new("RGB",(S*4+9,S))
for j,t in enumerate([[],[3],[3,2],[3,2,0]]):
    a=tone(soffitto(t)*0.55+0.004)
    im.paste(Image.fromarray((a*255).astype('uint8')),(j*(S+3),0))
im.save("/tmp/claude-0/s/039842774802/scratchpad/infermeria_pozze_luce2.png")
