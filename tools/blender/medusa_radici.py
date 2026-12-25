"""Da dove nascono i tentacoli (0.8.0): viste da sotto, attraverso la campana, le cime erano cilindri tagliati a mezz'aria. Un pezzo solo:
- un colletto per ognuno dei 25: segue la sezione vera del tentacolo per 11-15 cm, si allarga a ventosa e finisce dentro il soffitto della
  campana. In basso ha le ossa del tentacolo, in alto quelle della campana: si tira con tutti e due e non si stacca mai;
- al centro il manubrio della medusa: un volant di carne, a pieghe che si aprono verso il basso.
Ha le stesse forme della campana (contrai, schiaccia): il soffitto si muove e le radici con lui. In CUSTOM1: x quanto è già campana,
z 0 colletto e 1 manubrio, w il giro. Lo chiama medusa_dati_cotti.py; il materiale è medusa_radici.gdshader."""
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from scipy.spatial import cKDTree

import medusa_tentacoli_carne as carne

DENTRO = 0.010          # quanto entrano nel soffitto (m)


def crea(tentacoli, anelli, CP, CT_, CF, ossa):
    P, U, J, W = tentacoli
    J = J.astype(int)
    soffitto = BVHTree.FromPolygons([Vector(p) for p in CP], CT_.tolist(), all_triangles=True)
    basso = np.where((np.hypot(CP[:, 0], CP[:, 2]) < 0.66) & (CP[:, 1] < 2.16))[0]
    albero = cKDTree(CP[basso])
    camp = ossa.index('campana')
    n = len(ossa)

    def cima(x, z):
        h = soffitto.ray_cast(Vector((x, 1.70, z)), Vector((0, 1, 0)), 0.6)
        return h[0].y if h[0] is not None else 2.06

    pos, uv, pesi, fonde, extra, tri = [], [], [], [], [], []

    def rete(righe, L):
        base = sum(len(p) for p in pos) - righe * L
        for a in range(righe - 1):
            for q in range(L - 1):
                A = base + a * L + q
                tri.extend([(A, A + 1, A + L), (A + 1, A + L + 1, A + L)])

    for base, L, tot in anelli:
        m = (tot - 1) // L
        R = P[base:base + m * L].reshape(m, L, 3)
        Q = U[base:base + m * L].reshape(m, L, 2)
        C = R[:, :-1].mean(1)
        s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(C, axis=0), axis=1))])
        grosso = L > 10
        lungo = 0.15 if grosso else 0.11
        w0 = np.linalg.norm(R[0] - C[0], axis=1).max()
        apre = 1.0 + (0.085 if grosso else 0.060) / w0          # quanto si allarga in cima
        fi = 2 * np.pi * np.arange(L) / (L - 1)
        for u, f, k in ((1.0, 0.96, 0.0), (0.55, 1.10, 0.20), (0.22, 1.10 + 0.28 * (apre - 1), 0.60), (0.0, 1 + 0.62 * (apre - 1), 0.95), (-1, apre * 1.18, 1.0)):
            x = max(u, 0.0) * lungo
            i = min(np.searchsorted(s, x, 'right') - 1, m - 2)
            t = (x - s[i]) / (s[i + 1] - s[i])
            r = R[i] * (1 - t) + R[i + 1] * t
            c = r[:-1].mean(0)
            piega = 1 + 0.09 * k * np.sin(3 * fi + base) + 0.05 * k * np.sin(5 * fi)
            q = c + (r - c) * (f * piega)[:, None]
            if u <= 0:
                alto = np.array([cima(a, b) for a, _, b in q])
                q[:, 1] = alto + DENTRO if u < 0 else np.minimum(q[:, 1], alto - 0.012)
            q[-1] = q[0]
            pw = np.zeros((L, n))
            for d in range(4):
                pw[np.arange(L), J[base + i * L + np.arange(L), d]] += W[base + i * L + np.arange(L), d] * (1 - k)
            pw[:, camp] += k
            pos.append(q)
            uv.append(Q[i] * (1 - t) + Q[i + 1] * t)
            pesi.append(pw)
            fonde.append(np.full(L, {0.95: 0.74}.get(k, k * 0.9 if k < 1 else 1.0)))     # (l'ultimo tratto, dentro il soffitto, si sfrangia)
            extra.append(np.stack([np.zeros(L), np.arange(L) / (L - 1), np.full(L, max(u, 0.0))], 1))
        rete(5, L)

    # il manubrio: una tenda chiusa in tondo, piegata a volant, che si apre in quattro lembi verso il basso
    L, righe = 57, 8
    te = 2 * np.pi * np.arange(L) / (L - 1)
    for a in range(-1, righe):              # (-1: il fondo, chiuso: da sotto si guarda in una gola scura, non nel soffitto chiaro)
        v = max(a, 0) / (righe - 1)
        r = 0.050 + 0.030 * v + 0.022 * np.sin(np.pi * v) + (0.006 + 0.040 * v ** 1.3) * np.sin(8 * te + 1.2 * v) + 0.016 * v ** 2 * np.sin(17 * te + 2.0 * v + 0.6)
        r = r * (1.0 + 0.9 * np.clip(0.18 - v, 0, 1) / 0.18)                      # in cima si allarga nel soffitto
        y = 2.06 - 0.36 * v - 0.075 * v ** 1.5 * np.cos(4 * te + 0.5) + 0.02 * v * np.sin(8 * te)
        q = np.stack([r * np.cos(te), y, r * np.sin(te)], 1)
        if a < 0:
            q = np.stack([0.002 * np.cos(te), np.full(L, 2.015), 0.002 * np.sin(te)], 1)
        if a == 0:
            q[:, 1] = [cima(x, z) + DENTRO for x, _, z in q]
        q[-1] = q[0]
        pw = np.zeros((L, n))
        pw[:, camp] = 1
        pos.append(q)
        uv.append(np.stack([te / np.pi, np.full(L, 0.95 - 0.6 * v)], 1))
        pesi.append(pw)
        fonde.append(np.full(L, 0.0 if a < 0 else np.clip(1 - v / 0.25, 0, 1)))
        extra.append(np.stack([np.ones(L), te / (2 * np.pi), np.full(L, v)], 1))
    rete(righe + 1, L)

    P2, pw = np.concatenate(pos), np.concatenate(pesi)
    tri = np.array(tri)
    N = carne.normali(P2, tri)
    if (N[:12] * (P2[:12] - P2[:12].mean(0))).sum() < 0:
        N, tri = -N, tri[:, ::-1]
    J4 = np.argsort(-pw, 1)[:, :4]
    W4 = np.take_along_axis(pw, J4, 1)
    W4 /= W4.sum(1, keepdims=True)
    J4[W4 == 0] = 0
    # le forme della campana, quanto ognuno è campana (il soffitto più vicino)
    d, vic = albero.query(P2, k=4)
    peso = 1 / (d + 0.01)
    peso /= peso.sum(1, keepdims=True)
    forme = [(F[basso[vic]] * peso[..., None]).sum(1) * pw[:, camp][:, None] for F in CF]
    return {'P': P2, 'N': N, 'UV': np.concatenate(uv), 'J': J4, 'W': W4, 'T': tri, 'forme': forme, 'fonde': np.concatenate(fonde),
            'extra': np.concatenate(extra)}
