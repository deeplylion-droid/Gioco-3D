"""La vetrina: venti secondi di squalo da fuori, per vedere lo scheletro lavorare. Cammina, si ferma e annusa, minaccia e morde, corre e si ferma. Non va nel
gioco: scrive lavoro/vetrina.glb (il modello con la sola animazione "vetrina") e lavoro/vetrina.json (la camera a ogni fotogramma: posto, punto guardato, campo).

    python vetrina.py            cuoce e mette in lavoro/vetrina.npz
    python vetrina.py --esporta  scrive anche il modello e la strada

Va dritto verso -y; tutto il resto è come in risveglio.py."""
import json, sys
import numpy as np
import base as B, posa as PO, anima as A
from anima import pista, colpi, rumore, finestra, morbido, V, FPS

DURATA = 20.


def scena(T):
    s = A.Scena(T); c = s.corpo; P = lambda *k: pista(T, *k); mani, piedi = s.mani, s.piedi; L, R, PL, PR = mani['L'], mani['R'], piedi['L'], piedi['R']; r = np.random.default_rng(5)
    vel = P((0, .78, 'l'), (4.9, .78), (5.7, .25), (6.15, 0, 'f'), (13.55, 0, 'f'), (13.75, .3), (14.05, 2.6), (14.6, 4.3), (15.2, 4.7), (17.6, 4.7), (18.3, 3.2), (18.8, 1.1), (19.2, 0, 'f'), (20, 0)); y = 4.2 - np.cumsum(vel) / FPS; c.bacino[:, 1] = y
    by = lambda a, b, q=.5: float(np.interp(a + (b - a) * q, T, y))
    # ============================================================ la camminata: piede, mano dello stesso lato, l'altro piede, l'altra mano; pesante, mai due passi uguali
    Pq = 1.34; f_p, f_m = [], []
    for nome, arto, fase, tiene, dx, dy in (('p', PR, 0., .68, -.30, .02), ('m', R, .24, .66, -.42, -1.05), ('p', PL, .5, .68, .34, .0), ('m', L, .74, .66, .44, -1.05)):
        n = -1
        while True:
            a = (n + fase) * Pq - .35 + (r.uniform(-.025, .025) if n >= 0 else 0); b = a + tiene * Pq + r.uniform(-.02, .02); n += 1
            if a > 5.55: break
            ultimo = a + Pq > 5.55 + r.uniform(-.01, .01)
            if b < 0: continue
            a_ = max(a, 0.); b_ = b if not ultimo else {'pR': 13.80, 'pL': 13.74, 'mR': 7.16, 'mL': 10.06}[nome + arto.l]; ym = by(a, b) if not ultimo else by(a, 6.2, .8); kw = dict(alto=.12, e=(8, 30), picchia=1.5) if nome == 'm' else dict(alto=.09, tacco=(12, 40))
            arto.terra(a_, b_, dx + r.uniform(-.02, .02), ym + dy + r.uniform(-.03, .03), (-10 if arto.l == 'R' else 10) + r.uniform(-3, 3), **kw); (f_m if nome == 'm' else f_p).append((a, 1.))
            if ultimo: break
    # --- fermo: annusa per terra, poi l'aria; minaccia battendo le mani; carica
    R.terra(7.46, 10.20, -.50, by(7, 7) - 1.12, alto=.10, e=(8, 18), sfalsa=.16).terra(10.42, 13.92, -.50, by(7, 7) - .98, alto=.16, e=(10, 34)); L.terra(10.30, 13.88, .48, by(7, 7) - 1.02, alto=.16, e=(10, 34)); f_m += [(7.46, .5), (10.30, 1.4), (10.42, 1.4)]
    PL.terra(13.98, 14.20, .28, by(13.98, 14.20) + .02, 8, tacco=(24, 60)); PR.terra(14.02, 14.24, -.26, by(14.02, 14.24) - .02, -8, tacco=(24, 60)); f_p += [(14.0, .8)]
    # --- la corsa: due appoggi davanti, due dietro, e in mezzo vola
    t = 14.28
    while t < 18.2:
        q = .47; L.terra(t, t + .17, .30, by(t, t + .17) - .86, 6, alto=.20, e=(6, 42), picchia=1.4); R.terra(t + .05, t + .21, -.30, by(t + .05, t + .21) - .86, -6, alto=.20, e=(6, 42), picchia=1.4); PL.terra(t + .19, t + .41, .25, by(t + .19, t + .41) + .10, 6, tacco=(20, 62)); PR.terra(t + .23, t + .45, -.24, by(t + .23, t + .45) + .10, -6, tacco=(20, 62)); f_m.append((t + .02, 1.8)); f_p.append((t + .21, 1.6)); t += q
    L.terra(t, t + .24, .36, by(t, t + .24) - .92, 8, alto=.16, e=(6, 34)); R.terra(t + .07, t + .34, -.38, by(t + .07, t + .34) - .92, -8, alto=.16, e=(6, 34)); PL.terra(t + .22, 20.5, .34, by(19.4, 19.4) - .10, 14, tacco=(20, 20)); PR.terra(t + .32, 20.5, -.36, by(19.4, 19.4) + .14, -14, tacco=(20, 20)); L.terra(t + .50, 20.5, .48, by(19.4, 19.4) - 1.04, 10, alto=.12, e=(8, 16)); R.terra(t + .62, 20.5, -.50, by(19.4, 19.4) - .98, -10, alto=.12, e=(8, 16)); f_m += [(t, 1.6), (t + .07, 1.2), (t + .50, 1.2), (t + .62, 1.)]; f_p += [(t + .22, 1.4), (t + .32, 1.)]; t1 = t
    for x in 'LR': mani[x].calcola(T, c.bacino[:, :2]); piedi[x].calcola(T, c.bacino[:, :2])
    ml, mr, pl, pr = L.carico, R.carico, PL.carico, PR.carico; corre = finestra(T, 13.9, 14.2, 18.3, 18.7); cammina = 1 - liscio_(T, 5.4, 6.2)
    # ============================================================ il corpo
    c.bacino[:, 0] = -.08; c.bacino[:, 2] = P((0, .765), (5.4, .765), (6.35, .845), (7.9, .845), (8.6, .78), (10.2, .75), (10.8, .78), (13.2, .77), (13.72, .64), (14.0, .74), (14.5, .76), (18.2, .75), (18.7, .70), (19.3, .75), (20, .75))
    c.bacino_rot[:, 0] = P((0, 23), (5.5, 24), (6.4, 29), (7.9, 29), (8.6, 21), (10.2, 23), (10.7, 15), (13.2, 18), (13.72, 31), (14.05, 16), (14.4, 20), (18.2, 20), (18.7, 27), (19.3, 22), (20, 21)); c.busto[:, 0] = P((0, 9), (6, 10), (10.2, 9), (10.7, -5), (13.2, 5), (13.72, 21), (14.05, -4), (14.4, 4), (18.2, 5), (18.7, 14), (19.3, 6), (20, 3)); c.busto[:, 1] = -5.
    # i due balzi al secondo: raccolto quando le zampe di dietro passano sotto, disteso quando spingono
    fase = 2 * np.pi * (T - 14.28) / .47; c.bacino_rot[:, 0] += 10 * np.cos(fase - 3.0) * corre; c.busto[:, 0] += 15 * np.cos(fase - 3.0) * corre; c.bacino[:, 2] += .035 * np.cos(fase + .2) * corre
    passo = 2 * np.pi * (T + .35) / Pq; c.bacino_rot[:, 2] += 5 * np.sin(passo + .6) * cammina; c.busto[:, 2] += -8 * np.sin(passo + .2) * cammina; c.bacino[:, 2] += .012 * np.cos(2 * passo + .5) * cammina
    qu = 1 - corre; c.bacino[:, 0] += .045 * morbido(pl - pr, .07) * qu; c.bacino_rot[:, 1] += 6.5 * morbido(pr - pl, .05) * qu; c.busto[:, 1] += 6. * morbido(mr - ml, .05) * qu; c.busto[:, 2] += 4. * morbido(mr - ml, .07) * qu
    c.bacino[:, 2] -= colpi(T, [(t_ + .005, .018 * k) for t_, k in f_p if t_ > .1], 2.6, .30) + colpi(T, [(t_ + .005, .008 * k) for t_, k in f_m if t_ > .1], 2.4, .34); c.busto[:, 0] += colpi(T, [(t_ + .005, 2.2 * k) for t_, k in f_m if t_ > .1], 2.7, .28)
    # ============================================================ respiro e branchie: piano camminando, a strappi annusando, forte correndo
    c.respiro = .15 + .55 * np.clip(np.sin(passo) * .5 + .5, 0, 1) * cammina; fi = [(6.55, 6.95), (7.25, 7.5), (7.62, 7.95), (8.5, 8.85), (9.05, 9.5)]
    c.respiro = c.respiro + P((0, 0), (6.2, 0), (6.5, .1), (6.72, .8), (6.95, .2), (7.2, .2), (7.36, .7), (7.5, .3), (7.7, .9), (8.1, .1), (8.45, .1), (8.65, .8), (8.8, .5), (9.1, 1.), (9.7, .1), (10.2, .3), (10.75, 1.1), (11.5, .4), (11.8, .9), (12.3, .3), (12.9, .8), (13.5, .2), (13.75, 1.), (14.2, .4), (20, .4)) + .4 * np.clip(np.cos(fase), 0, 1) * corre + P((0, 0), (18.6, 0), (19., .7), (19.4, 0), (19.8, .7), (20, .5))
    for t_, d, q in [(k * Pq + .5, .6, .7) for k in range(4)] + [(6.8, .4, .7), (7.75, .4, .9), (9.15, .6, 1.), (10.8, .8, 1.15), (11.75, .5, .8), (12.5, .6, .8), (13.7, .4, 1.)] + [(14.4 + .47 * k, .3, .9) for k in range(9)] + [(19.0, .5, 1.), (19.6, .5, .9)]:
        for i in range(5): e = .042 * i; s.branchie[:, i] = np.maximum(s.branchie[:, i], q * pista(T, (t_ + e, 0, 'f'), (t_ + e + .28 * d, 1, 'f'), (t_ + e + d, 0, 'f')) * ((T > t_ + e) & (T < t_ + e + d)))
    # ============================================================ la testa: cammina guardando avanti con la testa che oscilla dalla parte del passo; poi annusa; poi morde
    b0 = by(7, 7); pe = finestra(T, 6.0, 6.5, 13.4, 13.75); bo = P((0, (0, b0 - 1.6, .62)), (6.3, (.05, b0 - 1.55, .55)), (6.75, (.18, b0 - 1.62, .24)), (7.15, (.10, b0 - 1.60, .22)), (7.5, (-.20, b0 - 1.62, .22)), (7.9, (-.30, b0 - 1.55, .30)), (8.35, (-.05, b0 - 1.5, .70)), (8.7, (.10, b0 - 1.58, .98)), (9.15, (.04, b0 - 1.62, 1.04)), (9.9, (.0, b0 - 1.52, .86)),
                                                                           (10.55, (.0, b0 - 1.42, .98)), (11.0, (.0, b0 - 1.50, .95)), (11.36, (.0, b0 - 1.40, .98), 'f'), (11.50, (-.04, b0 - 1.72, .90), 'u1.8'), (11.70, (.0, b0 - 1.55, .93)), (12.02, (.02, b0 - 1.42, .98), 'f'), (12.16, (.06, b0 - 1.76, .88), 'u1.8'), (12.45, (.0, b0 - 1.60, .90)), (13.2, (.0, b0 - 1.48, .84)), (20, (0, b0 - 1.5, .7)))
    # (di fronte e di tre quarti la bocca chiusa ride se il muso sta fra -15 e +35 gradi: quando la camera sta lì il muso è alto, e la testa pende dalla parte dell'occhio che si vede)
    gi = 4 * np.sin(passo - .5) * cammina + P((0, 0), (3.2, 0), (3.7, 13), (4.5, 11), (5.0, 0), (6.3, 6), (6.75, 14), (7.15, 8), (7.5, -12), (7.9, -20), (8.35, -6), (8.7, 4), (9.15, 8), (9.9, 2), (10.3, 0), (11.5, 3), (12.16, -3), (13.4, 0), (19.0, 0), (19.40, 15), (20, 16))
    gu = 2.5 * np.cos(2 * passo - .6) * cammina + P((0, -2), (2.5, -3), (3.0, -11), (3.7, -16), (4.6, -15), (5.95, -14), (6.15, 2), (6.35, 20), (6.75, 34), (7.5, 36), (7.9, 28), (8.35, 0), (8.7, -22), (9.15, -27), (9.9, -20), (10.6, -18), (11.36, -20), (11.50, -2), (11.8, -8), (12.02, -18), (12.16, 0), (12.45, -14), (13.3, -15), (13.72, 12), (14.1, -4), (18.2, -4), (18.7, 8), (18.98, -2), (19.2, -13), (19.4, -18), (20, -20)) + 4 * np.cos(fase - 2.4) * corre
    ro = 3 * np.sin(passo + .3) * cammina + P((0, 0), (3.2, 0), (3.7, 11), (4.7, 8), (5.6, 5), (6.4, 4), (6.75, -10), (7.5, 10), (7.9, 12), (8.35, 0), (8.7, 12), (9.15, 15), (9.9, 5), (10.5, 0), (11.36, 4), (11.50, 14), (11.8, 0), (12.02, -4), (12.16, -15), (12.5, 6), (13.2, 9), (13.7, 0), (19, 0), (19.40, 15), (20, 18))
    for t_ in (6.70, 6.84, 7.42, 7.56, 7.72, 8.62, 8.76, 9.08): gu = gu - colpi(T, [(t_ - .05, 3.4)], 3.6, .42); bo[:, 2] += colpi(T, [(t_ - .05, .015)], 3.6, .42)
    gu = gu + colpi(T, [(t_ + .045, 1.6 * k) for t_, k in f_m if t_ > .1], 3.0, .26); tremo = finestra(T, 10.65, 10.8, 11.1, 11.3); gu = gu + 1.0 * rumore(T, 21, 3) * tremo; gi = gi + .9 * rumore(T, 19, 4) * tremo; vivo = finestra(T, 5.8, 6.4, 13.2, 13.5); bo = bo + rumore(T, 1.7, 11, 3) * np.array((.010, .006, .008)) * vivo[:, None]
    base = {x: getattr(c, x).copy() for x in ('bacino', 'busto', 'testa', 'collo', 'allunga')}
    for giro in range(2):
        for x, k in base.items(): setattr(c, x, k.copy())
        for x, k, ca in (('L', 1, ml), ('R', -1, mr)):
            if giro: o = prima['petto']; q = np.einsum('nji,nj->ni', o[0], mani[x].dove - o[1]) + PO.TESTE[PO.IDX['petto']]; av, al = np.clip(6 + 26 * -(q[:, 1] + .55), -14, 24), np.clip((q[:, 2] - 1.35) * 24, -4, 16)
            else: av, al = 10., 0.
            s.clav[x][:, 0] = av; s.clav[x][:, 1] = (4 if k > 0 else -1) + 8 * morbido(ca, .035) + 6 * finestra(T, 10.3, 10.7, 12.8, 13.3) + al; s.clav[x] = morbido(s.clav[x], .02)
        c.guarda(gi, gu, ro, bocca=bo, peso=pe, arti=s.arti()); dolce = 1 - finestra(T, 11.2, 11.3, 12.4, 12.5)
        for x in ('bacino', 'busto', 'bacino_rot', 'testa', 'collo', 'allunga'): v = getattr(c, x); w = dolce if v.ndim == 1 else dolce[:, None]; setattr(c, x, v * (1 - w) + morbido(v, .024) * w)
        prima = c.ossa()
    # ============================================================ la faccia
    f = s.faccia; f['bocca'] = P((0, -17.5), (6.2, -17.5), (6.6, -15), (7.9, -15), (8.4, -18), (10.2, -18), (10.32, -15), (10.7, 62), (11.0, 58), (11.36, 63), (11.47, 50, 'l'), (11.52, 6, 'l'), (11.56, -14, 'u'), (11.66, -13), (11.86, 52), (12.02, 62), (12.13, 48, 'l'), (12.18, 4, 'l'), (12.22, -14, 'u'), (12.7, -15), (13.0, -17), (13.6, -15), (18.2, -15), (19.2, -18), (20, -18)) + 1.6 * rumore(T, 23, 23) * tremo; f['ringhio'] = np.clip(P((0, .75), (3.2, .7), (3.7, .8), (5, .6), (6.2, .7), (6.6, .9), (7.8, .9), (8.4, .6), (10.2, .6), (10.35, .95), (12.3, .9), (12.8, .85), (13.4, .8), (14, .95), (18.5, .9), (19.5, .8), (20, .8)) * (1 + .22 * rumore(T, 15, 21)), 0, 1.1)
    f['serio'] = (3.4 + .8 * finestra(T, 6.1, 6.6, 7.9, 8.4)) * (1 - B.liscio(f['bocca'], -12, 18)) * (1 + .12 * rumore(T, .8, 41)); f['storto'] = P((0, .5), (6.1, .5), (6.5, .2), (8.0, .2), (8.5, .7), (10.1, .7), (10.4, 0), (12.4, 0), (13, .7), (20, .7)); s.labbro = P((0, (2.4, 1.7, .8)), (10.1, (2.3, 1.6, .7)), (10.4, (0, 0, 0)), (12.4, (0, 0, 0)), (13., (2.3, 1.6, .7)), (20, (2.4, 1.7, .8))); f['mascella_lato'] = P((0, 1.6), (10.1, 1.6), (10.4, 0), (12.4, 0), (13, 1.6), (20, 1.6))
    f['protende'] = P((0, 0), (11.34, .1, 'f'), (11.45, .75), (11.51, 1.), (11.57, .5), (11.72, .12), (12.0, .1), (12.11, .75), (12.17, 1.), (12.24, .5), (12.6, .1), (20, 0)) * (T > 10.4); f['rovescia'] = P((0, 0), (11.36, 0, 'f'), (11.43, 1, 'f'), (11.62, 1, 'f'), (11.74, 0, 'f'), (12.02, 0, 'f'), (12.09, 1, 'f'), (12.36, 1, 'f'), (12.5, 0, 'f'), (20, 0)); f['muso_su'] = P((0, 0), (10.3, 0), (10.7, 1), (11.55, .8), (12.0, 1), (12.4, .5), (13, .1), (20, .1))
    f['palpebre'] = P((0, .40), (6.2, .38), (8.3, .30), (8.7, .22), (10.1, .40), (10.25, .42), (10.40, .05), (11.36, .1), (11.45, .35), (11.7, .1), (12.1, .35), (12.5, .2), (13.0, .40), (20, .44)); na = 0 * T + .15
    for t_ in (6.70, 6.84, 7.42, 7.56, 7.72, 8.62, 8.76, 9.08): na = na + pista(T, (t_ - .09, 0, 'f'), (t_ - .01, 1, 'f'), (t_ + .11, 0, 'f')) * (abs(T - t_) < .12)
    f['narici'] = np.clip(na + P((0, 0), (10.2, 0), (10.6, .8), (12.5, .5), (13.8, .6), (20, .6)), 0, 1.1); f['gola'] = P((0, .05), (10.4, .05), (10.75, 1.), (11.1, .7), (11.5, .25), (12.0, .8), (12.2, .2), (13, .1), (20, .1)) + .1 * rumore(T, 9, 31) * finestra(T, 10.7, 10.8, 12.4, 12.6)
    s.lingua[:, 0] = P((0, 0), (10.4, 0), (10.8, 14), (11.5, 2), (12.0, 12), (12.2, 0), (20, 0)); s.lingua[:, 1] = P((0, 0), (10.4, 0), (10.8, 12), (11.5, 2), (12.0, 10), (12.2, 0), (20, 0)); gx = P((0, 6), (3.6, 6), (3.75, 20), (4.6, 18), (4.8, 6), (6.5, 14), (8.4, 4), (8.7, 20), (9.6, 10), (10.4, 18), (13.6, 14), (19.2, 10), (19.4, 24), (20, 24)); s.occhi['L'] = np.stack([gx, 2 + 0 * T], 1); s.occhi['R'] = np.stack([gx, 0 * T], 1)
    # ============================================================ gomiti e coda
    st = corre[:, None]; s.gomiti['L'] = np.tile((.7, .9, .2), (s.n, 1)) * (1 - st) + np.tile((.35, .9, .35), (s.n, 1)) * st; s.gomiti['R'] = np.tile((-.7, .9, .2), (s.n, 1)) * (1 - st) + np.tile((-.35, .9, .35), (s.n, 1)) * st
    fa = 2 * np.pi * np.cumsum(P((0, 1 / Pq), (5.4, 1 / Pq), (6.4, .4), (10.2, .45), (10.8, .9), (13.5, .6), (14.2, 1.1), (18.2, 1.1), (19.2, .5), (20, .5))) / FPS; am = P((0, 7), (5.4, 7), (6.6, 4), (10.2, 5), (10.8, 7), (13.6, 3), (14.2, 4), (18.5, 5), (20, 6)); su = P((0, 4), (6, 5), (10.2, 6), (10.7, 12), (13.4, 7), (13.72, 10), (14.1, 0), (18.3, 2), (18.9, 10), (20, 7))
    for k in range(6): s.coda[:, k, 0] = am * np.sin(fa - .75 * k) * (.7 + .12 * k); s.coda[:, k, 1] = su * (1.25 - .15 * k) + .35 * am * np.sin(2 * fa - .9 * k) + 5 * np.cos(fase - 1.2 - .5 * k) * corre
    s.eventi = sorted([(t_, 'piede') for t_, _ in f_p] + [(t_, 'mano') for t_, _ in f_m]); return s


def liscio_(T, a, b): return B.liscio(T, a, b)


# le inquadrature: da, a, posto della camera e punto guardato (rispetto al bacino, a terra), campo verticale, quanto si avvicina mentre gira (m)
RIPRESE = [(0.0, 2.95, (3.75, -.60, .62), (0, -.32, .84), 36, 0.),          # di fianco: cammina
           (2.95, 6.10, (1.45, -3.65, .26), (0, -.95, .82), 36, .35),      # di tre quarti, da terra: ti guarda e viene avanti
           (6.10, 8.80, (2.95, -1.80, .30), (0, -.86, .66), 36, .15),      # di fianco, vicino: annusa per terra e alza il muso
           (8.80, 13.45, (1.45, -3.60, .28), (0, -1.02, .82), 36, .26),    # di tre quarti: annusa l'aria, minaccia e morde due volte
           (13.45, 19.2, (4.2, -.35, .55), (0, -.28, .80), 36, 0.),        # di fianco: corre
           (19.2, 20.1, (1.6, -3.40, .24), (0, -.92, .84), 36, .10)]       # si ferma e ti guarda


def camera(T, y):
    """posto, punto guardato e campo della camera a ogni fotogramma (y = la strada del bacino)"""
    P, G, F = np.zeros((len(T), 3)), np.zeros((len(T), 3)), np.zeros(len(T))
    for a, b, p, g, campo, avanti in RIPRESE:
        i = (T >= a - 1e-6) & (T < b - 1e-6); d = V(g) - V(p); d = d / np.linalg.norm(d); base = np.stack([0 * y[i], y[i], 0 * y[i]], 1); P[i] = base + V(p) + d * (avanti * (T[i] - a) / (b - a))[:, None]; G[i] = base + V(g); F[i] = campo
    return P, G, F


if __name__ == '__main__':
    T = A.tempo(DURATA); s = scena(T); D = s.cuoci(); tm = dict(luce=0., lampi=[], richiamo=99, minaccia=99, giro=99, esita=99, porta=99, apre=99); np.savez(B.LAVORO + '/vetrina.npz', D=D.astype(np.float32), T=T, eventi=json.dumps(s.eventi), tempi=json.dumps(tm)); print('fotogrammi', len(D), 'strada da', s.corpo.bacino[0, 1].round(2), 'a', s.corpo.bacino[-1, 1].round(2))
    if '--esporta' in sys.argv:
        import esporta as E
        E.scrivi(B.LAVORO + '/vetrina.glb', {'vetrina': (T, D)}); P, G, F = camera(T, s.corpo.bacino[:, 1]); g = B.in_gltf
        json.dump(dict(fps=FPS, camera=np.c_[g(P), g(G), F].round(4).tolist()), open(B.LAVORO + '/vetrina.json', 'w'))
