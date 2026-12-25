#!/usr/bin/env python3
"""Ritaglia da scenes/sala_principale.tscn solo i nodi che si vedono nella sala (niente interni, tecnici, risalita, gioco):
la scena intera carica tutto e nel renderer software non entra in memoria. Uso: banco_sala.py <uscita.tscn>"""
import re
import sys
TIENI = ("Sala", "LuciSala", "Vasca", "Vasche", "Piscina/Pozza", "Piscina/AcquaPozza")
testo = open("godot/scenes/sala_principale.tscn", encoding="utf-8").read()
sezioni = re.split(r"\n(?=\[(?:ext_resource|sub_resource|node|connection|editable))", testo)
testa, ris, nodi = sezioni[0], {}, []
for s in sezioni[1:]:
    tipo = s[1:].split(" ", 1)[0]
    if tipo in ("ext_resource", "sub_resource"):
        ris[re.search(r' id="([^"]+)"', s.split("\n")[0]).group(1)] = s
    elif tipo == "node":
        nome = re.search(r'name="([^"]+)"', s).group(1)
        padre = re.search(r'parent="([^"]*)"', s.split("\n")[0])
        if padre is None:
            nodi.append('[node name="SalaAPezzi" type="Node3D"]\n')
            continue
        via = nome if padre.group(1) == "." else padre.group(1) + "/" + nome
        if any(via == t or via.startswith(t + "/") for t in TIENI) or via == "Piscina":
            nodi.append(s)
corpo = "\n".join(nodi)
servono, da_vedere = set(), [corpo]
while da_vedere:
    for i in re.findall(r'(?:Ext|Sub)Resource\("([^"]+)"\)', da_vedere.pop()):
        if i not in servono:
            servono.add(i)
            da_vedere.append(ris[i])
usate = [s for i, s in ris.items() if i in servono]
open(sys.argv[1], "w", encoding="utf-8").write("[gd_scene format=3]\n\n" + "\n".join(usate) + "\n" + corpo + "\n")
print(f"{len(nodi)} nodi, {len(usate)} risorse di {len(ris)}")
