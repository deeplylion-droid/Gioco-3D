# «Ti cerca»: 400 partite a tipo di giocatore sulla mappa vera delle ombre (4 uscite della VascaArrivo, 7 giocattoli)
import sys,random,heapq,statistics as st,numpy as np
sys.path.insert(0,__import__('os').path.dirname(__import__('os').path.abspath(__file__)))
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
    X,Z,R=o.mappa(tri,(u[0],0.5,u[1]),(0.95,0.55,0.15),passo=P); O.append(R[1]&(R[0]|R[2]))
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

import math
def partita(r,tipo):
    pos=S;t=0;visto=0;giri=0;ult=None;fatti=set()
    # velocita' (accovacciato 1,7, passo 3,4, corsa 5,8), errore d'angolo nel mettersi dietro (gradi), reazione (s), quanto spesso cammina invece di strisciare
    err,reag,passo=dict(attento=(12,0.5,0.35),normale=(28,0.7,0.6),distratto=(50,1.0,0.8))[tipo]
    while True:
        giri+=1
        j=r.choice([k for k in range(4) if k!=ult]);ult=j;e=usc[j]
        vicino=math.hypot(X[pos[1]]-e[0],Z[pos[0]]-e[1])<4.5
        sotto=r.uniform(3.5,4.3) if vicino else r.uniform(2.4,3.2);t+=sotto
        vel=3.4 if r.random()<passo else 1.7
        d=D(pos)
        if d[A]<=3.4*(sotto-reag): return t+d[A]/3.4,visto,giri
        # il giocattolo piu' avanti che pensa di raggiungere (se nessuno: il piu' vicino, correndo il rischio)
        cand=[]
        for k,(c,m,_) in enumerate(pz):
            a=math.atan2(c[1]-e[1],c[0]-e[0])+math.radians(r.gauss(0,err)); q=max(m[0],m[2])/2+0.45
            g=cella(c[0]+q*math.cos(a),c[1]+q*math.sin(a))
            if not W[g]:
                g2=np.argwhere(W);g=tuple(int(x) for x in g2[int(np.argmin(np.hypot(*(g2-np.array(g)).T)))])
            if DA[g]<DA[pos]-0.8: cand.append((d[g],DA[g],g))
        if not cand: 
            for lim in (1.0,): pos=min((tuple(int(x) for x in c) for c in np.argwhere(W&(d<=vel*(sotto-reag)))),key=lambda c:DA[c])
            resto=0
        else:
            ok=[c for c in cand if c[0]<=vel*(sotto-reag)]
            c=min(ok,key=lambda c:c[1]) if ok else min(cand,key=lambda c:c[0])
            resto=max(0.0,c[0]/3.4-(sotto-reag)); pos=c[2]
        fuori=r.uniform(5,7);t+=fuori
        arriva=r.uniform(0.4,3.0)   # quando il faro passa da lui
        luce=resto
        if not O[j][pos]:
            dd=D(pos);q=O[j]&W;m=dd[q].min();luce=resto+reag+m/1.7
            c=np.argwhere(q&(dd<=m+0.05));pos=tuple(int(x) for x in c[0])
        if luce>arriva+0.35: visto+=1
        if visto>=3: return t,3,giri
for tp in ('attento','normale','distratto'):
    R=[partita(random.Random(s),tp) for s in range(400)]
    v=[x[1] for x in R]
    print(f"{tp:9s} dura {st.mean(x[0] for x in R):4.0f} s (da {min(x[0] for x in R):.0f} a {max(x[0] for x in R):.0f}), giri {st.mean(x[2] for x in R):.1f}, mai visto {100*v.count(0)/400:.0f}%, 1 volta {100*v.count(1)/400:.0f}%, 2 volte {100*v.count(2)/400:.0f}%, 3 {100*v.count(3)/400:.0f}%")
