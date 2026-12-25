#!/usr/bin/env python3
"""Toglie da .godot/imported i file che nessun .import nomina più. Le texture estratte dai GLB si importano prima senza
compressione e poi compresse (godot_vram_textures.py): le prime restano lì, circa 2 GB che nessuno legge.
Uso: python3 tools/ci/orfani_importazione.py godot"""
import os
import re
import sys

progetto = sys.argv[1]
cartella = os.path.join(progetto, ".godot/imported")
usati = set()
for radice, sotto, file in os.walk(progetto):
    if ".godot" in sotto:
        sotto.remove(".godot")
    for f in file:
        if f.endswith(".import"):
            testo = open(os.path.join(radice, f), encoding="utf-8", errors="replace").read()
            usati.update(re.findall(r'res://\.godot/imported/([^"]+)', testo))
if not usati:
    sys.exit("nessun .import trovato: non tolgo niente")
n = byte = 0
for f in os.listdir(cartella):
    # (i .md5 dicono a Godot che il file è già importato: restano)
    if f not in usati and not f.endswith(".md5"):
        p = os.path.join(cartella, f)
        byte += os.path.getsize(p)
        os.remove(p)
        n += 1
print(f"file importati che nessuno usa più: {n} tolti, {byte >> 20} MB")
