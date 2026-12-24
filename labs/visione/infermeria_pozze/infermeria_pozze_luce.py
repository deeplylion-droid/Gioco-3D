# prova al volo: la luce analitica delle 25 pozze su soffitto e muro nord, con esponente del lobo diverso e a 0/1/2/3 colori tolti
import numpy as np
from PIL import Image, ImageDraw
import colorsys
N=5; PASSO=1.1; ALTA=3.6; MEZZA=4.0
COL=np.array([[1.0,.42,.02],[1.0,.45,.70],[.5,.12,.85],[0.0,.78,.72],[.94,.92,.84]])
LIN=COL**2.2
def pozze(tolti):
    P=[];C=[]
    for r in range(N):
        for c in range(N):
            k=(c+2*r)%N
            if k in tolti: continue
            P.append(((c-2)*PASSO,-0.05,(r-2)*PASSO)); C.append(LIN[k])
    return np.array(P),np.array(C)
def irr(pts,nrm,P,C,n):
    E=np.zeros((len(pts),3))
    for p,c in zip(P,C):
        d=p-pts; r2=(d**2).sum(1); r=np.sqrt(r2); L=d/r[:,None]
        ct=np.clip((L*nrm).sum(1),0,1)          # superficie
        cp=np.clip(-L[:,1],0,1)                 # dalla pozza verso l'alto
        E+= (ct*(cp**n)*(n+1)/2.0/r2)[:,None]*c
    return E
def tone(x): return np.clip((x/(x+0.6))*1.35,0,1)**(1/2.2)
S=220
g=np.linspace(-MEZZA,MEZZA,S)
X,Z=np.meshgrid(g,g)
soff=np.stack([X.ravel(),np.full(S*S,ALTA),Z.ravel()],1); ns=np.array([0,-1,0.])
yy=np.linspace(ALTA,0,int(S*ALTA/8)); XX,YY=np.meshgrid(g,yy)
muro=np.stack([XX.ravel(),YY.ravel(),np.full(XX.size,-MEZZA)],1); nm=np.array([0,0,1.])
stati=[[],[3],[3,2],[3,2,0]]
esp=[1,6,14]
W=S*len(stati); H=(S+len(yy)+6)*len(esp)
im=Image.new("RGB",(W,H))
for i,n in enumerate(esp):
    for j,t in enumerate(stati):
        P,C=pozze(t)
        E=irr(soff,ns,P,C,n)*1.6; a=tone(E*0.6).reshape(S,S,3)
        M=irr(muro,nm,P,C,n)*1.6; b=tone(M*0.6).reshape(len(yy),S,3)
        im.paste(Image.fromarray((a*255).astype('uint8')),(j*S,i*(S+len(yy)+6)))
        im.paste(Image.fromarray((b*255).astype('uint8')),(j*S,i*(S+len(yy)+6)+S+2))
        c=E.reshape(S,S,3)[40:180,40:180].reshape(-1,3)
        mx=c.max(1);mn=c.min(1); sat=((mx-mn)/np.maximum(mx,1e-6))
        lum=(E@np.array([.2126,.7152,.0722]))
        print(f"esponente {n:2d} tolti {len(t)}: soffitto luminanza media {lum.mean():.3f}, contrasto max/min centro {lum.reshape(S,S)[40:180,40:180].max()/lum.reshape(S,S)[40:180,40:180].min():.1f}, saturazione media {sat.mean():.2f}, colore medio {np.round((E.mean(0)/E.mean(0).max()),2)}")
im.save("/tmp/claude-0/s/039842774802/scratchpad/infermeria_pozze_luce.png")
