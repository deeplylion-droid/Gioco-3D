# La corda: distanza di lei nel tubo, con la partitura e quattro giocatori finti
import json,random
from gola_rotta import PEZZI,linea,corri
K=0.8; SU=6.0; GIU=-3.0; PRESA=1.2
AFF=[(0.9,1.8),(3.9,1.8),(6.8,1.8)]   # affondi in G3 da quando sei di spalle: (inizio avviso, finestra)
def gioca(tipo,seme=1):
    rnd=random.Random(seme); out=[]
    for g in ["G1","G2","G3","G4"]:
        pts,info=linea(PEZZI[g]); v0={"G1":3.0,"G2":4.0,"G3":4.0,"G4":6.0}[g]
        t,vm,thm,tempi,log=corri(pts,info,v0)
        rif=[(x[1],x[5]) for x in info]; gap=min(rif[0][1],60); mn=99; dt=1/120; eventi=[]
        if g=="G1" : eventi=[("bivio",tempi["dritto"][0]+1.8)]
        if g=="G2" : eventi=[("bivio",tempi["curvone"][0]+3.6)]
        if g=="G3" : 
            t0=tempi["spalle_a"][0]; eventi=[("affondo",t0+a+f) for a,f in AFF]
        fatti=set(); esito=None
        for (tt,s,v,th) in log:
            r=[q for a,q in rif if s>=a][-1]
            if r<90: gap+=max(GIU,min(SU,-(gap-r)*K))*dt if gap>r else max(0,min(3,(r-gap)*K))*dt
            else: gap+=4*dt
            for i,(e,te) in enumerate(eventi):
                if tt>=te and i not in fatti:
                    fatti.add(i)
                    p={"perfetto":0.0,"medio":0.35,"distratto":0.7,"mai":1.0}[tipo]
                    sbaglia=rnd.random()<p
                    if e=="bivio": gap-= 7 if sbaglia else 0
                    else: gap+= -4.5 if sbaglia else 5
            if r<90 or gap<5: mn=min(mn,gap)
            if gap<PRESA: esito=(g,round(tt,1)); break
        out.append((g,round(mn,1)))
        if esito: return out,esito
    return out,None
for tipo in ["perfetto","medio","distratto","mai"]:
    n=300; prese=0; dove={}; mins={}
    for k in range(n):
        o,e=gioca(tipo,k)
        if e: prese+=1; dove[e[0]]=dove.get(e[0],0)+1
        for g,m in o: mins.setdefault(g,[]).append(m)
    print(tipo,"presi %d%%"%(100*prese//n),dove,{g:round(min(v),1) for g,v in mins.items()},{g:round(sum(v)/len(v),1) for g,v in mins.items()})
