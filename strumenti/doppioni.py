#!/usr/bin/env python3
"""Cerca definizioni doppie negli script .gd di un ramo o di un commit: due unioni pulite della stessa correzione ne lasciano due copie e
lo script non si legge più. Uso: doppioni.py <ref> [cartella=godot]"""
import collections, re, subprocess, sys
REPO = "/home/user/Gioco-3D"
ref, cart = sys.argv[1], (sys.argv[2] if len(sys.argv) > 2 else "godot")
nomi = [r for r in subprocess.run(["git", "-C", REPO, "ls-tree", "-r", "--name-only", ref, cart], capture_output=True, text=True).stdout.split("\n") if r.endswith(".gd")]
p = subprocess.Popen(["git", "-C", REPO, "cat-file", "--batch"], stdin=subprocess.PIPE, stdout=subprocess.PIPE)
DEF = re.compile(r"^(?:@\w+(?:\([^)]*\))?\s+)*(static\s+)?(func|const|var|signal|enum|class_name|class)\s+([A-Za-z_]\w*)")
tot = 0
for n in nomi:
    p.stdin.write(("%s:%s\n" % (ref, n)).encode()); p.stdin.flush()
    t = p.stdout.readline().split()
    if len(t) < 3: continue
    testo = p.stdout.read(int(t[2])).decode("utf-8", "replace"); p.stdout.read(1)
    c = collections.Counter(); interna = False
    for r in testo.split("\n"):
        m = DEF.match(r)
        if m: c[m.group(3)] += 1
    d = [k for k, v in c.items() if v > 1]
    if d: tot += 1; print(n, d)
    if "<<<<<<<" in testo or "\n>>>>>>> " in testo: tot += 1; print(n, "SEGNI DI CONFLITTO")
print(len(nomi), "script,", tot, "con definizioni doppie")
sys.exit(1 if tot else 0)
