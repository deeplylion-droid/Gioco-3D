# I fili di lei: rete ramificata piastrellabile (colonizzazione dello spazio), 1024 px = 1,2 m.
import sys
import numpy as np
from PIL import Image
N=1024; r=np.random.default_rng(7)
P=700; KILL=17.0; INFL=95.0; PASSO=6.0
att=r.uniform(0,N,(P*3,2))
nodi=[np.array(p,float) for p in [(120,90),(660,330),(300,760),(860,860)]]
padre=[-1]*len(nodi)
def dw(a,b):   # differenza periodica
    d=a-b; return d-N*np.round(d/N)
vivi=np.ones(len(att),bool)
for it in range(260):
    X=np.array(nodi); A=att[vivi]
    if len(A)==0: break
    # vicino piu' prossimo
    D=dw(A[:,None,:],X[None,:,:]); d2=(D**2).sum(-1); j=d2.argmin(1); dm=np.sqrt(d2[np.arange(len(A)),j])
    ok=dm<INFL
    if not ok.any(): break
    nuovi=0
    for k in np.unique(j[ok]):
        s=ok&(j==k); v=dw(A[s],X[k]); v/=np.linalg.norm(v,axis=1)[:,None]+1e-9
        dirz=v.sum(0)
        if padre[k]>=0:
            t=dw(X[k],X[padre[k]]); t/=np.linalg.norm(t)+1e-9; dirz=dirz/ (np.linalg.norm(dirz)+1e-9)+0.75*t
        dirz+=r.normal(0,0.28,2); dirz/=np.linalg.norm(dirz)+1e-9
        nn=(X[k]+dirz*PASSO)%N
        nodi.append(nn); padre.append(int(k)); nuovi+=1
    X=np.array(nodi); D=dw(att[:,None,:],X[None,-nuovi:,:]); vicino=(np.sqrt((D**2).sum(-1)).min(1)<KILL); vivi&=~vicino
n=len(nodi); print('nodi',n)
fig=[0]*n
peso=np.ones(n)*0.0
foglia=np.ones(n,bool)
for i,p in enumerate(padre):
    if p>=0: foglia[p]=False
w=np.where(foglia,1.0,0.0)
for i in range(n-1,-1,-1):
    if padre[i]>=0: w[padre[i]]+=w[i]
rag=1.15*np.power(np.maximum(w,1),0.42)
rag=np.minimum(rag,11.0); print('raggio max',rag.max())
prof=np.zeros((N,N)); dist=np.full((N,N),40.0)
for i,p in enumerate(padre):
    if p<0: continue
    a=nodi[p]; b=a+dw(nodi[i],a); ra,rb=rag[p],rag[i]
    m=int(max(ra,rb)*3+34); x0,x1=int(min(a[0],b[0]))-m,int(max(a[0],b[0]))+m; y0,y1=int(min(a[1],b[1]))-m,int(max(a[1],b[1]))+m
    xs=np.arange(x0,x1+1); ys=np.arange(y0,y1+1); gx,gy=np.meshgrid(xs,ys)
    ab=b-a; L=(ab**2).sum()+1e-9; t=np.clip(((gx-a[0])*ab[0]+(gy-a[1])*ab[1])/L,0,1)
    d=np.sqrt((gx-(a[0]+t*ab[0]))**2+(gy-(a[1]+t*ab[1]))**2); rr=ra+(rb-ra)*t
    h=np.sqrt(np.clip(1-(d/rr)**2,0,1))*np.power(rr/11.0,0.6)
    iy,ix=np.ix_(ys%N,xs%N)
    prof[iy,ix]=np.maximum(prof[iy,ix],h); dist[iy,ix]=np.minimum(dist[iy,ix],d-rr)
# nodi luminosi alle biforcazioni e in punta (grani)
grani=np.zeros((N,N)); figli=np.bincount([p for p in padre if p>=0],minlength=n)
for i in range(n):
    if (figli[i]>=2 and w[i]>6 and r.random()<0.5) or (foglia[i] and r.random()<0.35):
        q=nodi[i]; R=rag[i]*1.25+1.6; m=int(R*3)
        xs=np.arange(int(q[0])-m,int(q[0])+m+1); ys=np.arange(int(q[1])-m,int(q[1])+m+1); gx,gy=np.meshgrid(xs,ys)
        d=np.sqrt((gx-q[0])**2+(gy-q[1])**2); iy,ix=np.ix_(ys%N,xs%N)
        grani[iy,ix]=np.maximum(grani[iy,ix],np.sqrt(np.clip(1-(d/R)**2,0,1)))
alone=np.clip(1-dist/26.0,0,1)**2
# R profilo, G alone (membrana sottile fra i fili), B grani
im=np.dstack([prof,alone,grani]); Image.fromarray((np.clip(im,0,1)*255+.5).astype('uint8'),'RGB').save(sys.argv[1]+'/M_fili.png')
print('coperto', (prof>0.05).mean())
