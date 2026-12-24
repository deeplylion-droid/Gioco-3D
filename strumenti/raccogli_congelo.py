#!/usr/bin/env python3
"""Che cosa è cambiato in /home/user/wt/congelo rispetto a un commit: file generati dall'importazione, campioni, texture.
Uso: raccogli_congelo.py <commit di partenza> [--tutto]   stampa «stato percorso», uno per riga (N nuovo, M cambiato)"""
import hashlib, os, subprocess, sys
R="/home/user/wt/congelo"; base=sys.argv[1]
t={}
for r in subprocess.run(["git","-C","/home/user/Gioco-3D","ls-tree","-r",base,"--","godot","tools"],capture_output=True,text=True).stdout.splitlines():
    meta,f=r.split("\t",1); t[f.strip('"')]=meta.split()[2]
for d,c,fs in os.walk(R):
    c[:]=[x for x in c if x not in (".godot","__pycache__")]
    for f in fs:
        p=os.path.join(d,f); rel=os.path.relpath(p,R)
        if f.endswith((".x_",".tmp_",".pyc")): continue
        b=open(p,"rb").read(); h=hashlib.sha1(b"blob %d\0"%len(b)+b).hexdigest()
        if rel not in t: print("N",rel)
        elif t[rel]!=h: print("M",rel)
