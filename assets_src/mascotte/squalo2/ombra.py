"""Dove la luce che viene da dietro di lui non può arrivare: labbra, denti scolpiti, il dentro della bocca. Nel gioco la controluce viola non fa ombra, e
senza questo il bordo del labbro di sotto si accendeva di bianco a bocca chiusa. Per ogni vertice della testa si guarda, a bocca chiusa coi denti di sotto
scoperti e a bocca chiusa del tutto, se verso nove direzioni dietro di lui c'è altra carne: 1 = sempre coperto. Va nel modello come UV2.x della pelle (shader pelle_squalo.gdshader)."""
import numpy as np
import base as B, posa as PO

CELLA, STACCO = .006, .025                                                             # la griglia dell'ombra, e quanto dev'essere lontano chi copre (m)
TESTA = ('testa', 'mascella', 'labbro', 'angolo', 'bocca', 'narice', 'guancia', 'gengiva', 'palpebra', 'muso', 'lingua', 'mento')


def _punti(q, F, passo=.005):
    """punti fitti su tutti i triangoli"""
    a, b, c = q[F[:, 0]], q[F[:, 1]], q[F[:, 2]]; l = np.maximum(np.linalg.norm(b - a, axis=1), np.maximum(np.linalg.norm(c - a, axis=1), np.linalg.norm(c - b, axis=1))); n = np.clip(np.ceil(l / passo).astype(int), 1, 24); out = [q]
    for k in np.unique(n):
        i = n == k; g = np.array([(u, v) for u in range(k + 1) for v in range(k + 1 - u)], float) / k; out.append((a[i][:, None] + (b[i] - a[i])[:, None] * g[None, :, :1] + (c[i] - a[i])[:, None] * g[None, :, 1:]).reshape(-1, 3))
    return np.concatenate(out)


def coperto(q, F, d):
    """1 dove, andando da un vertice verso d, si incontra altra carne"""
    d = d / np.linalg.norm(d); e = np.cross(d, (0, 0, 1.)); e /= np.linalg.norm(e); h = np.cross(e, d); s = _punti(q, F); o = np.array([(s @ e).min(), (s @ h).min()]) - .02; i = np.floor((np.stack([s @ e, s @ h], 1) - o) / CELLA).astype(int); W = i.max(0) + 4; z = np.full(W, -9.); np.maximum.at(z, (i[:, 0], i[:, 1]), s @ d)
    j = np.floor((np.stack([q @ e, q @ h], 1) - o) / CELLA).astype(int); return (z[j[:, 0], j[:, 1]] > q @ d + STACCO).astype(float)


def da_dietro(P, F, J, W):
    nomi = [i for i, n in enumerate(PO.NOMI) if n.startswith(TESTA)]; peso = np.where(np.isin(J, nomi), W, 0).sum(1); f = F[(peso[F] > .02).all(1)]; dentro = []
    for bocca, labbro in ((-19., (2.4, 2., 2.4)), (-24., (0, 0, 0))):
        p = PO.Posa(bocca=bocca); p.labbro = labbro; q = B.deforma(P, W, J, PO.risolvi(p)); c = np.zeros(len(P)); n = 0
        for su in (8, 32, 56):
            for lato in (-45, 0, 45): d = np.array((np.sin(np.radians(lato)) * np.cos(np.radians(su)), np.cos(np.radians(lato)) * np.cos(np.radians(su)), np.sin(np.radians(su)))); c += coperto(q, f, d); n += 1
        dentro.append(c / n)
    m = B.liscio(np.maximum(*dentro), .40, .80) * B.liscio(peso, .5, .9)
    # sfumato di un anello, così non si vede il confine
    for _ in range(2): s, k = np.zeros(len(P)), np.zeros(len(P)); [(np.add.at(s, F[:, a], m[F[:, b]]), np.add.at(k, F[:, a], 1)) for a, b in ((0, 1), (1, 2), (2, 0), (1, 0), (2, 1), (0, 2))]; m = .5 * m + .5 * s / np.maximum(k, 1)
    return m
