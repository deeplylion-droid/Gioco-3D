#!/usr/bin/env python3
"""storia_intera.py: gli scarichi dei rami foto/* accorciano ogni tanto la storia del repository locale (.git/shallow): i commit di stanotte diventano senza
genitori e unioni e merge-base non tornano. Qui si tolgono i tagli recenti (dopo il 28 dicembre) i cui genitori ci sono. Da lanciare prima di un'unione."""
import subprocess
R = "/home/user/Gioco-3D"; P = R + "/.git/shallow"
def g(*a): return subprocess.run(["git", "-C", R, *a], capture_output=True, text=True)
righe = [l.strip() for l in open(P) if l.strip()]; tieni = []
for s in righe:
    c = g("cat-file", "-p", s).stdout; testa = c.split("\n\n")[0].split("\n")
    quando = int([l for l in testa if l.startswith("committer ")][0].split()[-2]); gen = [l.split()[1] for l in testa if l.startswith("parent ")]
    if quando < 1798500000 or not gen or any(g("cat-file", "-e", p).returncode for p in gen): tieni.append(s)
if len(tieni) != len(righe): open(P, "w").write("\n".join(tieni) + "\n")
print("tagli", len(righe), "->", len(tieni))
