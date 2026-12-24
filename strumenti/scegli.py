#!/usr/bin/env python3
"""Risolve i segni di conflitto prendendo una parte sola.  Uso: scegli.py <percorso nel repo> <n|l>[,<n|l>...]
n = la nostra (lavoro/stupore), l = la loro; una lettera per ogni conflitto, l'ultima vale per i seguenti."""
import os, re, sys
S = "/tmp/claude-0/s/039842774802/scratchpad"
p, scelte = sys.argv[1], sys.argv[2].split(",")
t = open(os.path.join(S, "conflitti", p), encoding="utf-8").read()
i = [0]
def f(m):
    c = scelte[min(i[0], len(scelte) - 1)]; i[0] += 1
    return m.group(1) if c == "n" else m.group(2) if c == "l" else m.group(1) + m.group(2)
t = re.sub(r"<<<<<<< [^\n]*\n(.*?)=======\n(.*?)>>>>>>> [^\n]*\n", f, t, flags=re.S)
d = os.path.join(S, "risolti", p); os.makedirs(os.path.dirname(d), exist_ok=True)
open(d, "w", encoding="utf-8").write(t)
print(p, "conflitti risolti:", i[0])
