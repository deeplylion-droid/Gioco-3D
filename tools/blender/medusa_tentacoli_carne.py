"""I tentacoli di lei con uno spessore vero, e il modello più leggero. Parte dal GLB approvato (assets_src/medusa/medusa.glb): linee
centrali, ossa, pesi e arricci restano quelli; cambia la sezione. Erano nastri (larghi tre volte lo spessore, col bordo frastagliato):
ora sono carne tonda di sopra e piatta di sotto, dove stanno le ventose (le disegna medusa_tentacoli.gdshader), e pesano sul pavimento.
In CUSTOM1.zw: z quante ventose dalla radice, w quanto si gira intorno (0 in mezzo alle ventose, 1 sul dorso); in CUSTOM0.w la mezza larghezza.
Sfoltisce anche mani, campana e ciocche (chi recita: al massimo 80.000 triangoli) e toglie la fodera della campana (Medusa_Interno).
Si usa da medusa_dati_cotti.py.
"""
import numpy as np
import scipy.sparse as sp
from scipy.ndimage import gaussian_filter1d
from scipy.sparse.csgraph import connected_components


def componenti(P, T):
    _, I = np.unique(np.round(P * 2e4).astype(int), axis=0, return_inverse=True)
    I = I.ravel()
    t, k = I[T], I.max() + 1
    e = np.vstack([t[:, [0, 1]], t[:, [1, 2]]])
    return connected_components(sp.coo_matrix((np.ones(len(e)), (e[:, 0], e[:, 1])), shape=(k, k)), directed=False)[1][I]


def anelli(P, V, i):
    """Gli anelli interi di un tentacolo, dalla radice alla punta: indici dei vertici."""
    v = np.round(V[i], 5)
    q, c = np.unique(v, return_counts=True)
    pieno = np.bincount(c).argmax()
    return [i[v == x] for x, n in sorted(zip(q, c), reverse=True) if n == pieno]


def tentacolo(P, U, J, W, G, i, largo_k=0.80, spesso_k=0.64):
    r = anelli(P, U[:, 1], i)
    n = len(r)
    C = np.array([P[a][np.argsort(U[a, 0])][:-1].mean(0) for a in r])
    # la linea si ammorbidisce: niente ginocchia da ragno (attacco e punta restano dove sono)
    bordo = np.minimum(np.arange(n), np.arange(n)[::-1]) / 9.0
    m = np.clip(bordo, 0, 1)[:, None]
    grosso = np.ptp(P[r[2]], axis=0).max() > 0.09
    C0 = C.copy()
    C = C * (1 - m) + gaussian_filter1d(C, 8.0 if grosso else 3.5, axis=0, mode='nearest') * m
    tan = np.gradient(C, axis=0)
    tan /= np.linalg.norm(tan, axis=1)[:, None]
    largo, spesso, X = np.zeros(n), np.zeros(n), np.zeros((n, 3))
    for k, a in enumerate(r):
        q = P[a] - C0[k]
        s, v = np.linalg.svd(q, full_matrices=False)[1:]
        x = v[0] - tan[k] * (v[0] @ tan[k])
        x /= np.linalg.norm(x)
        if k and x @ X[k - 1] < 0:
            x = -x
        X[k] = x
        largo[k], spesso[k] = np.abs(q @ x).max(), np.abs(q @ np.cross(tan[k], x)).max()
    X = gaussian_filter1d(X, 2.0, axis=0, mode='nearest')
    X -= tan * (X * tan).sum(1)[:, None]
    X /= np.linalg.norm(X, axis=1)[:, None]
    Y = np.cross(tan, X)
    # il lato delle ventose è quello dentro l'arricciolo della punta
    curva = np.gradient(tan, axis=0)
    ult = slice(int(n * 0.7), n)
    if (curva[ult] * Y[ult]).sum() > 0:
        Y, X = -Y, -X                       # le ventose stanno verso -Y
    s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(C, axis=0), axis=1))])
    k = s / s[-1]
    liscio = gaussian_filter1d(largo, 7, mode='nearest')
    w = liscio * largo_k * (1 + 0.05 * np.sin(s * 23 + i[0]))
    # la punta finisce tonda e sottile, non tagliata
    w *= np.clip((1 - k) / 0.05, 0.25, 1) ** 0.6
    t = np.maximum(w * (spesso_k + 0.20 * k), gaussian_filter1d(spesso, 5, mode='nearest') * 0.9)
    t = np.minimum(t, w)
    giri = np.concatenate([[0], np.cumsum(np.diff(s) / np.maximum((w[1:] + w[:-1]) / 2, 0.004))])
    # meno anelli dove è dritto
    tieni, ultimo = [0], tan[0]
    for a in range(1, n - 1):
        if ultimo @ tan[a] < np.cos(np.radians(13 if grosso else 20)) or s[a] - s[tieni[-1]] > 1.3 * w[a] + 0.02:
            tieni.append(a)
            ultimo = tan[a]
    tieni.append(n - 1)
    lati = 12 if grosso else 8
    # come il disegno gira intorno: u = u0 + 0,5 · giro
    a0 = r[n // 2]
    a0 = a0[np.argsort(U[a0, 0])]
    q = P[a0] - C0[n // 2]
    al = np.unwrap(np.arctan2(q @ Y[n // 2], q @ X[n // 2]))
    verso = np.sign(al[-1] - al[0])
    u0 = U[a0[0], 0]
    passo0 = int(round(al[0] / (2 * np.pi) * lati)) % lati
    pos, nor, tg, uv, jj, ww, extra, tri = [], [], [], [], [], [], [], []
    for a in tieni:
        ang = 2 * np.pi * (passo0 + verso * np.arange(lati + 1)) / lati
        co, se = np.cos(ang), np.sin(ang)
        sotto = np.clip(-se, 0, 1)
        y = t[a] * np.where(se > 0, se, se * (0.80 - 0.10 * sotto ** 4))
        x = w[a] * np.sign(co) * np.abs(co) ** (1 - 0.18 * sotto)
        pos.append(C[a] + x[:, None] * X[a] + y[:, None] * Y[a])
        uv.append(np.stack([u0 + 0.5 * np.arange(lati + 1) / lati, np.full(lati + 1, U[r[a][0], 1])], 1))
        jj.append(np.repeat(J[r[a][0]][None], lati + 1, 0))
        ww.append(np.repeat(W[r[a][0]][None], lati + 1, 0))
        gira = np.abs((ang + np.pi / 2 + np.pi) % (2 * np.pi) - np.pi) / np.pi
        extra.append(np.stack([np.full(lati + 1, giri[a]), gira, np.full(lati + 1, w[a])], 1))
    L = lati + 1
    pos = np.array(pos)
    pos[..., 1] = np.maximum(pos[..., 1], 0.002)       # si schiacciano sul pavimento: pesano
    for a in range(len(tieni) - 1):
        for b in range(lati):
            A, B, D, E = a * L + b, a * L + b + 1, (a + 1) * L + b, (a + 1) * L + b + 1
            tri += [[A, B, D], [B, E, D]]
    P2 = pos.reshape(-1, 3)
    uv, jj, ww, extra = np.concatenate(uv), np.concatenate(jj), np.concatenate(ww), np.concatenate(extra)
    # la punta chiusa
    c = len(P2)
    P2 = np.vstack([P2, C[-1] + tan[-1] * w[-1] * 0.7])
    P2[-1, 1] = max(P2[-1, 1], 0.002)
    base = (len(tieni) - 1) * L
    tri += [[base + b, base + b + 1, c] for b in range(lati)]
    uv, jj, ww = np.vstack([uv, uv[base]]), np.vstack([jj, jj[base]]), np.vstack([ww, ww[base]])
    extra = np.vstack([extra, extra[base]])
    tri = np.array(tri)
    N2 = normali(P2, tri)
    asse = P2[tri].mean(1) - C[np.argmin(((P2[tri].mean(1)[:, None] - C[None]) ** 2).sum(-1), 1)]
    if (np.cross(P2[tri[:, 1]] - P2[tri[:, 0]], P2[tri[:, 2]] - P2[tri[:, 0]]) * asse).sum() < 0:
        tri = tri[:, ::-1]
        N2 = -N2
    T2 = tangenti(P2, N2, uv, tri)
    return P2, N2, T2, uv, jj, ww, extra, tri, L


def normali(P, T):
    _, I = np.unique(np.round(P * 1e5).astype(int), axis=0, return_inverse=True)
    I = I.ravel()
    F = np.cross(P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]])
    N = np.zeros((I.max() + 1, 3))
    for c in range(3):
        np.add.at(N, I[T[:, c]], F)
    N = N[I]
    return N / (np.linalg.norm(N, axis=1)[:, None] + 1e-12)


def tangenti(P, N, U, T):
    e1, e2 = P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]]
    d1, d2 = U[T[:, 1]] - U[T[:, 0]], U[T[:, 2]] - U[T[:, 0]]
    det = d1[:, 0] * d2[:, 1] - d2[:, 0] * d1[:, 1]
    f = np.where(np.abs(det) > 1e-12, 1 / np.where(np.abs(det) > 1e-12, det, 1), 0)[:, None]
    t = (e1 * d2[:, 1:] - e2 * d1[:, 1:]) * f
    b = (e2 * d1[:, :1] - e1 * d2[:, :1]) * f
    A, B = np.zeros_like(P), np.zeros_like(P)
    for c in range(3):
        np.add.at(A, T[:, c], t)
        np.add.at(B, T[:, c], b)
    A -= N * (A * N).sum(1)[:, None]
    A /= np.linalg.norm(A, axis=1)[:, None] + 1e-12
    # glTF: V verso il basso, la bitangente è cross(N, T) · w verso -dP/dv
    return np.concatenate([A, np.sign((np.cross(N, A) * -B).sum(1))[:, None]], 1)


ANELLI = []        # per tentacolo: (primo vertice, vertici per anello), per le radici (medusa_radici.py)


def tentacoli(P, U, J, W, T):
    """Tutti e 25. Ritorna gli attributi nuovi (posizione, normale, tangente, uv, ossa, pesi, extra, triangoli)."""
    C = componenti(P, T)
    pezzi, base = [], 0
    for c in range(C.max() + 1):
        r = tentacolo(P, U, J, W, None, np.where(C == c)[0])
        pezzi.append(r[:7] + (r[7] + base,))
        ANELLI.append((base, r[8], len(r[0])))
        base += len(r[0])
    return [np.concatenate([p[k] for p in pezzi]) for k in range(8)]


def sfoltisci(P, N, T, quanto):
    """Meno triangoli (quadriche, il bordo aperto resta com'è), un pezzo staccato per volta: ritorna le posizioni nuove, per ognuna
    il vertice di prima da cui prende pesi e colori (vicino e girato dalla stessa parte: le dita si toccano), e i triangoli."""
    import fast_simplification as fs
    from scipy.spatial import cKDTree
    C = componenti(P, T)
    pos, da, tri, base = [], [], [], 0
    for c in range(C.max() + 1):
        i = np.where(C == c)[0]
        rimappa = np.full(len(P), -1)
        rimappa[i] = np.arange(len(i))
        _, primo, I = np.unique(np.round(P[i] * 1e5).astype(int), axis=0, return_index=True, return_inverse=True)
        t = I.ravel()[rimappa[T[C[T[:, 0]] == c]]]
        t = t[(t[:, 0] != t[:, 1]) & (t[:, 1] != t[:, 2]) & (t[:, 0] != t[:, 2])]
        P2, T2 = fs.simplify(P[i][primo], t.astype(np.int32), target_reduction=1 - quanto, agg=4, preserve_border=True)
        T2 = T2.astype(int)
        N2 = normali(P2, T2)
        vicino = cKDTree(np.hstack([P[i], 0.012 * N[i]])).query(np.hstack([P2, 0.012 * N2]))[1]
        pos.append(P2)
        da.append(i[vicino])
        tri.append(T2 + base)
        base += len(P2)
    return np.concatenate(pos), np.concatenate(da), np.concatenate(tri)
