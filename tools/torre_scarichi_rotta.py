#!/usr/bin/env python3
"""La strada degli scarichi della torre: per ogni vasca di raccolta un tubo che parte da sotto il fondo, scende attaccato a muri e
tralicci e arriva al bordo del pozzo, nel vuoto vero (griglia di godot/tests/torre/griglia_vuoto.gd), lontano da salti, scivoli e
passaggi. Solo tratti dritti e gomiti. Uso: tools/torre_scarichi_rotta.py /tmp/vuoto.bin  ->  assets/ambiente/torre/torre_scarichi.json"""
import heapq, json, sys
import numpy as np
from scipy import ndimage
L, NX, NY, NZ = .35, 57, 48, 63
DA = np.array([20.2, -20.0, -26.0])
pieno = np.frombuffer(open(sys.argv[1], 'rb').read(), np.uint8).reshape(NY, NZ, NX).astype(bool)
G = 'godot/assets/ambiente/torre/'
d = json.load(open(G + 'torre_gioco.json'))
b = lambda v: np.array([v[0], v[2], -v[1]])
Y, Z, X = np.meshgrid(*(np.arange(n) for n in (NY, NZ, NX)), indexing='ij')
P = np.stack([DA[0] + (X + .5) * L, DA[1] + (Y + .5) * L, DA[2] + (Z + .5) * L], -1)
no = pieno.copy()
def vicino_segmento(a, c, r):
    ac = c - a; t = np.clip(((P - a) @ ac) / max(ac @ ac, 1e-6), 0, 1); return np.linalg.norm(P - a - t[..., None] * ac, axis=-1) < r
for t in d['tratti']:
    for l in t['linee']:
        for a, c in zip(l[::3], l[3::3] + [l[-1]]): no |= vicino_segmento(b(a) + [0, .9, 0], b(c) + [0, .9, 0], 1.25)
for s in d['salti']:
    a, c = b(s['da']), b(s['a']); m = (a + c) / 2 + [0, 1.2, 0]
    for u, v in ((a + [0, .9, 0], m), (m, c + [0, .9, 0])): no |= vicino_segmento(u, v, 1.3)
def scatola(x0, x1, y0, y1, z0, z1): return (P[..., 0] > x0) & (P[..., 0] < x1) & (P[..., 1] > y0) & (P[..., 1] < y1) & (P[..., 2] > z0) & (P[..., 2] < z1)
for p in d['pedane']: no |= scatola(p[0] - .3, p[2] + .3, p[4] - .1, p[4] + 2.3, -p[3] - .3, -p[1] + .3)
for r in d['raccolta']:
    q = r['rett']; no |= scatola(q[0] - .35, q[2] + .35, r['fondo'] - .3, r['livello'] + 2.2, -q[3] - .35, -q[1] + .35)      # dentro e sopra la vasca
no |= scatola(33.8, 40, -20, -17.6, -20.2, -9.6)          # il fondo dove si cammina: dall'ultimo salto alla bocca
no |= scatola(20.2, 23.4, -20, 14, -17, -13) & (P[..., 1] > -2.5)
dist = ndimage.distance_transform_edt(~pieno) * L          # quanto e' lontana la struttura
pz = b(d['pozzo']); raggio = np.hypot(P[..., 0] - pz[0], P[..., 2] - pz[2])
arrivo = (P[..., 1] < -18.9) & (raggio > 1.95) & (raggio < 2.75) & ~no
DIR = [(0, 0, 1), (0, 0, -1), (0, 1, 0), (0, -1, 0), (1, 0, 0), (-1, 0, 0)]
fatti = []; presi = np.zeros_like(no)
def strada(r):
    q = r['rett']; cx, cz = (q[0] + q[2]) / 2, -(q[1] + q[3]) / 2
    sotto = scatola(q[0] + .5, q[2] - .5, r['fondo'] - 1.35, r['fondo'] - .45, -q[3] + .5, -q[1] - .5) & ~no & ~presi
    H = []; costo = {}; da = {}
    for i in np.argwhere(sotto):
        i = tuple(i); c = 2.0 * np.hypot(P[i][0] - cx, P[i][2] - cz) + 1.2 * abs(P[i][1] - (r['fondo'] - .6)); k = (i, 3); costo[k] = c; heapq.heappush(H, (c, k))
    while H:
        c, k = heapq.heappop(H)
        if c > costo[k] + 1e-9: continue
        i, di = k
        if arrivo[i]:
            out = [k]
            while k in da: k = da[k]; out.append(k)
            return c, [np.array(P[k[0]]) for k in out[::-1]]
        for nd, (dy, dz, dx) in enumerate(DIR):
            j = (i[0] + dy, i[1] + dz, i[2] + dx)
            if min(j) < 0 or j[0] >= NY or j[1] >= NZ or j[2] >= NX or no[j] or presi[j]: continue
            if nd // 2 == di // 2 and nd != di: continue
            n = c + L * (1 + 5.0 * max(0, dist[j] - .75)) + (2.6 if nd != di else 0) + (9 * L if dy > 0 else 0)
            kk = (j, nd)
            if n < costo.get(kk, 1e18): costo[kk] = n; da[kk] = k; heapq.heappush(H, (n, kk))
    return None
for n, r in enumerate(d['raccolta']):
    s = strada(r)
    if s is None: print(n, 'nessuna strada'); fatti.append(None); continue
    c, l = s; p = [l[0]]
    for a, m, z in zip(l, l[1:], l[2:]):
        if np.linalg.norm((m - a) - (z - m)) > 1e-6: p.append(m)
    p.append(l[-1]); lung = sum(np.linalg.norm(z - a) for a, z in zip(p, p[1:]))
    p = [np.array([p[0][0], r['fondo'] - .16, p[0][2]])] + p + [np.array([pz[0] + (p[-1][0] - pz[0]) * .72, p[-1][1], pz[2] + (p[-1][2] - pz[2]) * .72])]
    for q in l: presi |= np.linalg.norm(P - q, axis=-1) < .85
    lontano = [round(float(dist[tuple(((q - DA) / L).astype(int)[[1, 2, 0]])]), 2) for q in l]
    print(n, 'metri %.1f, gomiti %d, lontano dalla struttura al piu %.2f medio %.2f' % (lung, len(p) - 4, max(lontano), np.mean(lontano)), [x.round(1).tolist() for x in p])
    fatti.append([x.round(3).tolist() for x in p])
json.dump({'nota': 'strade degli scarichi delle cinque vasche di raccolta, coordinate della sala (tools/torre_scarichi_rotta.py)', 'raggio': .27, 'strade': fatti}, open(G + 'torre_scarichi.json', 'w'), indent=1)
