#!/usr/bin/env python3
"""Casi nuovi dai rapporti md del controllo di posizionamento, senza doppioni fra le parti: casi_md.py <rapporto.md...>
Scrive anche nuovi.json (zona, nodo, problema, pos, dettaglio) nella cartella corrente."""
import re, sys, json, collections
v=collections.OrderedDict(); spariti=collections.OrderedDict()
for p in sys.argv[1:]:
    sez=z=""
    for r in open(p,encoding="utf-8"):
        if r.startswith("## "): sez=r[3:].strip(); continue
        if r.startswith("### "): z=r[4:].strip(); continue
        if sez=="Nuovi" and r.startswith("| ") and "`" in r:
            m=re.match(r"\| ([^|]*?) \| (\S+) \| `(.+?)` \| ([^|]+) \| (.*) \|\s*$",r)
            if m:
                sq,pr,n,pos,d=m.groups(); pos=[float(x) for x in pos.split(",")]
                k=(z,re.sub(r"@(\w+)@\d+",r"@\1",n),pr)+(tuple(round(x*2)/2 for x in pos) if "@" in n else ())
                v.setdefault(k,{"zona":z,"nodo":n,"squadra":sq,"problema":pr,"pos":pos,"dettaglio":d})
        if sez.startswith("Eccezioni non") and r.startswith("- "): spariti[r.strip()]=spariti.get(r.strip(),0)+1
json.dump(list(v.values()),open("nuovi.json","w"),ensure_ascii=False,indent=1)
g=collections.OrderedDict()
for c in v.values():
    n=re.sub(r"@(\w+)@\d+",r"@\1",c["nodo"]); g.setdefault((c["zona"],c["problema"],re.sub(r"_?\d+(?=$|/)","#",n)),[]).append(c)
print(len(v),"casi diversi,",len(g),"gruppi;",sum(1 for x in spariti.values() if x==len(sys.argv)-1),"eccezioni sparite in tutte le parti")
for (z,pr,n),l in g.items():
    d=l[0]["dettaglio"]; d=re.sub(r"nello spazio di chi cammina, all'altezza ","",d); d=re.sub(r": a meno di 10 cm.*?fra "," ",d); d=re.sub(r"\(nel pieno.*?\)\)?|\(pavimento a y [^)]*\)|sopra il pavimento","",d)
    print("%-10s %-10s %s x%d %s | %s"%(z[:10],pr[:10],l[0]["nodo"] if len(l)==1 else n,len(l),l[0]["pos"],d[:135]))
if "--spariti" in sys.argv: pass
for s,x in spariti.items():
    if x==len(sys.argv)-1: print("SPARITA",s)
