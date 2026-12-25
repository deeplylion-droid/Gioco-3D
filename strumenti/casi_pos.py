#!/usr/bin/env python3
"""Riassume i casi NUOVI del controllo di posizionamento dai registri: casi_pos.py <log...>   (uno per nodo e problema)"""
import re, sys, collections
v=collections.OrderedDict()
for p in sys.argv[1:]:
    for r in open(p,encoding="utf-8",errors="replace"):
        m=re.search(r"NUOVO (\S+) · (\S+) · (.+?) · (\[[^\]]+\]) · (.*)",r)
        if m:
            z,pr,n,pos,d=m.groups(); n=re.sub(r"@(\w+)@\d+",r"@\1",n)
            v.setdefault((z,pr,n),[]).append((pos,d))
g=collections.OrderedDict()
for (z,pr,n),l in v.items():
    n2=re.sub(r"_\d+$|\d+$","#",n); g.setdefault((z,pr,n2),[]).append((n,l))
print(sum(len(l) for l in v.values()),"casi,",len(v),"nodi,",len(g),"gruppi")
for (z,pr,n2),l in g.items():
    pos,d=l[0][1][0]
    d=re.sub(r"nello spazio di chi cammina, all'altezza ","",d); d=re.sub(r": a meno di 10 cm dall'asse del giocatore \(20 cm sopra 1,2 m\), fra","",d); d=re.sub(r"\(nel pieno.*?\)\)?|\(pavimento a y [^)]*\)|, con la collisione|, senza collisione|, senza col\w*","",d)
    print("%-11s %-10s %s x%d %s %s"%(z,pr,n2 if len(l)>1 else l[0][0],sum(len(x[1]) for x in l),pos,d[:150]))
