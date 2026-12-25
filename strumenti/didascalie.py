#!/usr/bin/env python3
"""Risolve i conflitti di godot/scripts/ui/didascalie.gd unendo le voci delle due parti (a parità di chiave vince la seconda).
Uso: didascalie.py <cartella dei conflitti> <cartella dei risolti> [chiave=testo da tenere ...]"""
import os, re, sys
C, R = sys.argv[1:3]
F = "godot/scripts/ui/didascalie.gd"
tieni = dict(a.split("=", 1) for a in sys.argv[3:])
t = open(os.path.join(C, F), encoding="utf-8").read()
VOCE = re.compile(r'&"([a-z0-9_]+)": (\["(?:[^"\\]|\\.)*", (?:true|false)\])')
def unisci(m):
    d = {}
    for parte in (m.group(1), m.group(2)):
        resto = VOCE.sub("", parte)
        if re.sub(r"[\s,]", "", re.sub(r"#[^\n]*", "", resto)):
            raise SystemExit("qui non ci sono solo voci: " + resto[:200])
        for k, v in VOCE.findall(parte):
            d[k] = v
    for k, v in tieni.items():
        if k in d:
            d[k] = '["%s", %s]' % (v, "true" if d[k].endswith("true]") else "false")
    righe, riga = [], "\t"
    for k, v in d.items():
        p = '&"%s": %s, ' % (k, v)
        if len(riga) + len(p) > 200:
            righe.append(riga.rstrip()); riga = "\t"
        riga += p
    righe.append(riga.rstrip())
    return "\n".join(righe) + "\n"
n = re.sub(r"<<<<<<< [^\n]*\n(.*?)=======\n(.*?)>>>>>>> [^\n]*\n", unisci, t, flags=re.S)
k = [x for x, _ in VOCE.findall(n)]
doppie = sorted({x for x in k if k.count(x) > 1})
if doppie:
    # la chiave c'era già fuori dal conflitto: si toglie la prima copia
    for x in doppie:
        n = re.sub(r'&"%s": \["(?:[^"\\]|\\.)*", (?:true|false)\], ?' % x, "", n, count=1)
os.makedirs(os.path.dirname(os.path.join(R, F)), exist_ok=True)
open(os.path.join(R, F), "w", encoding="utf-8").write(n)
print("voci", len(set(k)), "doppie tolte", doppie)
