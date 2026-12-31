"""Gli strumenti per animare lo squalo: piste di chiavi, molle, urti, appoggi di mani e piedi che non scivolano, il corpo che porta la bocca dove
si vuole, coda, pinne e masse molli che arrivano dopo. Da qui escono, fotogramma per fotogramma, una Posa (posa.py) e le matrici di tutte le ossa.

Si lavora per colonne: ogni grandezza è un vettore lungo quanto la scena (un valore per fotogramma, FPS al secondo), così filtri e molle sono una
riga sola. Assi del modello: x verso la sua sinistra, y indietro (lui guarda verso -y), z su; metri, gradi, secondi. Lo usa risveglio.py."""
import numpy as np
import base as B, ossa as O, posa as PO
from base import liscio
from ossa import V, G, unit
from posa import IDX, TESTE, DITA_MANO, OSSA_DITO, PALMO, YMANO, Posa, attorno, attorno_pos, punto

FPS = 60


def tempo(fine): return np.arange(int(round(fine * FPS)) + 1) / FPS


# ------------------------------------------------------------------ piste, molle, urti, rumore
def pista(T, *chiavi):
    """valori nel tempo da chiavi (t, valore[, modo]); il valore può essere un numero o una terna. Fra le chiavi una curva senza gobbe. Modi della chiave:
    'f' si ferma lì; 'u' ci arriva accelerando e si ferma di colpo (un urto; 'u1.5': a una volta e mezza la velocità media del tratto); 'p' parte di scatto;
    'l' dritta; 's' resta fermo fino alla chiave dopo"""
    ch = sorted(chiavi, key=lambda c: c[0]); t = np.array([c[0] for c in ch], float); v = np.array([c[1] for c in ch], float); uno = v.ndim == 1; v = v.reshape(len(ch), -1); modo = [c[2] if len(c) > 2 else 'a' for c in ch]; n = len(ch)
    if n == 1: out = np.repeat(v, len(T), 0); return out[:, 0] if uno else out
    h = np.maximum(np.diff(t), 1e-6)[:, None]; d = np.diff(v, axis=0) / h; m = np.zeros_like(v)
    for i in range(1, n - 1): a, b = d[i - 1], d[i]; w1, w2 = 2 * h[i] + h[i - 1], h[i] + 2 * h[i - 1]; k = a * b > 0; m[i] = np.where(k, (w1 + w2) / (w1 / np.where(k, a, 1) + w2 / np.where(k, b, 1)), 0)
    en, us = m.copy(), m.copy()
    for i, q in enumerate(modo):
        p, s = (d[i - 1] if i else 0 * v[0]), (d[i] if i < n - 1 else 0 * v[0])
        if q == 'f': en[i] = us[i] = 0
        elif q == 'l': en[i], us[i] = p, s
        elif q[0] == 'u': en[i], us[i] = float(q[1:] or 2.3) * p, 0
        elif q[0] == 'p': en[i], us[i] = 0, float(q[1:] or 2.3) * s
    i = np.clip(np.searchsorted(t, T, 'right') - 1, 0, n - 2); x = np.clip((T - t[i]) / h[i, 0], 0, 1)[:, None]; H = h[i]
    out = v[i] * (1 + 2 * x) * (1 - x) ** 2 + H * us[i] * x * (1 - x) ** 2 + v[i + 1] * x * x * (3 - 2 * x) + H * en[i + 1] * x * x * (x - 1); fermo = np.array([q == 's' for q in modo])[i] & (T < t[i + 1]); out[fermo] = v[i[fermo]]
    return out[:, 0] if uno else out


def molla(X, f, z, relativo=False, sotto=4):
    """insegue X (n, k) come una massa su una molla: f in Hz, z lo smorzamento (1: senza rimbalzo). relativo: lo smorzatore è attaccato alla base (carne sul
    corpo: nessun ritardo se il moto è uniforme); se no è fermo nel mondo (qualcosa che arriva dopo)"""
    uno = np.ndim(X) == 1; X = np.asarray(X, float).reshape(len(X), -1); w = 2 * np.pi * f; dt = 1 / FPS / sotto; y = X[0].copy(); vy = np.zeros_like(y); out = np.empty_like(X); out[0] = y
    for i in range(1, len(X)):
        d = X[i] - X[i - 1]; vb = d * FPS if relativo else 0.
        for s in range(1, sotto + 1): vy = vy + dt * (w * w * (X[i - 1] + d * s / sotto - y) - 2 * z * w * (vy - vb)); y = y + dt * vy
        out[i] = y
    return out[:, 0] if uno else out


def anticipa(X, s):
    """la stessa curva [s] secondi prima (negativo: dopo)"""
    k = np.arange(len(X)) + s * FPS; X = np.asarray(X, float); f = np.arange(len(X)); return np.interp(k, f, X) if X.ndim == 1 else np.stack([np.interp(k, f, X[:, i]) for i in range(X.shape[1])], 1)


def morbido(X, s):
    """media pesata su [s] secondi (toglie gli spigoli)"""
    from scipy.ndimage import gaussian_filter1d
    return gaussian_filter1d(np.asarray(X, float), s * FPS, axis=0, mode='nearest')


def colpi(T, eventi, f, z):
    """la risposta a una serie di urti [(t, forza)]: parte di scatto, arriva a [forza] e si smorza rimbalzando"""
    w = 2 * np.pi * f; wd = w * np.sqrt(1 - z * z); t1 = np.arctan2(wd, z * w) / wd; mx = np.exp(-z * w * t1) * np.sin(wd * t1); out = np.zeros(len(T))
    for t, a in eventi: x = np.maximum(T - t, 0); out += a * np.exp(-z * w * x) * np.sin(wd * x) / mx
    return out


def rumore(T, f, seme, k=1):
    """un tremolio liscio fra -1 e 1, [f] cambi al secondo; k colonne"""
    from scipy.interpolate import CubicSpline
    n = int(np.ceil((T[-1] - T[0]) * f)) + 6; r = np.random.default_rng(seme).uniform(-1, 1, (n, k)); out = CubicSpline(np.arange(n), r, axis=0)((T - T[0]) * f + 1.5); return out[:, 0] if k == 1 else out


def finestra(T, a, b, c, d): return liscio(T, a, b) * (1 - liscio(T, c, d))


def carico(T, appoggi, prende=.10, lascia=.16):
    """quanto peso regge un arto (0-1): sale appena tocca, scende prima di staccarsi"""
    out = np.zeros(len(T))
    for a, b in appoggi: out = np.maximum(out, (liscio(T, a, a + prende) if a > T[0] else 1.) * (1 - liscio(T, b - lascia, b) if b < T[-1] else 1.) * ((T >= a) & (T <= b)))
    return out


# ------------------------------------------------------------------ il tronco, tutti i fotogrammi insieme
def tre(r):
    """rotazioni (n, 3, 3) da angoli (n, 3) in gradi: prima attorno a x, poi a y, poi a z"""
    a = np.radians(np.asarray(r, float)); c, s = np.cos(a), np.sin(a); cx, cy, cz, sx, sy, sz = c[..., 0], c[..., 1], c[..., 2], s[..., 0], s[..., 1], s[..., 2]
    return np.stack([np.stack([cz * cy, cz * sy * sx - sz * cx, cz * sy * cx + sz * sx], -1), np.stack([sz * cy, sz * sy * sx + cz * cx, sz * sy * cx - cz * sx], -1), np.stack([-sy, cy * sx, cy * cx], -1)], -2)


CATENA = ('lombare1', 'lombare2', 'spina', 'dorsale', 'petto', 'collo', 'collo2', 'testa')
_FIATO = (0, 0, -.8, -1.2, -1., 1.2, 1.2, .6)
BACINO0 = TESTE[IDX['bacino']]; BOCCA = (G['bocca'] * .55 + G['mento'] * .45)        # la bocca come la segue la camera della scena (il mento non conta qui: è rigido con la testa)
GRADI = ('dx', 'dy', 'dz', 'busto_x', 'busto_y', 'busto_z', 'collo', 'allunga', 'testa_x', 'testa_y', 'testa_z')
# quanto volentieri si usa ogni grado di libertà per portare la bocca al posto giusto (m, gradi)
VOGLIA = dict(dx=.05, dy=.10, dz=.04, busto_x=8., busto_y=3., busto_z=9., collo=9., allunga=.012, testa_x=300., testa_y=300., testa_z=300.)


class Corpo:
    """i comandi del tronco, per colonne: bacino (posizione dell'osso nel mondo), giro (dove guarda il corpo), bacino_rot (beccheggio, rollio), busto, testa, collo"""
    def __init__(s, T):
        n = len(T); s.T = T; s.n = n; s.bacino = np.tile(BACINO0, (n, 1)).astype(float); s.giro = np.zeros(n); s.bacino_rot = np.zeros((n, 3)); s.busto = np.zeros((n, 3)); s.testa = np.zeros((n, 3)); s.collo = np.zeros(n); s.allunga = np.zeros(n); s.respiro = np.zeros(n); s.dritta = np.ones(n)

    def radice(s):
        Rz = tre(np.stack([0 * s.giro, 0 * s.giro, s.giro], 1)); return s.bacino * V(1, 1, 0) - np.einsum('nij,j->ni', Rz, BACINO0 * V(1, 1, 0)), Rz

    def ossa(s, q=None):
        """{osso: (R, t)} di radice, bacino, schiena, collo e testa; q: aggiunte ai gradi di libertà (n, 11)"""
        q = np.zeros((s.n, len(GRADI))) if q is None else q; r, Rz = s.radice(); r = r + np.c_[q[:, :2], np.zeros(s.n)]; out = {'radice': (Rz, r)}
        def fk(b, padre, R, t): Rp, tp = out[padre]; h = TESTE[IDX[b]]; out[b] = (Rp @ R, np.einsum('nij,nj->ni', Rp, h - np.einsum('nij,j->ni', R, h) + t) + tp)
        z = np.zeros(s.n); fk('bacino', 'radice', tre(s.bacino_rot), np.stack([z, z, s.bacino[:, 2] - BACINO0[2] + q[:, 2]], 1)); bu = s.busto + q[:, 3:6]; te = s.testa + q[:, 8:11]; co = s.collo + q[:, 6]; al = s.allunga + q[:, 7]; pa = 'bacino'
        for i, b in enumerate(CATENA):
            qu = (.18, .20, .22, .22, .18, .32, .32, .36)[i]; a = (bu if i < 5 else te) * qu; a = a + np.stack([_FIATO[i] * s.respiro, z, z], 1); R = tre(a); t = np.zeros((s.n, 3))
            if b == 'testa': R = R @ tre(np.stack([z, -9.1 * s.dritta, z], 1))
            if b in ('collo', 'collo2'): R = tre(np.stack([co, z, z], 1)) @ R
            if b in ('collo2', 'testa'): t[:, 1] = -al / 2
            fk(b, pa, R, t); pa = b
        return out

    def bocca(s, o=None): R, t = (o or s.ossa())['testa']; return np.einsum('nij,j->ni', R, BOCCA) + t

    def guarda(s, giro, giu, rollio, bocca=None, peso=None, voglia=None, giri=14, arti=()):
        """gira la testa perché nel mondo guardi verso [giro] (gradi, 0 = verso il giocatore, + verso la sua sinistra), col muso abbassato di [giu] e inclinata di
        [rollio]; se c'è [bocca] (n, 3), schiena, collo e bacino portano la bocca lì (quanto conta: [peso], 0-1), ognuno per quanto gli è comodo. [arti]: elenco di
        (osso, punto dell'attacco a riposo (n, 3), dove deve arrivare (n, 3), lunghezza massima, peso (n)): il corpo si sposta quanto serve perché ci arrivino"""
        z = np.zeros(s.n); Rt = tre(np.stack([z, z, z + giro], 1)) @ tre(np.stack([z + giu, z, z], 1)) @ tre(np.stack([z, z + rollio, z], 1)) @ tre(np.stack([z, z - 9.1, z], 1)); vo = np.array([dict(VOGLIA, **(voglia or {}))[k] for k in GRADI], float); nd = len(vo); q = np.zeros((s.n, nd)); pe = z if bocca is None else z + (1. if peso is None else peso)
        def res(q):
            o = s.ossa(q); R, t = o['testa']; E = R @ np.transpose(Rt, (0, 2, 1)); w = np.stack([E[:, 2, 1] - E[:, 1, 2], E[:, 0, 2] - E[:, 2, 0], E[:, 1, 0] - E[:, 0, 1]], 1) / 2; sn = np.linalg.norm(w, axis=1); c = (np.trace(E, axis1=1, axis2=2) - 1) / 2; an = np.arctan2(sn, c); w = w * (an / np.maximum(sn, 1e-9))[:, None]
            corti = [_oltre(np.linalg.norm(np.einsum('nij,nj->ni', o[b][0], a) + o[b][1] - c, axis=1) - mx) for b, a, c, mx, pes in arti]
            return np.column_stack([w, (np.einsum('nij,j->ni', R, BOCCA) + t - bocca) if bocca is not None else np.zeros((s.n, 3))] + corti)
        passo = np.array([.05, .05, .05, 9, 9, 9, 7, .02, 25, 25, 25])                       # quanto si può spostare in un giro
        for g in range(giri):
            r0 = res(q); m = r0.shape[1]; J = np.empty((s.n, m, nd))
            for j in range(nd): e = np.zeros(nd); e[j] = .002 if j in (0, 1, 2, 7) else .1; J[:, :, j] = (res(q + e) - r0) / e[j]
            JW = J * vo ** 2; A = np.einsum('nij,nkj->nik', JW, J); lam = np.zeros((s.n, m)); lam[:, :3] = 1e-4; lam[:, 6:] = 4e-5; Ad = A[:, range(m), range(m)][:, 6:]; pa_ = np.stack([a[4] for a in arti], 1) if arti else np.zeros((s.n, 0)); lam[:, 6:] += np.where(pa_ > 1e-3, np.maximum(Ad, 2e-4) * (1 - pa_) / np.maximum(pa_, 1e-3), 1e6); tip = np.trace(A[:, 3:6, 3:6] - A[:, 3:6, :3] @ np.linalg.solve(A[:, :3, :3] + np.eye(3) * 1e-5, A[:, :3, 3:6]), axis1=1, axis2=2) / 3 + 1e-9; lam[:, 3:6] = (tip * (1 - pe) / np.maximum(pe, 1e-6) + 1e-5)[:, None]; A[:, range(m), range(m)] += lam
            b = np.einsum('nij,nj->ni', J, q) - r0; dq = np.einsum('nji,nj->ni', JW, np.linalg.solve(A, b[..., None])[..., 0]) - q; q = q + dq * np.minimum(1, 1 / np.maximum(np.abs(dq / passo).max(1), 1e-9))[:, None] * (1. if g < 8 else .6)
        s.bacino = s.bacino + q[:, :3]; s.busto = s.busto + q[:, 3:6]; s.collo = s.collo + q[:, 6]; s.allunga = s.allunga + q[:, 7]; s.testa = s.testa + q[:, 8:11]; s.scarto = res(np.zeros((s.n, nd))); return s


def _oltre(x, r=.02):
    """di quanto si passa il limite (0 prima, dolce attorno)"""
    return r * np.logaddexp(0, x / r)


def spalla(lato, clav):
    """dove sta l'attacco del braccio, rispetto al petto a riposo, con la clavicola girata di clav (n, 3)"""
    k = 1 if lato == 'L' else -1; c = TESTE[IDX[f'clavicola.{lato}']]; z = np.zeros(len(clav)); R = tre(np.stack([z, z, -k * clav[:, 0]], 1)) @ tre(np.stack([z, -k * clav[:, 1], z], 1)) @ tre(np.stack([clav[:, 2], z, z], 1)); return np.einsum('nij,j->ni', R, G[f'spalla.{lato}'] - c) + c


BRACCIO = {x: np.linalg.norm(G[f'gomito.{x}'] - G[f'spalla.{x}']) + np.linalg.norm(G[f'polso.{x}'] - G[f'gomito.{x}']) for x in 'LR'}; GAMBA = {x: np.linalg.norm(G[f'ginocchio.{x}'] - G[f'anca.{x}']) + np.linalg.norm(G[f'caviglia.{x}'] - G[f'ginocchio.{x}']) for x in 'LR'}


def volo(t, t0, p0, t1, p1, T, rif, arriva=.94):
    """il cammino in piano di un arto in aria: va col corpo ([rif], la sua strada (n, 2)) e intanto passa da dietro ad avanti, o il contrario; si stacca e arriva
    fermo rispetto al pavimento (arriva: a che punto del volo è già sopra il posto)"""
    r = lambda x: np.stack([np.interp(x, T, rif[:, i]) for i in (0, 1)], -1); v = lambda x: (r(x + .02) - r(x - .02)) / .04; tf = t0 + (t1 - t0) * arriva; H = tf - t0; u = np.clip((t - t0) / H, 0, 1)[:, None]; a, b = p0 - r(t0), p1 - r(tf); va, vb = -v(t0), -v(tf)
    h = a * (1 + 2 * u) * (1 - u) ** 2 + H * va * u * (1 - u) ** 2 + b * u * u * (3 - 2 * u) + H * vb * u * u * (u - 1); return np.where((t < tf)[:, None], r(t) + h, p1)


# ------------------------------------------------------------------ le mani
RIPOSO_DITA = {'L': (14., 30., 34.), 'R': (12., 32., 36.)}; ARTIGLIO = .26             # dal polso alla punta degli artigli con la mano appoggiata


def _arco(t, t0, D, di): u = np.clip((t - t0) / (D * .94), 0, 1); return np.outer(16 * u * u * (1 - u) ** 2, di)


def _slitta(a, t):
    """di quanto è già scivolato l'appoggio [a] all'istante t"""
    if a['slitta'] is None: return np.zeros(3)
    t0, t1, dx, dy = a['slitta']; u = float(np.clip((t - t0) / (t1 - t0), 0, 1)); return V(dx, dy, 0) * u * (2 - u)


def direzione(giro, giu=0.):
    """un verso nel mondo: giro in gradi (0 = verso il giocatore, + verso la sua sinistra), giù in gradi"""
    g, e = np.radians(giro), np.radians(giu); return np.stack(np.broadcast_arrays(np.sin(g) * np.cos(e), -np.cos(g) * np.cos(e), -np.sin(e)), -1)


def punte(s, M, ang, ap):
    """le punte degli artigli nel mondo: M la D della mano, ang = angoli_dita(...)"""
    out = {}
    for f in DITA_MANO[s]:
        D = M
        for b, R in zip(OSSA_DITO[f, s], PO._giri(s, f, *ang[f], ap)): D = D @ attorno(R, TESTE[IDX[b]])
        out[f] = punto(D, np.array(O.DITA[f'{f}.{s}'][4]))
    return out


def dito_fermo(s, f, M, c, ap, qui):
    """gli angoli del dito [f] (con quanto si scosta di lato) perché la punta dell'artiglio stia in [qui] (mondo) con la mano in M: si piega in mezzo quanto serve
    alla distanza, poi gira alla base in su o in giù, poi di lato"""
    k = OSSA_DITO[f, s]; t = [TESTE[IDX[b]] for b in k]; punta = np.array(O.DITA[f'{f}.{s}'][4]); ax = [PO.ASSI[b][:, 0] for b in k]; r = PO.PIEGA[f'{f}.{s}']; p1, p2, p3 = t[1] - t[0], t[2] - t[1], punta - t[2]; v = M[:3, :3].T @ (qui - punto(M, t[0])); d = np.linalg.norm(v); n = PALMO[s]
    def tesa(x): return p1 + B.rot(ax[1], c[1] + x - r[1]) @ (p2 + B.rot(ax[2], c[2] + .6 * x - r[2]) @ p3)
    a, b = -c[1] - 6., 62.
    if np.linalg.norm(tesa(a)) <= d: x = a
    elif np.linalg.norm(tesa(b)) >= d: x = b
    else:
        for _ in range(18):
            x = (a + b) / 2
            if np.linalg.norm(tesa(x)) > d: a = x
            else: b = x
    u = tesa(x); a0 = ax[0]; par = a0 * (a0 @ u); k1, k2, k0 = n @ (u - par), n @ np.cross(a0, u), n @ par - n @ v; ro = np.hypot(k1, k2); fi = np.degrees(np.arctan2(k2, k1)); d_ = np.degrees(np.arccos(np.clip(-k0 / max(ro, 1e-9), -1, 1))); g = min(((fi + e * d_ + 180) % 360 - 180 for e in (1, -1)), key=lambda g: abs(g + r[0] - c[0]))
    u = B.rot(a0, g) @ u; u, w = u - n * (u @ n), v - n * (v @ n); la = np.degrees(np.arctan2(np.cross(u, w) @ n, u @ w)); base = -(1 if s == 'L' else -1) * ap * PO.VENTAGLIO[s][f]; return (r[0] + g, c[1] + x, c[2] + .6 * x, float(np.clip(la - base, -26, 26)))


class Mano:
    """una mano lungo la scena: appoggi (gli artigli piantati, fermi) a terra o su una parete, e in mezzo i voli, con o senza punti di passaggio"""
    def __init__(s, lato): s.l = lato; s.k = 1 if lato == 'L' else -1; s.app = []; s.vie = []

    def terra(s, t0, t1, x, y, giro=None, su=.15, e=(8., 24.), rollio=0., curva=None, apre=None, alto=.12, sfalsa=.05, limpa=20., pollice=(0, 14, 20), picchia=1.6, parete=None, slitta=None, arco=(0., 0.)):
        """appoggiata da t0 a t1: il polso in (x, y), le dita verso [giro]; e: quanto le dita pendono in giù quando arriva e quando si stacca (il polso si alza e gira
        sugli artigli); alto: quanto passano alti gli artigli nel volo che la porta qui; limpa: quanto la mano penzola in volo; sfalsa: gli artigli toccano uno dopo
        l'altro in tanti s; picchia: quanto arriva veloce. parete: (origine, assi) al posto del pavimento, per esempio MURO_DX. slitta:
        (comincia, finisce, dx, dy): sul bagnato la mano intera scivola di tanto. arco: di quanto il volo che la porta qui si allarga a metà (dx, dy),
        per girare attorno a qualcosa"""
        s.app.append(dict(t0=t0, t1=t1, x=x, y=y, giro=s.k * 8. if giro is None else giro, su=su, e=e, rollio=rollio, curva=curva or {'L': (8., 24., 34.), 'R': (5., 26., 36.)}[s.l], apre=apre if apre is not None else {'L': 10., 'R': 12.}[s.l], alto=alto, sfalsa=sfalsa, limpa=limpa, pollice=pollice, picchia=picchia, parete=parete, slitta=slitta, arco=arco)); return s

    def aria(s, t, dove, dita, palmo, curva=None, apre=4., modo='a', pollice=20.):
        """un punto di passaggio in aria: il polso in [dove], le dita verso [dita], il palmo verso [palmo] (mondo)"""
        s.vie.append((t, np.array(dove, float), np.array(dita, float), np.array(palmo, float), np.array((*(curva or RIPOSO_DITA[s.l]), 0.), float), apre, modo, pollice)); return s

    def appoggi(s): return [(a['t0'], a['t1']) for a in s.app]

    def _posa(s, a, e): c = np.cos(np.radians(e)); g = np.radians(a['giro']); r = np.radians(a['rollio']); return V(np.sin(g) * c, -np.cos(g) * c, -np.sin(np.radians(e))), V(np.sin(r) * np.cos(g), np.sin(r) * np.sin(g), -np.cos(r)), a['su'] + ARTIGLIO * (np.sin(np.radians(e)) - np.sin(np.radians(8.)))

    def _arriva(s, a):
        """la mano appena appoggiata: (angoli delle dita, apertura del pollice, dove stanno le punte); nello spazio della sua parete"""
        di, pa, z = s._posa(a, a['e'][0]); p = Posa(); p.chiudi(s.l, *a['curva'], **({'pollice': a['pollice']} if s.l == 'R' else {})); p.a_terra = {s.l: (0., .004)}; p.apre[s.l] = a['apre']; M = attorno_pos(PO.giro_mano(s.l, di, pa), G[f'polso.{s.l}'], V(a['x'], a['y'], z)); ang = PO.angoli_dita(p, s.l, M); return {f: (*ang[f][0], 0.) for f in ang}, ang.get('pollice', (0, 0.))[1], punte(s.l, M, ang, a['apre'])

    def _regge(s, a, e, ang, poll, qui, alza):
        """(polso, dita, palmo, angoli) mentre regge: le dita si piegano quanto basta perché le punte restino in [qui]"""
        di, pa, z = s._posa(a, e); e0 = a['e'][0]; av = V(np.sin(np.radians(a['giro'])), -np.cos(np.radians(a['giro'])), 0); w = V(a['x'], a['y'], z) + av * ARTIGLIO * (np.cos(np.radians(e0)) - np.cos(np.radians(e))); M = attorno_pos(PO.giro_mano(s.l, di, pa), G[f'polso.{s.l}'], w); out = {}
        for f in DITA_MANO[s.l]: out[f] = ang[f] if f == 'pollice' else dito_fermo(s.l, f, M, ang[f], a['apre'], qui[f] + V(0, 0, alza.get(f, 0.)))
        if a['parete'] is not None: o, Q = a['parete']; w, di, pa = o + Q @ w, Q @ di, Q @ pa
        return w, di, pa, out

    def _bassa(s, i):
        """di quanto la punta più bassa sta sotto il polso (fotogramma i)"""
        M = attorno_pos(PO.giro_mano(s.l, s.dita[i], s.palmo[i]), G[f'polso.{s.l}'], V(0, 0, 0)); q = punte(s.l, M, {f: (s.ang[i, h], s.poll[i]) for h, f in enumerate(DITA_MANO[s.l])}, s.apre[i]); return min(x[2] for x in q.values())

    def calcola(s, T, rif=None):
        n = len(T); L = s.l; nf = len(DITA_MANO[L]); A = sorted(s.app, key=lambda a: a['t0']); s.dove, s.dita, s.palmo = np.zeros((n, 3)), np.zeros((n, 3)), np.zeros((n, 3)); s.ang = np.zeros((n, nf, 4)); s.poll = np.zeros(n); s.apre = np.zeros(n); s.giu = np.zeros(n, bool); capi = []
        for a in A:
            i = np.where((T >= a['t0'] - 1e-9) & (T <= a['t1'] + 1e-9))[0]; d = a['t1'] - a['t0']; e0, e1 = a['e']; e = pista(T, (a['t0'], e0, 'f'), (a['t0'] + min(.07, d * .2), e0 - 2.5, 'f'), (a['t1'] - min(.34, d * .5), e0 + (e1 - e0) * .12), (a['t1'], e1)) if d > .02 else np.full(n, e0); ang0, po0, qui = s._arriva(a)
            for j in i:
                # gli artigli arrivano uno dopo l'altro
                al = {f: .035 * float(1 - liscio(T[j] - a['t0'], 0, a['sfalsa'] * (h + 1) / nf + 1e-3)) for h, f in enumerate(DITA_MANO[L] if L == 'R' else DITA_MANO[L][::-1])} if a['t0'] > T[0] and T[j] - a['t0'] < a['sfalsa'] + .02 else {}
                w, di, pa, ang = s._regge(a, e[j], ang0, po0, qui, al); w = w + _slitta(a, T[j]); s.dove[j], s.dita[j], s.palmo[j] = w, di, pa; s.ang[j] = [ang[f] for f in DITA_MANO[L]]; s.poll[j] = po0; s.apre[j] = a['apre']; s.giu[j] = True
            if len(i): capi.append((T[i[0]], T[i[-1]], i[0], i[-1], a))
        # i voli: fra un appoggio e l'altro (e prima del primo, dopo l'ultimo), passando per i punti dati
        tr = [(None, capi[0])] + list(zip(capi[:-1], capi[1:])) + [(capi[-1], None)] if capi else [(None, None)]
        for a, b in tr:
            t0 = a[1] if a else -9.; t1 = b[0] if b else 1e9; k = np.where((T > t0) & (T < t1))[0]
            if not len(k): continue
            vie = [v for v in s.vie if t0 < v[0] < t1]; D = t1 - t0; ch = {x: [] for x in ('xy', 'z', 'di', 'pa', 'an', 'ap', 'po')}; passo = a and b and not vie and a[4]['parete'] is None and b[4]['parete'] is None; dito = lambda c: np.tile(np.array((*c, 0.), float), (nf, 1)).ravel()
            def capo(t, i, m='f'): ch['xy'].append((t, s.dove[i, :2], m)); ch['z'].append((t, s.dove[i, 2], m)); ch['di'].append((t, s.dita[i], m)); ch['pa'].append((t, s.palmo[i], m)); ch['an'].append((t, s.ang[i].ravel(), m)); ch['ap'].append((t, s.apre[i], m)); ch['po'].append((t, s.poll[i], m))
            if a: capo(t0, a[3])
            for t, w, di, pa, cu, ap, m, po in vie: ch['xy'].append((t, w[:2], m)); ch['z'].append((t, w[2], m)); ch['di'].append((t, unit(di), m)); ch['pa'].append((t, unit(pa), m)); ch['an'].append((t, np.tile(cu, nf), m)); ch['ap'].append((t, ap, m)); ch['po'].append((t, po, m))
            if b:
                bb = b[4]; w1 = s.dove[b[2]]; pic = f"u{bb['picchia']}"
                if passo:                                                             # il passo: si stacca, la mano penzola, si apre, picchia
                    g0, g1 = a[4]['giro'], bb['giro']; e0 = a[4]['e'][1]
                    ch['di'] += [(t0 + .42 * D, direzione(g0 + .42 * (g1 - g0), e0 + bb['limpa'])), (t0 + .86 * D, direzione(g1, -4.))]; ch['an'] += [(t0 + .42 * D, dito((16, 38, 44))), (t0 + .84 * D, dito((-8, 16, 28)))]; ch['ap'] += [(t0 + .30 * D, 2.), (t0 + .82 * D, bb['apre'] + 5.)]
                capo(t1, b[2])
                if bb['parete'] is None: ch['z'][-1] = (t1, w1[2], pic)
                else: ch['xy'][-1] = (t1, w1[:2], pic)
            f = {x: pista(T[k], *c) for x, c in ch.items()}; s.dove[k] = np.c_[f['xy'], f['z']]; s.dita[k] = f['di'] / np.linalg.norm(f['di'], axis=1, keepdims=True); s.palmo[k] = f['pa'] / np.linalg.norm(f['pa'], axis=1, keepdims=True); s.ang[k] = f['an'].reshape(-1, nf, 4); s.apre[k] = f['ap']; s.poll[k] = f['po']
            # gli artigli restano sopra il pavimento: nel passo il polso sta tanto più su quanto la mano penzola
            sotto = np.array([s._bassa(i) for i in k])
            if passo and rif is not None: s.dove[k, :2] = volo(T[k], t0, s.dove[a[3], :2], t1, w1[:2], T, rif) + _arco(T[k], t0, D, bb['arco'])
            if passo: s.dove[k, 2] = pista(T[k], (t0, -.004, 'f'), (t0 + .42 * D, bb['alto']), (t0 + .68 * D, bb['alto'] * .84), (t1, -.004, pic)) - sotto
            else: s.dove[k, 2] = np.maximum(s.dove[k, 2], -.002 - sotto)
        s.carico = carico(T, s.appoggi()); return s

    def metti(s, p, i, gomito):
        p.mano(s.l, s.dove[i], gomito=gomito, dita=s.dita[i], palmo=s.palmo[i])
        for h, f in enumerate(DITA_MANO[s.l]): p.dita[f'{f}.{s.l}'] = tuple(s.ang[i, h])
        p.apre[s.l] = float(s.apre[i])
        if s.l == 'R': p.pollice = float(s.poll[i])


# una parete al posto del pavimento: (origine, assi); la quota è la distanza dal muro, "giro 0" punta le dita in alto. MURO_DX: il muro alla sua destra quando guarda il giocatore
MURO_DX = (V(-1.285, 0, 0), np.array([[0, 0, 1.], [-1., 0, 0], [0, -1., 0]]))


class Piede:
    """un piede lungo la scena: appoggi e voli"""
    def __init__(s, lato): s.l = lato; s.k = 1 if lato == 'L' else -1; s.app = []

    def terra(s, t0, t1, x, y, giro=None, tacco=(10., 38.), sta=4., alto=.10, rollio=0., slitta=None, arco=(0., 0.)):
        """a terra da t0 a t1 con la caviglia sopra (x, y); tacco: quanto è alzato quando arriva (tocca prima con le dita) e quando si stacca; sta: mentre regge"""
        s.app.append(dict(t0=t0, t1=t1, x=x, y=y, giro=s.k * 16. if giro is None else giro, tacco=tacco, sta=sta, alto=alto, rollio=rollio, slitta=slitta, arco=arco)); return s

    def appoggi(s): return [(a['t0'], a['t1']) for a in s.app]

    def calcola(s, T, rif=None):
        n = len(T); A = sorted(s.app, key=lambda a: a['t0']); s.dove = np.zeros((n, 3)); s.giro = np.zeros(n); s.tacco = np.zeros(n); s.rollio = np.zeros(n); s.unghie = np.zeros(n)
        for a in A:
            i = (T >= a['t0'] - 1e-9) & (T <= a['t1'] + 1e-9); d = a['t1'] - a['t0']; s.dove[i] = V(a['x'], a['y'], 0) + np.array([_slitta(a, t) for t in T[i]]).reshape(-1, 3); s.giro[i] = a['giro']; s.rollio[i] = a['rollio']; tl, tu = a['tacco']; pr = [(a['t0'], tl, 'p'), (a['t0'] + min(.07, .3 * d), a['sta'], 'f')] if a['t0'] > T[0] else [(a['t0'], a['sta'])]
            s.tacco[i] = pista(T[i], *pr, *([(a['t1'] - min(.20, .5 * d), a['sta'] + 1.5), (a['t1'], tu)] if a['t1'] < T[-1] else [(a['t1'], a['sta'])]))
        for a, b in zip(A[:-1], A[1:]):
            t0, t1 = a['t1'], b['t0']; D = t1 - t0; k = np.where((T > t0) & (T < t1))[0]
            if not len(k): continue
            t = T[k]; p0, p1 = V(a['x'], a['y'], 0) + _slitta(a, t0), V(b['x'], b['y'], 0); s.dove[k, :2] = pista(t, (t0, p0[:2], 'f'), (t0 + .90 * D, p1[:2], 'f')) if rif is None else volo(t, t0, p0[:2], t1, p1[:2], T, rif) + _arco(t, t0, D, b['arco']); s.dove[k, 2] = pista(t, (t0, 0., 'f'), (t0 + .42 * D, b['alto']), (t0 + .72 * D, b['alto'] * .80), (t1, 0., 'u')); s.giro[k] = pista(t, (t0, a['giro'], 'f'), (t1, b['giro'], 'f'))
            s.tacco[k] = pista(t, (t0, a['tacco'][1]), (t0 + .26 * D, a['tacco'][1] + 22), (t0 + .80 * D, b['tacco'][0] - 6, 'f'), (t1, b['tacco'][0])); s.rollio[k] = pista(t, (t0, a['rollio'], 'f'), (t1, b['rollio'], 'f')); s.unghie[k] = -14 * np.sin(np.pi * np.clip((t - t0) / D, 0, 1))
        L = s.l; ca, pi = G[f'caviglia.{L}'], G[f'pianta.{L}']; lat = unit(np.cross(PO.AVANTI_PIEDE[L], PO.Z)); s.cav = np.empty((n, 3))
        for i in range(n): D = attorno_pos(B.rot(PO.Z, s.giro[i] - PO.GIRO_PIEDE[L]) @ B.rot(PO.AVANTI_PIEDE[L], s.rollio[i]), ca * V(1, 1, 0), s.dove[i]) @ attorno(B.rot(lat, -s.tacco[i]), V(pi[0], pi[1], 0)); s.cav[i] = punto(D, ca)
        s.carico = carico(T, s.appoggi(), .10, .14); return s

    def metti(s, p, i, ginocchio=None): p.piede(s.l, s.dove[i], float(s.giro[i]), float(s.tacco[i]), ginocchio, float(s.rollio[i])); p.dita_piede[s.l] = float(s.unghie[i])


# ------------------------------------------------------------------ respiro e branchie
def respiri(T, fiati, passo=.045):
    """[(comincia, pieno, vuoto, quanto)] -> (respiro 0-1, branchie (n, 5)): inspira a branchie chiuse, espira e le branchie si aprono una dopo l'altra come un'onda"""
    r = np.zeros(len(T)); g = np.zeros((len(T), 5))
    for a, b, c, q in fiati:
        r += pista(T, (a, 0., 'f'), (b, q, 'f'), (c, 0., 'f')) * ((T > a) & (T < c))
        for i in range(5): d = passo * i; g[:, i] += q * pista(T, (b - .02 + d, 0., 'f'), (b + .30 * (c - b) + d, 1., 'f'), (c + .10 + d, 0., 'f')) * ((T > b - .02 + d) & (T < c + .10 + d))
    return r, np.clip(g, 0, 1.2)


# ------------------------------------------------------------------ dalle colonne alle pose, alle matrici, e quello che arriva dopo
FACCIA = ('bocca', 'protende', 'muso_su', 'ringhio', 'storto', 'serio', 'rovescia', 'palpebre', 'gola', 'narici', 'mascella_lato', 'sporge')


class Scena:
    """tutto quello che serve a un'animazione: corpo, arti, faccia, coda; cuoci() la porta alle matrici delle ossa"""
    def __init__(s, T):
        n = len(T); s.T, s.n = T, n; s.corpo = Corpo(T); s.mani = {x: Mano(x) for x in 'LR'}; s.piedi = {x: Piede(x) for x in 'LR'}; s.faccia = {k: np.zeros(n) for k in FACCIA}; s.branchie = np.zeros((n, 5)); s.occhi = {x: np.zeros((n, 2)) for x in 'LR'}; s.lingua = np.zeros((n, 3)); s.labbro = np.zeros((n, 3)); s.muri = []; s.coda = np.zeros((n, 6, 2)); s.pinna = np.zeros((n, 2)); s.lobi = np.zeros((n, 2)); s.clav = {x: np.zeros((n, 3)) for x in 'LR'}; s.gomiti = {'L': np.tile((.7, .9, .2), (n, 1)), 'R': np.tile((-.7, .9, .2), (n, 1))}; s.ginocchio = {x: None for x in 'LR'}; s.molli = {}

    def arti(s, braccia=.93, gambe=.94, prima=.13):
        """gli arti appoggiati, per Corpo.guarda: la spalla (con la clavicola di adesso) e l'anca non devono allontanarsi troppo da polso e caviglia"""
        out = []
        for x in 'LR':
            m, p = s.mani[x], s.piedi[x]; pm = np.zeros(s.n); pp = np.zeros(s.n)
            for a, b in m.appoggi(): pm = np.maximum(pm, finestra(s.T, a - prima, a, b, b + prima))
            for a, b in p.appoggi(): pp = np.maximum(pp, finestra(s.T, a - prima, a, b, b + prima))
            out += [('petto', spalla(x, s.clav[x]), m.dove, BRACCIO[x] * braccia, pm), ('bacino', np.tile(G[f'anca.{x}'], (s.n, 1)), p.cav, GAMBA[x] * gambe, pp)]
        return out

    def pose(s):
        c = s.corpo; r, Rz = c.radice(); o = c.ossa(); pet = o['petto'][0]; out = []
        gi = np.degrees(np.arctan2(-pet[:, 0, 1], pet[:, 1, 1]))                                     # dove guarda il petto: i gomiti vanno in fuori e indietro rispetto a lui
        for i in range(s.n):
            p = Posa(radice=tuple(r[i]), giro=float(c.giro[i]), bacino=(0., 0., float(c.bacino[i, 2] - BACINO0[2])), bacino_rot=tuple(c.bacino_rot[i]), busto=tuple(c.busto[i]), testa=tuple(c.testa[i]), testa_dritta=float(c.dritta[i]), respiro=float(c.respiro[i]))
            p.fk = {b: (float(c.collo[i]), 0, 0) for b in ('collo', 'collo2')}; p.sposta = {b: (0, float(-c.allunga[i] / 2), 0) for b in ('collo2', 'testa')}
            for k, v in s.faccia.items(): setattr(p, k, float(v[i]))
            p.branchie = [float(x) for x in s.branchie[i]]; p.occhi = {x: tuple(s.occhi[x][i]) for x in 'LR'}; p.lingua = tuple(s.lingua[i]); p.labbro = tuple(s.labbro[i]); p.coda = [tuple(x) for x in s.coda[i]]; p.pinna = tuple(s.pinna[i]); p.lobi = tuple(s.lobi[i]); p.clavicole = {x: tuple(s.clav[x][i]) for x in 'LR'}; p.molli = {k: v[i] for k, v in s.molli.items()}
            for x, k in (('L', 1), ('R', -1)):
                s.mani[x].metti(p, i, B.rot((0, 0, 1), gi[i]) @ s.gomiti[x][i]); s.piedi[x].metti(p, i, None if s.ginocchio[x] is None else s.ginocchio[x][i])
            out.append(p)
        return out

    def cuoci(s, processi=3):
        """due passate: prima il corpo, poi coda, pinne e carne che gli vanno dietro. Restituisce D (fotogrammi, ossa, 4, 4)"""
        for x in 'LR':
            if not hasattr(s.mani[x], 'dove'): s.mani[x].calcola(s.T)
            if not hasattr(s.piedi[x], 'dove'): s.piedi[x].calcola(s.T)
        s.coda0 = s.coda.copy(); s.pinna0 = s.pinna.copy(); s.lobi0 = s.lobi.copy(); D = risolvi_tutte(s.pose(), processi); dopo(s, D); D = risolvi_tutte(s.pose(), processi); s.D = D; return D


_P = None
def _uno(k): return np.array([PO.risolvi(_P[i]) for i in k])


def risolvi_tutte(pose, processi=3):
    global _P
    _P = pose; k = np.array_split(np.arange(len(pose)), max(processi * 4, 1))
    if processi <= 1: return np.concatenate([_uno(x) for x in k])
    import multiprocessing as mp
    with mp.get_context('fork').Pool(processi) as q: return np.concatenate(q.map(_uno, k))


# quanto è molle ogni massa: (Hz, smorzamento, corsa massima in metri)
CARNE = {'pancia': (2.0, .20, .050), 'pancia_giu': (1.8, .20, .055), 'petto_molle': (2.6, .24, .030), 'gorgia': (2.3, .18, .045), 'fianco.L': (2.8, .22, .030), 'fianco.R': (2.8, .22, .030), 'coscia_molle.L': (3.2, .24, .022), 'coscia_molle.R': (3.2, .24, .022)}
CODA = ((3.4, .55), (2.9, .48), (2.5, .42), (2.2, .38), (2.0, .34), (1.9, .32))           # le molle della coda, dalla radice alla punta


def punto_(D, osso, p=None): i = IDX[osso]; return np.einsum('nij,j->ni', D[:, i, :3, :3], TESTE[i] if p is None else p) + D[:, i, :3, 3]


def dopo(s, D):
    """quello che arriva dopo: la carne, la coda, le pinne inseguono il corpo appena risolto (D) con le loro molle"""
    for b, (f, z, mx) in CARNE.items():
        i = IDX[b]; a = np.einsum('nij,j->ni', D[:, i, :3, :3], TESTE[i]) + D[:, i, :3, 3]; d = molla(a, f, z, relativo=True) - a; l = np.linalg.norm(d, axis=1, keepdims=True); s.molli[b] = d * (mx * np.tanh(l / mx) / np.maximum(l, 1e-9))
    # la coda: ogni osso vuole la direzione che gli darebbe quello prima, e ci arriva con la sua molla: il ritardo si somma fino alla punta
    n = s.n; Rp = D[:, IDX['bacino'], :3, :3]; testa = punto_(D, 'coda1'); nomi = [f'coda{k + 1}' for k in range(6)]; assi = [unit(G[a] - G[b]) for a, b in zip(('coda2', 'coda3', 'coda4', 'coda5', 'coda6', 'coda_fine'), ('coda1', 'coda2', 'coda3', 'coda4', 'coda5', 'coda6'))]
    for k in range(6):
        u = assi[k]; z = np.zeros(n); vuole = np.einsum('nij,njk,k->ni', Rp, tre(np.stack([s.coda0[:, k, 1], z, s.coda0[:, k, 0]], 1)), u); f, zz = CODA[k]; v = molla(vuole, f, zz, relativo=False) if k > 0 else molla(vuole, f, zz, relativo=True); v /= np.linalg.norm(v, axis=1, keepdims=True)
        # non oltre 32 gradi da dove la vorrebbe la carne
        c = np.clip((v * vuole).sum(1), -1, 1); an = np.degrees(np.arccos(c)); lim = 32 * np.tanh(an / 32); t = np.where(an > 1e-3, lim / np.maximum(an, 1e-3), 1.)[:, None]; v = vuole * (1 - t) + v * t; v /= np.linalg.norm(v, axis=1, keepdims=True); lungo = np.linalg.norm(G[('coda2', 'coda3', 'coda4', 'coda5', 'coda6', 'coda_fine')[k]] - G[nomi[k]])
        # (muri: (segno, distanza): la coda ci sbatte e ci striscia, non ci entra)
        for sg, dist in s.muri:
            lim = dist - .035 - .012 * k; c = np.clip((lim - sg * testa[:, 0]) / lungo, -.97, .97); fuori = sg * v[:, 0] > c; r = np.linalg.norm(v[:, 1:], axis=1); q = np.sqrt(1 - c * c) / np.maximum(r, 1e-6); v = np.where(fuori[:, None], np.stack([sg * c, v[:, 1] * q, v[:, 2] * q], 1), v)
        testa = testa + v * lungo; w = np.einsum('nji,nj->ni', Rp, v)
        r = np.hypot(u[1], u[2]); b = np.degrees(np.arcsin(np.clip(w[:, 2] / r, -1, 1)) - np.arctan2(u[2], u[1] if u[1] else 1e-9)); y1 = u[1] * np.cos(np.radians(b)) - u[2] * np.sin(np.radians(b)); a = np.degrees(np.arctan2(w[:, 1], w[:, 0]) - np.arctan2(y1, u[0])); a = (a + 180) % 360 - 180; s.coda[:, k] = np.stack([a, b], 1); Rp = Rp @ tre(np.stack([b, z, a], 1))
    # pinna dorsale e lobi della coda: piegati dall'accelerazione di lato
    def lato(osso, asse): i = IDX[osso]; q = np.einsum('nij,j->ni', D[:, i, :3, :3], TESTE[i]) + D[:, i, :3, 3]; ac = np.gradient(np.gradient(morbido(q, .012), axis=0), axis=0) * FPS * FPS; return np.einsum('nij,ni->nj', D[:, i, :3, :3], ac) @ np.array(asse, float)
    s.pinna = s.pinna0 + np.stack([molla(np.clip(lato('pinna2', (1, 0, 0)) * -.9, -16, 16), 3.6, .16), molla(np.clip(lato('pinna2', (0, .5, .8)) * .5, -8, 8), 3.8, .2)], 1)
    va = np.gradient(s.coda[:, :, 0].sum(1)) * FPS; vb = np.gradient(s.coda[:, :, 1].sum(1)) * FPS; s.lobi = s.lobi0 + np.stack([molla(np.clip(-.05 * va + .03 * vb, -18, 18), 3.0, .2), molla(np.clip(-.05 * va - .03 * vb, -16, 16), 3.3, .2)], 1)
