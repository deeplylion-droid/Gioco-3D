# L'attenzione di lei sopra la tabella del richiamo di «meccaniche» (SensoDiLei): sale in TS s, scende in TG s,
# le due soglie sono le loro (0,2 si volta, 0,5 viene). Zona con acqua sua fra 1 e 14 m, 20 minuti, 300 partite a tipo.
import random, statistics as st, math, sys
DT=0.1
P={'attento':dict(corre=0.05,bagnato=0.06,getto=0.03,metallo=0.2,aspira=0.02,giu=0.25,copre=0.8),
   'normale':dict(corre=0.30,bagnato=0.18,getto=0.08,metallo=0.3,aspira=0.05,giu=0.05,copre=0.35),
   'rumoroso':dict(corre=0.75,bagnato=0.38,getto=0.18,metallo=0.4,aspira=0.08,giu=0.0,copre=0.05)}
def part(tipo,seme,litri,TS,TG,minuti=20,tregua=45):
    r=random.Random(seme);p=P[tipo];t=0.0;a=0.0;cam=0;ult=-99;ar=[];gira=[];alta=False;sil=0;vis=0
    R=0.0;d=6
    while t<minuti*60:
        t+=DT
        if t>=cam:
            d=r.uniform(1,14);b=r.random()<p['bagnato'];g=r.random()<p['getto'];s=(not g) and r.random()<p['aspira']
            R=(0.7 if b else 0.45) if r.random()<p['corre'] else ((0.05) if r.random()<p['giu'] else (0.3 if b else 0.15))
            if g:R=max(R,0.9 if r.random()<p['metallo'] else 0.5)
            if s:R=max(R,0.35)
            if r.random()<0.04:R=max(R,0.6)
            if litri:R=max(R,(0.25+0.6*litri/20)*(0.1 if r.random()<p['copre'] else 1))
            cam=t+r.uniform(1.5,4)
        f=min(1,max(0,(16-d)/12)); b=R*f
        a+=(b-a)*(1-math.exp(-DT/(TS if b>a else TG)))
        sil+=DT
        if a>0.2 and not alta: gira.append(t);alta=True
        if a<0.15: alta=False
        if a>=0.5 and t-ult>=tregua:
            t+=max(1.5,r.uniform(6,30)/6)+3.5+4;ar.append(t);ult=t;a=0.1;sil=0
        elif sil>=180: vis+=1;sil=0
    return ar,gira,vis
if __name__=='__main__':
    for TS,TG in ((2.5,8),(3,6),(4,8)):
        print('sale in',TS,'scende in',TG)
        for l in (0,10):
            for tp in P:
                X=[part(tp,s,l,TS,TG) for s in range(300)]
                n=st.mean(len(x[0]) for x in X); g=st.mean(len(x[1]) for x in X); v=st.mean(x[2] for x in X)
                it=[b-a for x in X for a,b in zip(x[0],x[0][1:])]
                print(f"  lanterna {l:2d} l  {tp:9s} viene {n:4.1f} volte in 20 min (una ogni {1200/max(n,.1):4.0f} s), si volta {g:4.1f}, visite {v:3.1f}, minimo {min(it) if it else 0:.0f} s")
