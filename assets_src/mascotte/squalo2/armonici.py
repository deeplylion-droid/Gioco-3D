"""Pesi "armonici" nel volume: ogni osso è un volume rigido dentro la carne (il torace un barile, il femore un'asta), la carne intorno
sta in mezzo e il peso di un osso cambia liscio da 1 sul suo volume a 0 sui volumi delle altre ossa (equazione di Laplace dentro
il corpo a cubetti, niente flusso attraverso la pelle). Sommano sempre a 1, non saltano dal braccio al fianco se in mezzo c'è aria,
e la sfumatura è larga dove la carne è spessa e stretta dove è sottile: come si muoverebbe davvero."""
import numpy as np
from scipy import ndimage as nd
from scipy.sparse import coo_matrix, diags
import voxel as X


def volumi(ossa, S, o, h):
    """per ogni cubetto pieno l'osso che lo occupa (-1 nessuno). ossa: [(nome, [(a, b, ra, rb), ...])]"""
    ii = np.argwhere(S); q = o + (ii + .5) * h; meglio = np.full(len(q), 1.0); chi = np.full(len(q), -1, np.int32)
    for k, (_, caps) in enumerate(ossa):
        for a, b, ra, rb in caps:
            a, b = np.asarray(a, float), np.asarray(b, float); ab = b - a; t = np.clip((q - a) @ ab / max(ab @ ab, 1e-12), 0, 1); r = np.maximum(ra + (rb - ra) * t, h * .8)
            d = np.linalg.norm(q - a - t[:, None] * ab, axis=1) / r; m = d < meglio; meglio[m] = d[m]; chi[m] = k
    return ii, chi


def risolvi(S, o, h, ossa, prima=None, giri=600, tol=2e-4, dice=''):
    """(griglia dei pesi per cubetto pieno (n, ossa), indici dei cubetti)"""
    ii, chi = volumi(ossa, S, o, h); n = len(ii); m = len(ossa); idx = -np.ones(S.shape, np.int32); idx[tuple(ii.T)] = np.arange(n); r, c = [], []
    for ax in range(3):
        a = [slice(None)] * 3; b = [slice(None)] * 3; a[ax] = slice(0, -1); b[ax] = slice(1, None); i, j = idx[tuple(a)].ravel(), idx[tuple(b)].ravel(); k = (i >= 0) & (j >= 0); r += [i[k], j[k]]; c += [j[k], i[k]]
    r, c = np.concatenate(r), np.concatenate(c); A = coo_matrix((np.ones(len(r), np.float32), (r, c)), shape=(n, n)).tocsr(); g = np.asarray(A.sum(1)).ravel()
    lib = np.where((chi < 0) & (g > 0))[0]; fis = np.where(chi >= 0)[0]; W = np.zeros((n, m), np.float32); W[fis, chi[fis]] = 1
    ALL = A[lib][:, lib]; D = g[lib].astype(np.float32); B = A[lib][:, fis] @ W[fis]
    # (pezzi senza nessun osso dentro, se ce ne sono: restano a zero e li riempie il vicino)
    x = W[lib] if prima is None else prima[lib].astype(np.float32); f = lambda v: D[:, None] * v - ALL @ v
    R = B - f(x); Z = R / D[:, None]; p = Z.copy(); rz = (R * Z).sum(0); n0 = np.sqrt((B * B).sum(0)) + 1e-9
    for k in range(giri):
        Ap = f(p); al = rz / np.maximum((p * Ap).sum(0), 1e-20); x = x + al * p; R = R - al * Ap
        if np.max(np.sqrt((R * R).sum(0)) / n0) < tol: break
        Z = R / D[:, None]; r2 = (R * Z).sum(0); p = Z + (r2 / np.maximum(rz, 1e-20)) * p; rz = r2
    W[lib] = np.clip(x, 0, 1); s = W.sum(1, keepdims=True); W = np.where(s > 1e-6, W / np.maximum(s, 1e-6), 0)
    print(f'ARMONICI {dice}: {n} cubetti, {len(fis)} nelle ossa, {k + 1} giri; ossa senza volume:', [ossa[i][0] for i in range(m) if not (chi == i).any()] or 'nessuna')
    return W, ii


def su_punti(W, ii, S, o, h, P, giri=2):
    """i pesi sui punti P della pelle: si allargano di qualche cubetto fuori dal corpo e poi si interpolano"""
    m = W.shape[1]; pieno = np.zeros(S.shape, np.float32); pieno[tuple(ii.T)] = 1; q = (P - o) / h - .5; out = np.zeros((len(P), m), np.float32)
    # le zone fuori prendono la media dei vicini pieni, giro dopo giro
    K = np.ones((3, 3, 3), np.float32); masc = [pieno]
    for _ in range(giri): masc.append((nd.convolve(masc[-1], K, mode='constant') > 0).astype(np.float32))
    pesi_k = [np.maximum(nd.convolve(masc[g], K, mode='constant'), 1e-9) for g in range(giri)]
    for k in range(m):
        if W[:, k].max() < 1e-4: continue
        G = np.zeros(S.shape, np.float32); G[tuple(ii.T)] = W[:, k]
        for g in range(giri): G = np.where(masc[g] > 0, G, nd.convolve(G * masc[g], K, mode='constant') / pesi_k[g])
        out[:, k] = nd.map_coordinates(G, q.T, order=1, mode='nearest')
    return out / np.maximum(out.sum(1, keepdims=True), 1e-9)


def piramide(P, F, passi, ossa, dice=''):
    """risolve prima su cubetti grandi e poi più fini, partendo ogni volta dalla soluzione di prima; passi: dal grande al piccolo"""
    prima = None; vecchio = None
    for h in passi:
        S, o = X.pieno(P, F, h)
        if vecchio is not None: ii = np.argwhere(S); prima = su_punti(*vecchio, o + (ii + .5) * h)
        W, ii = risolvi(S, o, h, ossa, prima, dice=f'{dice} {h * 100:.1f} cm'); vecchio = (W, ii, S, o, h)
    return vecchio
