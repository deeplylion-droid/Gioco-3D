"""Il volume dello squalo a cubetti: pieno/vuoto dalla mesh chiusa, distanze dentro il corpo, centri delle sezioni.
Serve a mettere le giunture in mezzo alla carne e a pesare la pelle con la distanza misurata dentro il corpo (non in linea
d'aria: il braccio vicino al fianco non prende i pesi del fianco)."""
import numpy as np
from scipy import ndimage as nd
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import dijkstra


def _colonne(P, F, o, h, dim, ax):
    """Attraversamenti della superficie lungo l'asse [ax]: (indice della colonna, quota, verso)."""
    u, v = [a for a in range(3) if a != ax]
    A, B, C = (P[F[:, k]] for k in range(3))
    lo = np.minimum(np.minimum(A, B), C); hi = np.maximum(np.maximum(A, B), C)
    i0 = np.maximum(np.ceil((lo[:, u] - o[u]) / h - .5).astype(int), 0); i1 = np.minimum(np.floor((hi[:, u] - o[u]) / h - .5).astype(int), dim[u] - 1)
    j0 = np.maximum(np.ceil((lo[:, v] - o[v]) / h - .5).astype(int), 0); j1 = np.minimum(np.floor((hi[:, v] - o[v]) / h - .5).astype(int), dim[v] - 1)
    ni = np.maximum(i1 - i0 + 1, 0); nj = np.maximum(j1 - j0 + 1, 0); n = ni * nj; t = np.repeat(np.arange(len(F)), n)
    if not len(t): return np.zeros(0, int), np.zeros(0), np.zeros(0)
    k = np.arange(len(t)) - np.repeat(np.cumsum(n) - n, n); i = i0[t] + k % ni[t]; j = j0[t] + k // ni[t]
    # (un soffio di spostamento: le colonne che passano giuste sugli spigoli contavano due volte)
    x = o[u] + (i + .5) * h + 1.7e-6; y = o[v] + (j + .5) * h + 2.3e-6
    a, b, c = A[t], B[t], C[t]
    den = (b[:, v] - c[:, v]) * (a[:, u] - c[:, u]) + (c[:, u] - b[:, u]) * (a[:, v] - c[:, v]); buono = np.abs(den) > 1e-14
    den = np.where(buono, den, 1)
    w0 = ((b[:, v] - c[:, v]) * (x - c[:, u]) + (c[:, u] - b[:, u]) * (y - c[:, v])) / den
    w1 = ((c[:, v] - a[:, v]) * (x - c[:, u]) + (a[:, u] - c[:, u]) * (y - c[:, v])) / den; w2 = 1 - w0 - w1
    s = buono & (w0 >= 0) & (w1 >= 0) & (w2 >= 0)
    q = w0 * a[:, ax] + w1 * b[:, ax] + w2 * c[:, ax]
    nn = np.cross(b - a, c - a)[:, ax]
    return (i * dim[v] + j)[s], q[s], -np.sign(nn[s])


def pieno(P, F, h, lo=None, hi=None, margine=2):
    """(griglia booleana dei cubetti dentro il corpo, origine): il centro del cubetto (i,j,k) è o + (i+.5, j+.5, k+.5) h."""
    lo = P.min(0) if lo is None else np.asarray(lo, float); hi = P.max(0) if hi is None else np.asarray(hi, float)
    o = np.floor(lo / h) * h - margine * h; dim = np.ceil((hi - o) / h).astype(int) + margine
    voti = np.zeros(dim, np.int8)
    for ax in range(3):
        u, v = [a for a in range(3) if a != ax]
        col, q, s = _colonne(P, F, o, h, dim, ax)
        ks = np.clip(np.ceil((q - o[ax]) / h - .5).astype(int), 0, dim[ax])       # primo centro oltre la superficie
        g = np.zeros((dim[u] * dim[v], dim[ax] + 1), np.int16); np.add.at(g, (col, ks), s.astype(np.int16))
        w = np.cumsum(g, 1)[:, :-1] > 0
        w = w.reshape(dim[u], dim[v], dim[ax]); w = np.moveaxis(w, 2, ax)
        voti += w
    return voti >= 2, o


def indice(G, o, h, Q):
    """cubetto (i, j, k) di ogni punto"""
    return np.clip(np.floor((np.asarray(Q) - o) / h).astype(int), 0, np.array(G.shape) - 1)


def vicino_pieno(G, o, h, Q, raggio=3):
    """indice (piatto) del cubetto pieno più vicino a ogni punto"""
    _, ii = nd.distance_transform_edt(~G, return_indices=True)
    i = indice(G, o, h, Q); j = ii[:, i[:, 0], i[:, 1], i[:, 2]]
    return np.ravel_multi_index(j, G.shape)


def grafo(G, h, costo=None):
    """grafo dei cubetti pieni (26 vicini) con le lunghezze; costo: quanto costa attraversare ogni cubetto (1 = la sua lunghezza)"""
    idx = -np.ones(G.shape, np.int32); n = int(G.sum()); idx[G] = np.arange(n); r, c, w = [], [], []
    if costo is None: costo = np.ones(G.shape, np.float32)
    for dx in (-1, 0, 1):
        for dy in (-1, 0, 1):
            for dz in (-1, 0, 1):
                if (dx, dy, dz) <= (0, 0, 0): continue
                sl = lambda d, L: (slice(max(0, -d), L - max(0, d)), slice(max(0, d), L - max(0, -d)))
                a, b = zip(*(sl(d, L) for d, L in zip((dx, dy, dz), G.shape)))
                m = G[a] & G[b]; i = idx[a][m]; j = idx[b][m]; r.append(i); c.append(j)
                w.append(h * np.sqrt(dx * dx + dy * dy + dz * dz) * .5 * (costo[a][m] + costo[b][m]))
    r, c, w = np.concatenate(r), np.concatenate(c), np.concatenate(w)
    return coo_matrix((w, (r, c)), shape=(n, n)).tocsr(), idx


def distanze(A, idx, sorgenti, limite=np.inf):
    """distanza dentro il corpo di ogni cubetto pieno dalle [sorgenti] (indici piatti di cubetti pieni)"""
    s = np.unique(idx.ravel()[sorgenti]); s = s[s >= 0]
    return dijkstra(A, directed=False, indices=s, min_only=True, limit=limite)


def segmento(a, b, h):
    n = max(int(np.linalg.norm(np.subtract(b, a)) / (h * .5)), 1); t = np.linspace(0, 1, n + 1)[:, None]
    return np.asarray(a)[None] * (1 - t) + np.asarray(b)[None] * t


def centra(G, o, h, p, direzione, spess=.02, raggio=.3, giri=3):
    """sposta [p] nel centro della sezione del corpo perpendicolare a [direzione] che lo contiene (solo il pezzo connesso di p)"""
    d = np.asarray(direzione, float); d /= np.linalg.norm(d); p = np.asarray(p, float).copy(); r2 = None
    for _ in range(giri):
        r = int(np.ceil((raggio + spess) / h)); c = indice(G, o, h, p[None])[0]; lo = np.maximum(c - r, 0); hi = np.minimum(c + r + 1, G.shape)
        S = G[lo[0]:hi[0], lo[1]:hi[1], lo[2]:hi[2]]; ii = np.argwhere(S); q = o + (ii + lo + .5) * h; t = (q - p) @ d
        m = (np.abs(t) < spess / 2) & (np.linalg.norm(q - p, axis=1) < raggio); M = np.zeros(S.shape, bool); M[tuple(ii[m].T)] = True
        L, n = nd.label(M, np.ones((3, 3, 3)))
        if n == 0: return p, 0.
        ci = ii[m]; k = np.argmin(np.linalg.norm(q[m] - p, axis=1)); s = L[tuple(ci.T)] == L[tuple(ci[k])]
        qq = q[m][s]; nuovo = qq.mean(0); nuovo += d * ((p - nuovo) @ d); r2 = np.sqrt(len(qq) * h ** 3 / spess / np.pi); p = nuovo
    return p, r2
