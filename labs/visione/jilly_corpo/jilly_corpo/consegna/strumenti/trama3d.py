# Trama 3D ripetibile (RGBA8, 64^3): R = distanza dalla crepa (Worley F2-F1), G = rete di vene (cresta di rumore), B = macchie basse, A = distanza dalla goccia (Worley F1)
import numpy as np, sys
n=64
rng=np.random.default_rng(1996)
g=(np.stack(np.meshgrid(*[np.arange(n)]*3,indexing='ij'),-1)+0.5)/n
def fbm(celle,ottave,seme):
    r=np.random.default_rng(seme); out=np.zeros((n,n,n)); amp=1; tot=0
    for o in range(ottave):
        c=celle*2**o; v=r.random((c,c,c)); p=g*c; i=np.floor(p).astype(int); f=p-i; f=f*f*f*(f*(f*6-15)+10); s=0
        for dx in(0,1):
            for dy in(0,1):
                for dz in(0,1):
                    w=(f[...,0] if dx else 1-f[...,0])*(f[...,1] if dy else 1-f[...,1])*(f[...,2] if dz else 1-f[...,2])
                    s=s+w*v[(i[...,0]+dx)%c,(i[...,1]+dy)%c,(i[...,2]+dz)%c]
        out+=amp*s; tot+=amp; amp*=.5
    return out/tot
def worley(c,seme,pos,jit=0.95):
    r=np.random.default_rng(seme); pt=r.random((c,c,c,3))*jit; p=(pos%1.0)*c; i=np.floor(p).astype(int); f1=np.full((n,n,n),9.); f2=f1.copy()
    for dx in(-1,0,1):
        for dy in(-1,0,1):
            for dz in(-1,0,1):
                k=i+np.array([dx,dy,dz]); q=pt[k[...,0]%c,k[...,1]%c,k[...,2]%c]+k; d=np.linalg.norm(q-p,axis=-1)
                nf1=np.minimum(f1,d); f2=np.where(d<f1,f1,np.minimum(f2,d)); f1=nf1
    return f1,f2
w=np.stack([fbm(4,3,s)-.5 for s in(1,2,3)],-1)*0.16
f1,f2=worley(5,7,g+w); R=np.clip((f2-f1)/0.6,0,1)
def cresta(c,s): v=fbm(c,2,s); v=(v-v.min())/np.ptp(v); return 1-np.abs(2*v-1)
G=np.clip(np.maximum(cresta(5,11)**6,0.75*cresta(9,12)**7),0,1)
B=fbm(3,4,21); B=(B-B.min())/np.ptp(B)
a1,_=worley(9,31,g,1.0); A=np.clip(a1/0.8,0,1)
t=(np.stack([R,G,B,A],-1)*255).round().astype(np.uint8)
print([ (round(float(x.mean()),3),round(float(x.std()),3)) for x in(R,G,B,A)])
# ordine per ImageTexture3D: fette lungo z, righe y, colonne x
t.transpose(2,1,0,3).tofile('/tmp/claude-0/s/039842774802/scratchpad/jilly_corpo/prova/trama3d.bin'); print(t.nbytes/1e6,'MB')
from PIL import Image
Image.fromarray(np.concatenate([t[:,:,10,k] for k in range(4)],1)).resize((1024,256),0).save('/tmp/claude-0/s/039842774802/scratchpad/jilly_corpo/img/_trama.png')
