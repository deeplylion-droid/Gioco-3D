#!/usr/bin/env python3
"""La memoria della nave: dai triangoli di una zona e dalle sue sorgenti vere, un volume RGBA8 a 10 cm.

r acqua, g ferro, b mani dei bambini, a tempo d'arrivo di lei (0 dove nasce, 1 lontano). Ogni goccia parte da una sorgente e
scende sulle superfici: niente macchie senza causa. Si lancia con tools/superfici/cuoci_memoria.sh <zona>.
"""
import heapq, json, os, sys
import numpy as np
from PIL import Image
from scipy.spatial import cKDTree
from scipy.ndimage import gaussian_filter
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import dijkstra

zona, binario = sys.argv[1], sys.argv[2]
QUI = os.path.dirname(os.path.abspath(__file__))
RAD = os.path.join(QUI, '..', '..')
J = json.load(open(f'{RAD}/assets_src/superfici/memoria/{zona}.json'))
S = json.load(open(binario + '.json'))
R = np.random.default_rng(1997)
b = open(binario, 'rb').read()
nt, na = np.frombuffer(b[:8], '<u4')
T = np.frombuffer(b[8:8 + nt * 36], '<f4').reshape(-1, 3, 3).astype(float)
P = np.frombuffer(b[8 + nt * 36:8 + (nt + na) * 36], '<f4').reshape(-1, 3, 3).astype(float)


def campiona(T, passo):
    """Punti sulle facce (uno ogni passo^2) con la normale. In Godot la faccia davanti gira in senso orario."""
    n = np.cross(T[:, 2] - T[:, 0], T[:, 1] - T[:, 0])
    a = np.linalg.norm(n, axis=1) / 2
    k = a > 1e-7
    T, n, a = T[k], n[k] / (2 * a[k, None]), a[k]
    q = a / passo ** 2
    c = np.floor(q).astype(int) + (R.random(len(a)) < q % 1)
    i = np.repeat(np.arange(len(a)), c)
    u, v = R.random(len(i)), R.random(len(i))
    s = u + v > 1
    u[s], v[s] = 1 - u[s], 1 - v[s]
    p = T[i, 0] + (T[i, 1] - T[i, 0]) * u[:, None] + (T[i, 2] - T[i, 0]) * v[:, None]
    return p, n[i], i


# pozze dipinte da una squadra: un'immagine vista dall'alto (chiaro = acqua), il suo rettangolo nel mondo e come si torna alla zona
PM = np.zeros((0, 3))
if 'maschera_pozze' in J:
    mp = J['maschera_pozze']
    im = np.asarray(Image.open(f"{RAD}/{mp['file']}").convert('L'), float) / 255
    ri, co = np.nonzero(im > .5)
    x, z, l, h = mp['rettangolo']
    wx, wz = x + (co + .5) / im.shape[1] * l, z + (ri + .5) / im.shape[0] * h
    (a0, a1, a2), (b0, b1, b2) = mp['alla_zona']
    PM = np.c_[a0 * wx + a1 * wz + a2, np.full(len(wx), mp.get('quota', 0.0)), b0 * wx + b1 * wz + b2]
    PESO_PM = (l / im.shape[1]) * (h / im.shape[0]) / .025 ** 2

V = np.broadcast_to(np.array(J['passo'], float), 3).copy()      # un numero, o [x, y, z]
pt, nm, _ = campiona(T, 0.03)
MIN = np.floor((T.min((0, 1)) - 0.25) / V) * V
DIM = np.ceil((T.max((0, 1)) + 0.25 - MIN) / V).astype(int)
vol = np.zeros((DIM[0], DIM[1], DIM[2], 4))
muro = np.abs(nm[:, 1]) < 0.35
terra = nm[:, 1] > 0.8
Km, Kt = cKDTree(pt[muro]), cKDTree(pt[terra])
pm, nmm, pterra = pt[muro], nm[muro], pt[terra]


def versa(p, w, c):
    """Aggiunge w (trilineare) nel canale c."""
    g = (p - MIN) / V - 0.5
    i0 = np.floor(g).astype(int)
    f = g - i0
    for k in range(8):
        o = np.array([k & 1, k >> 1 & 1, k >> 2 & 1])
        i = i0 + o
        q = np.prod(np.where(o, f, 1 - f), axis=1) * w
        ok = ((i >= 0) & (i < DIM)).all(1)
        np.add.at(vol[..., c], tuple(i[ok].T), q[ok])


# ---------------------------------------------------------------- l'acqua scende
tipi, usate = J['sorgenti'], []
for s in S + [dict(nome=x['nome'], p=x['p'], tipo=None, **{'d': x}) for x in J.get('altre_sorgenti', [])]:
    d = tipi[s['tipo']] if s.get('tipo') else s['d']
    if R.random() < d.get('asciutte', 0):
        continue
    p0 = np.array(s['p'])
    usate.append((s['nome'], p0, d))
    n = int(420 * d['forza'])
    p = p0 + np.c_[R.normal(0, d['largo'], n), R.uniform(-.05, .05, n), R.normal(0, d['largo'], n)]
    vita = R.exponential(1.3 * d['forza'] + .45, n)
    dm, im = Km.query(p, distance_upper_bound=0.42)
    su = np.isfinite(dm)
    su[su] = pm[im[su], 1] <= p0[1] + .05                  # l'acqua non sale. Chi trova un muro ci cola, gli altri gocciolano per terra
    q, nn = p[su].copy(), nmm[im[su]]
    q = pm[im[su]].copy()
    vita, vx = vita[su], np.zeros(su.sum())
    sceso = np.zeros(len(q))
    while len(q):
        t = np.c_[nn[:, 2], np.zeros(len(q)), -nn[:, 0]]
        t /= np.linalg.norm(t, axis=1)[:, None] + 1e-9
        vx = .86 * vx + R.normal(0, .0050, len(q))
        q = q + t * vx[:, None] - np.array([0, .04, 0])
        sceso += .04
        dm, im = Km.query(q, distance_upper_bound=0.09)
        ok = np.isfinite(dm) & (sceso < vita)
        finite = np.isfinite(dm) & ~ok | ~np.isfinite(dm)
        q, vx, vita, sceso, im = q[ok], vx[ok], vita[ok], sceso[ok], im[ok]
        if not len(q):
            break
        g = ((nmm[im] * nn[ok]).sum(1) > .3)
        nn = np.where(g[:, None], nmm[im], nn[ok])
        q = np.where(g[:, None], pm[im] * .5 + q * .5, q)
        versa(q + nn * .03, np.full(len(q), .055), 0)
        versa(q + nn * .03, .070 * d['ferro'] * np.exp(-sceso / .55), 1)
    # sotto la sorgente, per terra: la pozza che ha fatto
    dt, it = Kt.query([p0[0], p0[1] - 2.2, p0[2]], k=1)
    giu = pterra[(np.hypot(pterra[:, 0] - p0[0], pterra[:, 2] - p0[2]) < .9) & (pterra[:, 1] < p0[1]) & (pterra[:, 1] > p0[1] - 4)]
    if len(giu) and d['forza'] >= .3:
        r = np.hypot((giu[:, 0] - p0[0]) / .55, (giu[:, 2] - p0[2]) / .38)
        versa(giu + [0, .03, 0], np.exp(-r ** 2) * d['forza'] * .20, 0)
acqua = 1 - np.exp(-gaussian_filter(vol[..., 0], .55) * 1.25)
ferro = 1 - np.exp(-gaussian_filter(vol[..., 1], .55) * 1.35)

# ---------------------------------------------------------------- le pozze disegnate dagli ambienti
vol[..., 0] = 0
if len(P) or len(PM):
    pp = campiona(P, .025)[0] if len(P) else np.zeros((0, 3))
    if len(PM):
        n = max(1, int(np.ceil(PESO_PM)))
        jit = R.uniform(-.5, .5, (len(PM) * n, 3)) * [.03 * n ** .5, 0, .03 * n ** .5]
        pp = np.r_[pp, np.repeat(PM, n, 0) + jit]
        dentro = ((pp > MIN - .1) & (pp < MIN + DIM * V + .1)).all(1)
        pp = pp[dentro]
    versa(pp + [0, .03, 0], np.full(len(pp), .12 * .01 / (V[0] * V[2])), 0)
    versa(pp + [0, -.04, 0], np.full(len(pp), .12 * .01 / (V[0] * V[2])), 0)
    # l'acqua piena, e un orlo umido largo un palmo che sfuma
    piena = np.clip(gaussian_filter(vol[..., 0], .5) * 1.1, 0, 1)
    orlo = np.clip(gaussian_filter(np.minimum(vol[..., 0], 1), [.22 / V[0], .5, .22 / V[2]]) * 1.5, 0, 1)
    pozze = np.maximum(piena, .30 * orlo)
    acqua = np.maximum(acqua, pozze)
    # il muro accanto a una pozza beve: l'umido risale un palmo
    Kp = cKDTree(pp)
    basso = pm[:, 1] < 0.6
    d, i = Kp.query(pm[basso] * [1, 1, 1], distance_upper_bound=.6)
    ok = np.isfinite(d)
    w, q = pm[basso][ok], pp[i[ok]]
    oriz = np.hypot(w[:, 0] - q[:, 0], w[:, 2] - q[:, 2])
    k = np.clip(1 - oriz / .25, 0, 1) * np.clip(1 - (w[:, 1] - q[:, 1]) / .28, 0, 1)
    u = np.zeros_like(vol[..., 0]); m = np.zeros_like(u)
    vol[..., 0] = 0
    versa(w + nmm[basso][ok] * .03, k * .05, 0)
    acqua = np.maximum(acqua, .5 * np.clip(gaussian_filter(vol[..., 0], .5) * 2, 0, 1))
    ferro = np.maximum(ferro, .45 * np.clip(gaussian_filter(vol[..., 0], .5) * 2, 0, 1))

# ---------------------------------------------------------------- le mani dei bambini
vol[..., 2] = 0
QM = J.get('mani_quota', .85)
vicini, nv = pm, nmm
forza = np.zeros(len(vicini))
stip = np.array(J.get('stipiti', [])).reshape(-1, 2)
# ogni linea: punti [x, z] a mani_quota dal pavimento 0, oppure [x, z, y] con la quota della mano scritta punto per punto
for linea in J.get('mani', []) + J.get('mani_alte', []):
    L = np.array([(q + [QM])[:3] for q in linea], float)
    alta = 2.0 if linea in J.get('mani_alte', []) else 1.0        # quella alta e' larga il doppio
    for a3, c3 in zip(L[:-1], L[1:]):
        a, c = a3[:2], c3[:2]
        ab = c - a
        t = np.clip(((vicini[:, [0, 2]] - a) @ ab) / (ab @ ab + 1e-9), 0, 1)
        d = np.linalg.norm(vicini[:, [0, 2]] - (a + t[:, None] * ab), axis=1)
        largo = np.full(len(vicini), .085 * alta)
        if len(stip):
            ds = np.min([np.hypot(*(vicini[:, [0, 2]] - s).T) for s in stip], axis=0)
            largo += .09 * np.exp(-(ds / .35) ** 2)        # sugli stipiti la mano si ferma e si allarga
        quota = a3[2] + (c3[2] - a3[2]) * t + .03 * np.sin(vicini[:, 0] * .9 + vicini[:, 2] * 1.1)
        forza = np.maximum(forza, np.exp(-((vicini[:, 1] - quota) / largo) ** 2) * (d < .22))
versa(vicini + nv * .03, forza, 2)
m1 = vol[..., 2].copy(); vol[..., 2] = 0
versa(vicini + nv * .03, np.ones(len(vicini)), 2)
mani = np.where(vol[..., 2] > .5, m1 / np.maximum(vol[..., 2], 1e-6), 0)

# ---------------------------------------------------------------- lei: la via piu' corta camminando sulle superfici
cel = np.unique(np.floor((pt - MIN) / V).astype(int), axis=0)
ident = -np.ones(DIM, int)
ident[tuple(cel.T)] = np.arange(len(cel))
costo = np.exp(gaussian_filter(R.standard_normal(DIM), 1.6) * 6.0)
I, K, W = [], [], []
for a in range(-1, 2):
    for bb in range(-1, 2):
        for c in range(-1, 2):
            if (a, bb, c) <= (0, 0, 0):
                continue
            j = cel + [a, bb, c]
            ok = ((j >= 0) & (j < DIM)).all(1)
            q = np.where(ok, ident[tuple(np.clip(j, 0, DIM - 1).T)], -1)
            k = q >= 0
            I.append(np.where(k)[0]); K.append(q[k])
            W.append(np.linalg.norm(np.array([a, bb, c]) * V) * costo[tuple(cel[k].T)])
G = coo_matrix((np.concatenate(W), (np.concatenate(I), np.concatenate(K))), shape=(len(cel),) * 2).tocsr()
Kc = cKDTree(MIN + (cel + .5) * V)
da = np.unique(Kc.query(np.array(J['lei_da'], float))[1])
dist = dijkstra(G, directed=False, indices=da, min_only=True)
fin = np.isfinite(dist)
arr = np.ones(DIM)
val = np.where(fin, dist / np.percentile(dist[fin], 98), 1)
arr[tuple(cel.T)] = np.clip(val, .02, 1)
# dove non c'e' superficie: il valore della cella piena piu' vicina, se no il filtro sporca i bordi
vuote = np.argwhere(ident < 0)
dd, ii = Kc.query(MIN + (vuote + .5) * V, distance_upper_bound=.35)
ok = np.isfinite(dd)
arr[tuple(vuote[ok].T)] = np.clip(val[ii[ok]], .02, 1)

out = np.stack([acqua, ferro, mani, arr], -1)
# un volume per stanza (o uno solo): <zona>_<nome>.tres; i bordi sono asciutti, se no il filtro li stira fuori
mb = 0
for nome, (lo, hi) in J.get('volumi', {'': [MIN, MIN + DIM * V]}).items():
    i0 = np.clip(np.round((np.array(lo) - MIN) / V).astype(int), 0, DIM)
    i1 = np.clip(np.round((np.array(hi) - MIN) / V).astype(int), 0, DIM)
    o = np.clip(out[i0[0]:i1[0], i0[1]:i1[1], i0[2]:i1[2]], 0, 1).copy()
    for asse in range(3):
        for k in (0, -1):
            g = [slice(None)] * 3; g[asse] = k
            o[tuple(g)] = (0, 0, 0, 1)
    d, m = i1 - i0, MIN + i0 * V
    mb += np.prod(d) * 4 / 1e6
    n = f'{zona}_{nome}' if nome else zona
    # da (x,y,z) a fette: z in giu', y nella fetta, x di lato
    im = (o * 255 + .5).astype('uint8').transpose(2, 1, 0, 3).reshape(-1, d[0], 4)
    Image.fromarray(im, 'RGBA').save(f'{RAD}/godot/addons/superfici/memorie/{n}.png', optimize=True)
    open(f'{RAD}/godot/addons/superfici/memorie/{n}.tres', 'w').write(f'''[gd_resource type="Resource" script_class="MemoriaZona" format=3]

[ext_resource type="Script" path="res://addons/superfici/memoria_zona.gd" id="1"]
[ext_resource type="Image" path="res://addons/superfici/memorie/{n}.png" id="2"]

[resource]
script = ExtResource("1")
fette = ExtResource("2")
dimensioni = Vector3i({d[0]}, {d[1]}, {d[2]})
minimo = Vector3({m[0]:.3f}, {m[1]:.3f}, {m[2]:.3f})
misura = Vector3({d[0] * V[0]:.3f}, {d[1] * V[1]:.3f}, {d[2] * V[2]:.3f})
''')
    imp = f'{RAD}/godot/addons/superfici/memorie/{n}.png.import'
    if not os.path.exists(imp):
        open(imp, 'w').write('[remap]\n\nimporter="image"\ntype="Image"\n')
# le cause, per il test: ogni colonna d'acqua ha la sua sorgente
json.dump([dict(nome=n, p=[round(float(x), 2) for x in p]) for n, p, _ in usate],
          open(f'{RAD}/assets_src/superfici/memoria/{zona}_cause.json', 'w'), indent=0)
ci = np.floor((pm + nmm * .03 - MIN) / V).astype(int)
A = acqua[tuple(np.clip(ci, 0, DIM - 1).T)]
print(f'{zona}: {mb:.2f} MB, sorgenti {len(usate)}, muri bagnati (>0,3) {(A > .3).mean() * 100:.1f}%, '
      f'ferro (>0,3) {(ferro[tuple(np.clip(ci, 0, DIM - 1).T)] > .3).mean() * 100:.1f}%')
