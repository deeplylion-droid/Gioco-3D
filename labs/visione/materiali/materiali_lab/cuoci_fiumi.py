# I fiumi di lei: l'albero dei cammini minimi (Dijkstra) dalla sorgente, camminando sulle superfici del corridoio.
# Mille punti a caso tornano alla sorgente per la strada piu' corta: le strade si fondono e fanno i tronchi, come i fiumi.
import numpy as np, heapq, struct, time
V=0.05; MIN=np.array([-0.05,-0.05,-2.65]); 
PX=(0.0,22.0); PY=(0.0,2.7); PZ=(-2.6,0.0)
DIM=np.ceil((np.array([22.05,2.75,0.05])-MIN)/V).astype(int); W,H,D=DIM
r=np.random.default_rng(11)
g=np.zeros((D,H,W),bool); g[0:1]=g[-1:]=True; g[:,0:1]=g[:,-1:]=True; g[:,:,0:1]=g[:,:,-1:]=True
def liscio(a,k):
    for _ in range(k): a=(a+np.roll(a,1,0)+np.roll(a,-1,0)+np.roll(a,1,1)+np.roll(a,-1,1)+np.roll(a,1,2)+np.roll(a,-1,2))/7
    return a
c=np.exp(0.9*liscio(r.standard_normal((D,H,W)),2)*2.2+0.55*liscio(r.standard_normal((D,H,W)),14)*9)
c[:,:2,:]*=0.55; c[:,-3:,:]*=0.5                         # gli angoli e i tubi del soffitto: strada facile
dist=np.full((D,H,W),np.inf); pad=np.full((D,H,W),-1,np.int64)
idx=lambda d,h,w:(d*H+h)*W+w
q=[]; t0=time.time()
for dx in range(-7,8):
    n=(D-1,0,int((17.5+dx*0.05-MIN[0])/V)); dist[n]=abs(dx)*0.01; heapq.heappush(q,(dist[n],n))
N26=[(a,b,e,np.sqrt(a*a+b*b+e*e)*V) for a in(-1,0,1) for b in(-1,0,1) for e in(-1,0,1) if (a,b,e)!=(0,0,0)]
while q:
    d0,(d,h,w)=heapq.heappop(q)
    if d0>dist[d,h,w]: continue
    for a,b,e,l in N26:
        i,j,k=d+a,h+b,w+e
        if 0<=i<D and 0<=j<H and 0<=k<W and g[i,j,k]:
            nd=d0+l*c[i,j,k]
            if nd<dist[i,j,k]: dist[i,j,k]=nd; pad[i,j,k]=idx(d,h,w); heapq.heappush(q,(nd,(i,j,k)))
print('dijkstra',round(time.time()-t0,1),'s, massimo',dist[np.isfinite(dist)].max())
DMAX=np.percentile(dist[np.isfinite(dist)],97)
# foglie: punti a caso sulla superficie, piu' fitti vicino alla sorgente
cand=np.argwhere(g&np.isfinite(dist)); dd=dist[tuple(cand.T)]
p=np.exp(-dd/(DMAX*0.45)); p/=p.sum()
sc=cand[r.choice(len(cand),1100,replace=False,p=p)]
peso={}; 
for s in sc:
    n=idx(*s)
    while n>=0:
        peso[n]=peso.get(n,0)+1
        d,h,w=n//(H*W),(n//W)%H,n%W; n=pad[d,h,w]
nodi=sorted(peso,key=lambda n:-dist[n//(H*W),(n//W)%H,n%W])
P=np.array([[n%W,(n//W)%H,n//(H*W)] for n in nodi])*V+MIN+V/2
pos={n:i for i,n in enumerate(nodi)}
def dn(n): return dist[n//(H*W),(n//W)%H,n%W]
padri=np.array([pos.get(int(pad[n//(H*W),(n//W)%H,n%W]),-1) for n in nodi])
A=np.array([dn(n) for n in nodi])/DMAX; Wt=np.array([peso[n] for n in nodi],float)
# liscia lungo l'albero, poi riporta sulla superficie
lo=np.array([PX[0],PY[0],PZ[0]]); hi=np.array([PX[1],PY[1],PZ[1]])
asse=[]                                              # la faccia di ogni nodo
for x in P:
    dl=np.abs(x-lo); dh=np.abs(hi-x); k=int(np.argmin(np.concatenate([dl,dh]))); asse.append(k)
asse=np.array(asse)
P+=r.normal(0,0.012,P.shape)
figli=[[] for _ in nodi]
for i,q0 in enumerate(padri):
    if q0>=0: figli[q0].append(i)
grosso=np.array([max(f,key=lambda j:Wt[j]) if f else -1 for f in figli])
for _ in range(5):
    M=P.copy()
    for i in range(len(P)):
        if padri[i]>=0 and grosso[i]>=0: M[i]=0.4*P[i]+0.3*P[padri[i]]+0.3*P[grosso[i]]
    P=M
for i,k in enumerate(asse):
    if k<3: P[i,k]=lo[k]
    else: P[i,k-3]=hi[k-3]
R=np.minimum(0.0042*np.power(Wt,0.42),0.036)
seg=[(padri[i],i) for i in range(len(P)) if padri[i]>=0]
print('nodi',len(P),'segmenti',len(seg),'raggio max',R.max(),'metri',sum(np.linalg.norm(P[a]-P[b]) for a,b in seg))
nrm=np.zeros_like(P)
for i,k in enumerate(asse): nrm[i,k%3]=1.0 if k<3 else -1.0
with open('prog/tex/fiumi.bin','wb') as f:
    f.write(struct.pack('<II',len(P),len(seg)))
    f.write(np.hstack([P,nrm,R[:,None],A[:,None]]).astype('<f4').tobytes())
    f.write(np.array(seg,dtype='<i4').tobytes())
