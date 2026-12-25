"""Cuoce nel GLB di lei i dati per vertice degli shader vivi (medusa_vivo.gdshaderinc), senza toccare altro.

  CUSTOM0 (TEXCOORD_2, TEXCOORD_3) = posizione di riposo x, y, z e «sottile» (0 spesso, 1 lascia passare la luce)
  (il corpetto che copre sempre il petto lo aggiunge medusa_corpetto.py)
  CUSTOM1 (TEXCOORD_4, TEXCOORD_5) = «lungo» (0 radice, 1 punta; sulla pelle: 1 sul busto, dove resta liscia) e occlusione;
                                     sui tentacoli anche quante ventose dalla radice e quanto si gira intorno

La posizione di riposo tiene ferme le trame 3D (crepe, vene, gocce) mentre lei si muove. I numeri sono arrotondati, così il
pacchetto li comprime. Prima gira le ciocche (erano a rovescio), rifà i tentacoli con lo spessore (medusa_tentacoli_carne), sfoltisce e toglie le
immagini grandi, che stanno già come file accanto al modello (snellisci). Il GLB approvato in assets_src non cambia. Dopo, rifare
tests/genera_sezioni_tentacoli.gd. Si lancia così:
  flock -o /home/user/tools/render.lock /home/user/tools/blender-venv/bin/python tools/blender/medusa_dati_cotti.py \
      ingresso.glb uscita.glb
"""
import json
import os
import struct
import sys

import bpy  # noqa: F401 (porta con sé mathutils)
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import medusa_corpetto as corpetto  # noqa: E402
import medusa_radici as radici  # noqa: E402
import medusa_tentacoli_carne as carne  # noqa: E402

CT = {5121: np.uint8, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
NC = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}
SFOLTISCI = {'M_mani': 0.42, 'M_campana': 0.25, 'M_campana_interno': 0.55, 'M_ciocche': 0.60, 'M_occhio_cornea': 0.5}
PELLE = ('M_pelle', 'M_mani', 'M_orbita', 'M_palpebre')
CHI = PELLE + ('M_capelli', 'M_ciocche', 'M_campana', 'M_tentacoli', 'M_denti', 'M_strappo', 'M_campana_interno', 'M_corpetto', 'M_radici')


def apri(p):
    raw = open(p, 'rb').read()
    n = struct.unpack('<I', raw[12:16])[0]
    j = json.loads(raw[20:20 + n])
    m = struct.unpack('<I', raw[20 + n:24 + n])[0]
    return j, bytearray(raw[28 + n:28 + n + m])


def scrivi(p, j, b):
    while len(b) % 4:
        b.append(0)
    j['buffers'][0]['byteLength'] = len(b)
    js = json.dumps(j, separators=(',', ':')).encode()
    js += b' ' * (-len(js) % 4)
    open(p, 'wb').write(struct.pack('<4sII', b'glTF', 2, 28 + len(js) + len(b)) + struct.pack('<II', len(js), 0x4E4F534A)
                        + js + struct.pack('<II', len(b), 0x004E4942) + bytes(b))


def leggi(j, b, i):
    a = j['accessors'][i]
    n, dt = NC[a['type']], np.dtype(CT[a['componentType']])
    if 'bufferView' in a:
        bv = j['bufferViews'][a['bufferView']]
        off = bv.get('byteOffset', 0) + a.get('byteOffset', 0)
        out = np.frombuffer(bytes(b[off:off + a['count'] * n * dt.itemsize]), dt).reshape(-1, n).copy()
        assert bv.get('byteStride', n * dt.itemsize) == n * dt.itemsize
    else:
        out = np.zeros((a['count'], n), dt)
    if 'sparse' in a:
        s = a['sparse']
        for_i, for_v = s['indices'], s['values']
        bi, bv = j['bufferViews'][for_i['bufferView']], j['bufferViews'][for_v['bufferView']]
        o1 = bi.get('byteOffset', 0) + for_i.get('byteOffset', 0)
        o2 = bv.get('byteOffset', 0) + for_v.get('byteOffset', 0)
        di = np.dtype(CT[for_i['componentType']])
        ix = np.frombuffer(bytes(b[o1:o1 + s['count'] * di.itemsize]), di)
        out[ix] = np.frombuffer(bytes(b[o2:o2 + s['count'] * n * dt.itemsize]), dt).reshape(-1, n)
    return out


def aggiungi(j, b, dati, tipo, comp=5126, target=34962):
    while len(b) % 4:
        b.append(0)
    dt = CT[comp]
    d = dati.astype(dt)
    j['bufferViews'].append({'buffer': 0, 'byteOffset': len(b), 'byteLength': d.nbytes, 'target': target})
    b.extend(d.tobytes())
    a = {'bufferView': len(j['bufferViews']) - 1, 'componentType': comp, 'count': len(d), 'type': tipo}
    j['accessors'].append(a)
    return len(j['accessors']) - 1


def sovrascrivi(j, b, i, dati):
    a = j['accessors'][i]
    bv = j['bufferViews'][a['bufferView']]
    off = bv.get('byteOffset', 0) + a.get('byteOffset', 0)
    d = dati.astype(CT[a['componentType']]).tobytes()
    b[off:off + len(d)] = d


def raddrizza_ciocche(j, b):
    """Le 170 ciocche dei capelli erano fatte a rovescio (facce e normali verso l'interno): dal davanti si vedeva il loro
    interno, coi buchi neri fra una e l'altra. Qui si girano; se sono già dritte non succede niente."""
    for n in j['nodes']:
        for pr in j['meshes'][n['mesh']]['primitives'] if 'mesh' in n else []:
            if j['materials'][pr['material']]['name'] != 'M_ciocche':
                continue
            a = pr['attributes']
            P, T = leggi(j, b, a['POSITION']).astype(float), leggi(j, b, pr['indices']).reshape(-1, 3)
            A = P[T.astype(int)]
            if (A[:, 0] * np.cross(A[:, 1], A[:, 2])).sum() < 0:
                sovrascrivi(j, b, pr['indices'], T[:, ::-1])
                sovrascrivi(j, b, a['NORMAL'], -leggi(j, b, a['NORMAL']))
                t = leggi(j, b, a['TANGENT'])
                t[:, 3] *= -1
                sovrascrivi(j, b, a['TANGENT'], t)
                print('ciocche raddrizzate')


def rimpiazza(j, b, pr, attr, T, bersagli=None):
    """Le stesse superfici con vertici e triangoli nuovi: attr = nome -> (dati, tipo, componente)."""
    pr['attributes'] = {k: aggiungi(j, b, d, t, c) for k, (d, t, c) in attr.items()}
    pr['indices'] = aggiungi(j, b, T.reshape(-1, 1), 'SCALAR', 5125, 34963)
    for a in (pr['attributes']['POSITION'],):
        d = attr['POSITION'][0]
        j['accessors'][a]['min'], j['accessors'][a]['max'] = d.min(0).tolist(), d.max(0).tolist()
    if bersagli:
        pr['targets'] = []
        for t in bersagli:
            pr['targets'].append({k: aggiungi(j, b, d, 'VEC3') for k, d in t.items()})
            a = j['accessors'][pr['targets'][-1]['POSITION']]
            a['min'], a['max'] = t['POSITION'].min(0).tolist(), t['POSITION'].max(0).tolist()


def alleggerisci(j, b, extra):
    for n in list(j['nodes']):
        if 'mesh' not in n:
            continue
        for pr in j['meshes'][n['mesh']]['primitives']:
            mat = j['materials'][pr['material']]['name']
            a = pr['attributes']
            L = {k: leggi(j, b, v) for k, v in a.items()}
            tipo = {k: (j['accessors'][v]['type'], j['accessors'][v]['componentType']) for k, v in a.items()}
            T = leggi(j, b, pr['indices']).reshape(-1, 3).astype(int)
            P = L['POSITION'].astype(float)
            if n['name'] == 'Medusa_Tentacoli':
                r = carne.tentacoli(P, L['TEXCOORD_0'].astype(float), L['JOINTS_0'], L['WEIGHTS_0'], T)
                nuovi = dict(zip(('POSITION', 'NORMAL', 'TANGENT', 'TEXCOORD_0', 'JOINTS_0', 'WEIGHTS_0'), r))
                rimpiazza(j, b, pr, {k: (d,) + tipo[k] for k, d in nuovi.items()}, r[7])
                extra['Medusa_Tentacoli'] = r[6]
            elif mat in SFOLTISCI and a:
                P2, k, T2 = carne.sfoltisci(P, L['NORMAL'].astype(float), T, SFOLTISCI[mat])
                nuovi = {q: d[k] for q, d in L.items()}
                nuovi['POSITION'] = P2
                nuovi['NORMAL'] = carne.normali(P2, T2)
                if (nuovi['NORMAL'] * L['NORMAL'][k]).sum() < 0:
                    nuovi['NORMAL'], T2 = -nuovi['NORMAL'], T2[:, ::-1]
                ber = [{q: leggi(j, b, v)[k] for q, v in t.items()} for t in pr.get('targets', [])]
                rimpiazza(j, b, pr, {q: (d,) + tipo[q] for q, d in nuovi.items()}, T2, ber)


def vesti(j, b):
    """Il corpetto: un nodo in più accanto alle mani, con lo stesso scheletro. La pelle che copre se ne va."""
    ossa = [j['nodes'][k]['name'] for k in j['skins'][0]['joints']]
    pr = next(p for m in j['meshes'] for p in m['primitives'] if j['materials'][p['material']]['name'] == 'M_pelle')
    a = pr['attributes']
    T = leggi(j, b, pr['indices']).reshape(-1, 3).astype(int)
    c, coperta = corpetto.crea(leggi(j, b, a['POSITION']).astype(float), T, leggi(j, b, a['JOINTS_0']).astype(int),
                               leggi(j, b, a['WEIGHTS_0']).astype(float), ossa)
    pr['indices'] = aggiungi(j, b, T[~coperta].reshape(-1, 1), 'SCALAR', 5125, 34963)
    j['materials'].append({'name': 'M_corpetto', 'doubleSided': True, 'pbrMetallicRoughness': {
        'baseColorFactor': [0.42, 0.045, 0.07, 1.0], 'metallicFactor': 0.0, 'roughnessFactor': 0.55}})
    nuovo = {'material': len(j['materials']) - 1}
    n = len(c['P'])
    rimpiazza(j, b, nuovo, {'POSITION': (c['P'], 'VEC3', 5126), 'NORMAL': (c['N'], 'VEC3', 5126),
                            'TEXCOORD_0': (c['UV'], 'VEC2', 5126), 'JOINTS_0': (c['J'], 'VEC4', 5123),
                            'WEIGHTS_0': (c['W'], 'VEC4', 5126)}, c['T'])
    j['meshes'].append({'name': 'Medusa_Corpetto', 'primitives': [nuovo]})
    mani = next(i for i, x in enumerate(j['nodes']) if x['name'] == 'Medusa_Mani')
    j['nodes'].append({'name': 'Medusa_Corpetto', 'mesh': len(j['meshes']) - 1, 'skin': j['nodes'][mani]['skin']})
    for x in j['nodes'] + j['scenes']:
        for k in ('children', 'nodes'):
            if mani in x.get(k, []):
                x[k].append(len(j['nodes']) - 1)
    print('corpetto: %d vertici, %d triangoli; pelle tolta sotto: %d' % (n, len(c['T']), coperta.sum()))
    return c['orlo']


def pianta_radici(j, b, extra):
    """Le radici dei tentacoli e il manubrio, sotto la campana: un nodo in più accanto alle mani."""
    prim = {}
    for n in j['nodes']:
        for pr in j['meshes'][n['mesh']]['primitives'] if 'mesh' in n else []:
            prim[(n['name'], j['materials'][pr['material']]['name'])] = pr, j['meshes'][n['mesh']]
    te = prim[('Medusa_Tentacoli', 'M_tentacoli')][0]['attributes']
    ca, mesh = prim[('Medusa', 'M_campana')]
    nomi = mesh['extras']['targetNames']
    ossa = [j['nodes'][k]['name'] for k in j['skins'][0]['joints']]
    forme = ('campana_contrai', 'campana_schiaccia')
    c = radici.crea([leggi(j, b, te[k]).astype(float) for k in ('POSITION', 'TEXCOORD_0', 'JOINTS_0', 'WEIGHTS_0')], carne.ANELLI,
                    leggi(j, b, ca['attributes']['POSITION']).astype(float), leggi(j, b, ca['indices']).reshape(-1, 3).astype(int),
                    [leggi(j, b, ca['targets'][nomi.index(f)]['POSITION']).astype(float) for f in forme], ossa)
    j['materials'].append({'name': 'M_radici', 'doubleSided': True, 'pbrMetallicRoughness': {
        'baseColorFactor': [0.50, 0.08, 0.20, 1.0], 'metallicFactor': 0.0, 'roughnessFactor': 0.35}})
    nuovo = {'material': len(j['materials']) - 1}
    rimpiazza(j, b, nuovo, {'POSITION': (c['P'], 'VEC3', 5126), 'NORMAL': (c['N'], 'VEC3', 5126), 'TEXCOORD_0': (c['UV'], 'VEC2', 5126),
                            'JOINTS_0': (c['J'], 'VEC4', 5123), 'WEIGHTS_0': (c['W'], 'VEC4', 5126)}, c['T'],
              [{'POSITION': f} for f in c['forme']])
    j['meshes'].append({'name': 'Medusa_Radici', 'primitives': [nuovo], 'weights': [0.0, 0.0], 'extras': {'targetNames': list(forme)}})
    mani = next(i for i, x in enumerate(j['nodes']) if x['name'] == 'Medusa_Mani')
    j['nodes'].append({'name': 'Medusa_Radici', 'mesh': len(j['meshes']) - 1, 'skin': j['nodes'][mani]['skin']})
    for x in j['nodes'] + j['scenes']:
        for k in ('children', 'nodes'):
            if mani in x.get(k, []):
                x[k].append(len(j['nodes']) - 1)
    extra['Medusa_Radici'] = c['extra']
    print('radici: %d vertici, %d triangoli' % (len(c['P']), len(c['T'])))
    return c['fonde']


def togli_nodo(j, nome):
    """Il nodo resta (le animazioni ne parlano), la mesh no."""
    for n in j['nodes']:
        if n['name'] == nome:
            n.pop('mesh', None)
            n.pop('skin', None)


def compatta(j, b):
    """Butta accessori, viste e immagini che non servono più (le immagini sopra i 50 kB stanno come file)."""
    grandi = {i for i, im in enumerate(j['images']) if j['bufferViews'][im['bufferView']]['byteLength'] > 50000}
    nim = {v: k for k, v in enumerate(i for i in range(len(j['images'])) if i not in grandi)}
    ntex, tex = {}, []
    for i, t in enumerate(j['textures']):
        if t['source'] in nim:
            ntex[i] = len(tex)
            tex.append({**t, 'source': nim[t['source']]})

    def pulisci(o):
        if isinstance(o, dict):
            for k in [k for k, v in o.items() if k.endswith('Texture') and isinstance(v, dict)]:
                if o[k]['index'] in ntex:
                    o[k]['index'] = ntex[o[k]['index']]
                else:
                    del o[k]
        for v in (o.values() if isinstance(o, dict) else o if isinstance(o, list) else ()):
            pulisci(v)
    pulisci(j['materials'])
    j['images'], j['textures'] = [im for i, im in enumerate(j['images']) if i not in grandi], tex
    usate = {n['mesh'] for n in j['nodes'] if 'mesh' in n}
    mm = {v: k for k, v in enumerate(sorted(usate))}
    j['meshes'] = [j['meshes'][i] for i in sorted(usate)]
    for n in j['nodes']:
        if 'mesh' in n:
            n['mesh'] = mm[n['mesh']]
    slot = []                                        # (dizionario, chiave) che nominano un accessorio
    for m in j['meshes']:
        for pr in m['primitives']:
            slot += [(pr['attributes'], k) for k in pr['attributes']] + [(pr, 'indices')]
            slot += [(t, k) for t in pr.get('targets', []) for k in t]
    slot += [(s, 'inverseBindMatrices') for s in j['skins']]
    nomi_mesh = {i for i, n in enumerate(j['nodes']) if 'mesh' in n}
    for an in j['animations']:
        an['channels'] = [c for c in an['channels'] if c['target']['path'] != 'weights' or c['target']['node'] in nomi_mesh]
        vivi = sorted({c['sampler'] for c in an['channels']})
        an['samplers'] = [an['samplers'][i] for i in vivi]
        for c in an['channels']:
            c['sampler'] = vivi.index(c['sampler'])
        slot += [(s, k) for s in an['samplers'] for k in ('input', 'output')]
    acc = sorted({d[k] for d, k in slot})
    ma = {v: k for k, v in enumerate(acc)}
    for d, k in slot:
        d[k] = ma[d[k]]
    j['accessors'] = [j['accessors'][i] for i in acc]
    sv = [(a, 'bufferView') for a in j['accessors'] if 'bufferView' in a]
    sv += [(a['sparse'][q], 'bufferView') for a in j['accessors'] if 'sparse' in a for q in ('indices', 'values')]
    sv += [(im, 'bufferView') for im in j['images']]
    viste, mv, nuovo = [], {}, bytearray()
    for i in sorted({d[k] for d, k in sv}):
        v = dict(j['bufferViews'][i])
        while len(nuovo) % 4:
            nuovo.append(0)
        o = v.get('byteOffset', 0)
        v['byteOffset'] = len(nuovo)
        nuovo += b[o:o + v['byteLength']]
        mv[i] = len(viste)
        viste.append(v)
    for d, k in sv:
        d[k] = mv[d[k]]
    j['bufferViews'] = viste
    return nuovo


def direzioni(n):
    i = np.arange(n) + 0.5
    z = 1 - i / n                     # mezza sfera, pesata col coseno
    r, z = np.sqrt(z), np.sqrt(1 - z)
    a = np.pi * (1 + 5 ** 0.5) * i
    return np.stack([r * np.cos(a), r * np.sin(a), z], 1)


def base(n):
    a = np.array([0, 1, 0]) if abs(n[1]) < 0.9 else np.array([1, 0, 0])
    t = np.cross(a, n)
    t /= np.linalg.norm(t) + 1e-9
    return t, np.cross(n, t)


def dati_mani(j, P, N, ossa, J, W):
    """Per le mani di carne: vicinanza alle nocche (0..1), al polpastrello (0..1), e il dorso (0 palmo, 1 dorso).
    Poi (UV) dove sta lungo il dito, in metri dalla giuntura piu' vicina col segno, e di traverso: lineari, cosi' le pieghe vengono lisce."""
    nodi = {n['name']: i for i, n in enumerate(j['nodes'])}
    padre = {c: i for i, n in enumerate(j['nodes']) for c in n.get('children', [])}

    def mondo(i):
        from mathutils import Matrix, Quaternion
        n = j['nodes'][i]
        r = n.get('rotation', (0, 0, 0, 1))
        m = Matrix.LocRotScale(Vector(n.get('translation', (0, 0, 0))), Quaternion((r[3], r[0], r[1], r[2])), Vector(n.get('scale', (1, 1, 1))))
        return mondo(padre[i]) @ m if i in padre else m
    M = {n: np.array(mondo(nodi[n])) for n in nodi if n.startswith(('pollice', 'indice', 'medio', 'anulare', 'mignolo', 'mano'))}
    nocca, punta, dorso = np.zeros(len(P)), np.zeros(len(P)), np.zeros(len(P))
    lungo = np.full((len(P), 2), 1.0)
    for i in range(len(P)):
        nome = ossa[J[i][W[i].argmax()]]
        if nome not in M:
            continue
        m = M[nome]
        z = m[:3, 2] / np.linalg.norm(m[:3, 2])
        y = m[:3, 1] / np.linalg.norm(m[:3, 1])
        dorso[i] = np.clip(N[i] @ z * 0.5 + 0.5, 0, 1)
        if nome.startswith('mano'):
            continue
        nome0, suf = nome[:-3], nome[-2:]
        f = int(nome[-3])
        q = [abs((P[i] - M[f'{nome0}{k}{suf}'][:3, 3]) @ y) for k in (f, min(f + 1, 3)) if k > 0]
        nocca[i] = np.exp(-(min(q) / 0.011) ** 2) if f > 1 or q[0] > 0.02 else 0.0
        segno = [(P[i] - M[f'{nome0}{k}{suf}'][:3, 3]) @ y for k in (f, min(f + 1, 3))]
        x = m[:3, 0] / np.linalg.norm(m[:3, 0])
        lungo[i] = min(segno, key=abs), (P[i] - m[:3, 3]) @ x
        if f == 3:
            punta[i] = np.clip(((P[i] - m[:3, 3]) @ y) / 0.055, 0, 1)
    return nocca, punta, dorso, lungo


def main(src, dst):
    j, b = apri(src)
    raddrizza_ciocche(j, b)
    extra = {}
    togli_nodo(j, 'Medusa_Interno')
    alleggerisci(j, b, extra)
    orlo_corpetto = vesti(j, b)
    fonde_radici = pianta_radici(j, b, extra)
    pezzi = []
    for n in j['nodes']:
        if 'mesh' not in n:
            continue
        for pr in j['meshes'][n['mesh']]['primitives']:
            a = pr['attributes']
            P = leggi(j, b, a['POSITION']).astype(np.float64)
            pezzi.append((n['name'], j['materials'][pr['material']]['name'], pr, P,
                          leggi(j, b, a['NORMAL']).astype(np.float64), leggi(j, b, pr['indices']).reshape(-1, 3).astype(int)))

    def albero(quali):
        V, T, k = [], [], 0
        for _, m, _, P, _, t in pezzi:
            if m in quali:
                V += [Vector(v) for v in P]
                T += (t + k).tolist()
                k += len(P)
        return BVHTree.FromPolygons(V, T, all_triangles=True)
    # l'occlusione la fanno le parti piene (la campana è trasparente, la bocca chiusa sta dentro il viso)
    pieno = albero(('M_pelle', 'M_mani', 'M_capelli', 'M_ciocche', 'M_tentacoli', 'M_occhio_bulbo'))
    suoi = {m: albero((m,)) for m in ('M_pelle', 'M_mani', 'M_ciocche')}
    D = direzioni(24)
    for nome, mat, pr, P, N, T in pezzi:
        a = pr['attributes']
        sottile = np.zeros(len(P))
        lungo = np.zeros(len(P))
        occ = np.ones(len(P))
        if mat in CHI:
            uv = leggi(j, b, a['TEXCOORD_0']) if 'TEXCOORD_0' in a else None
            for i, (p, n) in enumerate(zip(P, N)):
                n = n / (np.linalg.norm(n) + 1e-9)
                if mat in ('M_pelle', 'M_mani'):
                    h = suoi[mat].ray_cast(Vector(p - n * 0.003), Vector(-n), 0.6)
                    sottile[i] = np.exp(-(h[3] if h[0] else 0.6) / 0.06)
                if mat in ('M_pelle', 'M_capelli', 'M_ciocche', 'M_orbita', 'M_mani', 'M_tentacoli', 'M_corpetto', 'M_radici'):
                    t1, t2 = base(n)
                    o = Vector(p + n * 0.004)
                    libero = 0.0
                    for d in D:
                        h = pieno.ray_cast(o, Vector(t1 * d[0] + t2 * d[1] + n * d[2]), 0.35)
                        libero += 1.0 if h[0] is None else min(h[3] / 0.35, 1.0) ** 0.7
                    occ[i] = libero / len(D)
            if mat in ('M_orbita', 'M_palpebre'):
                sottile[:] = 0.55
            if mat == 'M_pelle':
                # il busto davanti e di lato, dal collo in giù: liscio, senza crepe né vene (è una bambola)
                lungo = np.clip((3.36 - P[:, 1]) / 0.06, 0, 1)
            elif mat in ('M_tentacoli', 'M_ciocche'):
                lungo = 1 - uv[:, 1]
            elif mat == 'M_corpetto':
                lungo = orlo_corpetto                          # 0 all'orlo strappato
            elif mat == 'M_radici':
                lungo = fonde_radici                            # 1 dove è già campana, 0 dove è carne
            elif mat == 'M_denti':
                lungo = alti(P + leggi(j, b, pr['targets'][0]['POSITION']), P, T)
        q = lambda x, passo: np.round(np.asarray(x) / passo) * passo
        a['TEXCOORD_2'] = aggiungi(j, b, q(P[:, :2], 1 / 2048), 'VEC2')
        a['TEXCOORD_3'] = aggiungi(j, b, np.stack([q(P[:, 2], 1 / 2048), q(sottile, 1 / 128)], 1), 'VEC2')
        a['TEXCOORD_4'] = aggiungi(j, b, q(np.stack([lungo, occ], 1), 1 / 128), 'VEC2')
        if mat == 'M_mani':
            ossa = [j['nodes'][k]['name'] for k in j['skins'][0]['joints']]
            no, pu, do, lu = dati_mani(j, P, N, ossa, leggi(j, b, a['JOINTS_0']), leggi(j, b, a['WEIGHTS_0']))
            a['TEXCOORD_4'] = aggiungi(j, b, q(np.stack([no, occ], 1), 1 / 128), 'VEC2')
            a['TEXCOORD_5'] = aggiungi(j, b, q(np.stack([pu, do], 1), 1 / 128), 'VEC2')
            a['TEXCOORD_0'] = aggiungi(j, b, q(lu, 1 / 8192), 'VEC2')
            print('mani: nocche %.2f punte %.2f dorso %.2f' % (no.mean(), pu.mean(), do.mean()))
        if nome in extra:
            x = extra[nome]
            a['TEXCOORD_3'] = aggiungi(j, b, np.stack([q(P[:, 2], 1 / 2048), q(x[:, 2], 1 / 2048)], 1), 'VEC2')
            a['TEXCOORD_5'] = aggiungi(j, b, np.stack([q(x[:, 0], 1 / 256), q(x[:, 1], 1 / 256)], 1), 'VEC2')
        print(f'{nome:18s}{mat:20s}{len(P):7d} vertici {len(T):7d} triangoli  sottile {sottile.mean():.2f}  lungo {lungo.min():.2f}-{lungo.max():.2f}  occlusione {occ.min():.2f}-{occ.mean():.2f}', flush=True)
    b = compatta(j, b)
    scrivi(dst, j, b)
    print('TRIANGOLI', sum(len(p[5]) for p in pezzi), 'MB', round(len(b) / 1e6, 2))


def alti(aperti, P, T):
    """Ogni dente (componente connessa) dalla base (0) alla punta (1)."""
    _, inv = np.unique(np.round(P * 1e5).astype(np.int64), axis=0, return_inverse=True)
    inv = inv.ravel()
    par = np.arange(inv.max() + 1)

    def f(x):
        while par[x] != x:
            par[x] = par[par[x]]
            x = par[x]
        return x
    for t in inv[T]:
        r = f(t[0])
        for k in t[1:]:
            par[f(k)] = r
    comp = np.array([f(x) for x in inv])
    out = np.zeros(len(P))
    for c in np.unique(comp):
        k = np.where(comp == c)[0]
        Q = aperti[k].astype(np.float64)
        Q = Q - Q.mean(0)
        v = np.linalg.svd(Q, full_matrices=False)[2][0]
        h = Q @ v
        r = np.linalg.norm(Q - np.outer(h, v), axis=1)
        hi = h > np.median(h)
        if hi.any() and (~hi).any() and r[hi].mean() > r[~hi].mean():
            h = -h
        out[k] = (h - h.min()) / (np.ptp(h) + 1e-9)
    return out


if __name__ == '__main__':
    main(sys.argv[1], sys.argv[2])
