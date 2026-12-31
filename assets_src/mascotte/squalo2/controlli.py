"""I controlli sullo scheletro e sui pesi, con i numeri: forma a riposo, somme e quantità dei pesi, volume del corpo nelle pose estreme, area delle
sezioni di carne intorno a ogni giuntura (se una spalla o un ginocchio si schiaccia, qui scende), strappi (lati che si allungano troppo), denti e artigli rigidi. Si lancia dopo pesi.py: python controlli.py"""
import json, sys
import numpy as np
import base as B, ossa as O, bocca as BO, posa as PO, pose as PS

G = O.G; PZ = BO.PEZZI


def volume(P, F):
    """volume chiuso da una superficie (teorema della divergenza)"""
    a = P[F]; return float((a[:, 0] * np.cross(a[:, 1], a[:, 2])).sum() / 6)


def anello(P, F, c, n, fuori=None):
    """il giro di pelle tagliato dal piano (c, n), quello che gira attorno a c: una funzione che dà i suoi punti in una posa. [fuori]: vertici da saltare (le
    braccia, quando si guarda il collo)"""
    h = (P - c) @ n; f = F[(h[F] > 0).any(1) & (h[F] <= 0).any(1)]; pezzi = {}
    for t in f:
        l = [tuple(sorted((int(t[k]), int(t[(k + 1) % 3])))) for k in range(3) if (h[t[k]] > 0) != (h[t[(k + 1) % 3]] > 0)]
        pezzi.setdefault(l[0], []).append(l[1]); pezzi.setdefault(l[1], []).append(l[0])
    giri = []; fatti = set()
    for v in pezzi:
        if v in fatti: continue
        g = [v]; fatti.add(v)
        while True:
            su = [x for x in pezzi[g[-1]] if x not in fatti]
            if not su: break
            g.append(su[0]); fatti.add(su[0])
        if len(g) > 5: giri.append(g)
    def punti(g, Q): i = np.array(g); t = h[i[:, 0]] / (h[i[:, 0]] - h[i[:, 1]]); return Q[i[:, 0]] * (1 - t)[:, None] + Q[i[:, 1]] * t[:, None]
    # il giro giusto: quello che contiene c (angolo intero attorno a c), se no il più vicino
    def attorno(g): p = punti(g, P) - c; e1 = O.unit(np.cross(n, [.3, .5, .81])); e2 = np.cross(n, e1); a = np.arctan2(p @ e2, p @ e1); d = np.diff(np.r_[a, a[0]]); return abs(((d + np.pi) % (2 * np.pi) - np.pi).sum()) > 3
    giri = [g for g in giri if attorno(g)]
    if not giri: return None
    if fuori is not None: giri = [[v for v in g if not (fuori[v[0]] or fuori[v[1]])] for g in giri]
    g = min(giri, key=lambda g: np.linalg.norm(punti(g, P) - c, axis=1).mean()); return lambda Q: punti(g, Q)


def area(p):
    q = p - p.mean(0); return float(np.linalg.norm(np.cross(q, np.roll(q, -1, 0)).sum(0)) / 2)


def sezioni():
    """dove si misura se la carne si schiaccia: {giuntura: ([(punto, normale)], area massima a riposo in dm2)}; oltre quell'area il piano ha preso anche un pezzo del
    corpo accanto (il braccio attaccato al busto) e il giro non si conta"""
    out = {}
    def lungo_osso(a, b, quote): u = O.unit(b - a); return [(a + u * q, u) for q in quote]
    for s in 'LR':
        sp, go, po, an, gi, ca, pi = (G[f'{x}.{s}'] for x in ('spalla', 'gomito', 'polso', 'anca', 'ginocchio', 'caviglia', 'pianta')); me = lambda a, b, c: [(b, O.unit(O.unit(b - a) + O.unit(c - b)))]; m = np.array(O.DITA[f'medio.{s}'][0]); la, lf, lc, ls = (np.linalg.norm(x) for x in (go - sp, po - go, gi - an, ca - gi))
        out[f'spalla {s}'] = lungo_osso(sp, go, np.arange(.12, la - .12, .03)), 12; out[f'gomito {s}'] = lungo_osso(sp, go, (la - .12, la - .08, la - .04)) + me(sp, go, po) + lungo_osso(go, po, (.04, .08, .12)), 9; out[f'polso {s}'] = lungo_osso(go, po, (lf - .09, lf - .06, lf - .03)) + me(go, po, m), 5
        out[f'anca {s}'] = lungo_osso(an, gi, (.10, .14, .18, .22)), 34; out[f'ginocchio {s}'] = lungo_osso(an, gi, (lc - .10, lc - .05)) + me(an, gi, ca) + lungo_osso(gi, ca, (.05, .09)), 13; out[f'caviglia {s}'] = lungo_osso(gi, ca, (ls - .06, ls - .03)), 2.6
    c = ['lombare1', 'lombare2', 'spina', 'dorsale']; out['busto'] = [(G[x], O.unit(G[y] - G[x])) for x, y in zip(c, c[1:] + ['petto'])], 65; av = O.unit(G['testa'] - G['collo']); out['collo'] = [(G['collo'], av), (G['collo2'], av), ((G['collo2'] + G['testa']) / 2, av), (G['testa'], av)], 65; c = ['coda2', 'coda3', 'coda4', 'coda5']; out['coda'] = [(G[x], O.unit(G[y] - G[x])) for x, y in zip(c, c[1:] + ['coda6'])], 30; return out


def tensione(P, Q, F):
    """allungamento massimo e minimo di ogni triangolo"""
    def piano(P):
        a, b = P[F[:, 1]] - P[F[:, 0]], P[F[:, 2]] - P[F[:, 0]]; l = np.linalg.norm(a, axis=1); e = a / np.maximum(l, 1e-12)[:, None]; n = np.cross(a, b); n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-20); f = np.cross(n, e); return np.stack([np.stack([l, 0 * l], 1), np.stack([(b * e).sum(1), (b * f).sum(1)], 1)], 2)
    A, C = piano(P), piano(Q); sv = np.linalg.svd(C @ np.linalg.inv(A), compute_uv=False); return sv[:, 0], sv[:, 1]


def tutto(mesh=None, pesi=None):
    z = np.load(mesh or B.LAVORO + '/mesh.npz'); w = np.load(pesi or B.LAVORO + '/pesi.npz', allow_pickle=True); P, F, mat = z['P'], z['F'], z['mat']; nomi = [str(x) for x in z['nomi']]; J, W = w['J'], w['W']; pz = z['x_pezzo']; R = {}
    # 1. a riposo: ogni vertice del modello approvato è dove era (tranne le calotte degli occhi, che stanno dietro i bulbi)
    g = B.Glb(B.SORGENTE); a = g.j['meshes'][0]['primitives'][0]['attributes']; O_ = B.in_blender(g.acc(a['POSITION']).astype(float)); from scipy.spatial import cKDTree
    corpo = np.unique(F[mat == 0]); d = cKDTree(P[corpo]).query(O_)[0]; occhio = np.min([np.linalg.norm(O_ - c, axis=1) / r for c, r in O.OCCHIO.values()], 0) < 1.2; R['riposo: scarto massimo dal modello (mm)'] = round(float(d[~occhio].max() * 1000), 2); R['riposo: scarto medio (mm)'] = round(float(d[~occhio].mean() * 1000), 3)
    q = B.deforma(P, W, J, PO.risolvi(PO.Posa())); R['riposo: errore della pelle (mm)'] = float(np.abs(q - P).max() * 1000)
    # 2. pesi
    n = (W > 0).sum(1); R['vertici'] = len(P); R['triangoli'] = len(F); R['ossa per vertice: media, massimo'] = [round(float(n.mean()), 2), int(n.max())]; R['vertici con più di 4 ossa (%)'] = round(100 * float((n > 4).mean()), 1); R['somme dei pesi fuori da 1'] = int((np.abs(W.sum(1) - 1) > 1e-6).sum()); R['pesi negativi o non numeri'] = int((~np.isfinite(W)).sum() + (W < 0).sum()); u = np.zeros(len(PO.NOMI)); np.add.at(u, J.ravel(), W.ravel()); R['ossa senza pelle'] = [x for x, y in zip(PO.NOMI, u) if y < 1e-3]
    # la superficie chiusa: pelle, gengiva, cavità (senza lingua, denti e occhi)
    Fc = F[BO.pelle_chiusa(mat, nomi, F, pz)]; e, c = B.lati(Fc); R['lati aperti nella pelle'] = int((c == 1).sum()); V0 = volume(P, Fc); R['volume a riposo (dm3)'] = round(V0 * 1000, 1); pelle = F[mat == 0]; ar = np.linalg.norm(np.cross(P[pelle[:, 1]] - P[pelle[:, 0]], P[pelle[:, 2]] - P[pelle[:, 0]]), axis=1) / 2; lungo = np.max([np.linalg.norm(P[pelle[:, k]] - P[pelle[:, k - 1]], axis=1) for k in range(3)], 0); alto = 2 * ar / lungo; sano = alto > .0012
    br = np.zeros(len(P)); [np.add.at(br, np.where(J[:, k] == PO.IDX[f'{o}.{s}'])[0], W[J[:, k] == PO.IDX[f'{o}.{s}'], k]) for k in range(W.shape[1]) for s in 'LR' for o in ('braccio', 'braccio_torce', 'gomito', 'avambraccio', 'avambraccio_torce', 'polso', 'mano', 'deltoide')]; se = {k: [x for x in (anello(P, Fc, c, n, br > .3 if k == 'collo' else None) for c, n in v) if x and area(x(P)) < mx / 100] for k, (v, mx) in sezioni().items()}; base = {k: [area(x(P)) for x in v] for k, v in se.items()}; R['sezioni misurate'] = {k: len(v) for k, v in se.items()}; el, _ = B.lati(pelle); L0 = np.linalg.norm(P[el[:, 0]] - P[el[:, 1]], axis=1); R['pose'] = {}
    rig = [np.array(x, int) for x in w['rigidi'] if len(x) > 1]; peggio = 0.
    for t, f in PS.TUTTE:
        D = PO.risolvi(f()); q = B.deforma(P, W, J, D); r = {}; r['volume (%)'] = round(100 * (volume(q, Fc) / V0 - 1), 2); g_ = {k: [100 * (area(x(q)) / b - 1) for x, b in zip(v, base[k])] for k, v in se.items()}; k = min(g_, key=lambda k: min(g_[k])); r['sezione che perde di più (%)'] = [k, round(min(g_[k]), 1)]; k = max(g_, key=lambda k: max(g_[k])); r['sezione che cresce di più (%)'] = [k, round(max(g_[k]), 1)]
        L = np.linalg.norm(q[el[:, 0]] - q[el[:, 1]], axis=1); k = L0 > .003; ra = L[k] / L0[k]; r['lati: allungamento 99,9% e massimo'] = [round(float(np.percentile(ra, 99.9)), 2), round(float(ra.max()), 2)]; r['strappi (lato oltre 3 volte e oltre 2,5 cm in più)'] = int(((ra > 3) & (L[k] - L0[k] > .025)).sum()); mx, mn = tensione(P, q, pelle[sano]); r['triangoli: stiro 99%, 99,9%'] = [round(float(x), 2) for x in np.percentile(mx, [99, 99.9])]; r['triangoli: schiaccio 1%'] = round(float(np.percentile(mn, 1)), 2)
        for s in rig:
            s = s[:60]; a_, b_ = P[s][:, None] - P[s][None], q[s][:, None] - q[s][None]; peggio = max(peggio, float(np.abs(np.linalg.norm(a_, axis=2) - np.linalg.norm(b_, axis=2)).max()))
        r['non numeri'] = int((~np.isfinite(q)).sum()); R['pose'][t] = r; r['sezioni'] = {k: [round(x, 1) for x in v] for k, v in g_.items()}
    R['pezzi rigidi (denti, artigli)'] = len(rig); R['pezzi rigidi: deformazione massima (mm)'] = round(peggio * 1000, 4); return R


def rileggi(f, D):
    """Rilegge il GLB scritto da esporta.py --pose con conti suoi (nodi, chiavi dell'animazione, matrici di legame, pesi) e lo confronta con le pose
    calcolate: lo scarto massimo di un vertice in ogni posa (mm)"""
    g = B.Glb(f); j = g.j; no = j['nodes']; sk = j['skins'][0]; pr = j['meshes'][0]['primitives']; v = np.load(B.LAVORO + '/mappa.npz')['v']; pre = lambda n: np.concatenate([g.acc(p['attributes'][n]) for p in pr]); X = pre('POSITION').astype(float); JJ = np.c_[pre('JOINTS_0'), pre('JOINTS_1')].astype(int); WW = np.c_[pre('WEIGHTS_0'), pre('WEIGHTS_1')].astype(float); ib = g.acc(sk['inverseBindMatrices']).reshape(-1, 4, 4).transpose(0, 2, 1).astype(float); padre = {c: i for i, n in enumerate(no) for c in n.get('children', [])}
    z = np.load(B.LAVORO + '/mesh.npz'); w = np.load(B.LAVORO + '/pesi.npz', allow_pickle=True); an = j['animations'][0]; out = [round(float(np.abs(WW.sum(1) - 1).max()), 6)]
    for k, d in enumerate(D):
        t = {i: dict(translation=n.get('translation', [0, 0, 0]), rotation=n.get('rotation', [0, 0, 0, 1]), scale=n.get('scale', [1, 1, 1])) for i, n in enumerate(no)}
        for c in an['channels']: t[c['target']['node']][c['target']['path']] = g.acc(an['samplers'][c['sampler']]['output'])[k]
        M = {}
        def mondo(i):
            if i not in M: x = np.eye(4); x[:3, :3] = B.da_quat(t[i]['rotation']) * np.array(t[i]['scale'], float); x[:3, 3] = t[i]['translation']; M[i] = mondo(padre[i]) @ x if i in padre else x
            return M[i]
        A = np.array([mondo(i) for i in sk['joints']]) @ ib; q = B.deforma(X, WW, JJ, A); a = B.in_gltf(B.deforma(z['P'], w['W'], w['J'], d))[v]; out.append(round(float(np.linalg.norm(q - a, axis=1).max() * 1000), 3))
    return out


if __name__ == '__main__':
    import os
    f = B.LAVORO + '/mostro_squalo_A2_pose.glb'
    if '--glb' in sys.argv: print('GLB riletto: errore sulla somma dei pesi, poi scarto massimo per posa (mm), la prima è il riposo:', rileggi(f, [PO.risolvi(PO.Posa())] + [PO.risolvi(x()) for _, x in PS.TUTTE])); sys.exit()
    R = tutto(); json.dump(R, open(B.LAVORO + '/controlli.json', 'w'), indent=1, ensure_ascii=False)
    for k, v in R.items():
        if k != 'pose': print(f'{k}: {v}')
    print(f"{'posa':34s} {'volume%':>8s} {'perde di più':>20s} {'si gonfia':>20s} {'lato 99,9/max':>14s} {'strappi':>7s} {'stiro 99/99,9':>14s} {'schiaccio 1%':>12s}")
    for t, r in R['pose'].items(): v = list(r.values()); print(f"{t:34s} {v[0]:8.2f} {v[1][0] + ' ' + str(v[1][1]):>20s} {v[2][0] + ' ' + str(v[2][1]):>20s} {str(v[3][0]) + ' / ' + str(v[3][1]):>14s} {v[4]:7d} {str(v[5][0]) + ' / ' + str(v[5][1]):>14s} {v[6]:12.2f}")
