"""I pesi della pelle del mostro-squalo A sullo scheletro nuovo.
1. le ossa grosse: pesi armonici nel volume (armonici.py), con la bocca scavata (la mascella non si trascina il muso);
2. mani e piedi: lo stesso, su cubetti fini, dito per dito;
3. si dividono: torsioni di braccio, avambraccio, coscia e stinco; le ossa di aiuto a mezza rotazione su spalla, gomito, polso, anca,
   ginocchio e caviglia (prendono il posto dove due ossa si dividono la pelle a metà: lì il volume si perderebbe);
4. pinne, scapole, masse molli, muso, labbra, palpebre, branchie: maschere lisce sulla pelle;
5. denti e artigli rigidi, lisciatura, al più 8 ossa per vertice, somma 1."""
import sys
import numpy as np
from scipy.spatial import cKDTree
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
import base as B, ossa as O, bocca as BO, armonici as A, voxel as X
from ossa import V, G, unit
from base import liscio

OSSA = O._costruisci(); NOMI = [x[0] for x in OSSA]; IDX = {n: i for i, n in enumerate(NOMI)}; DATI = {x[0]: x for x in OSSA}
PZ = BO.PEZZI
# le ossa che si muovono come la media della carne che hanno intorno, più il loro movimento
SEGUONO = ['pancia', 'pancia_giu', 'petto_molle', 'gorgia', 'gola'] + [f'{x}.{s}' for s in 'LR' for x in ('fianco', 'coscia_molle', 'scapola', 'angolo', 'guancia', 'branchia1', 'branchia2', 'branchia3', 'branchia4', 'branchia5')]; PRESTITI = {}
g_ = lambda a: G[a] if isinstance(a, str) else np.asarray(a, float)
asta = lambda a, b, r, r2=None: (g_(a), g_(b), r, r if r2 is None else r2)


def volumi_grossi():
    t = O.t2m
    v = [('bacino', [asta(V(-.14, .46, .98), V(.17, .45, .98), .12), asta('bacino', 'lombare1', .15)]), ('lombare1', [asta('lombare1', 'lombare2', .17, .19)]), ('lombare2', [asta('lombare2', 'spina', .20, .22)]),
         ('spina', [asta('spina', 'dorsale', .23, .25)]), ('dorsale', [asta('dorsale', 'petto', .26, .27)]), ('petto', [asta('petto', 'collo', .26, .22)]), ('collo', [asta('collo', 'collo2', .21, .20)]), ('collo2', [asta('collo2', 'testa', .19, .17)]),
         ('testa', [asta('testa', t(0, -.13, .07), .15, .11), asta(t(0, -.13, .07), t(.01, -.33, .035), .10, .045)] + [asta(t(.2 * np.sin(np.radians(a)), -.2 * np.cos(np.radians(a)), .02), t(.2 * np.sin(np.radians(a + 20)), -.2 * np.cos(np.radians(a + 20)), .02), .03) for a in range(-60, 60, 20)]),
         ('mascella', [asta(t(k * .20, .02, -.035), t(k * .172, -.085, -.060), .030, .036) for k in (1, -1)] + [asta(t(k * .172, -.085, -.060), t(k * .092, -.180, -.112), .036, .040) for k in (1, -1)] + [asta(t(k * .092, -.180, -.112), t(0, -.208, -.130), .040) for k in (1, -1)] + [asta(t(0, -.18, -.140), t(0, -.02, -.150), .045, .035), asta(t(-.08, -.10, -.125), t(.08, -.10, -.125), .035)]),
         ('coda1', [asta('coda1', 'coda2', .13, .11)]), ('coda2', [asta('coda2', 'coda3', .10, .08)]), ('coda3', [asta('coda3', 'coda4', .07, .055)]), ('coda4', [asta('coda4', 'coda5', .05, .045)]), ('coda5', [asta('coda5', 'coda6', .04, .035)]), ('coda6', [asta('coda6', 'coda_fine', .035, .03)])]
    for s in 'LR':
        d = [np.array(p) for n, p in O.DITA.items() if n.endswith(s)]; e = [np.array(p) for n, p in O.DITA_PIEDE.items() if n.endswith(s)]
        v += [(f'clavicola.{s}', [asta(f'clavicola.{s}', f'spalla.{s}', .05)]), (f'braccio.{s}', [asta(f'spalla.{s}', f'gomito.{s}', .06, .055)]), (f'avambraccio.{s}', [asta(f'gomito.{s}', f'polso.{s}', .055, .045)]),
              (f'mano.{s}', [asta(f'polso.{s}', p[0], .035, .025) for p in d] + [(p[i], p[i + 1], .02, .02) for p in d for i in range(4)]),
              (f'coscia.{s}', [asta(f'anca.{s}', f'ginocchio.{s}', .075, .06)]), (f'stinco.{s}', [asta(f'ginocchio.{s}', f'caviglia.{s}', .05, .035)]),
              (f'piede.{s}', [asta(f'caviglia.{s}', f'pianta.{s}', .035, .03), asta(f'caviglia.{s}', G[f'caviglia.{s}'] * V(1, 1, 0) + V(0, .03, .05), .03)] + [(p[0], p[1], .02, .02) for p in e])]
    return v


def ricorda(nome, chiave, fai):
    """tiene da parte i conti lunghi (nella cartella di lavoro) finché la mesh e i volumi delle ossa non cambiano"""
    import hashlib, os, pickle
    h = hashlib.sha1(pickle.dumps(chiave)).hexdigest()[:16]; f = f'{B.LAVORO}/{nome}_{h}.npz'
    if os.path.exists(f): z = np.load(f); return z['w'].astype(float), [str(x) for x in z['n']]
    for v in os.listdir(B.LAVORO):
        if v.startswith(nome + '_') and v.endswith('.npz'): os.remove(f'{B.LAVORO}/{v}')
    w, n = fai(); np.savez_compressed(f, w=w.astype(np.float32), n=np.array(n)); return w, n


def grossi(m, passi=(.03, .0125)):
    """(pesi, nomi) delle ossa grosse su tutti i vertici"""
    F = m.F[BO.pelle_chiusa(m.mat, m.nomi, m.F, m.extra['pezzo'])]; vol = volumi_grossi(); prima = None
    # la bocca scavata: il solco e il primo tratto della cavità, dove il palato e il pavimento sono così vicini che i cubetti li unirebbero
    pz, pr = m.extra['pezzo'], m.extra['prof']; r1 = np.unique(pr[pz == PZ['cavita_su']])[0]; anello = lambda q: BO.ricampiona(m.P[np.where((pz == q) & (pr == r1))[0]][np.argsort(m.extra['giro'][(pz == q) & (pr == r1)])], 60); mezzo = (anello(PZ['cavita_su']) + anello(PZ['cavita_giu'])) / 2; orlo = BO.ricampiona(m.P[m.labbra['su']], 60)
    solco = np.concatenate([m.P[m.labbra['su']]] + [orlo * (1 - t) + mezzo * t for t in np.linspace(0, 1, 7)]); T = cKDTree(solco)
    for h in passi:
        S, o = X.pieno(m.P, F, h)
        # la bocca è scavata: niente carne a cavallo del solco, se no i pesi passerebbero dalla mascella al palato
        ii = np.argwhere(S); q = o + (ii + .5) * h; vicino = T.query(q, distance_upper_bound=h * 1.05)[0] < h * 1.05; S[tuple(ii[vicino].T)] = False
        if prima is not None: ii = np.argwhere(S); prima = A.su_punti(*prima, o + (ii + .5) * h)
        W, ii = A.risolvi(S, o, h, vol, prima, dice=f'corpo {h * 100:.2f} cm'); prima = (W, ii, S, o, h)
    # i punti si leggono un poco dentro la carne (via dalla pelle), così i due lati del solco non si mescolano
    N = B.normali(m.P, m.F); return A.su_punti(*prima, m.P - N * h * .8), [x[0] for x in vol]


def fini(m, s, dove):
    """i pesi delle dita (mano o piede) su cubetti di 4 mm: {osso: pesi} che sommano a 1 fra la mano (o il piede) e le dita"""
    if dove == 'mano':
        d = {n.split('.')[0]: np.array(p) for n, p in O.DITA.items() if n.endswith(s)}; tutti = np.concatenate(list(d.values()) + [G[f'polso.{s}'][None]]); radice = f'mano.{s}'
        r = {'indice.L': (.030, .026, .020), 'medio.L': (.020, .018, .012), 'anulare.L': (.018, .015, .012), 'moncone.L': (.012, .012, .009)}
        vol = [(radice, [asta(f'polso.{s}', p[0] * .85 + G[f'polso.{s}'] * .15, .035, .022) for p in d.values()])]
        for n, p in d.items(): a, b, c = r.get(f'{n}.{s}', (.018, .017, .014)); vol += [(f'{n}1.{s}', [asta(p[0], p[1], a, b)]), (f'{n}2.{s}', [asta(p[1], p[2], b, c)]), (f'{n}3.{s}', [asta(p[2], p[3], c, c * .8), asta(p[3], p[4], c * .7, .004)])]
    else:
        d = {n.split('.')[0]: np.array(p) for n, p in O.DITA_PIEDE.items() if n.endswith(s)}; ca, pi, fi = G[f'caviglia.{s}'], G[f'pianta.{s}'], G[f'dita_fine.{s}']; tutti = np.concatenate(list(d.values()) + [ca[None] * V(1, 1, .6), ca[None] * V(1, 1, 0)]); radice = f'piede.{s}'
        vol = [(radice, [asta(ca, pi * .8 + ca * .2 - V(0, 0, .02), .035, .025), asta(ca, ca * V(1, 1, 0) + V(0, .02, .045), .035)])]; av = unit((fi - pi) * V(1, 1, 0)); tr = np.cross(av, V(0, 0, 1)); vol.append((f'dita.{s}', [asta(pi + av * .015 - tr * .07, pi + av * .015 + tr * .07, .022)]))
        for n, p in d.items(): vol.append((f'{n}.{s}', [asta(p[0] * .75 + p[1] * .25, p[1], .017, .014), asta(p[1], p[2], .012, .004)]))
    h = .004; lo, hi = tutti.min(0) - .07, tutti.max(0) + .07; f = m.mat == 0; S, o = X.pieno(m.P, m.F[f], h, lo, hi)
    # solo il pezzo collegato alla mano (non il fianco o il ginocchio che passano nella scatola)
    from scipy import ndimage as nd
    L, _ = nd.label(S); c = X.indice(S, o, h, G[(f'polso.{s}' if dove == 'mano' else f'pianta.{s}')][None])[0]; k = L[tuple(c)]; k = k or np.bincount(L[S]).argmax(); S = L == k
    W, ii = A.risolvi(S, o, h, vol, dice=f'{dove} {s} {h * 1000:.0f} mm'); dentro = ((m.P > lo + .01) & (m.P < hi - .01)).all(1); out = np.zeros((len(m.P), len(vol))); N = B.normali(m.P, m.F); out[dentro] = A.su_punti(W, ii, S, o, h, m.P[dentro] - N[dentro] * h * .5); out[~dentro, 0] = 1
    return out, [x[0] for x in vol]


def param(P, a, b):
    ab = b - a; return (P - a) @ ab / (ab @ ab)


def ruba(W, osso, quanto, da=None):
    """[osso] prende la frazione [quanto] del peso di ogni vertice (da tutte le ossa, o solo da quelle in [da])"""
    q = np.clip(quanto, 0, 1); i = IDX[osso]
    # (da chi prende: serve a posa.py, perché le ossa molli, le branchie e gli angoli della bocca si muovano come la carne che hanno intorno)
    if osso in SEGUONO:
        c = np.zeros(len(NOMI)); k = range(len(NOMI)) if da is None else [IDX[x] for x in da]; c[list(k)] = (W[:, list(k)] * q[:, None]).sum(0); PRESTITI[osso] = PRESTITI.get(osso, 0) + c
    if da is None: W *= (1 - q)[:, None]; W[:, i] += q; return
    j = [IDX[x] for x in da]; t = W[:, j].sum(1); W[:, j] *= (1 - q)[:, None]; W[:, i] += t * q


def aiuto(W, osso, sopra, sotto, forza=.9, esp=1.):
    """l'osso a mezza rotazione prende peso dove [sopra] e [sotto] si dividono la pelle (4ab/(a+b)^2 vale 1 a metà)"""
    a = W[:, [IDX[x] for x in sopra]].sum(1); b = W[:, [IDX[x] for x in sotto]].sum(1); t = a + b; k = np.where(t > 1e-4, 4 * a * b / np.maximum(t, 1e-6) ** 2, 0) ** esp * forza; ruba(W, osso, k, sopra + sotto); return k


def armonica(W, F, P, libero):
    """i vertici [libero] prendono i pesi per media dai vicini fissi (Laplace sulla pelle, lati corti più forti): i bordi dei tagli restano liberi"""
    from scipy.sparse import diags
    from scipy.sparse.linalg import splu
    e, _ = B.lati(F); l = np.linalg.norm(P[e[:, 0]] - P[e[:, 1]], axis=1); c = 1 / np.maximum(l, 5e-4); n = len(P); A = coo_matrix((np.r_[c, c], (np.r_[e[:, 0], e[:, 1]], np.r_[e[:, 1], e[:, 0]])), shape=(n, n)).tocsr(); g = np.asarray(A.sum(1)).ravel(); f = np.where(libero & (g > 0))[0]; k = np.where(~libero & (g > 0))[0]
    L = (diags(g) - A).tocsr(); W[f] = splu(L[f][:, f].tocsc()).solve(np.asarray(A[f][:, k] @ W[k])); return W


def lato_del_taglio(m, F, su, giu, fin=.035):
    """da che parte di un taglio sta ogni vertice vicino: +1 dal lato [su], -1 dal lato [giu], 0 lontano; per distanza sulla pelle dai due bordi"""
    from scipy.sparse.csgraph import dijkstra
    e, _ = B.lati(F); l = np.linalg.norm(m.P[e[:, 0]] - m.P[e[:, 1]], axis=1) + 1e-6; n = len(m.P); A = coo_matrix((l, (e[:, 0], e[:, 1])), shape=(n, n)).tocsr(); su, giu = su[1:-1], giu[1:-1]
    a, b = (dijkstra(A, directed=False, indices=i, min_only=True, limit=fin) for i in (su, giu)); return np.where(np.isinf(a) & np.isinf(b), 0, np.where(a <= b, 1, -1))


def riempi_solco(m, W, F):
    """vicino al solco i cubetti non sanno da che lato stanno: lì i pesi si rifanno sulla pelle, da quelli più lontani, ognuno dal suo lato"""
    d = cKDTree(m.P[m.labbra['su']]).query(m.P)[0]; ok = np.isin(m.extra['pezzo'], (0, PZ['cavita_su'], PZ['cavita_giu'], PZ['striscia'])); return armonica(W, F, m.P, (d < .024) & ok)


def denti_del_modello(m):
    """gruppi di vertici dei denti scolpiti nel modello (sporgono dalla gengiva lisciata)"""
    P = m.P; a, r, z = BO.cilindro(P); zona = (m.extra['pezzo'] == 0) & (np.abs(a) < 76) & (r > .13) & (r < .29) & (z > -.155) & (z < .045); f = (m.mat == 0) & zona[m.F].all(1); F = m.F[f]; M, _ = B.vicini(F, len(P)); Q = P.copy(); bordo = np.unique(B.lati(F)[0][B.lati(F)[1] == 1])
    mob = zona.copy(); mob[bordo] = False
    for _ in range(40): Q = np.where(mob[:, None], .4 * Q + .6 * (M @ Q), Q)
    h = ((P - Q) * B.normali(Q, F)).sum(1); d = (h > .0030) & mob; e, _ = B.lati(F); k = d[e[:, 0]] & d[e[:, 1]]; nc, lab = connected_components(coo_matrix((np.ones(k.sum()), (e[k, 0], e[k, 1])), shape=(len(P),) * 2), directed=False); c = np.bincount(lab[d], minlength=nc); out = []
    for i in np.where((c >= 4) & (c <= 60))[0]:
        s = np.where(d & (lab == i))[0]; est = P[s].max(0) - P[s].min(0)
        if est.max() < .045 and h[s].max() > .0045: out.append(s)
    return out


def _curva(a, C, k): return np.interp(a, C[:, 0], C[:, k])


def raggio(m, k):
    """quanto si sfumano i pesi in ogni zona (m): tanto sul busto, poco sulle dita e sul muso"""
    P = m.P; r = np.full(len(P), .030)
    for s in 'LR':
        for a, b, x, q in ((f'spalla.{s}', f'gomito.{s}', .22, .018), (f'gomito.{s}', f'polso.{s}', .20, .014), (f'anca.{s}', f'ginocchio.{s}', .24, .020), (f'ginocchio.{s}', f'caviglia.{s}', .17, .013)): d, t = B.dist_segmento(P, G[a], G[b]); r = np.minimum(r, q + (.030 - q) * liscio(d, x * .6, x))
        for D, x, q in ((O.DITA, .055, .0045), (O.DITA_PIEDE, .05, .005)):
            for n, p in D.items():
                if n.endswith(s): p = np.array(p, float); d = B.dist_segmento(P, p[0], p[-1])[0]; r = np.minimum(r, q + (.030 - q) * liscio(d, x, x + .10))
        d = B.dist_segmento(P, G[f'caviglia.{s}'], G[f'pianta.{s}'])[0]; r = np.minimum(r, .009 + .021 * liscio(d, .08, .20))
    a, rr, z = BO.cilindro(P); h = BO.mondo_a_testa(P); r = np.minimum(r, .009 + .021 * liscio(np.linalg.norm(h * np.array([1, .8, 1]), axis=1), .24, .42)); d = cKDTree(m.P[m.labbra['su']]).query(P)[0]; r = np.minimum(r, .005 + .025 * liscio(d, .03, .12)); r = np.where(P[:, 1] > 1.05, np.minimum(r, .02), r)
    # le pieghe strette (sterno, inguini, attacco dell'indice sinistro): lì la pelle si stirerebbe tutta in un centimetro
    for c, x, q in (((-.02, -.50, 1.26), .16, .055), ((.03, -.52, 1.25), .14, .055), ((.25, .05, 1.04), .14, .050), ((-.17, .10, 1.02), .14, .050), ((.18, .25, .57), .10, .036), ((-.25, .49, .52), .09, .034), ((.75, -1.03, .95), .055, .011)): r = np.maximum(r, q * (1 - liscio(np.linalg.norm(P - np.array(c), axis=1), x * .35, x)))
    return r * k


def costruisci(m):
    P = m.P; n = len(P); pz = m.extra['pezzo']; N = B.normali(P, m.F); W = np.zeros((n, len(NOMI)))
    w, nomi = ricorda('grossi', (np.round(P, 6).tobytes(), m.F.tobytes(), volumi_grossi(), 2), lambda: grossi(m))
    for k, x in enumerate(nomi): W[:, IDX[x]] = w[:, k]
    # --- mani e piedi
    for s in 'LR':
        for dove in ('mano', 'piede'):
            f, nf = ricorda(f'fini_{dove}{s}', (np.round(P[m.extra['pezzo'] == 0], 6).tobytes(), len(P), {k: v for k, v in (O.DITA if dove == 'mano' else O.DITA_PIEDE).items()}, {k: v.tolist() for k, v in G.items() if k.endswith(s)}, 2), lambda: fini(m, s, dove)); r = IDX[nf[0]]; tot = W[:, r].copy()
            for k, x in enumerate(nf): W[:, IDX[x]] = tot * f[:, k]
    pelle = m.F[BO.pelle_chiusa(m.mat, m.nomi, m.F, pz)]; W = riempi_solco(m, W, pelle); W = B.fonde(pelle, P, raggio(m, 1.))(W); np.clip(W, 0, None, out=W); W /= np.maximum(W.sum(1, keepdims=True), 1e-9); N = B.fonde(pelle, P, .05)(N); N /= np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-9); solo = m.F[np.isin(m.mat, [m.nomi.index('mostro_squalo_A'), m.nomi.index('bocca_interno')])]; m.extra['lato'] = lato_del_taglio(m, solo, m.labbra['su'], m.labbra['giu']).astype(np.int8); m.extra['lato_b'] = lato_del_taglio(m, solo, m.labbra['den'], m.labbra['lab'], .022).astype(np.int8)
    collo_libero(m, W); muso(m, W, N); tronco_e_arti(m, W, N); rigidi(m, W)
    W[W < 0] = 0; W /= W.sum(1, keepdims=True); W = liscia_senza_rigidi(m, W, pelle); return W


def collo_libero(m, W):
    """intorno alle branchie la pelle è del collo, non della spalla: se no a ogni passo del braccio i lembi si spalancherebbero"""
    P = m.P; co = [IDX[x] for x in ('petto', 'collo', 'collo2', 'testa')]
    for s in 'LR':
        d = np.min([B.dist_segmento(P, np.array(a), np.array(b))[0] for g in O.SOLCHI[s] for a, b in zip(g, g[1:])], 0); q = .92 * (1 - liscio(d, .012, .115)) * (m.extra['pezzo'] == 0); br = [IDX[f'{x}.{s}'] for x in ('clavicola', 'braccio', 'avambraccio', 'mano')]
        t = W[:, br].sum(1) * q; W[:, br] *= (1 - q)[:, None]; c = W[:, co]; g = c.sum(1); c = np.where(g[:, None] > .02, c / np.maximum(g, .02)[:, None], np.array([0, 0, 1., 0])); W[:, co] += c * t[:, None]


def tronco_e_arti(m, W, N):
    P = m.P; pz = m.extra['pezzo']; pelle = pz == 0; tr = ['bacino', 'lombare1', 'lombare2', 'spina', 'dorsale', 'petto', 'collo', 'collo2']
    for s in 'LR':
        k = 1 if s == 'L' else -1; sp, go, po, an, gi, ca = (G[f'{x}.{s}'] for x in ('spalla', 'gomito', 'polso', 'anca', 'ginocchio', 'caviglia')); br, av, ma, co, st, pi = (f'{x}.{s}' for x in ('braccio', 'avambraccio', 'mano', 'coscia', 'stinco', 'piede'))
        # torsioni: prima della metà del braccio il giro è ridotto, sull'avambraccio sale verso il polso
        t = param(P, sp, go); ruba(W, f'braccio_torce.{s}', 1 - liscio(t, .30, .85), [br])
        # spalla: aiuto a mezza rotazione fra torace e braccio
        aiuto(W, f'deltoide.{s}', ['petto', 'dorsale', 'collo', 'spina', f'clavicola.{s}'], [br, f'braccio_torce.{s}'], .85); aiuto(W, f'gomito.{s}', [br, f'braccio_torce.{s}'], [av], .92)
        t = param(P, go, po); ruba(W, f'avambraccio_torce.{s}', liscio(t, .12, .48), [av]); ruba(W, f'polso.{s}', liscio(t, .52, .98), [f'avambraccio_torce.{s}']); aiuto(W, f'polso.{s}', [f'avambraccio_torce.{s}', f'polso.{s}'], [ma], .9)
        t = param(P, an, gi); ruba(W, f'coscia_torce.{s}', 1 - liscio(t, .25, .85), [co]); aiuto(W, f'gluteo.{s}', ['bacino', 'lombare1', 'lombare2', 'spina', 'coda1'], [co, f'coscia_torce.{s}'], .88); aiuto(W, f'ginocchio.{s}', [co, f'coscia_torce.{s}'], [st], .92)
        t = param(P, gi, ca); ruba(W, f'stinco_torce.{s}', liscio(t, .35, .90), [st]); aiuto(W, f'caviglia.{s}', [st, f'stinco_torce.{s}'], [pi], .9)
        # la scapola: una lastra che scivola sotto la pelle del dorso
        a, b = O.G[f'scapola.{s}'], O.G[f'scapola_fine.{s}']; c = (a + b) / 2 + V(k * .03, -.02, 0); q = P - c; r = np.sqrt((q[:, 0] / .15) ** 2 + (q[:, 1] / .23) ** 2 + (q[:, 2] / .16) ** 2); fuori = liscio(N[:, 2] * .8 + N[:, 0] * k * .6, .1, .6)
        ruba(W, f'scapola.{s}', .72 * (1 - liscio(r, .25, 1.)) * fuori * pelle, tr + [f'clavicola.{s}', f'deltoide.{s}'])
        # le masse: fianchi e cosce
        q = (P - DATI[f'fianco.{s}'][2]) - V(k * .06, 0, -.05); ruba(W, f'fianco.{s}', .55 * (1 - liscio(np.sqrt((q[:, 0] / .24) ** 2 + (q[:, 1] / .24) ** 2 + (q[:, 2] / .26) ** 2), .15, 1.)) * pelle * liscio(N[:, 0] * k, .1, .7), tr)
        q = P - DATI[f'coscia_molle.{s}'][2] - V(k * .05, -.02, 0); ruba(W, f'coscia_molle.{s}', .55 * (1 - liscio(np.sqrt((q[:, 0] / .16) ** 2 + (q[:, 1] / .19) ** 2 + (q[:, 2] / .21) ** 2), .15, 1.)) * pelle * liscio(N[:, 0] * k - N[:, 1] * .4, .0, .7), [co, f'coscia_torce.{s}', f'gluteo.{s}'])
    for x, c, e, forza in (('pancia', V(.05, .02, 1.00), V(.34, .36, .30), .62), ('pancia_giu', V(.03, .26, .62), V(.22, .22, .24), .55), ('petto_molle', V(.09, -.30, 1.24), V(.24, .22, .18), .45), ('gorgia', V(.11, -.58, 1.29), V(.20, .18, .13), .50)):
        q = (P - c) / e; ruba(W, x, forza * (1 - liscio(np.linalg.norm(q, axis=1), .15, 1.)) * pelle * liscio(-N[:, 2] - N[:, 1] * .7, -.1, .6), tr + ['testa', 'mascella', 'gola'] if x == 'gorgia' else tr)
    # pinna dorsale: quota sopra il dorso lungo l'asse della pinna
    asse = unit(G['pinna_fine'] - G['pinna1']); by = np.interp(P[:, 1], [.05, .12, .25, .35, .50, .60, .68], [2.00, 1.985, 1.935, 1.880, 1.790, 1.735, 1.700]); xp = np.interp(P[:, 2], [1.75, 1.9, 2.05, 2.2], [.165, .150, .150, .185]) + (P[:, 1] - .4) * .06; h = P[:, 2] - by; su = pelle & (h > -.03) & (P[:, 1] > .06) & (P[:, 1] < .70) & (np.abs(P[:, 0] - xp) < .055 + .05 * liscio(-h, -.06, .03)); hh = np.where(su, h, -1.)
    p1 = liscio(hh, -.015, .075); p2 = liscio(hh, .09, .19); p3 = liscio(hh, .20, .30)
    ruba(W, 'pinna1', p1); ruba(W, 'pinna2', p2, ['pinna1']); ruba(W, 'pinna3', p3, ['pinna2'])
    # la coda: i due lobi
    for x, a, b, c in (('su', 'lobo_su1', 'lobo_su2', 'lobo_su_fine'), ('giu', 'lobo_giu1', 'lobo_giu2', 'lobo_giu_fine')):
        d = unit(G[c] - G[a]); h = (P - G[a]) @ d; vic = pelle & (P[:, 1] > 1.06) & (P[:, 0] > .24); L = np.linalg.norm(G[b] - G[a]); h = np.where(vic, h, -1.); ruba(W, f'pinna_coda_{x}1', liscio(h, -.02, .10)); ruba(W, f'pinna_coda_{x}2', liscio(h, L - .07, L + .08), [f'pinna_coda_{x}1'])
    for s in 'LR':
        a, b = G[f'pinnetta.{s}'], G[f'pinnetta_fine.{s}']; d, t = B.dist_segmento(P, a, b); h = param(P, a, b); ruba(W, f'pinnetta.{s}', pelle * (1 - liscio(d, .035, .055)) * liscio(h, .05, .60))


def muso(m, W, N):
    P = m.P; pz = m.extra['pezzo']; a, r, z = BO.cilindro(P); h = BO.mondo_a_testa(P); su, giu = m.labbra['su'], m.labbra['giu']; pelle = pz == 0; X_, Y_, Z_ = h.T; TE, MA = IDX['testa'], IDX['mascella']; prof = m.extra['prof']
    zs = _curva(np.clip(a, -72.3, 70), BO.SOLCO, 1); T = liscio(a, -50, -34) * (1 - liscio(a, 38, 53.2)); rb = _curva(a, BO.GENGIVA, 1); zb = _curva(a, BO.GENGIVA, 2); solco, tb = m.extra['solco'], m.extra['taglio_b']
    ruba(W, 'mascella', np.isin(pz, (PZ['lingua'], PZ['tappo_giu'])).astype(float))
    # --- la mascella di sopra: i denti, la gengiva e il palato fra il taglio B e il solco
    dentro = pelle & (np.abs(a) < 58) & (r > .10) & (r < rb - .0005) & (z < zb + .022) & (z > zs - .004) & (N @ O.TESTA_Z < .55); lb = m.extra['lato_b']; dentro = (dentro | (tb == 1) | (solco == 1) | (pelle & (lb == 1) & (np.abs(a) < 56))) & (tb != -1) & (lb != -1) & (m.extra['lato'] != -1)
    ms = np.where(dentro, T, 0.); ms[tb == 2] = 0
    palato = pz == PZ['cavita_su']; ang = -72 + 142 * m.extra['giro']; Tp = liscio(ang, -50, -34) * (1 - liscio(ang, 38, 53.2)); ms = np.where(palato, Tp * (1 - liscio(prof, .05, .55)), ms)
    st = pz == PZ['striscia']; tst = m.extra['striscia_t']; ist = np.where(st)[0]; lab, den = m.labbra['lab'], m.labbra['den']; TL, TD = cKDTree(P[lab]), cKDTree(P[den])
    ruba(W, 'mascella_sopra', ms, ['testa', 'mascella', 'collo2'])
    # --- il muso che si alza, il labbro di sopra, le narici
    sopra = z - np.where(np.abs(a) < 56, zb - .012, .004); f = liscio(-Y_, .10, .27) * liscio(sopra, -.004, .012) * pelle * ~dentro; f[tb == -1] = liscio(-Y_[tb == -1], .10, .27); f[tb == 1] = 0; ruba(W, 'muso', f, ['testa'])
    orlo = np.abs(z - (zb + .004)) + np.maximum(rb - r, 0); lm = pelle & ~dentro
    for x, a0 in (('C', 0), ('L', 33), ('R', -31)): c = DATI[f'labbro_su.{x}'][2]; d = np.linalg.norm((P - c) @ np.stack([O.TESTA_X / .075, O.TESTA_Y / .070, O.TESTA_Z / .042], 1), axis=1); q = .62 * (1 - liscio(d, .10, 1.)) * lm * liscio(sopra, -.03, .0); q[tb == -1] = .62 * (1 - liscio(d[tb == -1], .10, 1.)); q[tb == 1] = 0; ruba(W, f'labbro_su.{x}', q, ['muso', 'testa'])
    for s in 'LR':
        c = DATI[f'narice.{s}'][2]; d = np.linalg.norm(P - c, axis=1); ruba(W, f'narice.{s}', .7 * (1 - liscio(d, .006, .030)) * pelle, ['muso', 'testa'])
    # --- il labbro di sotto: il bordo e la gengiva fuori dai denti
    for x in 'CLR': c = DATI[f'labbro_giu.{x}'][2]; d = np.linalg.norm((P - c) @ np.stack([O.TESTA_X / .080, O.TESTA_Y / .055, O.TESTA_Z / .040], 1), axis=1); ruba(W, f'labbro_giu.{x}', .60 * (1 - liscio(d, .10, 1.)) * pelle * liscio(r, .205, .228), ['mascella'])
    # --- angoli e guance
    for s in 'LR':
        c = O.ANGOLO_BOCCA[s]; d = np.linalg.norm(P - c, axis=1); ok = np.isin(pz, (0, PZ['cavita_su'], PZ['cavita_giu'])); ruba(W, f'angolo.{s}', .55 * (1 - liscio(d, .006, .060)) * ok, ['testa', 'mascella', 'muso', 'mascella_sopra', 'collo2'])
        c = DATI[f'guancia.{s}'][2]; q = (P - c) @ np.stack([O.TESTA_X / .09, O.TESTA_Y / .070, O.TESTA_Z / .085], 1); ruba(W, f'guancia.{s}', .55 * (1 - liscio(np.linalg.norm(q, axis=1), .10, 1.)) * ok, ['testa', 'mascella', 'collo2', 'collo'])
    # --- la gola: la pelle sotto il mento e il pavimento in fondo alla bocca
    c = DATI['gola'][2]; q = (P - c) @ np.stack([O.TESTA_X / .20, O.TESTA_Y / .19, O.TESTA_Z / .12], 1); ruba(W, 'gola', .62 * (1 - liscio(np.linalg.norm(q, axis=1), .15, 1.)) * pelle * liscio(-(N @ O.TESTA_Z), .0, .6), ['testa', 'mascella', 'collo', 'collo2'])
    fon = pz == PZ['cavita_giu']; ruba(W, 'gola', .75 * liscio(prof, .30, .72) * fon)
    # --- la lingua: si muove come il pavimento della bocca su cui è posata; la parte che là va con la mascella qui passa alle sue quattro ossa
    li = np.where(pz == PZ['lingua'])[0]; W[li] = 0; pav = np.where(pz == PZ['cavita_giu'])[0]; Tp_ = cKDTree(P[pav]); cen = np.array([y for y, _ in O.LINGUA_OSSA]); cen = np.r_[cen[0] + .018, (cen[1:] + cen[:-1]) / 2]; no = ['mascella'] + [f'lingua{i}' for i in range(1, 5)]
    for q in np.unique(prof[li]):
        s_ = li[prof[li] == q]; p = P[s_].mean(0); w = W[pav[Tp_.query(p, k=10)[1]]].mean(0); y = h[s_, 1].mean(); t = np.array([np.interp(-y, -cen, np.eye(5)[k]) for k in range(5)]); ma = w[MA] + w[[IDX[f'labbro_giu.{x}'] for x in 'CLR']].sum(); w[[MA] + [IDX[f'labbro_giu.{x}'] for x in 'CLR']] = 0
        for k in range(5): w[IDX[no[k]]] += ma * t[k]
        W[s_] = w
    # --- le palpebre: il bordo scolpito intorno al bulbo gira attorno al centro dell'occhio
    for s in 'LR':
        c, R = O.OCCHIO[s]; ax = BO.asse_occhio(s); q = P - c; rr = np.linalg.norm(q, axis=1); ruba(W, 'testa', pelle * (1 - liscio(rr, R * 1.5, R * 3.0))); an = np.degrees(np.arccos(np.clip(q @ ax / np.maximum(rr, 1e-9), -1, 1))); e = unit(np.cross(O.TESTA_X * (1 if s == 'L' else -1), O.TESTA_Y)); e = O.TESTA_Z - ax * (O.TESTA_Z @ ax); e = unit(e); lato = (q @ e) / np.maximum(np.linalg.norm(q - np.outer(q @ ax, ax), axis=1), 1e-9)
        # (forza: il bordo che si chiude è tutto quello che sta fuori dal bulbo; la calotta rientrata, dietro, no)
        forza = np.maximum(liscio(an, 43, 49), liscio(rr / R, .92, .98) * (an > 30)) * (1 - liscio(an, 53, 92)) * (1 - liscio(rr, R * 1.25, R * 2.1)) * pelle * (rr > R * .92); ruba(W, f'palpebra_su.{s}', .95 * forza * liscio(lato, -.15, .75)); ruba(W, f'palpebra_giu.{s}', .95 * forza * liscio(-lato, -.15, .75))
        o = pz == PZ[f'occhio.{s}']; W[o] = 0; W[o, IDX[f'occhio.{s}']] = 1; ca = m.extra['calotta'] & (rr < R * .92); W[ca] = 0; W[ca, TE] = 1; m.extra['calotta'] &= ca | (rr > R * 1.3)
        branchie(m, W, N, s)


def branchie(m, W, N, s):
    """ogni lembo si apre dal bordo libero (il solco dietro) verso la cerniera, davanti"""
    P = m.P; k = 1 if s == 'L' else -1; zona = (m.extra['pezzo'] == 0) & (P[:, 1] < -.50) & (P[:, 1] > -.83) & (N[:, 0] * k > -.45) & ((P[:, 0] - .11) * k > .12)
    for i in range(5):
        L = np.array(O.SOLCHI[s][i]); Q = BO.ricampiona(L, 40); T = cKDTree(Q); d, j = T.query(P); t = j / 39.; tg = unit(Q[-1] - Q[0]); av = -O.TESTA_Y - tg * (-O.TESTA_Y @ tg); av = unit(av); u = (P - Q[j]) @ av; w_ = np.linalg.norm(P - Q[j] - np.outer(u, av), axis=1)
        q = liscio(u, -.0005, .0055) * (1 - liscio(u, .008, O.LEMBO + .004)) * liscio(np.sin(np.pi * np.clip(t, 0, 1)), .0, .75) * (1 - liscio(w_, .022, .040)); ruba(W, f'branchia{i + 1}.{s}', .95 * q * zona)


def rigidi(m, W):
    P = m.P; pz = m.extra['pezzo']
    # la striscia della gengiva: fra il labbro e i denti, con l'osso della gengiva in mezzo
    lab, den = m.labbra['lab'], m.labbra['den']; st = np.where(pz == PZ['striscia'])[0]; t = m.extra['striscia_t'][st]; gi = m.extra['giro'][st]; ul, ud = BO.lungo(P[lab]), BO.lungo(P[den])
    def lungo_file(ii, u): return np.stack([np.interp(gi, u, W[ii, k]) for k in range(W.shape[1])], 1)
    wl, wd = lungo_file(lab, ul), lungo_file(den, ud); g = (np.sin(np.pi * t ** 1.18) ** 1.15 * (.30 + .65 * m.extra['bozzo'][st]) * liscio(np.sin(np.pi * gi), .02, .80))[:, None]; e = np.zeros(W.shape[1]); e[IDX['gengiva']] = 1; tt = liscio(t, 0, 1)[:, None]; W[st] = (wl * (1 - tt) + wd * tt) * (1 - g) + e * g
    # i denti in più: ognuno rigido con la gengiva su cui sta (la media dei vertici della cavità più vicini alla sua base). Una media fra la testa e la mascella che
    # si apre accorcerebbe il dente: sopra non si prende niente dalla mascella, sotto niente dalla testa, e la gengiva lì intorno fa lo stesso
    dn = m.extra['dente']; cav = {5: np.where(pz == PZ['cavita_su'])[0], 6: np.where(pz == PZ['cavita_giu'])[0]}; T = {k: cKDTree(P[v]) for k, v in cav.items()}; SU_, GIU_ = [IDX[x] for x in ('testa', 'mascella_sopra', 'muso')], [IDX['mascella']] + [IDX[f'labbro_giu.{x}'] for x in 'CLR']; basi = {d: P[np.where(dn == d)[0][:4]].mean(0) for d in range(1, dn.max() + 1)}
    for k, buone in ((5, SU_), (6, GIU_)):
        b_ = np.array([basi[d] for d in basi if pz[np.where(dn == d)[0][0]] == k]); v = cav[k]; q = 1 - liscio(cKDTree(b_).query(P[v])[0], .014, .040); altre = [i for i in range(W.shape[1]) if i not in buone]; t = W[np.ix_(v, altre)].sum(1) * q; W[np.ix_(v, altre)] *= (1 - q)[:, None]; W[v, buone[0]] += t
    for d in basi:
        s = np.where(dn == d)[0]; k = int(pz[s[0]]); j = cav[k][T[k].query(basi[d], k=6)[1]]; w = W[j].mean(0); x = np.zeros_like(w); x[SU_ if k == 5 else GIU_] = w[SU_ if k == 5 else GIU_]; W[s] = x / x.sum()
    # il tappo del filo tagliato segue il suo bordo
    for x in ('tappo_su', 'tappo_giu'):
        for i in np.where(pz == PZ[x])[0]: j = np.unique(m.F[(m.F == i).any(1)]); j = j[j != i]; W[i] = W[j].mean(0)
    # i denti del modello e gli artigli
    gr = denti_del_modello(m)
    for s in gr: W[s] = W[s].mean(0)
    print('DENTI DEL MODELLO resi rigidi:', len(gr)); m.rigidi = [s for s in gr] + [np.where(dn == d)[0] for d in range(1, dn.max() + 1)]
    for n, p in list(O.DITA.items()) + list(O.DITA_PIEDE.items()):
        p = np.array(p, float); a, b = p[-2], p[-1]; d, t = B.dist_segmento(P, a, b); f, s = n.split('.'); osso = f'{f}3.{s}' if n in O.DITA else n; lung = np.linalg.norm(b - a); dentro = (pz == 0) & (param(P, a, b) > (.12 if n in O.DITA else .3)) & (d < .022 if n in O.DITA else d < .016) & (W[:, IDX[osso]] > .5); W[dentro] = 0; W[dentro, IDX[osso]] = 1; m.rigidi.append(np.where(dentro)[0])


def liscia_senza_rigidi(m, W, F):
    """una sfumatura leggera sulla pelle; denti, artigli, occhi, lingua, palpebre, branchie e i bordi dei tagli non si toccano"""
    q = raggio(m, .40); fermo = ~np.isin(m.extra['pezzo'], (0, PZ['cavita_su'], PZ['cavita_giu'])) | m.extra['calotta'] | (m.extra['taglio_b'] != 0)
    for s in m.rigidi: fermo[s] = True
    q[fermo] = 0; branch = W[:, [IDX[f'branchia{i}.{s}'] for i in range(1, 6) for s in 'LR'] + [IDX[f'palpebra_{x}.{s}'] for x in ('su', 'giu') for s in 'LR']].sum(1); q = np.where(branch > .01, np.minimum(q, .0022), q); V_ = B.fonde(F, m.P, q)(W); V_ = np.clip(V_, 0, None); W = np.where(fermo[:, None], W, V_); return W / W.sum(1, keepdims=True)


def scrivi_prestiti():
    """da quali ossa prende ogni osso che segue la carne (le prime sei), in prestiti.json"""
    import json
    out = {}
    for b, c in PRESTITI.items():
        # chi segue la carne non può seguire un altro che la segue: si passa ai suoi
        c = c.copy()
        for x in SEGUONO:
            if x != b and c[IDX[x]] > 0 and x in PRESTITI: v = c[IDX[x]]; c[IDX[x]] = 0; p = PRESTITI[x].copy(); p[[IDX[y] for y in SEGUONO]] = 0; c += v * p / max(p.sum(), 1e-9)
        c[[IDX[x] for x in SEGUONO]] = 0; o = np.argsort(-c)[:6]; o = [i for i in o if c[i] > .03 * c.sum()]; t = c[o].sum(); out[b] = {NOMI[i]: round(float(c[i] / t), 3) for i in o}
    json.dump(out, open(B.QUI + '/prestiti.json', 'w'), indent=0, ensure_ascii=False); return out


def taglia(W, k=8, soglia=.004):
    """(ossa (n,k), pesi (n,k)): le k più pesanti, somma 1"""
    J = np.argsort(-W, 1)[:, :k]; w = np.take_along_axis(W, J, 1); w[w < soglia] = 0; w /= w.sum(1, keepdims=True); J = np.where(w > 0, J, 0); return J.astype(np.int32), w


if __name__ == '__main__':
    m = BO.costruisci(); W = costruisci(m); pr = scrivi_prestiti(); J, w = taglia(W); q = (w > 0).sum(1); print('OSSA PER VERTICE: media %.2f, massimo %d; con più di 4: %.1f%%' % (q.mean(), q.max(), 100 * (q > 4).mean()), '; somme fuori da 1:', int((np.abs(w.sum(1) - 1) > 1e-6).sum()))
    vuote = [NOMI[i] for i in range(len(NOMI)) if W[:, i].sum() < 1e-3]; print('ossa senza pelle:', vuote)
    BO.salva(m)
    np.savez_compressed(B.LAVORO + '/pesi.npz', J=J, W=w, ossa=np.array(NOMI), rigidi=np.array([np.array(s) for s in m.rigidi if len(s)], dtype=object), intero=W.astype(np.float32))
