#!/usr/bin/env python3
"""togli_test.py <albero> <parola>...: toglie da tools/ci/elenco/*.toml i blocchi [[test]] il cui file finisce con una delle parole (test_x, audio/test_y) o il cui nome comincia con «nome:...».
Dice che cosa ha tolto e che cosa non ha trovato."""
import glob, re, sys
A, parole = sys.argv[1], sys.argv[2:]; visti = {p: 0 for p in parole}
for f in sorted(glob.glob(A + "/tools/ci/elenco/*.toml")):
    s = open(f, encoding="utf-8").read(); bl = re.split(r"(?m)^(?=\[\[test\]\])", s); resta = []
    for b in bl:
        fl = re.search(r'(?m)^file = "([^"]+)"', b); no = re.search(r'(?m)^nome = "((?:[^"\\]|\\.)*)"', b); via = None
        for p in parole:
            if p.startswith("nome:"):
                if no and no[1].startswith(p[5:]): via = p
            elif fl and re.search(r"(^|/)" + re.escape(p) + r"(\.gd)?$", fl[1]): via = p
        if via: visti[via] += 1; print("tolto", f.split("/")[-1], (fl or no)[1][:90])
        else: resta.append(b)
    if len(resta) != len(bl): open(f, "w", encoding="utf-8").write("".join(resta))
for p, n in visti.items():
    if not n: print("NON TROVATO:", p)
