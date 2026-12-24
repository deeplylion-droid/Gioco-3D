"""Cuoce nel GLB di lei i dati per vertice degli shader vivi (medusa_vivo.gdshaderinc), senza toccare altro.

  CUSTOM0 (TEXCOORD_2, TEXCOORD_3) = posizione di riposo x, y, z e «sottile» (0 spesso, 1 lascia passare la luce)
  CUSTOM1 (TEXCOORD_4)             = «lungo» (0 radice, 1 punta; sulla pelle: 1 sul busto, dove resta liscia) e occlusione

La posizione di riposo tiene ferme le trame 3D (crepe, vene, gocce) mentre lei si muove. I numeri sono arrotondati, così il
pacchetto li comprime. Si lancia dopo medusa_06_export e medusa_tentacoli_nuovi:
  flock -o /home/user/tools/render.lock /home/user/tools/blender-venv/bin/python tools/blender/medusa_dati_cotti.py \
      ingresso.glb uscita.glb
"""
import json
import struct
import sys

import bpy  # noqa: F401 (porta con sé mathutils)
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

CT = {5121: np.uint8, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
NC = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}
PELLE = ('M_pelle', 'M_mani', 'M_orbita', 'M_palpebre')
CHI = PELLE + ('M_capelli', 'M_ciocche', 'M_campana', 'M_tentacoli', 'M_denti', 'M_strappo', 'M_campana_interno')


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


def main(src, dst):
    j, b = apri(src)
    raddrizza_ciocche(j, b)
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
                if mat in ('M_pelle', 'M_capelli', 'M_ciocche', 'M_orbita', 'M_mani', 'M_tentacoli'):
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
            elif mat == 'M_denti':
                lungo = alti(P + leggi(j, b, pr['targets'][0]['POSITION']), P, T)
        q = lambda x, passo: np.round(np.asarray(x) / passo) * passo
        a['TEXCOORD_2'] = aggiungi(j, b, q(P[:, :2], 1 / 2048), 'VEC2')
        a['TEXCOORD_3'] = aggiungi(j, b, np.stack([q(P[:, 2], 1 / 2048), q(sottile, 1 / 128)], 1), 'VEC2')
        a['TEXCOORD_4'] = aggiungi(j, b, q(np.stack([lungo, occ], 1), 1 / 128), 'VEC2')
        print(f'{nome:18s}{mat:20s}{len(P):7d} vertici {len(T):7d} triangoli  sottile {sottile.mean():.2f}  lungo {lungo.min():.2f}-{lungo.max():.2f}  occlusione {occ.min():.2f}-{occ.mean():.2f}', flush=True)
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
