#!/usr/bin/env python3
"""Raccoglie le prove dei direttori (scratchpad) in una cartella pronta per labs/visione/<reparto>/: solo sorgenti piccoli e
scatti in jpg leggeri. Uso: raccogli_prove.py <reparto> <cartella di origine> [altre cartelle...]"""
import os, sys
from PIL import Image
S = "/tmp/claude-0/s/039842774802/scratchpad"
OUT = S + "/labs/" + sys.argv[1]
SORG = {".gd", ".gdshader", ".gdshaderinc", ".py", ".md", ".json", ".tres", ".tscn", ".csv", ".txt", ".godot", ".glsl"}
IMG = {".png", ".jpg", ".jpeg", ".webp"}
n = tot = 0
for radice in sys.argv[2:]:
    base = os.path.join(S, radice)
    voci = [base] if os.path.isfile(base) else [os.path.join(d, f) for d, _, ff in os.walk(base) for f in ff]
    for p in voci:
        rel = os.path.relpath(p, S)
        pezzi = rel.split(os.sep)
        if any(x in (".godot", ".git", "__pycache__", "node_modules", "site-packages", "bin", "godot_bin", "addons", "glb", "assets") for x in pezzi):
            continue
        ext = os.path.splitext(p)[1].lower()
        size = os.path.getsize(p)
        dst = os.path.join(OUT, rel)
        if ext in SORG and size <= 300_000:
            os.makedirs(os.path.dirname(dst), exist_ok=True)
            open(dst, "wb").write(open(p, "rb").read()); n += 1; tot += size
        elif ext in IMG and size > 3000:
            try:
                im = Image.open(p).convert("RGB")
            except Exception:
                continue
            if im.width < 300:
                continue
            if im.width > 1600:
                im = im.resize((1600, round(im.height * 1600 / im.width)), Image.LANCZOS)
            dst = os.path.splitext(dst)[0] + ".jpg"
            os.makedirs(os.path.dirname(dst), exist_ok=True)
            im.save(dst, quality=80); n += 1; tot += os.path.getsize(dst)
print(sys.argv[1], n, "file", round(tot / 1e6, 1), "MB")
