"""Il corpetto di lei (0.8.0): il petto è coperto sempre, in ogni posa, perché è un pezzo del corpo. Una fascia di stoffa
strappata tutt'intorno al busto (i brandelli della giacca), coi nastri rossi incrociati disegnati dallo shader
(medusa_corpetto.gdshader: UV = angolo dal davanti, altezza). La forma è l'involucro convesso del busto, fetta per fetta, quindi
liscia: non segue il seno. I pesi sono quelli della pelle sotto, così si muove con lei e non si apre a braccia alzate.
La chiama medusa_dati_cotti.py."""
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

GIRI, RIGHE = 60, 17
CENTRO_Z = 0.05
SPESSORE = 0.011
BRACCIA = ('braccio', 'avambraccio', 'mano')


def orlo_alto(t):
    """L'altezza del bordo di sopra: alto davanti, sotto le ascelle di lato, a mezza schiena dietro. Strappato."""
    d = np.abs(t)
    y = np.interp(d, [0, 0.95, 1.25, 1.95, 2.5, np.pi], [3.390, 3.375, 3.225, 3.215, 3.30, 3.31])
    return y + 0.007 * np.sin(t * 11 + 0.7) + 0.006 * np.sin(t * 23 + 2.1) + 0.004 * np.sin(t * 5)


def orlo_basso(t):
    return 2.875 + 0.022 * np.sin(t * 5 + 1.0) + 0.014 * np.sin(t * 13 + 0.3) + 0.005 * np.sin(t * 29)


def involucro(r, ang):
    """Il raggio dell'involucro convesso di una fetta in coordinate polari."""
    x, z = r * np.sin(ang), r * np.cos(ang)
    dirs = np.linspace(-np.pi, np.pi, 181)
    sup = np.max(np.outer(np.sin(dirs), x) + np.outer(np.cos(dirs), z), 1)     # la funzione di sostegno
    c = np.cos(ang[:, None] - dirs[None, :])
    return np.min(np.where(c > 0.05, sup[None, :] / np.maximum(c, 0.05), 1e9), 1)


def liscia(a, volte):
    """Media coi vicini: chiusa in tondo sugli angoli, ferma agli orli."""
    for _ in range(volte):
        g = (np.roll(a, 1, 1) + np.roll(a, -1, 1)) / 2
        v = np.concatenate([a[:1], (a[:-2] + a[2:]) / 2, a[-1:]])
        a = 0.4 * a + 0.3 * g + 0.3 * v
    return a


def crea(P, T, J, W, ossa):
    """Dalla pelle (posizioni, triangoli, ossa, pesi) al corpetto: dizionario di array, e i triangoli di pelle che copre."""
    n = len(ossa)
    pesi = np.zeros((len(P), n))
    np.add.at(pesi, (np.arange(len(P))[:, None], J), W)
    braccio = pesi[:, [i for i, o in enumerate(ossa) if o.startswith(BRACCIA)]].sum(1)
    tronco = T[(braccio[T].max(1) < 0.35)]
    tree = BVHTree.FromPolygons([Vector(p) for p in P], tronco.tolist(), all_triangles=True)
    ang = -np.pi + 2 * np.pi * np.arange(GIRI) / GIRI
    alto, basso = orlo_alto(ang), orlo_basso(ang)
    v = np.linspace(0, 1, RIGHE)
    Y = alto[None, :] * (1 - v[:, None]) + basso[None, :] * v[:, None]
    # raggi del busto su una griglia regolare di altezze, poi l'involucro
    ys = np.arange(2.82, 3.44, 0.01)
    R = np.zeros((len(ys), GIRI))
    for i, y in enumerate(ys):
        for k, t in enumerate(ang):
            d = Vector((np.sin(t), 0, np.cos(t)))
            h = tree.ray_cast(Vector((0, y, CENTRO_Z)) + d * 0.6, -d, 0.6)
            R[i, k] = 0.6 - h[3] if h[0] else np.nan
        buoni = ~np.isnan(R[i])
        R[i] = np.interp(ang, ang[buoni], R[i][buoni], period=2 * np.pi)
        R[i] = involucro(R[i], ang)
    R = np.maximum(liscia(R, 6), R) + SPESSORE
    r = np.zeros_like(Y)
    for k in range(GIRI):
        r[:, k] = np.interp(Y[:, k], ys, R[:, k])
    pw = np.zeros((RIGHE, GIRI, n))
    pelle_r = np.zeros_like(r)
    for i in range(RIGHE):
        for k, t in enumerate(ang):
            d = Vector((np.sin(t), 0, np.cos(t)))
            o = Vector((0, Y[i, k], CENTRO_Z))
            h = tree.ray_cast(o + d * 0.6, -d, 0.6)
            if h[0] is None:
                h = tree.find_nearest(o + d * r[i, k])
            tri = tronco[h[2]]
            a, b, c = P[tri]
            q = np.array(h[0])
            m = np.linalg.lstsq(np.stack([a, b, c], 1), q, rcond=None)[0].clip(0)
            pw[i, k] = (pesi[tri] * (m / m.sum())[:, None]).sum(0)
            pelle_r[i, k] = np.hypot(q[0], q[2] - CENTRO_Z)
    pw[..., [i for i, o in enumerate(ossa) if o.startswith(BRACCIA)]] *= 0.6      # (all'ascella il braccio tira meno la stoffa)
    pw = liscia(pw / pw.sum(-1, keepdims=True), 3)
    # i due orli rientrano fino alla pelle: la stoffa ha uno spessore e sotto non si guarda
    r = np.concatenate([np.minimum(pelle_r[:1], r[:1]) - 0.002, r, np.minimum(pelle_r[-1:], r[-1:]) - 0.002])
    Y = np.concatenate([Y[:1] - 0.004, Y, Y[-1:] + 0.004])
    pw = np.concatenate([pw[:1], pw, pw[-1:]])
    orlo = np.concatenate([[0.0], np.minimum(v, 1 - v) * 0.5, [0.0]])
    righe = len(r)
    # una colonna in più per la cucitura delle UV (dietro)
    giro = np.append(np.arange(GIRI), 0)
    A = np.append(ang, np.pi)
    Q = np.stack([r[:, giro] * np.sin(A), Y[:, giro], CENTRO_Z + r[:, giro] * np.cos(A)], -1)
    du = np.stack([np.roll(Q[:, :-1], -1, 1) - np.roll(Q[:, :-1], 1, 1)], 0)[0]
    dv = np.gradient(Q[:, :-1], axis=0)
    N = np.cross(dv, du)
    N /= np.linalg.norm(N, axis=-1, keepdims=True) + 1e-9
    fuori = np.stack([np.sin(ang), 0 * ang, np.cos(ang)], -1)
    if (N[righe // 2] * fuori).sum(-1).mean() < 0:
        N = -N
    N[0], N[-1] = N[1], N[-2]
    N = N[:, giro]
    m = GIRI + 1
    tri = []
    for i in range(righe - 1):
        for k in range(GIRI):
            a, b, c, d = i * m + k, i * m + k + 1, (i + 1) * m + k, (i + 1) * m + k + 1
            tri += [(a, c, b), (b, c, d)]
    tri = np.array(tri)
    Q, N = Q.reshape(-1, 3), N.reshape(-1, 3)
    c = np.cross(Q[tri[:, 1]] - Q[tri[:, 0]], Q[tri[:, 2]] - Q[tri[:, 0]])
    if (c * N[tri[:, 0]]).sum(1).mean() < 0:
        tri = tri[:, ::-1]
    pw = pw[:, giro].reshape(-1, n)
    J4 = np.argsort(-pw, 1)[:, :4]
    W4 = np.take_along_axis(pw, J4, 1)
    W4 /= W4.sum(1, keepdims=True)
    J4[W4 == 0] = 0
    # la pelle che sta ben dentro il corpetto non serve più: sotto non c'è niente da scoprire
    t = np.arctan2(P[:, 0], P[:, 2] - CENTRO_Z)
    dentro = (braccio < 0.02) & (P[:, 1] < orlo_alto(t) - 0.045) & (P[:, 1] > orlo_basso(t) + 0.045)
    return {'P': Q, 'N': N, 'UV': np.stack([np.tile(A, righe), Y[:, giro].ravel()], 1), 'orlo': np.repeat(orlo, m),
            'J': J4, 'W': W4, 'T': tri}, dentro[T].all(1)
