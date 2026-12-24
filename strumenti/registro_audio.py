#!/usr/bin/env python3
"""Unisce assets_src/audio/registro.json (un oggetto per suono) voce per voce.
Uso: registro_audio.py <base> <nostro> <loro> <uscita>   (file json)
Una voce cambiata da una parte sola prende quella; cambiata da tutte e due, vince «loro» e lo stampa."""
import json, sys
b, n, l = [json.load(open(p, encoding="utf-8")) for p in sys.argv[1:4]]
fuori, doppie = {}, []
for k in sorted(set(n) | set(l)):
    if k not in l: 
        if k in b and b[k] == n[k]: continue      # tolta da loro
        fuori[k] = n[k]; continue
    if k not in n:
        if k in b and b[k] == l[k]: continue      # tolta da noi
        fuori[k] = l[k]; continue
    if n[k] == l[k] or b.get(k) == l[k]: fuori[k] = n[k]
    elif b.get(k) == n[k]: fuori[k] = l[k]
    else: fuori[k] = l[k]; doppie.append(k)
json.dump(fuori, open(sys.argv[4], "w", encoding="utf-8"), ensure_ascii=False, indent=1)
open(sys.argv[4], "a").write("\n")
print(len(b), len(n), len(l), "->", len(fuori), "| cambiate da tutte e due:", doppie[:12])
