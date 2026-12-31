"""La mesh come la usano gli altri script (posizioni saldate, facce, UV per angolo, materiale per faccia) e il coltello che la taglia
lungo la linea dove un campo vale zero: i triangoli si dividono proprio sulla linea (niente bordi a dente di sega) e i vertici
della linea si sdoppiano. A riposo la forma non cambia di un capello: i due bordi del taglio coincidono."""
import numpy as np
import base as B


def largo(UV, n):
    """UV per angolo larghe n colonne: le ultime tre sono la normale del modello (zero nei pezzi nuovi: si calcola dopo)"""
    UV = np.asarray(UV, float); UV = UV.reshape(-1, 3, UV.shape[-1]); return UV if UV.shape[2] == n else np.concatenate([UV, np.zeros((len(UV), 3, n - UV.shape[2]))], 2)


class Mesh:
    """P vertici saldati, F facce, UV (facce, 3, 5): u, v e normale scolpita, per angolo; mat materiale per faccia; extra: numeri per vertice"""
    def __init__(s, P, F, UV, mat, nomi, extra=None):
        s.P, s.F, s.UV, s.mat, s.nomi = P, F, UV, mat, list(nomi); s.extra = extra or {}

    def materiale(s, nome):
        if nome not in s.nomi: s.nomi.append(nome)
        return s.nomi.index(nome)

    def aggiungi(s, P, F, UV, mat, **extra):
        """attacca un pezzo (P nuovi vertici, F con gli indici del pezzo, UV per vertice o per angolo); restituisce gli indici dei vertici nuovi"""
        k = len(s.P); P = np.asarray(P, float).reshape(-1, 3); F = np.asarray(F, np.int32).reshape(-1, 3); UV = np.asarray(UV, float); UV = UV[F] if UV.ndim == 2 else UV
        s.P = np.r_[s.P, P]; s.F = np.r_[s.F, F + k]; s.UV = np.r_[s.UV, largo(UV, s.UV.shape[2])]; s.mat = np.r_[s.mat, np.full(len(F), s.materiale(mat), s.mat.dtype)]
        for n, v in s.extra.items(): s.extra[n] = np.concatenate([v, np.broadcast_to(np.asarray(extra.get(n, 0 if v.dtype != bool else False), v.dtype), (len(P),) + v.shape[1:])])
        return np.arange(k, k + len(P))

    def facce(s, F, UV, mat):
        """facce nuove fra vertici che ci sono già; UV per angolo (m,3,2)"""
        F = np.asarray(F, np.int32).reshape(-1, 3); s.F = np.r_[s.F, F]; s.UV = np.r_[s.UV, largo(UV, s.UV.shape[2])]; s.mat = np.r_[s.mat, np.full(len(F), s.materiale(mat), s.mat.dtype)]

    def copia(s): return Mesh(s.P.copy(), s.F.copy(), s.UV.copy(), s.mat.copy(), s.nomi, {k: v.copy() for k, v in s.extra.items()})


def spezza(m, quali, t=.5):
    """divide i lati [quali] (coppie di vertici) in t: tutte le facce che li usano si dividono con loro, la forma non cambia"""
    n0 = len(m.P); k = np.sort(np.asarray(quali), 1); k = np.unique(k, axis=0); chi = {(int(a), int(b)): n0 + i for i, (a, b) in enumerate(k)}; e = np.sort(np.stack([m.F[:, [0, 1]], m.F[:, [1, 2]], m.F[:, [2, 0]]], 1), 2); cod = lambda x: x[..., 0].astype(np.int64) * (n0 + 1) + x[..., 1]; div = np.isin(cod(e), cod(k)); tocca = np.where(div.any(1))[0]
    PP = np.r_[m.P, m.P[k[:, 0]] * (1 - t) + m.P[k[:, 1]] * t]; nF, nU, nM = [], [], []
    for f in tocca:
        v = [int(x) for x in m.F[f]]; u = m.UV[f]; d = div[f]; q = [None] * 3
        for j in range(3):
            if d[j]: a, b = v[j], v[(j + 1) % 3]; i = chi[(min(a, b), max(a, b))]; w = t if a < b else 1 - t; q[j] = (i, u[j] * (1 - w) + u[(j + 1) % 3] * w)
        c = [(v[j], u[j]) for j in range(3)]
        if d.sum() == 3: T = [(c[0], q[0], q[2]), (c[1], q[1], q[0]), (c[2], q[2], q[1]), (q[0], q[1], q[2])]
        elif d.sum() == 2:
            j = int(np.where(~d)[0][0]); b, g, a = j, (j + 1) % 3, (j + 2) % 3; i, l = q[a], q[g]        # diviso a-b (i) e g-a (l)
            T = [(c[a], i, l)] + ([(i, c[b], c[g]), (i, c[g], l)] if np.linalg.norm(PP[i[0]] - m.P[v[g]]) < np.linalg.norm(PP[l[0]] - m.P[v[b]]) else [(i, c[b], l), (c[b], c[g], l)])
        else: j = int(np.where(d)[0][0]); a, b, g = j, (j + 1) % 3, (j + 2) % 3; T = [(c[a], q[j], c[g]), (q[j], c[b], c[g])]
        for x in T: nF.append([y[0] for y in x]); nU.append([y[1] for y in x]); nM.append(m.mat[f])
    via = np.ones(len(m.F), bool); via[tocca] = False; m.P = PP; m.F = np.r_[m.F[via], np.array(nF, np.int32)]; m.UV = np.r_[m.UV[via], np.array(nU)]; m.mat = np.r_[m.mat[via], np.array(nM, m.mat.dtype)]
    for x, y in m.extra.items():
        if y.dtype.kind == 'f': z = y[k[:, 0]] * (1 - t) + y[k[:, 1]] * t; z = z / np.maximum(np.linalg.norm(z, axis=1, keepdims=True), 1e-9) if x == 'N' else z
        else: z = y[k[:, 0]]
        m.extra[x] = np.concatenate([y, z.astype(y.dtype)])


def infittisci(m, limite, giri=6):
    """divide a metà i lati più lunghi di [limite] (m, per vertice: vale il più piccolo dei due capi): dove la pelle si piega serve una rete più fitta"""
    for _ in range(giri):
        L = limite(m.P); e = np.unique(np.sort(np.r_[m.F[:, [0, 1]], m.F[:, [1, 2]], m.F[:, [2, 0]]], 1), axis=0); l = np.linalg.norm(m.P[e[:, 0]] - m.P[e[:, 1]], axis=1); q = l > np.minimum(L[e[:, 0]], L[e[:, 1]])
        if not q.any(): break
        spezza(m, e[q])


def affetta(m, s, cand, t0=.05):
    """Taglia m dove s = 0 nelle facce [cand]. Restituisce le catene [(vertici di sopra (s > 0), vertici di sotto, chiusa)], la più lunga prima."""
    F = m.F; fc = np.where(cand)[0]; s = np.where(s == 0, 1e-9, s); nuovo = {}; P2 = []; E2 = []; n0 = len(m.P)
    for f in fc:
        for k in range(3):
            a, b = int(F[f, k]), int(F[f, (k + 1) % 3])
            if (s[a] > 0) != (s[b] > 0):
                c = (min(a, b), max(a, b))
                if c not in nuovo: t = np.clip(s[c[0]] / (s[c[0]] - s[c[1]]), t0, 1 - t0); nuovo[c] = n0 + len(P2); P2.append(m.P[c[0]] * (1 - t) + m.P[c[1]] * t); E2.append((c[0], c[1], t))
    if not nuovo: return []
    # tutte le facce che hanno un lato diviso
    chiavi = set(nuovo); tocca = [f for f in range(len(F)) if any((min(F[f, k], F[f, (k + 1) % 3]), max(F[f, k], F[f, (k + 1) % 3])) in chiavi for k in range(3))]
    via = np.zeros(len(F), bool); via[tocca] = True; nF, nU, nM, nS, seg = [], [], [], [], []; iscand = np.zeros(len(F), bool); iscand[fc] = True; PP = np.r_[m.P, np.array(P2)]
    def uvm(f, ka, kb):
        """UV nel punto di divisione del lato fra gli angoli ka e kb della faccia f"""
        a, b = int(F[f, ka]), int(F[f, kb]); i = nuovo[(min(a, b), max(a, b))]; t = E2[i - n0][2]; t = t if a < b else 1 - t; return i, m.UV[f, ka] * (1 - t) + m.UV[f, kb] * t
    def lato_di(vs, f):
        w = [s[v] for v in vs if v < n0]; return 1 if np.mean([np.sign(x) for x in w]) > 0 else -1
    for f in tocca:
        d = [(min(F[f, k], F[f, (k + 1) % 3]), max(F[f, k], F[f, (k + 1) % 3])) in chiavi for k in range(3)]; v = [int(x) for x in F[f]]; u = m.UV[f]; T = []
        if sum(d) == 1:
            k = d.index(True); a, b, c = k, (k + 1) % 3, (k + 2) % 3; i, ui = uvm(f, a, b); T = [((v[a], i, v[c]), (u[a], ui, u[c])), ((i, v[b], v[c]), (ui, u[b], u[c]))]
        elif sum(d) == 2:
            k = d.index(False); b, c, a = k, (k + 1) % 3, (k + 2) % 3; i, ui = uvm(f, a, b); j, uj = uvm(f, c, a)
            T = [((v[a], i, j), (u[a], ui, uj))]
            if np.linalg.norm(PP[i] - m.P[v[c]]) < np.linalg.norm(PP[j] - m.P[v[b]]): T += [((i, v[b], v[c]), (ui, u[b], u[c])), ((i, v[c], j), (ui, u[c], uj))]
            else: T += [((i, v[b], j), (ui, u[b], uj)), ((v[b], v[c], j), (u[b], u[c], uj))]
            if iscand[f]: seg.append((i, j))
        else:
            q = [uvm(f, k, (k + 1) % 3) for k in range(3)]; T = [((v[0], q[0][0], q[2][0]), (u[0], q[0][1], q[2][1])), ((v[1], q[1][0], q[0][0]), (u[1], q[1][1], q[0][1])), ((v[2], q[2][0], q[1][0]), (u[2], q[2][1], q[1][1])), ((q[0][0], q[1][0], q[2][0]), (q[0][1], q[1][1], q[2][1]))]
        for t, uu in T: nF.append(t); nU.append(uu); nM.append(m.mat[f]); nS.append(lato_di(t, f) if iscand[f] else 0)
    # catene ordinate
    vic = {}
    for i, j in seg: vic.setdefault(i, []).append(j); vic.setdefault(j, []).append(i)
    fatti = set(); catene = []
    for v0 in sorted(vic, key=lambda v: len(vic[v])):
        if v0 in fatti: continue
        c = [v0]; fatti.add(v0)
        while True:
            su = [x for x in vic[c[-1]] if x not in fatti]
            if not su: break
            c.append(su[0]); fatti.add(su[0])
        catene.append((c, len(vic[v0]) == 2))
    catene.sort(key=lambda c: -len(c[0]))
    # sdoppia i vertici interni della catena (i capi di una catena aperta restano uno solo)
    copia = {}; extraP = []
    for c, chiusa in catene:
        for k, v in enumerate(c):
            if chiusa or 0 < k < len(c) - 1: copia[v] = len(PP) + len(extraP); extraP.append(PP[v])
    nF = np.array(nF, np.int32); nS = np.array(nS)
    for r in np.where(nS < 0)[0]: nF[r] = [copia.get(int(x), int(x)) for x in nF[r]]
    orig = np.r_[np.arange(n0), [e[0] if e[2] < .5 else e[1] for e in E2], [(E2[v - n0][0] if E2[v - n0][2] < .5 else E2[v - n0][1]) for v in copia]].astype(int)
    m.P = np.r_[PP, np.array(extraP).reshape(-1, 3)]; m.F = np.r_[F[~via], nF]; m.UV = np.r_[m.UV[~via], np.array(nU)]; m.mat = np.r_[m.mat[~via], np.array(nM, m.mat.dtype)]
    for n, v in m.extra.items():
        if n == 'N': a, b, t = (np.array([e[j] for e in E2]) for j in range(3)); z = v[a.astype(int)] * (1 - t)[:, None] + v[b.astype(int)] * t[:, None]; z /= np.maximum(np.linalg.norm(z, axis=1, keepdims=True), 1e-9); m.extra[n] = np.r_[v, z, z[[v_ - n0 for v_ in copia]]]
        else: m.extra[n] = v[orig]
    return [(np.array(c), np.array([copia.get(v, v) for v in c]), chiusa) for c, chiusa in catene]
