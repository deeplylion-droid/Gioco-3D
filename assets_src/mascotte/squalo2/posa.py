"""La recitazione dello scheletro: dai comandi (dove sta il bacino, dove appoggiano mani e piedi, dove guarda, quanto apre la bocca...) alle
matrici di tutte le 146 ossa. Braccia e gambe con la cinematica inversa; torsioni, mezze rotazioni, angoli della bocca, gengiva, gola e
masse molli si calcolano da sole. Lo usano le pose di prova (pose.py) e le animazioni.

Ogni osso ha una matrice D "dal riposo alla posa" nello spazio del modello: è quella che muove la pelle. Le rotazioni si danno negli assi
del modello a riposo (x verso la sua sinistra, y indietro, z su), attorno alla testa dell'osso e prima del moto del padre."""
import numpy as np
import base as B, ossa as O
from base import rot, frazione, allinea, trs, liscio
from ossa import V, G, unit

OSSA = O._costruisci(); NOMI = [x[0] for x in OSSA]; IDX = {n: i for i, n in enumerate(NOMI)}; PADRE = [(-1 if x[1] is None else IDX[x[1]]) for x in OSSA]; TESTE = np.array([x[2] for x in OSSA])
RIPOSO = np.array([trs(x[4], x[2]) for x in OSSA]); ASSI = {x[0]: x[4] for x in OSSA}
X, Y, Z = V(1, 0, 0), V(0, 1, 0), V(0, 0, 1); TX, TY, TZ = O.TESTA_X, O.TESTA_Y, O.TESTA_Z
DITA_MANO = {s: [n[:-2] for n in O.DITA if n.endswith(s)] for s in 'LR'}


def piega_riposo():
    """quanto sono già piegate le dita nel modello (gradi: base rispetto alla mano, seconda, terza falange)"""
    out = {}
    for n in O.DITA:
        f, s = n.split('.'); y = [ASSI[f'{f}{i}.{s}'][:, 1] for i in (1, 2, 3)]; x = ASSI[f'{f}1.{s}'][:, 0]; m = ASSI[f'mano.{s}'][:, 1]; ang = lambda a, b: np.degrees(np.arctan2(np.cross(a, b) @ x, a @ b)); mp = unit(m - x * (m @ x)); out[n] = (ang(mp, y[0]), ang(y[0], y[1]), ang(y[1], y[2]))
    return out


PIEGA = piega_riposo()
VERSO_MASCELLA = -1. if (rot(TX, 10) @ (-TY)) @ TZ > 0 else 1.          # il segno che fa scendere il mento
# la rotazione dell'occhio che lo rovescia bianco: l'iride va in su e indietro
MOLLI = ['pancia', 'pancia_giu', 'petto_molle', 'gorgia', 'fianco.L', 'fianco.R', 'coscia_molle.L', 'coscia_molle.R']
def _prestiti():
    """da quali ossa si prende la carne intorno alle ossa molli, alle branchie, alla gola e agli angoli della bocca (lo scrive pesi.py)"""
    import json, os
    f = os.path.join(B.QUI, 'prestiti.json'); d = json.load(open(f)) if os.path.exists(f) else {}; return {b: {o: k / sum(v.values()) for o, k in v.items()} for b, v in d.items()}


PRESTITI = _prestiti()


def punto(D, p): return D[:3, :3] @ p + D[:3, 3]


def attorno(R, p, t=0.):
    """D di una rotazione R attorno al punto p, poi lo spostamento t"""
    return trs(R, p - R @ p + t)


class Posa:
    """i comandi di una posa; quello che non si tocca resta a riposo"""
    def __init__(s, **k):
        s.radice = (0., 0., 0.); s.giro = 0.                     # dove sta (m) e dove guarda (gradi attorno a z)
        s.bacino = (0., 0., 0.); s.bacino_rot = (0., 0., 0.)     # spostamento e rotazione (giù/su attorno a x, rollio attorno a y, giro attorno a z)
        s.busto = (0., 0., 0.); s.busto_quote = (.18, .20, .22, .22, .18)      # curva totale della schiena (piega avanti +, rollio, torsione), divisa fra lombare1..petto
        s.testa = (0., 0., 0.); s.testa_quote = (.32, .32, .36)  # curva totale di collo, collo2 e testa (abbassa il muso +, rollio, giro)
        s.testa_dritta = 0.                                      # 1: toglie l'inclinazione di 9 gradi scolpita nel modello
        s.fk = {}; s.sposta = {}                                 # rotazioni e spostamenti in più per osso (assi del modello)
        s.mani = {}; s.piedi = {}                                # cinematica inversa: vedi mano() e piede()
        s.clavicole = {'L': (0., 0., 0.), 'R': (0., 0., 0.)}     # (avanti +, su +, giro) gradi
        s.dita = {}; s.apre = {'L': 0., 'R': 0.}                 # chiusura delle dita (gradi, tre per dito) e ventaglio
        s.pollice = 0.                                           # il pollice (mano destra) che si apre in fuori, nel piano del palmo (gradi; 0 = opposto alle dita, come è scolpito)
        s.a_terra = {}                                           # {'L': (quota del pavimento, quanto affonda la punta)}: ogni dito gira alla base finché l'artiglio tocca
        s.dita_piede = {'L': 0., 'R': 0.}; s.pianta = {'L': 0., 'R': 0.}
        s.coda = [(0., 0.)] * 6; s.lobi = (0., 0.); s.pinna = (0., 0.)         # (di lato, su) per osso; i lobi, la pinna dorsale (di lato)
        s.bocca = 0.; s.protende = 0.; s.muso_su = 0.; s.ringhio = 0.; s.storto = 0.; s.serio = 0.; s.labbro = (0., 0., 0.); s.sporge = 0.; s.occhi = (0., 0.); s.rovescia = 0.; s.palpebre = 0.; s.branchie = [0.] * 5; s.gola = 0.; s.lingua = (0., 0., 0.); s.narici = 0.; s.mascella_lato = 0.
        s.molli = {}                                             # spostamenti delle masse (m, assi del mondo della posa) dalle molle
        s.respiro = 0.                                           # 0 fuori, 1 dentro: il torace si alza, i fianchi si allargano, la pancia scende (le branchie si comandano a parte)
        for a, b in k.items():
            if not hasattr(s, a): raise AttributeError(a)
            setattr(s, a, b)

    def mano(s, lato, dove, gomito=(0, 1, -.3), dita=None, palmo=None, relativa=None):
        """la mano [lato]: il polso in [dove] (mondo), il gomito verso [gomito]; le dita puntano verso [dita] e il palmo guarda [palmo] (mondo), oppure
        [relativa]: (piega, scarto, giro) rispetto all'avambraccio"""
        s.mani[lato] = dict(dove=V(*dove), gomito=V(*gomito), dita=None if dita is None else V(*dita), palmo=None if palmo is None else V(*palmo), relativa=relativa); return s

    def piede(s, lato, dove, giro=0., tacco=0., ginocchio=None, rollio=0.):
        """il piede [lato]: la pianta (sotto la caviglia, a terra) in [dove] (mondo), girato di [giro] gradi, il tacco alzato di [tacco] gradi attorno alle dita"""
        s.piedi[lato] = dict(dove=V(*dove), giro=giro, tacco=tacco, ginocchio=None if ginocchio is None else V(*ginocchio), rollio=rollio); return s

    def chiudi(s, lato, base, seconda, terza, **altre):
        """le dita della mano: angoli assoluti (0 = dito teso); altre: dito=(a, b, c)"""
        for f in DITA_MANO[lato]: s.dita[f'{f}.{lato}'] = altre.get(f, (base, seconda, terza))
        return s


def _tre(r): return rot(Z, r[2]) @ rot(Y, r[1]) @ rot(X, r[0])


# l'orientamento del piede: avanti (verso le dita, in piano) a riposo
AVANTI_PIEDE = {s: unit((G[f'dita_fine.{s}'] - G[f'caviglia.{s}']) * V(1, 1, 0)) for s in 'LR'}
GIRO_PIEDE = {s: np.degrees(np.arctan2(AVANTI_PIEDE[s][0], -AVANTI_PIEDE[s][1])) for s in 'LR'}      # quanto è girato in fuori (gradi, + verso x)


def risolvi(p):
    """D (ossa, 4, 4) della posa p"""
    n = len(NOMI); D = np.tile(np.eye(4), (n, 1, 1)); I = IDX
    def fk(nome, R=np.eye(3), t=0.):
        i = I[nome]; e = p.fk.get(nome); R = R if e is None else _tre(e) @ R; t = t + V(*p.sposta[nome]) if nome in p.sposta else t; D[i] = D[PADRE[i]] @ attorno(R, TESTE[i], t); return D[i]
    D[I['radice']] = trs(rot(Z, p.giro), V(*p.radice)); fk('bacino', _tre(p.bacino_rot), V(*p.bacino)); re = p.respiro
    # (il respiro: il torace si alza di tre gradi e il collo lo compensa, la testa resta ferma)
    for b, q, g in zip(('lombare1', 'lombare2', 'spina', 'dorsale', 'petto'), p.busto_quote, (0, 0, -.8, -1.2, -1.)): fk(b, _tre(np.array(p.busto) * q + V(g * re, 0, 0)))
    for b, q, g in zip(('collo', 'collo2', 'testa'), p.testa_quote, (1.2, 1.2, .6)):
        r = np.array(p.testa) * q + V(g * re, 0, 0); R = _tre(r)
        if b == 'testa' and p.testa_dritta: R = R @ rot(Y, -9.1 * p.testa_dritta)
        fk(b, R)
    # coda e pinne
    for k in range(6): a, b = p.coda[k]; fk(f'coda{k + 1}', rot(Z, a) @ rot(X, b))
    for b in ('pinna_coda_su1', 'pinna_coda_su2'): fk(b, rot(ASSI[b][:, 2] if abs(ASSI[b][2, 1]) < 0 else unit(np.cross(ASSI[b][:, 1], V(.6, .75, 0))), p.lobi[0]))
    for b in ('pinna_coda_giu1', 'pinna_coda_giu2'): fk(b, rot(unit(np.cross(ASSI[b][:, 1], V(.6, .75, 0))), p.lobi[1]))
    for s in 'LR': fk(f'pinnetta.{s}')
    for k in (1, 2, 3): fk(f'pinna{k}', rot(Y, p.pinna[0] / 3) @ rot(X, p.pinna[1] / 3))
    for s in 'LR': _braccio(p, D, s, fk); _gamba(p, D, s, fk)
    _muso(p, D, fk)
    # quando si accuccia, le cosce schiacciano la pancia e i fianchi: la carne esce di lato e in avanti (il volume resta)
    fl = {s: float(liscio(np.degrees(np.arccos(np.clip(unit(G[f'ginocchio.{s}'] - G[f'anca.{s}']) @ D[I['bacino']][:3, :3].T @ D[I[f'coscia.{s}']][:3, :3] @ unit(G[f'ginocchio.{s}'] - G[f'anca.{s}']), -1, 1))), 30, 105)) for s in 'LR'}; esce = {'pancia_giu': V(0, -.030, -.012) * (fl['L'] + fl['R']) / 2, 'pancia': V(0, -.014, -.020) * (fl['L'] + fl['R']) / 2, 'fianco.L': V(.030, 0, -.010) * fl['L'], 'fianco.R': V(-.030, 0, -.010) * fl['R']}
    for b in MOLLI: M = segue(D, b); D[I[b]] = trs(np.eye(3), V(*p.molli.get(b, (0, 0, 0))) + M[:3, :3] @ (RESPIRO[b] * re + esce.get(b, 0.))) @ M
    return D


# di quanto si sposta ogni massa molle quando inspira a fondo (m, assi del modello)
RESPIRO = {'pancia': V(0, -.022, -.020), 'pancia_giu': V(0, -.012, -.010), 'petto_molle': V(0, -.022, -.004), 'gorgia': V(0, -.006, -.010), 'fianco.L': V(.030, 0, -.004), 'fianco.R': V(-.030, 0, -.004), 'coscia_molle.L': V(0, 0, 0), 'coscia_molle.R': V(0, 0, 0)}


def segue(D, b):
    """D di un osso che va come la media della carne che ha intorno (le ossa e le quote di prestiti.json)"""
    i = IDX[b]; q0 = None; q = 0; pos = 0
    for o, k in PRESTITI[b].items(): A = D[IDX[o]]; qq = B.quat(_ortonorma(A[:3, :3])); q0 = qq if q0 is None else q0; q = q + k * (qq if qq @ q0 > 0 else -qq); pos = pos + k * punto(A, TESTE[i])
    return attorno_pos(B.da_quat(q), TESTE[i], pos)


def attorno_pos(R, p0, p1):
    """D che porta p0 in p1 con la rotazione R"""
    return trs(R, p1 - R @ p0)


def _ortonorma(R):
    u, _, v = np.linalg.svd(R); return u @ v


def _due_ossa(a, c, l1, l2, polo):
    """il punto in mezzo (gomito o ginocchio) fra a e c; se c è troppo lontano l'arto si ferma quasi teso, dolcemente"""
    d = c - a; L = np.linalg.norm(d); u = d / max(L, 1e-9); mx = l1 + l2; k = .965 * mx
    if L > k: L = k + (.995 * mx - k) * np.tanh((L - k) / (.995 * mx - k))
    L = max(L, abs(l1 - l2) + .02); q = polo - u * (polo @ u); q = unit(q) if np.linalg.norm(q) > 1e-6 else unit(np.cross(u, X)); x = (l1 * l1 - l2 * l2 + L * L) / (2 * L); h = np.sqrt(max(l1 * l1 - x * x, 0)); return a + u * x + q * h, a + u * L


def _telaio(y, x): y = unit(y); x = unit(x - y * (x @ y)); return np.stack([x, y, np.cross(x, y)], 1)


def _braccio(p, D, s, fk):
    I = IDX; k = 1 if s == 'L' else -1; sp, go, po = G[f'spalla.{s}'], G[f'gomito.{s}'], G[f'polso.{s}']; cl = np.array(p.clavicole[s], float) + V(0, 2.5 * p.respiro, 0); fk(f'clavicola.{s}', rot(Z, -k * cl[0]) @ rot(Y, -k * cl[1]) @ rot(X, cl[2]))
    C = D[I[f'clavicola.{s}']]; Rc = C[:3, :3]; Bb, Ba = ASSI[f'braccio.{s}'], ASSI[f'avambraccio.{s}']; l1, l2 = np.linalg.norm(go - sp), np.linalg.norm(po - go); m = p.mani.get(s)
    if m is None:
        Db = fk(f'braccio.{s}'); Da = fk(f'avambraccio.{s}'); Dm = fk(f'mano.{s}')
    else:
        a = punto(C, sp); e, w = _due_ossa(a, m['dove'], l1, l2, m['gomito']); cer = np.cross(e - a, w - e); cer = cer if np.linalg.norm(cer) > 1e-5 else np.cross(e - a, -m['gomito'])
        Db = attorno_pos(_telaio(e - a, cer) @ Bb.T, sp, a); Da = attorno_pos(_telaio(w - e, cer) @ Ba.T, go, e)
        if m['dita'] is not None or m['palmo'] is not None: Rm = giro_mano(s, m['dita'] if m['dita'] is not None else Da[:3, :3] @ unit(ASSI[f'mano.{s}'][:, 1]), m['palmo'] if m['palmo'] is not None else Da[:3, :3] @ PALMO[s])
        else: r = m['relativa'] or (0, 0, 0); A = ASSI[f'mano.{s}']; Rm = Da[:3, :3] @ rot(Ba[:, 1], r[2]) @ rot(A[:, 2], r[1]) @ rot(A[:, 0], r[0])
        Dm = attorno_pos(Rm, po, w); D[I[f'braccio.{s}']], D[I[f'avambraccio.{s}']], D[I[f'mano.{s}']] = Db, Da, Dm
        for b in (f'braccio.{s}', f'avambraccio.{s}', f'mano.{s}'):
            if b in p.fk: D[I[b]] = D[I[b]] @ attorno(_tre(p.fk[b]), TESTE[I[b]])
        Db, Da, Dm = D[I[f'braccio.{s}']], D[I[f'avambraccio.{s}']], D[I[f'mano.{s}']]
    Rb, Ra, Rm = Db[:3, :3], Da[:3, :3], Dm[:3, :3]; y = unit(go - sp)
    # spalla e torsione del braccio
    S = allinea(y, Rc.T @ Rb @ y); T = S.T @ Rc.T @ Rb; a = punto(Db, sp); D[I[f'deltoide.{s}']] = attorno_pos(Rc @ frazione(S, .5), sp, a); D[I[f'braccio_torce.{s}']] = attorno_pos(Rc @ S @ frazione(T, .4), sp, a)
    # gomito: mezza rotazione, un poco più largo quando si piega o si stende rispetto al modello
    E = Rb.T @ Ra; D[I[f'gomito.{s}']] = attorno_pos(Rb @ frazione(E, .5), go, punto(Db, go)) @ _gonfia(E, go, .7)
    # avambraccio e polso
    ya = unit(po - go); q = Ra.T @ Rm; os, tw = B.giro_torce(q, ya); D[I[f'avambraccio_torce.{s}']] = attorno_pos(Ra @ frazione(tw, .5), go, punto(Da, go)); D[I[f'polso.{s}']] = attorno_pos(Ra @ frazione(os, .5) @ tw, po, punto(Da, po)) @ _gonfia(os, po, .5)
    # la scapola: scivola sul torace seguendo il braccio (un terzo dell'alzata), e sporge quando il braccio regge il peso
    P = D[I['petto']]; d = P[:3, :3].T @ Rb @ y; el = np.degrees(np.arcsin(np.clip(d[2], -1, 1))) - np.degrees(np.arcsin(np.clip(y[2], -1, 1))); av = -(d[1] - y[1]); base = O.G[f'scapola.{s}']; R = rot(Y, -k * el * .16) @ rot(Z, -k * np.degrees(np.arctan(av)) * .22) @ rot(V(k * .3, 0, 1), k * el * .10); t = V(k * .012 * el / 45, -.045 * av, .010 * el / 45)
    e = p.fk.get(f'scapola.{s}'); R = R if e is None else _tre(e) @ R; t = t + V(*p.sposta.get(f'scapola.{s}', (0, 0, 0))); D[I[f'scapola.{s}']] = segue(D, f'scapola.{s}') @ attorno(R, base, t)
    # dita
    ang = angoli_dita(p, s, D[I[f'mano.{s}']])
    for f in DITA_MANO[s]:
        for b, R in zip(OSSA_DITO[f, s], _giri(s, f, *ang[f], p.apre[s])): fk(b, R)


def giro_mano(s, dita, palmo):
    """la rotazione della mano che porta le dita verso [dita] e il palmo verso [palmo] (mondo)"""
    y0 = unit(ASSI[f'mano.{s}'][:, 1]); n0 = PALMO[s]; n0 = unit(n0 - y0 * (n0 @ y0)); y1 = unit(dita); n1 = unit(palmo - y1 * (np.asarray(palmo) @ y1)); return np.stack([y1, n1, np.cross(y1, n1)], 1) @ np.stack([y0, n0, np.cross(y0, n0)], 1).T


OSSA_DITO = {(f, s): [f'{f}{i}.{s}' for i in (1, 2, 3)] for s in 'LR' for f in DITA_MANO[s]}
VENTAGLIO = {'R': {'pollice': 1.3, 'indice': .55, 'medio': .1, 'anulare': -.45, 'mignolo': -1.}, 'L': {'indice': .8, 'medio': 0., 'anulare': -.8, 'moncone': -.2}}
PALMO = {s: O.palmo_di(s) for s in 'LR'}; YMANO = {s: ASSI[f'mano.{s}'][:, 1] for s in 'LR'}
# da che parte gira il pollice per aprirsi in fuori (attorno all'asse della mano)
VERSO_POLLICE = {(f, s): (-1. if (rot(YMANO[s], 10) @ d) @ PALMO[s] > d @ PALMO[s] else 1.) for s in 'LR' for f in DITA_MANO[s] for d in [np.array(O.DITA[f'{f}.{s}'][4]) - np.array(O.DITA[f'{f}.{s}'][0])]}


def _giri(s, f, c, apri, ap):
    """le tre rotazioni di un dito: c = angoli assoluti (0 = teso; un quarto numero: quanto è scostato di lato) o None (com'è scolpito); apri: il pollice in
    fuori; ap: ventaglio"""
    k_ = OSSA_DITO[f, s]; lato = -(1 if s == 'L' else -1) * ap * VENTAGLIO[s][f] + (c[3] if c is not None and len(c) > 3 else 0.); W0 = rot(PALMO[s], lato) if lato else np.eye(3)
    if f == 'pollice' and apri: W0 = rot(YMANO[s], VERSO_POLLICE[f, s] * apri) @ W0
    if c is None: return [W0, np.eye(3), np.eye(3)]
    r0 = PIEGA[f'{f}.{s}']; return [W0 @ rot(ASSI[k_[0]][:, 0], c[0] - r0[0])] + [rot(ASSI[k_[i]][:, 0], c[i] - r0[i]) for i in (1, 2)]


def angoli_dita(p, s, M):
    """{dito: (angoli, apertura del pollice)}. Con p.a_terra[s] = (quota, affonda[, {dito: quanto sta ancora sollevato}]) ogni dito gira alla base (il pollice attorno
    alla mano) finché la punta dell'artiglio tocca il pavimento; il resto del dito tiene la sua curva. M: la D della mano"""
    out = {}
    for f in DITA_MANO[s]:
        c = p.dita.get(f'{f}.{s}'); apri = p.pollice
        if s in p.a_terra and c is not None:
            z, giu = p.a_terra[s][:2]; su = p.a_terra[s][2].get(f, 0.) if len(p.a_terra[s]) > 2 else 0.; meta = z - giu + su; k_ = OSSA_DITO[f, s]; r0 = PIEGA[f'{f}.{s}']; punta = np.array(O.DITA[f'{f}.{s}'][4]); pb = TESTE[IDX[k_[0]]]; pol = f == 'pollice'
            # dove sta la punta rispetto alla base, con la curva del dito: girando attorno a un asse la sua altezza è a + b cos + c sin, e si risolve subito
            v = punto(attorno(rot(ASSI[k_[1]][:, 0], c[1] - r0[1]), TESTE[IDX[k_[1]]]) @ attorno(rot(ASSI[k_[2]][:, 0], c[2] - r0[2]), TESTE[IDX[k_[2]]]), punta) - pb; su_ = M[2, :3]; ap = p.apre[s]; V0 = rot(PALMO[s], -(1 if s == 'L' else -1) * ap * VENTAGLIO[s][f]) if ap else np.eye(3)
            if pol: asse = YMANO[s]; v = V0 @ rot(ASSI[k_[0]][:, 0], c[0] - r0[0]) @ v; w = su_; verso = VERSO_POLLICE[f, s]; r = 0.
            else: asse = ASSI[k_[0]][:, 0]; w = su_ @ V0; verso = 1.; r = r0[0]
            par = asse * (asse @ v); k1 = float(w @ (v - par)); k2 = float(w @ np.cross(asse, v)) * verso; k0 = float(M[2, :3] @ pb + M[2, 3] + w @ par) - meta; ro = np.hypot(k1, k2); fi = np.degrees(np.arctan2(k2, k1))
            lo, hi = (-20., 130.) if pol else (-60., 75.); h = lambda x: k0 + k1 * np.cos(np.radians(x - r)) + k2 * np.sin(np.radians(x - r)); cand = []
            if abs(k0) <= ro: d = np.degrees(np.arccos(np.clip(-k0 / max(ro, 1e-9), -1, 1))); cand = [x for x in (((fi + e * d + r) - lo) % 360 + lo for e in (1, -1)) if lo <= x <= hi]
            if pol: x = min(cand, key=lambda x: abs(x - 30)) if cand else (30. if h(30.) > 0 else max(np.arange(lo, hi, 5.), key=h)); apri = float(x)
            elif h(lo) <= 0: c = (lo, c[1], c[2])                          # la mano è troppo bassa: il dito resta tutto steso
            else: giu_ = [x for x in cand if h(x + .5) < 0]; x = min(giu_) if giu_ else float(min(np.arange(lo, hi, 5.), key=lambda x: abs(h(x)))); c = (float(x), c[1], c[2])
        out[f] = (c, apri)
    return out


def _gonfia(R, p0, quanto):
    """allarga l'osso di aiuto quanto basta a compensare il volume che si perde fra una rotazione e l'altra"""
    q = B.quat(R); a = 2 * np.arccos(np.clip(abs(q[3]), 0, 1)); k = 1 + quanto * (1 / np.cos(min(a, 2.6) / 4) - 1); return trs(np.eye(3) * k, p0 * (1 - k))


def _gamba(p, D, s, fk):
    I = IDX; k = 1 if s == 'L' else -1; an, gi, ca, pi = (G[f'{x}.{s}'] for x in ('anca', 'ginocchio', 'caviglia', 'pianta')); Bc, Bs = ASSI[f'coscia.{s}'], ASSI[f'stinco.{s}']; Pz = D[I['bacino']]; Rp = Pz[:3, :3]; f = p.piedi.get(s)
    if f is None: Dc = fk(f'coscia.{s}'); Ds = fk(f'stinco.{s}'); Df = fk(f'piede.{s}'); Dd = fk(f'dita.{s}', rot(ASSI[f'dita.{s}'][:, 0], -p.pianta[s]))
    else:
        giro = f['giro'] - GIRO_PIEDE[s]                                            # giro: verso dove puntano le dita (0 = avanti, + verso la sua sinistra)
        Rz = rot(Z, giro) @ rot(AVANTI_PIEDE[s], f['rollio']); lat = unit(np.cross(AVANTI_PIEDE[s], Z)); terra = ca * V(1, 1, 0)
        # il piede piatto con la proiezione della caviglia in [dove]; col tacco alzato gira attorno alla pianta (la base delle dita), che resta ferma
        Dpiatto = attorno_pos(Rz, terra, f['dove']); perno = V(pi[0], pi[1], .0); Dt = attorno(rot(lat, -f['tacco']), perno); Df = Dpiatto @ Dt; w = punto(Df, ca); a = punto(Pz, an)
        polo = f['ginocchio'] if f['ginocchio'] is not None else (D[I['radice']][:3, :3] @ (V(k * .28, -1., .15))) * .5 + (Rz @ AVANTI_PIEDE[s]) * .5
        g, w2 = _due_ossa(a, w, np.linalg.norm(gi - an), np.linalg.norm(ca - gi), polo); cer = np.cross(w2 - g, g - a); cer = cer if np.linalg.norm(cer) > 1e-5 else np.cross(polo, g - a)
        # (stessa convenzione di ossa.py: la cerniera del ginocchio verso la sua sinistra)
        cer = cer if (cer @ (D[I['radice']][:3, :3] @ X)) > 0 else -cer
        Dc = attorno_pos(_telaio(g - a, cer) @ Bc.T, an, a); Ds = attorno_pos(_telaio(w2 - g, cer) @ Bs.T, gi, g); Df = attorno_pos(Df[:3, :3], ca, w2); D[I[f'coscia.{s}']], D[I[f'stinco.{s}']], D[I[f'piede.{s}']] = Dc, Ds, Df
        # le dita restano piatte a terra quando il tacco si alza, più quanto si chiede
        fk(f'dita.{s}', rot(lat, f['tacco'] * .92) @ rot(lat, p.pianta[s]))
    Rc, Rs, Rf = Dc[:3, :3], Ds[:3, :3], Df[:3, :3]; y = unit(gi - an); S = allinea(y, Rp.T @ Rc @ y); T = S.T @ Rp.T @ Rc; a = punto(Dc, an)
    D[I[f'gluteo.{s}']] = attorno_pos(Rp @ frazione(S, .5) @ frazione(T, .25), an, a) @ _gonfia(S, an, .80); D[I[f'coscia_torce.{s}']] = attorno_pos(Rp @ S @ frazione(T, .5), an, a)
    E = Rc.T @ Rs; D[I[f'ginocchio.{s}']] = attorno_pos(Rc @ frazione(E, .5), gi, punto(Dc, gi)) @ _gonfia(E, gi, .7)
    ys = unit(ca - gi); q = Rs.T @ Rf; os, tw = B.giro_torce(q, ys); D[I[f'stinco_torce.{s}']] = attorno_pos(Rs @ frazione(tw, .5), gi, punto(Ds, gi)); D[I[f'caviglia.{s}']] = attorno_pos(Rs @ frazione(os, .5) @ frazione(tw, .8), ca, punto(Ds, ca)) @ _gonfia(os, ca, .5)
    for d in O.DITA_PIEDE:
        if d.endswith(s): fk(d, rot(ASSI[d][:, 0], p.dita_piede[s]))


def _muso(p, D, fk):
    I = IDX; T = D[I['testa']]; H = O.CERNIERA; ap = p.bocca; k = np.clip(ap / 50, 0, 1.4); mondo = lambda x, y, z: x * TX + y * TY + z * TZ
    Rm = rot(TX, VERSO_MASCELLA * ap) @ rot(TZ, p.mascella_lato); tm = mondo(0, -.012 * liscio(ap, 5, 50) - .020 * p.sporge, -.010 * liscio(ap, 5, 50)); fk('mascella', Rm, tm); fk('mento_punta'); fk('bocca')
    q = p.protende; Rs = rot(TX, VERSO_MASCELLA * 5.5 * q); ts = mondo(0, -.028, -.037) * q; fk('mascella_sopra', Rs, ts); fk('gengiva', rot(TX, VERSO_MASCELLA * 3 * q), ts * .52); D[I['gengiva']] = D[I['gengiva']] @ trs(np.eye(3) * (1 + .085 * q), -CENTRO_GENGIVA * .085 * q)
    fk('muso', rot(TX, -VERSO_MASCELLA * 13 * p.muso_su)); r = p.ringhio
    # (storto: il ringhio da una parte sola, + la sua sinistra)
    for x, g, gs in (('C', .7, .7), ('L', 1., max(1 + p.storto, 0)), ('R', 1., max(1 - p.storto, 0))): fk(f'labbro_su.{x}', rot(TX, -VERSO_MASCELLA * 22 * r * gs), mondo(0, .004, .016) * r * gs); giu = r * g + p.labbro[{'L': 0, 'C': 1, 'R': 2}[x]]; fk(f'labbro_giu.{x}', rot(TX, VERSO_MASCELLA * 16 * giu), mondo(0, -.004, -.012) * giu)
    for s in 'LR':
        c = 1 if s == 'L' else -1; D[I[f'angolo.{s}']] = _sposta_testa(T, segue(D, f'angolo.{s}'), mondo(-c * .006 * k, .010 * k + .014 * r, .010 * r - .022 * p.serio)); D[I[f'guancia.{s}']] = _sposta_testa(T, segue(D, f'guancia.{s}'), mondo(c * .012 * k, .004 * k, -.012 * p.serio))      # serio: gli angoli della bocca tirati in giù
        fk(f'narice.{s}', np.eye(3), mondo(c * .003, -.001, .003) * p.narici); D[I[f'narice.{s}']] = D[I[f'narice.{s}']] @ trs(np.eye(3) * (1 + .22 * p.narici), -TESTE[I[f'narice.{s}']] * .22 * p.narici)
        # l'occhio: di lato (+ avanti) e in su; rovesciato, l'iride sparisce in alto e indietro
        gi, su = p.occhi if not isinstance(p.occhi, dict) else p.occhi[s]; av = unit(-TY - BA[s] * (-TY @ BA[s])); up = unit(np.cross(BA[s], av)); up = up if up @ TZ > 0 else -up
        def verso(a, b): d = BA[s] * np.cos(np.radians(a)) * np.cos(np.radians(b)) + av * np.sin(np.radians(a)) * np.cos(np.radians(b)) + up * np.sin(np.radians(b)); return allinea(BA[s], d)
        fk(f'occhio.{s}', rot(unit(np.cross(BA[s], unit(up - av * .55))), 106 * p.rovescia) @ verso(gi * (1 - p.rovescia), su * (1 - p.rovescia)))
        pa = p.palpebre + .10 * p.ringhio; asse = unit(np.cross(BA[s], up)); fk(f'palpebra_su.{s}', rot(asse, -62 * pa)); fk(f'palpebra_giu.{s}', rot(asse, 46 * pa))
        for i in range(5): b = f'branchia{i + 1}.{s}'; asse = ASSI[b][:, 1]; est = TX * c; seg = 1. if (rot(asse, 10) @ TY) @ est > 0 else -1.; D[I[b]] = segue(D, b) @ attorno(rot(asse, seg * 34 * p.branchie[i]), TESTE[I[b]], est * .004 * p.branchie[i])
    gg = p.gola; D[I['gola']] = _sposta_testa(T, segue(D, 'gola'), mondo(0, -.004 * k, -.022 * k - .034 * gg)) @ trs(np.eye(3) * (1 + .10 * gg), -TESTE[I['gola']] * .10 * gg)
    cu, al, la = p.lingua; al = al + 5 * liscio(ap, 10, 45)
    for i, (a, b) in enumerate(((.25, .5), (.5, .3), (1., .15), (1.3, .05))): fk(f'lingua{i + 1}', rot(TZ, la * (.2 + .27 * i)) @ rot(TX, -VERSO_MASCELLA * (al * b * 1.6 + cu * a)))


def _sposta_testa(T, D, t):
    """sposta D di t, detto negli assi della testa a riposo"""
    return trs(np.eye(3), T[:3, :3] @ t) @ D


BA = O.ASSE_OCCHIO
CENTRO_GENGIVA = O.t2m(0, -.02, -.020)          # quando la mascella esce, la gengiva si gonfia tutto intorno a questo punto


def matrici(D):
    """matrici globali delle ossa (posa) e locali rispetto al padre"""
    M = D @ RIPOSO; L = M.copy()
    for i, q in enumerate(PADRE):
        if q >= 0: L[i] = B.inv(M[q]) @ M[i]
    return M, L
