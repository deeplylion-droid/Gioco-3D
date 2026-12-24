# La memoria della nave per il corridoio del risveglio (prova): volume RGBA8 a 10 cm.
# r acqua, g ferro, b mani dei bambini, a tempo d'arrivo di lei (0 sorgente, 1 lontano)
import numpy as np, heapq, struct
V=0.10
MIN=np.array([-0.4,-0.15,-2.80]); DIM=np.array([230,31,32])
W,H,D=DIM
vol=np.zeros((D,H,W,4))
r=np.random.default_rng(3)
def ix(x): return (x-MIN[0])/V
PAV=0.0; SOF=2.7; ZN=-2.60; ZS=0.0
f=0.05; GW=int(23/f); GH=int(2.8/f)
def muro(sorgenti):
    A=np.zeros((GH,GW)); F=np.zeros((GH,GW))
    for x0,y0,forza,ferro,largo in sorgenti:
        n=int(260*forza)
        for _ in range(n):
            x=x0+r.normal(0,largo); y=y0+r.uniform(-0.05,0.05); vx=0.0
            q=1.0
            vita=r.exponential(1.5*forza+0.5)
            y1=max(PAV,y0-vita)
            while y>y1:
                vx=0.86*vx+r.normal(0,0.0045)
                x+=vx; y-=f*0.5
                i,j=int((y-0.0)/f),int((x+0.4)/f)
                if 0<=i<GH and 0<=j<GW:
                    A[i,j]+=0.055; F[i,j]+=0.055*ferro*np.exp(-(y0-y)/0.9)
    return np.clip(1-np.exp(-A),0,1),np.clip(1-np.exp(-F*1.15),0,1)
def sf(M,k=1):
    for _ in range(k):
        M=(M+np.roll(M,1,0)+np.roll(M,-1,0)+np.roll(M,1,1)+np.roll(M,-1,1))/5
    return M
# (x, y, forza, ferro, larghezza): ogni colatura ha la sua causa: valvole, sprinkler, lampade, giunti dei tubi
NORD=[(4.9,2.42,1.0,1.0,0.10),(13.2,2.35,1.15,0.35,0.13),(15.9,2.42,0.8,1.0,0.09),(19.4,2.35,1.1,0.55,0.12),(8.6,2.3,0.45,0.6,0.07),
      (10.8,2.05,0.35,1.0,0.05),(17.5,2.05,0.30,1.0,0.05),(1.8,2.4,0.7,0.5,0.10)]
SUD=[(3.0,2.15,0.35,1.0,0.05),(7.5,2.15,0.35,1.0,0.05),(12.6,2.66,0.9,0.25,0.16),(17.0,2.3,0.55,0.8,0.06),(18.1,2.3,0.45,0.8,0.06),(20.7,2.66,0.7,0.3,0.12)]
for z0,S in ((ZN,NORD),(ZS,SUD)):
    A,F=muro(S); A=sf(A,2); F=sf(F,2)
    # la risalita dal pavimento bagnato e il ferro ai piedi del muro
    for j in range(GW):
        x=-0.4+j*f; b=0.16+0.10*np.sin(x*1.7)+0.08*np.sin(x*0.63+1)
        for i in range(int(0.5/f)):
            y=i*f; k=max(0,1-y/max(b,0.05)); A[i,j]=max(A[i,j],0.40*k); F[i,j]=max(F[i,j],0.50*k)
    for h in range(H):
        y=MIN[1]+(h+.5)*V
        i=int(np.clip(y/f,0,GH-1)); 
        for w in range(W):
            j=int(np.clip((MIN[0]+(w+.5)*V+0.4)/f,0,GW-1))
            a=A[max(i-1,0):i+2,max(j-1,0):j+2].mean(); g=F[max(i-1,0):i+2,max(j-1,0):j+2].mean()
            for d in range(D):
                z=MIN[2]+(d+.5)*V
                k=max(0,1-max(0,abs(z-z0)-0.10)/0.18)
                vol[d,h,w,0]=max(vol[d,h,w,0],a*k); vol[d,h,w,1]=max(vol[d,h,w,1],g*k)
# pavimento e soffitto: pozze sotto le perdite
for x,z,s in [(13.2,-2.2,1.0),(19.4,-2.2,1.0),(4.9,-2.3,.8),(15.9,-2.3,.6),(12.6,-0.3,.8),(20.7,-.3,.6),(9.0,-1.4,.5)]:
    for d in range(D):
        for w in range(W):
            X=MIN[0]+(w+.5)*V; Z=MIN[2]+(d+.5)*V
            e=np.exp(-(((X-x)/0.9)**2+((Z-z)/0.55)**2))*s
            vol[d,0:3,w,0]=np.maximum(vol[d,0:3,w,0],e); vol[d,-4:,w,0]=np.maximum(vol[d,-4:,w,0],e*0.75); vol[d,-4:,w,1]=np.maximum(vol[d,-4:,w,1],e*0.5)
# LE MANI: la riga lucida a 95 cm, dal risveglio verso la strada giusta; sale vicino alle porte
for w in range(W):
    X=MIN[0]+(w+.5)*V
    for h in range(H):
        y=MIN[1]+(h+.5)*V
        q=1.13+0.035*np.sin(X*0.9)
        k=np.exp(-((y-q)/0.085)**2)*(1.0 if 7.0<X<21.6 else 0.25)
        vol[:3,h,w,2]=np.maximum(vol[:3,h,w,2],k); vol[-5:,h,w,2]=np.maximum(vol[-5:,h,w,2],k*0.6)
# LEI: distanza geodetica dalla porta della sala pompe (x 17,5, z 0), camminando sulle superfici
guscio=np.zeros((D,H,W),bool)
zi=lambda z:int((z-MIN[2])/V); yi=lambda y:int((y-MIN[1])/V)
guscio[:zi(ZN)+2,:,:]=True; guscio[zi(ZS)-1:,:,:]=True; guscio[:,:yi(PAV)+1,:]=True; guscio[:,yi(SOF)-1:,:]=True; guscio[:,:,:5]=True; guscio[:,:,-6:]=True
costo=r.lognormal(0,0.55,(D,H,W))
for _ in range(2): costo=(costo+np.roll(costo,1,0)+np.roll(costo,1,1)+np.roll(costo,1,2)+np.roll(costo,-1,0)+np.roll(costo,-1,1)+np.roll(costo,-1,2))/7
# gli angoli e i tubi in alto sono la strada piu' facile
costo[:,yi(SOF)-2:,:]*=0.62; costo[:,:yi(PAV)+2,:]*=0.7
dist=np.full((D,H,W),np.inf); q=[]
for dx in range(-4,5):
    p=(zi(ZS),yi(0.05),int(ix(17.5))+dx); dist[p]=0; heapq.heappush(q,(0.0,p))
while q:
    d0,(d,h,w)=heapq.heappop(q)
    if d0>dist[d,h,w]: continue
    for a,b,c in ((1,0,0),(-1,0,0),(0,1,0),(0,-1,0),(0,0,1),(0,0,-1),(0,1,1),(0,1,-1),(0,-1,1),(0,-1,-1),(1,0,1),(-1,0,1),(1,0,-1),(-1,0,-1)):
        n=(d+a,h+b,w+c)
        if not(0<=n[0]<D and 0<=n[1]<H and 0<=n[2]<W) or not guscio[n]: continue
        nd=d0+costo[n]*V*np.sqrt(a*a+b*b+c*c)
        if nd<dist[n]: dist[n]=nd; heapq.heappush(q,(nd,n))
m=np.isfinite(dist); print('distanza massima',dist[m].max())
A=np.where(m,np.clip(dist/11.0,0,1),1.0)
vol[...,3]=A
out=(np.clip(vol,0,1)*255+.5).astype('uint8')
open('prog/tex/memoria.bin','wb').write(out.tobytes())
print(out.shape,out.nbytes/1e6,'MB','medie',vol.reshape(-1,4).mean(0))
from PIL import Image
nord=out[1,::-1,:,:]; sud=out[-5,::-1,:,:]
s=np.concatenate([nord[...,[0,1,2]],sud[...,[0,1,2]],np.repeat(sud[...,3:],3,2)],0)
Image.fromarray(s).resize((W*7,s.shape[0]*7),Image.NEAREST).save('fuori/memoria.png')
