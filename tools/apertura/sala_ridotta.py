#!/usr/bin/env python3
"""Dalla scena vera della sala ricava una sala ridotta per gli scatti: tiene solo i rami chiesti (stessi nomi, stesse
proprietà) e solo le risorse che usano, così le altre zone non si caricano. Il file va in godot/tests/apertura/tmp/ (ignorato).
Uso: sala_ridotta.py uscita.tscn ramo [ramo ...]    (i rami: percorsi dalla radice, es. Gioco/Campana)"""
import re, sys
src = open('godot/scenes/sala_principale.tscn').read()
out, rami = sys.argv[1], sys.argv[2:]
pezzi = re.split(r'(?m)^(?=\[(?:gd_scene|ext_resource|sub_resource|node|connection|editable))', src)
ext, sub, nodi = {}, {}, []
for p in pezzi:
    if p.startswith('[ext_resource'): ext[re.search(r' id="([^"]+)"', p)[1]] = p
    elif p.startswith('[sub_resource'): sub[re.search(r' id="([^"]+)"', p)[1]] = p
    elif p.startswith('[node'):
        testa = p.split('\n', 1)[0]
        nome = re.search(r'name="([^"]+)"', testa)[1]; padre = re.search(r'parent="([^"]+)"', testa)
        perc = '' if not padre else nome if padre[1] == '.' else padre[1] + '/' + nome
        nodi.append((perc, nome, p))
tieni = []
for perc, nome, p in nodi:
    if perc == '':
        tieni.append('[node name="SalaPrincipale" type="Node3D"]\n\n')
    elif any(perc == r or perc.startswith(r + '/') for r in rami):
        tieni.append(p)
    elif any(r.startswith(perc + '/') for r in rami):
        tieni.append('[node name="%s" type="Node3D"%s]\n\n' % (nome, re.search(r' parent="[^"]+"', p)[0]))
corpo = ''.join(tieni)
usati, coda = set(), re.findall(r'SubResource\("([^"]+)"\)', corpo)
while coda:
    k = coda.pop()
    if k not in usati:
        usati.add(k); coda += re.findall(r'SubResource\("([^"]+)"\)', sub[k])
subs = ''.join(v for k, v in sub.items() if k in usati)
e = set(re.findall(r'ExtResource\("([^"]+)"\)', corpo + subs))
open(out, 'w').write('[gd_scene format=3]\n\n' + ''.join(v for k, v in ext.items() if k in e) + '\n' + subs + corpo)
print(len(tieni), 'nodi,', len(e), 'risorse')
