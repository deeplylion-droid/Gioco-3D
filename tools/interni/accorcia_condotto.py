#!/usr/bin/env python3
"""La presa d'aria in fondo alle docce (godot/assets/ambienti_interni/spogliatoi.gltf, quello della 0.6.1): dietro la grata il condotto era
lungo 2,3 m, e adesso lì c'è la biancheria delle cabine. Finisce a 50 cm dalla grata, dentro l'armadio in fondo alla biancheria
(tools/blender/interni_cabine.py); la parete in fondo diventa nera, come si vedeva da lontano. Tutto il resto del modello non cambia di un bit.
Uso: python3 tools/interni/accorcia_condotto.py     (una volta sola: se è già corto non fa niente; serve numpy)"""
import json, os, sys
import numpy as np

QUI = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../godot/assets/ambienti_interni/spogliatoi.gltf')
LUNGO, FONDO, CORTO = 0.55, 0.60, 2.47        # dove comincia adesso, la parete in fondo (5 cm), dove deve cominciare
CASSA = ((0.5, -0.25, -12.7), (2.9, 0.75, -11.9))
TIPI = {5123: np.uint16, 5125: np.uint32, 5126: np.float32}
QUANTI = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3}

g = json.load(open(QUI, encoding='utf-8'))
BIN = os.path.join(os.path.dirname(QUI), g['buffers'][0]['uri'])
dati = bytearray(open(BIN, 'rb').read())


def leggi(i):
    a = g['accessors'][i]; v = g['bufferViews'][a['bufferView']]
    n, t = QUANTI[a['type']], TIPI[a['componentType']]
    assert 'byteStride' not in v or v['byteStride'] == n * np.dtype(t).itemsize
    return np.frombuffer(bytes(dati), t, a['count'] * n, v.get('byteOffset', 0) + a.get('byteOffset', 0)).reshape(-1, n).copy()


def riscrivi(i, x):
    a = g['accessors'][i]; v = g['bufferViews'][a['bufferView']]
    b = x.astype(TIPI[a['componentType']]).tobytes(); o = v.get('byteOffset', 0) + a.get('byteOffset', 0)
    dati[o:o + len(b)] = b
    limiti(a, x)


def limiti(a, x):
    if 'min' in a:
        a['min'], a['max'] = [float(q) for q in x.min(0)], [float(q) for q in x.max(0)]


def aggiunta(i, x):
    """L'accessor i prende i dati x, messi in fondo al file (sono più di prima)."""
    a = g['accessors'][i]
    while len(dati) % 4:
        dati.append(0)
    b = x.astype(TIPI[a['componentType']]).tobytes()
    vecchia = g['bufferViews'][a['bufferView']]
    g['bufferViews'].append({'buffer': 0, 'byteLength': len(b), 'byteOffset': len(dati), **({'target': vecchia['target']} if 'target' in vecchia else {})})
    dati.extend(b)
    a['bufferView'] = len(g['bufferViews']) - 1; a['count'] = len(x); a.pop('byteOffset', None)
    limiti(a, x)


def accorcia(pr):
    """Sposta i capi lontani del condotto, con le loro uv; restituisce i triangoli della parete in fondo."""
    P, I = leggi(pr['attributes']['POSITION']), leggi(pr['indices']).reshape(-1, 3)
    T = P[I]
    mio = np.all(T.min(1) >= CASSA[0], 1) & np.all(T.max(1) <= CASSA[1], 1)
    fondo = mio & (T.max(1)[:, 0] < FONDO + 0.01)
    if not mio.any() or T[mio][..., 0].min() > LUNGO + 0.01:
        return None
    vicino = P[I[mio].ravel()][:, 0].max()
    nuovo = lambda x: CORTO + (x - LUNGO) if x < FONDO + 0.01 else x
    if 'TEXCOORD_0' in pr['attributes']:
        U = leggi(pr['attributes']['TEXCOORD_0']); fatti = {}
        for t in I[mio & ~fondo]:
            for v in t:
                if P[v][0] > LUNGO + 0.01 or v in fatti:
                    continue
                for w in np.unique(I[mio & ~fondo][np.any(I[mio & ~fondo] == v, 1)]):      # chi sta all'altro capo dello stesso spigolo
                    if abs(P[w][0] - P[v][0]) > 1.0 and np.allclose(P[w][1:], P[v][1:], atol=1e-4):
                        k = (P[w][0] - nuovo(P[v][0])) / (P[w][0] - P[v][0])
                        fatti[v] = U[w] + (U[v] - U[w]) * k
        for v, u in fatti.items():
            U[v] = u
        riscrivi(pr['attributes']['TEXCOORD_0'], U)
    for v in np.unique(I[mio]):
        P[v][0] = nuovo(P[v][0])
    riscrivi(pr['attributes']['POSITION'], P)
    print('condotto: %d triangoli, da x %.2f a x %.2f' % (mio.sum(), CORTO, vicino))
    return fondo


def nera(pr, fondo, prnero):
    """La parete in fondo passa dalla ruggine al nero."""
    I = leggi(pr['indices']).reshape(-1, 3)
    vs = np.unique(I[fondo]); base = g['accessors'][prnero['attributes']['POSITION']]['count']
    dove = {v: base + k for k, v in enumerate(vs)}
    In = leggi(prnero['indices']).reshape(-1, 3)
    for k in list(prnero['attributes']):
        aggiunta(prnero['attributes'][k], np.concatenate([leggi(prnero['attributes'][k]), leggi(pr['attributes'][k])[vs]]))
    aggiunta(prnero['indices'], np.concatenate([In, np.vectorize(dove.get)(I[fondo])]).reshape(-1, 1))
    a = g['accessors'][pr['indices']]; resta = I[~fondo].reshape(-1, 1)
    a['count'] = len(resta)
    riscrivi(pr['indices'], resta)


fatto = False
for n in g['nodes']:
    if n.get('name') not in ('spogliatoi_statico', 'spogliatoi_collisione-colonly'):
        continue
    pp = g['meshes'][n['mesh']]['primitives']
    nome = lambda p: g['materials'][p['material']]['name'] if 'material' in p else ''
    for p in pp:
        if nome(p) in ('ruggine', ''):
            f = accorcia(p)
            if f is not None:
                fatto = True
                if nome(p) == 'ruggine':
                    nera(p, f, next(q for q in pp if nome(q) == 'fessura_nera'))
if not fatto:
    sys.exit('è già corto')
g['buffers'][0]['byteLength'] = len(dati)
open(BIN, 'wb').write(dati)
json.dump(g, open(QUI, 'w', encoding='utf-8'), indent='\t', ensure_ascii=False)
