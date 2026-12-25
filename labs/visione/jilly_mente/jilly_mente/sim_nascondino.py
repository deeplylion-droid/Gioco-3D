# «Ti cerca»: 400 partite a tipo di giocatore sulla mappa vera delle ombre (4 uscite della VascaArrivo, 7 giocattoli)
import sys,random,heapq,statistics as st,numpy as np
sys.path.insert(0,'/tmp/claude-0/s/039842774802/scratchpad/jilly_mente')
import ombre_sala as o
P=0.3
base=np.concatenate(o.T)
pz=[((-14.4,15.7),(1.35,1.5,1.35),20),((-16.6,13.0),(1.95,0.95,0.75),-25),((-13.3,12.2),(1.3,1.3,1.3),0),((-17.6,10.2),(1.1,1.25,1.0),-30),
    ((-18.2,7.2),(1.95,0.95,0.75),-60),((-18.2,4.0),(1.3,1.3,1.3),0),((-18.3,0.9),(1.35,1.5,1.35),80)]
tri=np.concatenate([base]+[o.box((c[0],0,c[1]),s,r) for c,s,r in pz])
bl=o.blocchi+[('g',np.array([c[0]-max(s[0],s[2])/2,0,c[1]-max(s[0],s[2])/2]),np.array([c[0]+max(s[0],s[2])/2,s[1],c[1]+max(s[0],s[2])/2])) for c,s,r in pz]
usc=[(-11.4,2.0),(-13.6,2.0),(-12.5,4.6),(-12.5,-0.6)]
O=[];
for u in usc:
    X,Z,R=o.mappa(tri,(u[0],1.0,u[1]),(0.95,0.55,0.15),passo=P); O.append(R[1]&(R[0]|R[2]))
W=o.cammina(X,Z,bl)
nb=[(1,0,1),(-1,0,1),(0,1,1),(0,-1,1),(1,1,1.414),(1,-1,1.414),(-1,1,1.414),(-1,-1,1.414)]
def dist(src):
    D=np.full(W.shape,np.inf);D[src]=0;h=[(0.0,src)]
    while h:
        d,i=heapq.heappop(h)
        if d>D[i]:continue
        for a,b,k in nb:
            j=(i[0]+a,i[1]+b)
            if 0<=j[0]<W.shape[0] and 0<=j[1]<W.shape[1] and W[j] and d+k*P<D[j]-1e-9: D[j]=d+k*P;heapq.heappush(h,(D[j],j))
    return D
cella=lambda x,z:(int(np.argmin(abs(Z-z))),int(np.argmin(abs(X-x))))
S=cella(-15,18.4);A=cella(-18.0,-1.0);DA=dist(A)
print('strada %.1f m'%DA[S])
memo={}
def D(i):
    if i not in memo: memo[i]=dist(i)
    return memo[i]
def partita(r,tipo):
    pos=S;t=0;visto=0;giri=0;ult=None
    vel,err,reag=dict(attento=(1.7,0.05,0.5),normale=(2.4,0.25,0.7),fretta=(5.8,0.6,0.7))[tipo]
    while True:
        giri+=1
        j=r.choice([k for k in range(4) if k!=ult]);ult=j
        sotto=r.uniform(3.5,4.5);t+=sotto
        # sceglie il riparo piu' avanti che raggiunge nel tempo (dalla luce sotto il pelo sa quale uscita)
        d=D(pos);portata=vel*(sotto-reag)
        if tipo=='fretta': mira=np.isfinite(d)&(d<=portata)
        else:
            om=O[r.choice(range(4))] if r.random()<err else O[j]
            mira=om&W&(d<=portata)
        if d[A]<=portata: return t+d[A]/vel,visto,giri
        c=np.argwhere(mira)
        if len(c): 
            v=DA[mira]; pos=tuple(int(x) for x in c[int(np.argmin(v+np.array([r.random()*0.4 for _ in v])))])
        # fuori: se e' in luce prova a spostarsi prima che il faro arrivi
        fuori=r.uniform(5,7);t+=fuori
        if not O[j][pos]:
            d=D(pos);q=O[j]&W;m=d[q].min(); arriva=r.uniform(0.4,3.0)
            if tipo=='fretta' or reag+m/1.7>arriva+0.35: visto+=1
            c=np.argwhere(q&(d<=m+0.05)); pos=tuple(int(x) for x in c[0]) if tipo!='fretta' else pos
        if visto>=3: return t,3,giri
for tp in ('attento','normale','fretta'):
    R=[partita(random.Random(s),tp) for s in range(400)]
    v=[x[1] for x in R]
    print(f"{tp:8s} dura {st.mean(x[0] for x in R):4.0f} s (da {min(x[0] for x in R):.0f} a {max(x[0] for x in R):.0f}), giri {st.mean(x[2] for x in R):.1f}, mai visto {100*v.count(0)/400:.0f}%, visto 1 volta {100*v.count(1)/400:.0f}%, 2 {100*v.count(2)/400:.0f}%, 3 {100*v.count(3)/400:.0f}%")
