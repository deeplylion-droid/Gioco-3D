# Prototipo con il catalogo vero del documento (46 eventi: zona, famiglia, forza) e la curva della sezione 3.0.
import random, statistics as st, itertools, collections
Z=[("risveglio",0,1.5,None,1.0),("interni",1.5,7,5.6,0.05),("sala",7,13,None,0.05),("piscina",13,16,15.2,0.1),
("onde",16,18,None,0.0),("pompe",18,21.5,19.2,0.55),("rapide",21.5,29.5,27.0,0.35),("raccordo",29.5,32.5,None,0.25),
("fiume",32.5,38,None,0.5),("disegni",38,44.5,42.5,0.2),("infermeria",44.5,49.5,None,0.05),("pozze",49.5,53.5,None,0.65),
("servizio",53.5,55,54.2,0.2),("camerini",55,59,None,0.0),("teatrino",59,65.5,62.3,0.75),("vasca",65.5,72.5,None,0.6),
("magazzino",72.5,78.5,None,0.15),("sala_buia",78.5,81.5,78.8,0.7),("acquari",81.5,85.5,83.6,0.05),("torre",85.5,90.5,None,0.25),
("condotte",90.5,96,None,0.9),("tunnel1",96,99.5,None,1.0),("stazione",99.5,104.5,102.4,0.15),("tunnel2",104.5,108,None,1.0),("finale",108,110.5,None,1.0)]
E=[("interni","posa",2),("interni","suono",2),("interni","suono",3),("interni","acqua",2),("interni","porta",2),("interni","porta",3),("interni","luce",3),
("sala","posa",2),("sala","posa",2),("sala","posa",1),("sala","suono",3),("sala","acqua",2),("sala","sagoma",3),("sala","luce",3),("sala","acqua",2),
("piscina","luce",3),("onde","porta",3),("onde","suono",3),("pompe","acqua",2),("rapide","posa",3),("rapide","luce",3),("rapide","posa",1),
("raccordo","posa",3),("fiume","suono",3),("fiume","suono",3),("fiume","acqua",2),
("disegni","posa",2),("disegni","acqua",3),("disegni","suono",3),("infermeria","posa",2),("infermeria","porta",3),("infermeria","posa",2),("infermeria","sagoma",3),
("pozze","acqua",3),("camerini","luce",3),("camerini","posa",3),("vasca","suono",3),("sala_buia","suono",3),("sala_buia","posa",3),
("magazzino","posa",3),("magazzino","suono",2),("magazzino","sagoma",3),("torre","suono",3),("torre","posa",2),("condotte","sagoma",3),("tunnel2","posa",3)]
assert len(E)==46
def zona(t): return next(q for q in Z if q[1]*60<=t<q[2]*60)
def occupata(t):
    z=zona(t); f=(t-z[1]*60)/((z[2]-z[1])*60)
    return f>1-z[4] if z[0]!="teatrino" else f<z[4]
def partita(seme,visti=frozenset(),amin=60,amax=170):
    r=random.Random(seme); fatti=set(); t=0; pross=144; uc=-999; uf=None; log=[]
    colpi={z[0]:z[3]*60+r.uniform(-25,25) for z in Z if z[3]}
    while t<110.5*60:
        z=zona(t)
        if z[0] in colpi and t>=colpi[z[0]]:
            log.append((t,"COLPO",z[0])); uc=t; del colpi[z[0]]; pross=t+r.uniform(90,150)
        elif not occupata(t) and t>=pross and t-uc>=90:
            if z[0] in colpi and colpi[z[0]]-t<40: pross=t+5
            else:
                c=[i for i,e in enumerate(E) if e[0]==z[0] and i not in fatti and e[1]!=uf]
                if c:
                    i=r.choices(c,[0.25 if k in visti else 1 for k in c])[0]; fatti.add(i); uf=E[i][1]; log.append((t,"evento",z[0])); pross=t+r.uniform(amin,amax)
                else: pross=t+15
        t+=1
    return log,fatti
def buco(l):
    best=(0,"")
    p=[90]+[e[0] for e in l]+[96*60]
    for a,b in zip(p,p[1:]):
        n=sum(1 for t in range(int(a),int(b)) if not occupata(t))
        if n>best[0]: best=(n,zona(a)[0])
    return best
R=[partita(s) for s in range(200)]
nev=[sum(1 for e in l if e[1]=="evento") for l,_ in R]
print("eventi",st.mean(nev),min(nev),max(nev),"colpi",{sum(1 for e in l if e[1]=="COLPO") for l,_ in R})
mc=[]
for l,_ in R:
    c=[e[0] for e in l if e[1]=="COLPO"]; mc.append(min(b-a for a,b in zip(c,c[1:])))
print("minimo fra due colpi",min(mc),"medio",st.mean(mc))
g=[b[0]-a[0] for l,_ in R for a,b in zip(l,l[1:]) if a[1]=="COLPO"]; print("minimo dopo un colpo",min(g))
g=[b[0]-a[0] for l,_ in R for a,b in zip(l,l[1:]) if b[1]=="COLPO"]; print("minimo prima di un colpo",min(g))
B=[buco(l) for l,_ in R]; print("buco libero piu lungo medio",st.mean(b[0] for b in B),"max",max(B),collections.Counter(b[1] for b in B).most_common(5))
J=[len(a&b)/len(a|b) for (_,a),(_,b) in itertools.combinations(R[:60],2)]; print("Jaccard",st.mean(J))
J2=[]
for s in range(200):
    a=R[s][1]; _,b=partita(5000+s,frozenset(a)); J2.append(len(a&b)/len(b))
print("seconda partita: quota gia vista",st.mean(J2))
