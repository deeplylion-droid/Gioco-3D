#!/usr/bin/env python3
"""Rende una copia di lavoro (senza git) identica a un ramo: confronta ogni file con git e scrive solo quelli diversi o mancanti.
Uso: allinea_copia.py <cartella> <ref> [--guarda] [--sposta=<cartella>]    (--guarda: elenca e basta; --sposta: mette da parte i file in più)
I file in più non li tocca: li elenca (al più 20). Scrive un file nuovo e poi scambia: le copie condividono i file con collegamenti fisici."""
import concurrent.futures as cf, hashlib, os, subprocess, sys
C, REF = sys.argv[1].rstrip("/") + "/", sys.argv[2]
R = "/home/user/Gioco-3D"
CART = ["godot", "tools", "docs/tecnico", "docs/visione/bilanci", "docs/release", "assets_src/audio", "assets_src/superfici/memoria"]
out = subprocess.run(["git", "-C", R, "ls-tree", "-r", "-z", REF, "--"] + CART, capture_output=True).stdout
voci = {}
for v in out.split(b"\0"):
    if v:
        meta, p = v.split(b"\t", 1)
        m, tipo, sha = meta.decode().split()
        if tipo == "blob":
            voci[p.decode("utf-8", "surrogateescape")] = (sha, m)
def guarda(p):
    q = C + p
    if not os.path.lexists(q): return "manca", p
    b = open(q, "rb").read()
    return ("diverso", p) if hashlib.sha1(b"blob %d\0" % len(b) + b).hexdigest() != voci[p][0] else None
with cf.ThreadPoolExecutor(4) as ex:
    da = [x for x in ex.map(guarda, voci) if x]
print(len(voci), "file nel ramo;", sum(a == "manca" for a, _ in da), "mancano,", sum(a == "diverso" for a, _ in da), "diversi")
for a, p in da[:12]: print("  ", a, p)
if "--guarda" not in sys.argv:
    for _, p in da:
        b = subprocess.run(["git", "-C", R, "cat-file", "blob", voci[p][0]], capture_output=True, check=True).stdout
        q = C + p; os.makedirs(os.path.dirname(q), exist_ok=True)
        open(q + ".nuovo", "wb").write(b); os.replace(q + ".nuovo", q)
        if voci[p][1] == "100755": os.chmod(q, 0o755)
    print("scritti", len(da))
extra = []
for c in CART[:2]:
    for d, dd, ff in os.walk(C + c):
        dd[:] = [x for x in dd if x not in (".godot", "__pycache__", ".git")]
        for f in ff:
            p = os.path.relpath(os.path.join(d, f), C)
            if p not in voci: extra.append(p)
print("in più:", len(extra)); print("\n".join("   " + e for e in sorted(extra)[:20]))
via = next((a.split("=", 1)[1] for a in sys.argv if a.startswith("--sposta=")), "")
if via:
    for e in extra:
        d = os.path.join(via, e); os.makedirs(os.path.dirname(d), exist_ok=True); os.replace(C + e, d)
    print("spostati in", via)
# ATTENZIONE: fra i file «in più» ci sono le texture che Godot estrae dai modelli (non stanno nel ramo, ma l'importazione già fatta le
# cerca): --sposta va usato solo se poi si reimporta da zero.
