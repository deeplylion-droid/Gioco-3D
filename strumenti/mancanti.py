#!/usr/bin/env python3
"""Risorse citate dal codice e dalle scene cambiate rispetto a main che nel repository non esistono (un file dimenticato fuori dal commit).
Uso: mancanti.py [ref]   (predefinito origin/lavoro/stupore)"""
import subprocess, re, sys, os
R = "/home/user/Gioco-3D"
g = lambda *a: subprocess.run(["git", "-C", R, *a], capture_output=True, text=True, errors="replace").stdout
T = sys.argv[1] if len(sys.argv) > 1 else "origin/lavoro/stupore"
file = set(g("ls-tree", "-r", "--name-only", T, "godot").split("\n"))
base = g("merge-base", T, "origin/main").strip()
cambiati = [f for f in g("diff", "--name-only", "--diff-filter=AM", base, T, "--", "godot").split("\n")
            if f.endswith((".gd", ".tscn", ".tres", ".gdshader", ".gdshaderinc", ".json"))]
est = "gdshaderinc|gdshader|gd|tscn|tres|res|png|jpg|glb|ogg|wav|json|csv|exr|glsl|ttf|otf"
manca = {}
for f in cambiati:
    if "/tests/" in f or "/scartati/" in f or "/proposte/" in f: continue
    for m in re.finditer(r'res://([A-Za-z0-9_./\-]+\.(?:%s))(?![A-Za-z0-9_])' % est, g("show", T + ":" + f)):
        p = "godot/" + m.group(1)
        if p in file or "/scartati/" in p or "/tests/" in p: continue
        # le texture tirate fuori da un GLB dall'importazione non stanno nel repository: basta che ci sia il GLB
        d, n = os.path.split(p)
        if n.endswith((".jpg", ".png")) and any(x.startswith(d + "/") and x.endswith(".glb") and n.startswith(os.path.basename(x)[:-4]) for x in file): continue
        manca.setdefault(m.group(1), set()).add(f.replace("godot/", ""))
print(len(cambiati), "file guardati,", len(manca), "risorse che mancano")
for k, v in sorted(manca.items()): print(" ", k, "<-", ", ".join(sorted(v)[:2]))
