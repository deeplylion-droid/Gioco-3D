"""Il corridoio dello scafo col kit «ferro, carta» (interni_kit.py): a sud la nave, a nord la vacanza.
Lo chiama ambienti1_build.py al posto di corridoio() (INTERNI_KIT=0 per quello di prima).
x 0..22, y 0..2,6, h 2,7. Le nicchie di ferro arretrano di 25 cm dietro y 0; fra x 13,75 e 19 il muro resta piatto (il
cartellone, la porta e il vano della scala delle pompe). A nord la carta, col cancelletto a pantografo a x 6-7,6."""
import math, os
import bpy
from mathutils import Vector
import ambienti1_lib as L
import ambienti1_hq as HQ
import interni_kit as K

R = math.radians
X0, X1, Y0, Y1, H = 0.0, 22.0, 0.0, 2.6, 2.7
PROF = 0.25
PORTA_W = (0.80, 1.80, 0.15, 2.05)      # la porta stagna a ovest (y da, a; z da, a)
CANCELLO = (6.0, 7.6, 2.2)
OBLO = (3.1, 10.6, 19.5)


def _sm(a, b, x):
    t = max(0.0, min(1.0, (x - a) / (b - a)))
    return t * t * (3 - 2 * t)


def strappo(u, z):
    """Dove la carta non c'è più: la grande spelatura fra x 9,2 e 12, più bassa verso est, e qualche morso piccolo."""
    n = 0.32 * K.rum(u * 2.1, z * 2.3, 3.0) + 0.16 * K.rum(u * 6.5, z * 5.0, 8.0)
    k = 0.0
    alto = 2.30
    # tre teli che si sono aperti, ognuno fino a una quota sua
    for c, w, giu in ((9.72, 0.24, 1.50), (10.72, 0.44, 1.12), (11.52, 0.20, 1.62)):
        d = max(abs(u - c) - w * (0.35 + 0.65 * _sm(giu, alto, z)), (giu - z) * 0.9, 0) / 0.17
        k = max(k, 1.0 - 0.5 * d)
    for cu, cz, ru, rz in ((1.35, 2.18, 0.42, 0.20), (4.75, 1.04, 0.16, 0.22), (14.9, 2.12, 0.22, 0.26), (19.9, 1.02, 0.55, 0.26), (21.2, 2.2, 0.35, 0.3)):
        d = math.hypot((u - cu) / ru, (z - cz) / rz)
        k = max(k, 1.0 - 0.5 * d)
    return max(0.0, min(1.0, k + n * (0.8 if k > 0.05 else 0.25)))


def muffa(u, z):
    linea = 0.30 + 0.07 * u
    v = 0.5 * _sm(linea + 0.25, linea - 0.15, z) + 0.45 * _sm(2.0, 2.3, z) * max(0, 0.4 + K.rum(u * 0.9, 1.0, 5.0))
    return max(0, min(1, v + 0.55 * max(0, K.rum(u * 0.8, z * 1.2, 44.0)) + 0.1))


BOLLE = [(2.6, 1.55, 0.30, 0.42, 0.030), (5.35, 1.75, 0.26, 0.30, 0.028), (12.35, 1.45, 0.34, 0.36, 0.034), (13.6, 1.9, 0.30, 0.26, 0.028),
         (15.7, 1.35, 0.42, 0.30, 0.032), (18.6, 1.7, 0.34, 0.44, 0.034), (20.6, 1.6, 0.3, 0.34, 0.03)]


# dove è attaccato il primo disegno (StoriaD1, x 8,6): lì la carta è tesa (e nello shader non respira: KitInterni)
FOGLIO = (8.10, 9.10, 1.00, 1.75)


def gonfio(u, z):
    if FOGLIO[0] < u < FOGLIO[1] and FOGLIO[2] < z < FOGLIO[3]:
        return 0.0
    g = 0.004 * abs(K.rum(u * 3.0, z * 2.4, 12.0))
    for cu, cz, ru, rz, a in BOLLE:
        d = math.hypot((u - cu) / ru, (z - cz) / rz)
        if d < 1:
            g = max(g, a * (1 - d * d) ** 1.4 * (0.85 + 0.4 * K.rum(u * 5, z * 5, 2.0)))
    return g


def corridoio(B, M):
    L.usa_collezione('corridoio')
    S, N, W, E = K.Parete('S', Y0), K.Parete('N', Y1), K.Parete('W', X0), K.Parete('E', X1)
    statico = []
    # ---- pavimento e ponte sopra (coi varchi), e la collisione liscia dei muri: i muri che si vedono sono del kit
    L.raccogli(True)
    statico.append(L.scatola('corridoio_pav', (-0.2, Y0, -0.2), (X1 + 0.2, Y1 + 0.2, 0), M['piastrelle_pavimento']))
    statico.append(L.scatola('corridoio_pav_pompe', (17.0, -0.2, -0.2), (18.0, 0, 0), M['piastrelle_pavimento']))
    statico.append(L.scatola('corridoio_sof', (-0.2, -PROF - 0.05, H), (X1 + 0.2, Y1 + 0.2, H + 0.2), M['soffitto_lamiera']))
    L.raccogli(False)
    a, b, za = CANCELLO
    ya, yb, pz0, pz1 = PORTA_W
    for lo, hi in [((-0.2, -0.3, 0), (17.0, 0, H)), ((18.0, -0.3, 0), (X1 + 0.2, 0, H)), ((17.0, -0.2, 2.05), (18.0, 0, H)),
                   ((-0.2, Y1, 0), (a, Y1 + 0.2, H)), ((b, Y1, 0), (X1 + 0.2, Y1 + 0.2, H)), ((a, Y1, za), (b, Y1 + 0.2, H)),
                   ((-0.2, Y0, 0), (0, ya, H)), ((-0.2, yb, 0), (0, Y1, H)), ((-0.2, ya, pz1), (0, yb, H)), ((-0.2, ya, 0), (0, yb, pz0)),
                   ((X1, Y0, 0), (X1 + 0.2, 0.7, H)), ((X1, 1.9, 0), (X1 + 0.2, Y1, H)), ((X1, 0.7, 2.1), (X1 + 0.2, 1.9, H))]:
        L.col_scatola(lo, hi)
    # il dietro dei muri: chiude la luce (dalle nicchie si vedrebbe il vuoto)
    for lo, hi in [((-0.2, -PROF - 0.08, 0), (13.8, -PROF - 0.035, H)), ((18.95, -PROF - 0.08, 0), (X1 + 0.2, -PROF - 0.035, H)),
                   ((0, Y1 + 0.004, 0), (a, Y1 + 0.2, H)), ((b, Y1 + 0.004, 0), (X1, Y1 + 0.2, H)), ((a, Y1 + 0.004, za), (b, Y1 + 0.2, H)),
                   ((-0.2, -PROF, 0), (-0.004, ya, H)), ((-0.2, yb, 0), (-0.004, Y1 + 0.2, H)), ((-0.2, ya, pz1), (-0.004, yb, H)), ((-0.2, ya, 0), (-0.004, yb, pz0)),
                   ((X1 + 0.004, -PROF, 0), (X1 + 0.2, 0.7, H)), ((X1 + 0.004, 1.9, 0), (X1 + 0.2, Y1 + 0.2, H)), ((X1 + 0.004, 0.7, 2.1), (X1 + 0.2, 1.9, H))]:
        statico.append(L.scatola('corridoio_dietro', lo, hi, M['soffitto_lamiera']))

    # ---- FERRO: il muro sud
    F = K.Mucchio('scafo_ferro')
    p = K.PASSO
    tipi = {0: ('cieco', None), 1: ('valvole', 1.9), 2: ('oblo', (OBLO[0], None)), 3: ('ruggine', None), 4: ('coibente', None), 5: ('naspo', 6.85),
            6: ('impianti', None), 7: ('ruggine', None), 8: ('oblo', (OBLO[1], None)), 9: ('ruggine', None), 10: ('coibente', None)}
    mod = [(p * i, p * (i + 1), *tipi[i]) for i in range(11)]
    mod += [(19.0, 20.0, 'oblo', (OBLO[2], None)), (20.0, 21.0, 'valvole', 20.5), (21.0, 22.0, 'cieco', None)]
    K.scafo_sud(F, S, X1, H, PROF, mod)
    for i, x in enumerate([0.06] + [p * k for k in range(1, 11)] + [13.75, 19.0, 20.0, 21.0, 21.94]):
        K.ordinata(F, S, x, H, PROF, 100 + i)
    K.cavi(F, S, 0.0, 13.75, p, 1.985, -0.13, 5)
    K.cavi(F, S, 19.0, 22.0, 1.0, 1.985, -0.13, 6)
    # le spalle fra la nicchia e il muro piatto
    for x, s in ((13.75, 1), (19.0, -1)):
        F.scatola('pelle_ferro', (x - 0.004 + s * 0.03, -PROF, 0), (x + 0.004 + s * 0.03, 0.012, H), 0, (0, 0.2, 0.4, 0))
    # il muro piatto: lamiere chiodate una sull'altra, coi bordi che si accavallano
    col = lambda q: (0, max(0, 0.15 + 0.4 * K.rum(q.x, q.z, 60)), max(0, min(1, 0.22 + 0.5 * K.rum(q.x * 1.5, q.z, 61) + (0.35 if q.z < 0.2 else 0))), 0)
    def lamiera(u0, u1, z0, z1, d):
        F.griglia('pelle_ferro_piatto', lambda s, t: S.p(u0 + (u1 - u0) * s, d + 0.003 * K.rum((u0 + (u1 - u0) * s) * 2, (z0 + (z1 - z0) * t) * 2, 7), z0 + (z1 - z0) * t),
                  max(2, round((u1 - u0) / 0.12)), max(2, round((z1 - z0) / 0.12)), lambda s, t: (u0 + (u1 - u0) * s, z0 + (z1 - z0) * t), col, gira=S.specchia())
        F.parete_scatola('pelle_ferro_piatto', S, u0, u1, -0.004, d - 0.004, z0, z1, 0, col)
        nn = Vector((0, 1, 0))
        n = max(1, round((u1 - u0) / 0.13))
        for k in range(n + 1):
            for z in (z0 + 0.03, z1 - 0.03):
                F.rivetto('pelle_ferro_piatto', S.p(u0 + 0.03 + (u1 - u0 - 0.06) * k / n, d, z), nn, 0.010, (0, 0, 0.45, 0))
        n = max(1, round((z1 - z0) / 0.13))
        for k in range(1, n):
            for u in (u0 + 0.03, u1 - 0.03):
                F.rivetto('pelle_ferro_piatto', S.p(u, d, z0 + 0.03 + (z1 - z0 - 0.06) * k / n), nn, 0.010, (0, 0, 0.45, 0))
    for u0, u1 in ((13.78, 15.42), (15.40, 16.92), (18.08, 18.97)):
        lamiera(u0, u1, 0.0, 2.10, 0.012); lamiera(u0, u1, 2.08, H, 0.017)
    lamiera(16.92, 18.08, 2.13, H, 0.014)
    # le due paratie di testa
    K.paratia(F, W, 0.0, Y1, H, [PORTA_W], seme=11)
    K.paratia(F, E, 0.0, Y1, H, [(0.7, 1.9, 0.0, 2.1)], seme=12)
    K.telaio_stagno(F, W, *PORTA_W)
    # i bagli sotto il ponte, in linea con le ordinate
    for i, x in enumerate([p * k for k in range(1, 18)]):
        K.baglio(F, x, -PROF if (x < 13.8 or x > 19.0) else 0.0, Y1, H, 200 + i)
    # sopra la carta: la fascia di ferro nuda fino al cielino, dove passano i tubi
    for u0, u1 in ((0.0, a), (a, b), (b, X1)):
        F.griglia('pelle_ferro', lambda s, t: N.p(u0 + (u1 - u0) * s, 0.0, (0.0 if u1 != b else za) + (H - (0.0 if u1 != b else za)) * t), max(2, round((u1 - u0) / 0.15)), 18,
                  lambda s, t: (u0 + (u1 - u0) * s, H * t), lambda q: (0, max(0, 0.25 + 0.5 * K.rum(q.x, q.z, 71)), max(0, min(1, 0.45 + 0.6 * K.rum(q.x * 1.3, q.z * 1.4, 72))), 0), gira=N.specchia())
    statico_kit = [F.oggetto()]

    # ---- CARTA: il muro nord
    C = K.Mucchio('scafo_carta')
    t = 0.085
    for i, (u0, u1) in enumerate([(0.0, a - t), (b + t, X1)]):
        n = max(1, round((u1 - u0) / 0.625))
        manca = () if i == 0 else (4,)
        storti = (2,) if i == 0 else (13,)
        K.boiserie(C, N, u0, u1, 30 + i, mancanti=manca, storti=storti)
        K.carta(C, N, u0, u1, 0.94, 2.27, strappo, muffa, gonfio, seme=i)
        K.cornice(C, N, u0, u1)
    K.corrimano(C, N, 0.10, a - t - 0.06)
    # (manca mezzo metro intorno a x 8,6: lì c'è il primo disegno, un A3 dritto che arriva a 1,03 m)
    K.corrimano(C, N, b + t + 0.06, 8.33)
    K.corrimano(C, N, 8.87, X1 - 0.12, cadente=(10.10, 11.20))
    K.rivestimento_porta(C, N, a, b, za)
    # i tre teli ripiegati in giù, ognuno sul fondo del suo strappo; e i nastri rimasti attaccati in cima
    for (u, w, z, lu, s) in ((9.72, 0.30, 1.50, 0.52, 1), (10.74, 0.44, 1.13, 0.46, 4), (11.52, 0.26, 1.62, 0.66, 5), (19.8, 0.30, 1.12, 0.30, 8)):
        K.striscia(C, N, u, w, z, lu, s)
    for (u, w, lu, s) in ((9.98, 0.12, 0.62, 2), (10.36, 0.15, 0.95, 3), (10.86, 0.08, 0.48, 7), (11.20, 0.18, 0.82, 9), (1.25, 0.16, 0.52, 11), (21.2, 0.20, 0.60, 13), (14.88, 0.11, 0.40, 15)):
        K.striscia(C, N, u, w, 2.262, lu, s, fuori=0.035, dall_alto=True)
    # la striscia che si può tirare via (ToccaInterni): un oggetto a parte, col perno in cima
    V = K.Mucchio('striscia_viva')
    K.striscia(V, N, 12.10, 0.26, 2.05, 0.82, 17, fuori=0.045, dall_alto=True)
    L.origine(V.oggetto(angolo=60), (12.10, Y1 - 0.01, 2.05))
    K.applique(C, N, 3.6, 1.93, False)
    K.applique(C, N, 12.6, 1.93, True)
    statico_kit.append(C.oggetto(angolo=50))

    # ---- la porta stagna a ovest, chiusa: cardine a nord, si apre nel corridoio
    ob, vo = K.porta_stagna('porta_stagna_ovest', (0.03, yb + 0.02, 0.0), K.Parete('W', X0 + 0.040), yb - 0.005, -1, yb - ya - 0.01, pz0 + 0.005, pz1 - 0.005)

    # ---- cancelletto a pantografo con la catena
    cancelletto(a, b, za)

    # ---- quello che resta com'era
    statico.append(B.cornice_porta('telaio_tagliafuoco', 'E', 0.7, 1.9, 2.1, X1, M, M['vernice_rossa']))
    statico.append(B.cornice_porta('telaio_pompe', 'S', 17.0, 18.0, 2.05, Y0, M, M['vernice_gialla']))
    statico.append(L.scatola('soglia_pompe', (17.0, -0.2, 0), (18.0, 0.04, 0.03), M['vernice_gialla']))
    tubi = [*B.tubo_grande_con_valvola(M),
            L.tubo_percorso('tubo_rosso', [(0, 2.12, 2.48), (22, 2.12, 2.48)], 0.05, M['vernice_rossa'], passo_flange=2.5),
            L.tubo_percorso('tubo_sud', [(0, 0.22, 2.45), (16.4, 0.22, 2.45), (16.4, 0.22, 2.3), (22, 0.22, 2.3)], 0.06, M['metallo_grezzo'], passo_flange=2.5)]
    staffe = []
    for x in [1.2 + 2.5 * i for i in range(9)]:
        staffe.append(L.scatola('staffa', (x - 0.03, 2.0, 2.345), (x + 0.03, 2.6, 2.36), M['metallo_grezzo']))
        staffe.append(L.scatola('staffa', (x - 0.03, 0.0, 2.36), (x + 0.03, 0.32, 2.4), M['metallo_grezzo']))
    statico += tubi + [L.unisci('staffe_tubi', staffe)]
    return statico, statico_kit


def cancelletto(a, b, za):
    """Il cancelletto a pantografo che chiude l'ingresso agli spogliatoi: guide, montanti a U, losanghe di piattina con
    i perni, la catena col lucchetto. Un oggetto solo, «cancelletto», che il gioco può nascondere o scorrere."""
    G = K.Mucchio('cancelletto')
    N = K.Parete('N', 2.6)
    d = -0.10                                    # nel vano, 10 cm dietro il filo della carta
    c = lambda q: (0, 0.15, max(0, min(1, 0.35 + 0.5 * K.rum(q.x * 3, q.z * 3, 91))), 0)
    G.parete_scatola('pelle_ferro_piatto', N, a, b, d - 0.022, d + 0.022, za - 0.035, za, 0.004, c)
    G.parete_scatola('pelle_ferro_piatto', N, a, b, d - 0.018, d + 0.018, 0.0, 0.012, 0.003, c)
    n = 12; w = (b - a - 0.06) / n; x0 = a + 0.03
    z0, z1 = 0.05, za - 0.06
    for i in range(n + 1):
        u = x0 + w * i
        larg = 0.016 if i in (0, n) else 0.008
        G.parete_scatola('pelle_ferro_piatto', N, u - larg, u + larg, d - 0.010, d + 0.010, 0.014, za - 0.036, 0.003, c)
    passo_z = w * 2 * 1.35
    m = int((z1 - z0) / passo_z)
    pz = (z1 - z0) / m
    # piattine incrociate: ognuna copre due montanti, una faccia davanti e una dietro
    for i in range(0, n, 2):
        u0, um, u1 = x0 + w * i, x0 + w * (i + 1), x0 + w * (i + 2)
        for k in range(m):
            za_, zb_ = z0 + pz * k, z0 + pz * (k + 1)
            for (p0, p1, dd) in ((N.p(u0, d + 0.013, za_), N.p(u1, d + 0.013, zb_), 1), (N.p(u0, d - 0.013, zb_), N.p(u1, d - 0.013, za_), -1)):
                v = (p1 - p0); q = Vector((0, 1, 0)).cross(v).normalized() * 0.009; o = Vector((0, 0.0018, 0))
                vs = [p0 + q + o, p1 + q + o, p1 - q + o, p0 - q + o, p0 + q - o, p1 + q - o, p1 - q - o, p0 - q - o]
                fs = [[0, 1, 2, 3], [7, 6, 5, 4], [0, 4, 5, 1], [1, 5, 6, 2], [2, 6, 7, 3], [3, 7, 4, 0]]
                G.pezzo('pelle_ferro_piatto', vs, fs + [f[::-1] for f in ()], None, c, liscio=False)
            G.cilindro('pelle_ottone', N.p(um, d - 0.018, (za_ + zb_) / 2), N.p(um, d + 0.018, (za_ + zb_) / 2), 0.006, 8)
    # la catena: tre giri lenti fra il montante e lo stipite, e il lucchetto
    um = x0 + w * (n - 1)
    P = []
    for k in range(61):
        t = k / 60; f = t * 2 * math.pi * 2.5
        P.append(N.p(um + 0.045 * math.cos(f) + 0.055, d + 0.034 * math.sin(f), 1.08 - 0.05 * t + 0.008 * math.sin(f * 2)))
    P += [N.p(um + 0.075, d + 0.050, 1.040), N.p(um + 0.100, d + 0.051, 1.036), N.p(um + 0.118, d + 0.050, 1.022)]      # finisce nell'arco del lucchetto
    maglie(G, P)
    G.scatola('pelle_ottone', N.p(um + 0.075, d + 0.040, 0.925), N.p(um + 0.125, d + 0.062, 0.985), 0.005, (0, 0.2, 0.1, 0))
    G.tubo('pelle_cavo', [N.p(um + 0.084, d + 0.051, 0.98), N.p(um + 0.084, d + 0.051, 1.02), N.p(um + 0.100, d + 0.051, 1.036), N.p(um + 0.116, d + 0.051, 1.02), N.p(um + 0.116, d + 0.051, 0.98)], 0.005, 8, curva=4)
    ob = G.oggetto()
    L.origine(ob, (a, 2.7, 0))
    L.raccogli(False)
    return ob


def maglie(G, P, r=0.0042, lung=0.026):
    """Una catena lungo i punti: maglie ovali, una di piatto e una di taglio."""
    lun = [0.0]
    for q0, q1 in zip(P, P[1:]):
        lun.append(lun[-1] + (q1 - q0).length)
    s, k = 0.0, 0
    def punto(x):
        for i in range(1, len(P)):
            if lun[i] >= x:
                f = (x - lun[i - 1]) / max(1e-6, lun[i] - lun[i - 1])
                return P[i - 1].lerp(P[i], f), (P[i] - P[i - 1]).normalized()
        return P[-1], (P[-1] - P[-2]).normalized()
    while s < lun[-1]:
        c, t = punto(s)
        u = t.orthogonal().normalized()
        if k % 2:
            u = t.cross(u).normalized()
        an = []
        for j in range(13):
            f = 2 * math.pi * j / 12
            an.append(c + t * math.cos(f) * lung * 0.62 + u * math.sin(f) * lung * 0.36)
        G.tubo('pelle_cavo', an, r, 6, (0, 0, 0.3, 0), tappi=False)
        s += lung * 0.86; k += 1


def vetrocemento(x0, x1, y0, y1, z0, z1, lato=0.20):
    """La finestra di mattoni di vetro nel doppio tramezzo fra docce e lava-piedi: bugne tonde sulle due facce, malta fra
    uno e l'altro. Il vetro è un oggetto a parte («vetrocemento_vetro»: niente ombra, la luce passa)."""
    V, G = K.Mucchio('vetrocemento_vetro'), K.Mucchio('vetrocemento_malta')
    ny, nz = round((y1 - y0) / lato), round((z1 - z0) / lato)
    py, pz = (y1 - y0) / ny, (z1 - z0) / nz
    xc, sp = (x0 + x1) / 2, 0.045
    m = 0.007
    c = lambda q: (0, 0.5 * max(0, K.rum(q.y * 2, q.z * 2, 3)) + (0.4 if q.z < 0.7 else 0.1), 0.1, 0)
    for i in range(ny):
        for j in range(nz):
            ya, yb, za, zb = y0 + py * i + m, y0 + py * (i + 1) - m, z0 + pz * j + m, z0 + pz * (j + 1) - m
            for s in (-1, 1):
                def fn(u, v, s=s, ya=ya, yb=yb, za=za, zb=zb):
                    a, b = (u - 0.5) * 2, (v - 0.5) * 2
                    f = max(0, (1 - abs(a) ** 4) * (1 - abs(b) ** 4)) ** 0.5
                    onda = 0.0035 * math.cos(a * 7) * f
                    return Vector((xc + s * (sp + 0.018 * f + onda), ya + (yb - ya) * u, za + (zb - za) * v))
                V.griglia('vetrocemento', fn, 8, 8, lambda u, v: (u, v), (0, 0, 0, 0), gira=s < 0)
    for i in range(ny + 1):
        G.scatola('pelle_soffitto', (xc - sp - 0.004, y0 + py * i - m, z0), (xc + sp + 0.004, y0 + py * i + m, z1), 0, c)
    for j in range(nz + 1):
        G.scatola('pelle_soffitto', (xc - sp - 0.005, y0, z0 + pz * j - m), (xc + sp + 0.005, y1, z0 + pz * j + m), 0, c)
    # il davanzale e l'architrave, sulle due facce del tramezzo
    for za, zb in ((z0 - 0.002, z0 + 0.012), (z1 - 0.012, z1 + 0.002)):
        G.scatola('pelle_soffitto', (x0 - 0.01, y0, za), (x1 + 0.01, y1, zb), 0.003, c)
    for ya, yb in ((y0 - 0.002, y0 + 0.012), (y1 - 0.012, y1 + 0.002)):
        G.scatola('pelle_soffitto', (x0 - 0.01, ya, z0), (x1 + 0.01, yb, z1), 0.003, c)
    L.col_scatola((x0, y0, z0), (x1, y1, z1))
    V.oggetto(); G.oggetto()


def mucchio(c):
    """Una pila di asciugamani piegati che è scivolata: tre ancora in pila, storti, gli altri a ventaglio per terra, e uno
    aperto buttato sopra. Da lontano dice subito «asciugamani», con la riga azzurra."""
    A = K.Mucchio('asciugamano_corridoio')
    cx, cy, _ = c
    posa = [(0.0, 0.0, 0.0, 0.12), (0.030, 0.016, 0.0, -0.20), (0.005, 0.030, 0.0, 0.34), (-0.040, 0.010, 0.0, -0.09)]
    z = 0.0
    for i, (dx, dy, _z, a) in enumerate(posa):
        K.asciugamano_morbido(A, Vector((cx + dx, cy + dy, z)), 0.42, 0.28, 0.066, a, 40 + i, 'stoffa_terra', giu=0.004 + 0.006 * i); z += 0.056
    for i, (dx, dy, a, rx) in enumerate(((0.36, 0.10, 0.9, 0.0), (0.30, 0.20, 0.25, 0.10), (-0.38, 0.06, -0.7, 0.0))):
        K.asciugamano_morbido(A, Vector((cx + dx, cy + dy, rx * 0.56)), 0.42, 0.28, 0.060, a, 60 + i, 'stoffa_terra', giu=0.008)
    # quello aperto: ricade sulla pila e finisce a terra a pieghe
    top = z
    def fn(s, t):
        u, v = (s - 0.5) * 0.62, t * 1.05
        if v < 0.34:
            y, zz = 0.13 - v, top + 0.012
        else:
            k = v - 0.34
            giu = min(k, top - 0.012)
            y = -0.21 - 0.10 * (giu / top) - max(0, k - top) * 0.75
            zz = max(0.010, top + 0.012 - giu)
        w = 0.022 * math.sin(u * 26 + 2 * t) * min(1, max(0, v - 0.2) * 3) + 0.012 * K.rum(u * 7, v * 6, 3)
        # ai lati della pila ricade, e sopra segue le pieghe di sotto
        alto = max(0.0, min(1.0, (zz - 0.03) / 0.10))
        oltre = max(0.0, abs(u) - 0.185) * alto
        uu = math.copysign(abs(u) - oltre * 0.72, u)
        zz = max(0.010, zz - oltre * 0.95 + alto * (0.016 * K.rum(u * 6, v * 5, 8) - 0.012 * math.exp(-(u / 0.10) ** 2)))
        return Vector((cx + 0.04 + uu * (1 + 0.15 * t) + 0.05 * t + 0.03 * alto * (v - 0.2), cy + y * -1 + w * 0.7, zz + abs(w) * (1 if zz < 0.05 else 0.5)))
    A.griglia('stoffa_terra', fn, 34, 46, lambda s, t: (s * 0.62, t * 1.05), (0, 0, 0, 0))
    base = len(A.v) - 35 * 47
    for j in range(47):
        if 41 <= j <= 43:
            for i in range(35):
                A.c[base + j * 35 + i] = (1.0, 0, 0, 0)
    return A.oggetto(angolo=70)
