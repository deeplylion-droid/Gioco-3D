# Prototipo del Regista: serve solo a verificare che i numeri proposti stiano in piedi (110 minuti, 10 Hz).
import random, statistics as st, itertools
# zona, inizio, fine (min), bersaglio di tensione, colpo (minuto o None), quota di tempo in cui comanda il copione o la regola
Z=[("risveglio",0,1.5,9,None,1.0),("interni",1.5,7,4,5.6,0.05),("sala",7,13,4.5,None,0.05),("piscina",13,16,6,15.2,0.1),
("onde",16,18,6,None,0.0),("pompe",18,21.5,5.5,19.2,0.55),("rapide",21.5,29.5,6.5,27.0,0.35),("raccordo",29.5,32.5,4,None,0.25),
("fiume",32.5,38,6,None,0.5),("disegni",38,44.5,6.5,42.5,0.2),("infermeria",44.5,49.5,3,None,0.05),("pozze",49.5,53.5,7,None,0.65),
("servizio",53.5,55,4,54.2,0.2),("camerini",55,59,3,None,0.0),("teatrino",59,65.5,6,62.3,0.75),("vasca",65.5,72.5,7,None,0.6),
("magazzino",72.5,78.5,5.5,None,0.15),("sala_buia",78.5,81.5,8,78.8,0.7),("acquari",81.5,85.5,4,83.6,0.05),("torre",85.5,90.5,6,None,0.25),
("condotte",90.5,96,8,None,0.9),("tunnel1",96,99.5,8.5,None,1.0),("stazione",99.5,104.5,4,102.4,0.15),("tunnel2",104.5,108,9.5,None,1.0),("finale",108,110.5,3,None,1.0)]
# catalogo: zona, famiglia, intensita
FAM=["posa","suono","luce","sagoma","acqua","porta"]
def catalogo():
    n={"interni":7,"sala":9,"piscina":0,"onde":3,"pompe":3,"rapide":3,"raccordo":3,"fiume":3,"disegni":3,"infermeria":5,"pozze":1,"camerini":3,"vasca":1,"magazzino":3,"sala_buia":2,"acquari":0,"torre":3,"condotte":1,"stazione":0,"servizio":0,"teatrino":0,"tunnel1":0,"tunnel2":0}
    out=[];k=0
    for z,q in n.items():
        for i in range(q):
            out.append((k,z,FAM[k%6],[2,2,3,3,2][k%5])); k+=1
    return out
CAT=catalogo()
def partita(seme,visti_prima=frozenset()):
    r=random.Random(seme); fatti=[];t=0.0;prossimo=60*2.4;ult_colpo=-999;ult_fam=[];log=[]
    dt=1.0
    colpi={z[0]:z[4]*60+r.uniform(-25,25) for z in Z if z[4]}
    while t<110.5*60:
        z=next(q for q in Z if q[1]*60<=t<q[2]*60)
        # il copione o la regola tengono la zona per una quota del tempo, a blocchi
        fase=((t-z[1]*60)/((z[2]-z[1])*60))
        copione=(fase>1-z[5]) if z[0]!="teatrino" else fase<z[5]
        if z[0] in colpi and t>=colpi[z[0]]:
            log.append((t,"COLPO",z[0],5)); ult_colpo=t; del colpi[z[0]]; prossimo=t+r.uniform(90,150)
        elif not copione and t>=prossimo and t-ult_colpo>=90:
            # niente eventi nei 40 s prima del colpo della zona (attesa pulita)
            if z[0] in colpi and colpi[z[0]]-t<40: prossimo=t+5
            else:
                cand=[e for e in CAT if e[1]==z[0] and e[0] not in fatti and (not ult_fam or e[2]!=ult_fam[-1]) and e[2] not in ult_fam[-2:]]
                if cand:
                    pes=[(0.25 if e[0] in visti_prima else 1.0) for e in cand]
                    e=r.choices(cand,pes)[0]; fatti.append(e[0]); ult_fam.append(e[2]); log.append((t,"evento",z[0],e[3])); prossimo=t+r.uniform(60,170)
                else: prossimo=t+15
        t+=dt
    return log,set(fatti)
R=[partita(s) for s in range(200)]
nev=[sum(1 for e in l if e[1]=="evento") for l,_ in R]; nc=[sum(1 for e in l if e[1]=="COLPO") for l,_ in R]
print("eventi per partita",st.mean(nev),min(nev),max(nev),"su",len(CAT),"colpi",st.mean(nc))
g=[]
for l,_ in R:
    for a,b in zip(l,l[1:]):
        if a[1]=="COLPO": g.append(b[0]-a[0])
print("minimo dopo un colpo (s)",min(g))
import collections
def buco(l):
    m=0
    pts=[e[0] for e in l]
    # buchi solo dove non comanda il copione/regola
    best=(0,None)
    for a,b in zip([90]+pts,pts+[96*60]):
        libero=0;t=a
        while t<b:
            z=next(q for q in Z if q[1]*60<=t<q[2]*60); f=((t-z[1]*60)/((z[2]-z[1])*60)); c=(f>1-z[5]) if z[0]!="teatrino" else f<z[5]
            libero+=0 if c else 1; t+=1
        if libero>best[0]: best=(libero,next(q for q in Z if q[1]*60<=a<q[2]*60)[0])
    return best
B=[buco(l) for l,_ in R]; print("buco libero piu lungo: medio",st.mean(b[0] for b in B),"max",max(B),collections.Counter(b[1] for b in B).most_common(4))
J=[len(a&b)/len(a|b) for (_,a),(_,b) in itertools.combinations(R[:60],2)]
print("somiglianza fra due partite di giocatori diversi (Jaccard)",st.mean(J))
J2=[]
for s in range(200):
    a=R[s][1]; _,b=partita(5000+s,frozenset(a)); J2.append(len(a&b)/len(b))
print("quota della seconda partita gia vista nella prima",st.mean(J2))
