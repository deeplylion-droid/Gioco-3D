import random, statistics as st
DT=0.1
P={'attento':dict(v=2.6,corre=0.05,bagnato=0.06,getto=0.03,aspira=0.02),
   'normale':dict(v=3.4,corre=0.30,bagnato=0.18,getto=0.08,aspira=0.05),
   'rumoroso':dict(v=5.0,corre=0.75,bagnato=0.38,getto=0.18,aspira=0.08)}
S={'pa':(0.02,4),'ca':(0.05,8),'pq':(0.075,10),'cq':(0.12,16),'g':(0.12,14),'s':(0.165,12)}
def part(tipo,seme,lan,minuti=20):
    r=random.Random(seme);p=P[tipo];t=a=0.0;c=b=g=s=False;cam=pt=0;ult=-99;ar=[];bt=0;d=6.0;visite=[];sil=0.0
    while t<minuti*60:
        t+=DT
        if t>=cam:
            c=r.random()<p['corre'];b=r.random()<p['bagnato'];g=r.random()<p['getto'];s=(not g) and r.random()<p['aspira'];d=r.uniform(1,14);cam=t+r.uniform(1.5,4)
        def se(k):
            f,R=S[k];return f*max(0.0,1-(d/R)**2)
        pt-=DT
        if pt<=0:
            pt=(1.3 if c else 1.0)/(5.8 if c else p['v']);a+=se(('c' if c else 'p')+('q' if b else 'a'))
        if g:a+=se('g')*DT
        if s:a+=se('s')*DT
        bt+=DT
        if lan>0 and bt>=2.5:bt=0;a+=0.05+0.05*lan
        a=min(1,max(0,a-0.10*DT));sil+=DT
        if a>=0.70 and t-ult>=30:
            t+=max(1.5,r.uniform(6,30)/6)+3.5+4;ar.append(t);ult=t;a=0.15;sil=0
        elif sil>=180:
            visite.append(t);sil=0
    return ar,visite
for lan in (0,1):
    for tp in P:
        R=[part(tp,s,lan) for s in range(200)]
        n=[len(x[0]) for x in R];v=[len(x[1]) for x in R]
        it=[b-a for x in R for a,b in zip(x[0],x[0][1:])]
        print('con la sua acqua' if lan else 'senza          ',f"{tp:9s} arrivi/20min {st.mean(n):4.1f} (uno ogni {1200/max(st.mean(n),.1):4.0f} s), visite di curiosita' {st.mean(v):3.1f}, minimo fra due arrivi {min(it) if it else float('nan'):.0f} s")
