#!/usr/bin/env python3
"""Estrae da scenes/sala_principale.tscn il solo ramo Tecnici (con la logica della sala pompe) in
tests/tecnici/tecnici_gioco.tscn: per provare e scattare la zona senza la sala, che non sta in memoria.
Uso: python3 tools/estrai_tecnici.py   (dalla radice del repository)"""
import re
s = open('godot/scenes/sala_principale.tscn', encoding='utf-8').read()
pezzi = re.split(r'(?m)^(?=\[)', s)
ext = {re.search(r' id="([^"]+)"', p).group(1): p for p in pezzi if p.startswith('[ext_resource')}
sub = {re.search(r' id="([^"]+)"', p).group(1): p for p in pezzi if p.startswith('[sub_resource')}
nodi = []
for p in pezzi:
    if p.startswith('[node'):
        nome = re.search(r'name="([^"]+)"', p).group(1)
        padre = re.search(r'parent="([^"]+)"', p)
        padre = padre.group(1) if padre else None
        if (nome == 'Tecnici' and padre == '.') or (padre and (padre == 'Tecnici' or padre.startswith('Tecnici/'))):
            nodi.append(p)
usati, giro = set(), ''.join(nodi)
coda = [('SubResource', i) for i in re.findall(r'SubResource\("([^"]+)"\)', giro)]
subs = []
while coda:
    _, i = coda.pop()
    if i not in subs:
        subs.append(i)
        coda += [('SubResource', k) for k in re.findall(r'SubResource\("([^"]+)"\)', sub[i].split('\n', 1)[1])]
subs = [i for i in sub if i in subs]
testo = ''.join(sub[i] for i in subs) + giro
exts = [ext[i] for i in ext if f'ExtResource("{i}")' in testo]
testo = re.sub(r' unique_id=\d+', '', testo)
testo = ('[gd_scene format=3]\n\n' + ''.join(e.rstrip() + '\n' for e in exts) + '\n' + ''.join(sub[i] for i in subs)
         + '[node name="Prova" type="Node3D"]\n\n' + re.sub(r' unique_id=\d+', '', giro))
open('godot/tests/tecnici/tecnici_gioco.tscn', 'w', encoding='utf-8').write(testo)
print(len(nodi), 'nodi,', len(exts), 'risorse')
