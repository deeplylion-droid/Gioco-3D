#!/usr/bin/env python3
"""Unisce i casi «voluti» delle squadre (godot/tests/eccezioni_070/*.json ed eccezioni_080/*.json) e i miei in godot/tests/posizionamento_eccezioni.json.

Uso: eccezioni.py <ref> <file di uscita> [altri.json...]
Toglie le eccezioni che nessuna parte del controllo ha più trovato se si passa --sparite=<rapporto1.md>,<rapporto2.md>,<rapporto3.md>.
"""
import json, re, subprocess, sys
R = "/home/user/Gioco-3D"
ref, uscita = sys.argv[1:3]
altri = [a for a in sys.argv[3:] if not a.startswith("--")]
def show(p):
    x = subprocess.run(["git", "-C", R, "show", f"{ref}:{p}"], capture_output=True, text=True)
    return json.loads(x.stdout) if x.returncode == 0 else []
def chiave(e):
    k = "%s|%s|%s" % (e["zona"], re.sub(r"@([A-Za-z0-9]+)@[0-9]+", r"@\1", e["nodo"]), e["problema"])
    if "@" in e["nodo"]:
        k += "|" + ",".join("%.1f" % (round(float(v) * 2) / 2) for v in e["pos"])
        k += "|" + str(e.get("firma", ""))
    return k
tutte = show("godot/tests/posizionamento_eccezioni.json")
note = {chiave(e) for e in tutte}
prima = len(tutte)
file = subprocess.run(["git", "-C", R, "ls-tree", "--name-only", ref, "godot/tests/eccezioni_070/", "godot/tests/eccezioni_080/"],
    capture_output=True, text=True).stdout.split()
gruppi = [(f, show(f)) for f in file if f.endswith(".json")] + [(a, json.load(open(a, encoding="utf-8"))) for a in altri]
for nome, g in gruppi:
    n = 0
    for e in g:
        assert e["stato"] == "voluto" and e["motivo"].strip(), e
        if chiave(e) not in note:
            tutte.append(e); note.add(chiave(e)); n += 1
    print(nome, len(g), "nuove", n)
spar = [a.split("=", 1)[1].split(",") for a in sys.argv[3:] if a.startswith("--sparite=")]
if spar:
    insiemi = []
    for f in spar[0]:
        t = open(f, encoding="utf-8").read()
        i = t.find("non più trovate")
        insiemi.append(set(re.findall(r"^- .*?`([^`]+)`", t[t.rfind("## Eccezioni"):] if "## Eccezioni" in t else t[i:], re.M)))
    comuni = set.intersection(*insiemi) if insiemi else set()
    print("sparite in tutte le parti:", len(comuni))
json.dump(tutte, open(uscita, "w", encoding="utf-8"), ensure_ascii=False, indent="\t")
open(uscita, "a").write("\n")
print(prima, "->", len(tutte))
