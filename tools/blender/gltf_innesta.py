"""Innesta in un .gltf/.bin le primitive cambiate di alcune mesh, prese da un .gltf/.bin rigenerato, lasciando tutto il
resto com'è (texture, materiali, nodi). Serve quando la rigenerazione completa di un kit cambia anche cose che non
c'entrano (per esempio le texture ricompresse): si rigenera in una cartella a parte e si innestano solo le mesh corrette.
Una primitiva si sostituisce se cambiano le sue posizioni; il materiale deve essere lo stesso.
Uso: python3 tools/blender/gltf_innesta.py vecchio.gltf nuovo.gltf mesh1 [mesh2 ...]   (riscrive vecchio.gltf/.bin)"""
import json, os, sys

vg, ng = sys.argv[1:3]
nomi = sys.argv[3:]
V = json.load(open(vg, encoding='utf-8'))
N = json.load(open(ng, encoding='utf-8'))
cart_v = os.path.dirname(os.path.abspath(vg))
vb = bytearray(open(os.path.join(cart_v, V['buffers'][0]['uri']), 'rb').read())
nb = open(os.path.join(os.path.dirname(os.path.abspath(ng)), N['buffers'][0]['uri']), 'rb').read()


def dati(J, buf, ai):
    """I byte di un accessore (per vedere se una primitiva è cambiata)."""
    a = J['accessors'][ai]
    bv = J['bufferViews'][a['bufferView']]
    o = bv.get('byteOffset', 0) + a.get('byteOffset', 0)
    return bytes(buf[o:o + bv['byteLength']])


def copia(ai):
    a = dict(N['accessors'][ai])
    bv = N['bufferViews'][a['bufferView']]
    dati = nb[bv.get('byteOffset', 0): bv.get('byteOffset', 0) + bv['byteLength']]
    while len(vb) % 4:
        vb.append(0)
    nv = {'buffer': 0, 'byteOffset': len(vb), 'byteLength': len(dati)}
    for k in ('target', 'byteStride'):
        if k in bv:
            nv[k] = bv[k]
    vb.extend(dati)
    V['bufferViews'].append(nv)
    a['bufferView'] = len(V['bufferViews']) - 1
    V['accessors'].append(a)
    return len(V['accessors']) - 1


mv = {m['name']: m for m in V['meshes']}
mn = {m['name']: m for m in N['meshes']}
for nome in nomi:
    pv, pn = mv[nome]['primitives'], mn[nome]['primitives']
    assert len(pv) == len(pn), nome
    for k, (a, b) in enumerate(zip(pv, pn)):
        if dati(V, vb, a['attributes']['POSITION']) == dati(N, nb, b['attributes']['POSITION']):
            continue
        av, an = V['accessors'][a['attributes']['POSITION']], N['accessors'][b['attributes']['POSITION']]
        assert V['materials'][a['material']]['name'] == N['materials'][b['material']]['name'], (nome, k)
        a['attributes'] = {at: copia(ix) for at, ix in b['attributes'].items()}
        if 'indices' in b:
            a['indices'] = copia(b['indices'])
        print(nome, 'primitiva', k, av['count'], '->', an['count'])
V['buffers'][0]['byteLength'] = len(vb)
open(os.path.join(cart_v, V['buffers'][0]['uri']), 'wb').write(vb)
json.dump(V, open(vg, 'w', encoding='utf-8'), indent=1, ensure_ascii=False)
