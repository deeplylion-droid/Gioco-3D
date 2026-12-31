"""Il corridoio delle cabine, la cabina dei grandi e la biancheria (docs/visione/reparti/interni.md, interventi 4 e 5, sezione 4).
Uso: /home/user/tools/blender-venv/bin/python tools/blender/interni_cabine.py     -> assets/interni/cabine.gltf
Coordinate di ambienti1_build.py: combacia con corridoio, spogliatoi e stanzino.
  corridoio  x -1,7..-0,2  y 0,6..12,9  h 2,25     si entra dalla porta stagna (x 0, y 0,8-1,8)
  cabina     x 0..2,8      y 6,6..10,2  h 2,25     dietro la porta storta (est, y 7,4)
  biancheria x 0..2,8      y 11,4..12,9 h 2,25     dal corridoio (y 11,55-12,45); in fondo l'armadio della biancheria
Dietro il muro in fondo ci sono le docce degli spogliatoi, quelle della 0.6.1: lì non c'è nessuna porta, e la biancheria è un vicolo. La
loro presa d'aria (tools/interni/accorcia_condotto.py) finisce dentro l'armadio."""
import math, os, random, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
from mathutils import Vector, Matrix, noise
import ambienti1_lib as L
import interni_kit as K

QUI = os.path.join(L.ROOT, 'assets_src/interni')
MESHY = os.path.join(QUI, 'meshy')
USCITA = os.path.join(L.ROOT, 'godot/assets/interni')
R = math.radians
CX0, CX1, CY0, CY1, CH = -1.7, -0.2, 0.6, 12.9, 2.25
PW, PH = 0.75, 1.98
PORTE_W = (3.0, 5.2, 7.4, 9.6)
PORTE_E = (4.1, 7.4)
ANIMALI = {('W', 3.0): 'granchio', ('W', 5.2): 'pesce', ('W', 7.4): 'stella', ('W', 9.6): 'tartaruga', ('E', 4.1): 'gabbiano', ('E', 7.4): 'cavalluccio'}
CAB = (0.0, 6.6, 2.8, 10.2)
BIA = (0.0, 11.4, 2.8, 12.9)
VARCO_BIA = (11.55, 12.45, 2.03)
VARCO_SCAFO = (0.80, 1.80, 2.05)


def nessuno(u, z):
    return 0.0


def _macchie(posti, seme):
    def f(u, z):
        n = 0.32 * K.rum(u * 2.1, z * 2.3, seme) + 0.16 * K.rum(u * 6.5, z * 5.0, seme + 5)
        k = 0.0
        for cu, cz, ru, rz in posti:
            d = math.hypot((u - cu) / ru, (z - cz) / rz)
            k = max(k, 1.0 - 0.5 * d)
        return max(0.0, min(1.0, k + n * (0.8 if k > 0.05 else 0.25)))
    return f


def _muffa(x, seme, alta=0.5):
    def f(u, z):
        linea = 0.30 + 0.07 * x
        v = 0.5 * max(0, min(1, (linea + 0.35 - z) / 0.4)) + alta * max(0, min(1, (z - 1.75) / 0.4)) * max(0, 0.45 + K.rum(u * 0.7, 1.0, seme))
        return max(0, min(1, v + 0.5 * max(0, K.rum(u * 0.8, z * 1.2, seme + 40)) + 0.12))
    return f


def _gonfio(bolle, seme):
    def f(u, z):
        g = 0.004 * abs(K.rum(u * 3.0, z * 2.4, seme))
        for cu, cz, ru, rz, a in bolle:
            d = math.hypot((u - cu) / ru, (z - cz) / rz)
            if d < 1:
                g = max(g, a * (1 - d * d) ** 1.4)
        return g
    return f


def pavimento(C, x0, y0, x1, y1, mat, cella=0.15, onda=0.004, collide=True):
    C.griglia(mat, lambda s, t: Vector((x0 + (x1 - x0) * s, y0 + (y1 - y0) * t, onda * max(-0.2, K.rum((x0 + (x1 - x0) * s) * 2.2, (y0 + (y1 - y0) * t) * 2.2, 3)))),
              max(1, round((x1 - x0) / cella)), max(1, round((y1 - y0) / cella)), lambda s, t: (x0 + (x1 - x0) * s, y0 + (y1 - y0) * t))
    if collide:
        L.col_scatola((x0 - 0.2, y0 - 0.2, -0.2), (x1 + 0.2, y1 + 0.2, 0.0))


def soffitto(C, x0, y0, x1, y1, h, gonfi=(), passo=0.75, asse='y'):
    """Pannelli di laminato bianco nel loro telaio; gonfi = [(x, y, raggio, quanto)]: dove l'acqua sopra li ha fatti scendere."""
    n = max(1, round((y1 - y0) / passo)); p = (y1 - y0) / n
    def giu(x, y):
        g = 0.0
        for cx, cy, r, a in gonfi:
            d = math.hypot((x - cx) / r, (y - cy) / (r * 1.1))
            if d < 1:
                g = max(g, a * (1 - d * d) ** 1.6)
        return g
    for i in range(n):
        a, b = y0 + p * i + 0.004, y0 + p * (i + 1) - 0.004
        def fn(s, t, a=a, b=b):
            x, y = x0 + (x1 - x0) * s, a + (b - a) * t
            orlo = 0.0 if min(t, 1 - t) > 1e-4 else 0.003
            return Vector((x, y, h - giu(x, y) + orlo - 0.002 * K.rum(x * 1.3, y * 1.3, 5)))
        C.griglia('pelle_soffitto', fn, max(4, round((x1 - x0) / 0.1)), max(4, round(p / 0.1)), lambda s, t, a=a, b=b: (x0 + (x1 - x0) * s, a + (b - a) * t),
                  lambda q: (0, max(0, min(1, 0.12 + giu(q.x, q.y) * 5 + 0.4 * max(0, K.rum(q.x, q.y, 8)))), max(0, min(1, giu(q.x, q.y) * 5.0)), 0), gira=True)
        if i:
            yy = y0 + p * i
            if giu((x0 + x1) / 2, yy) < 0.01:
                C.scatola('pelle_ottone', (x0, yy - 0.011, h - 0.007), (x1, yy + 0.011, h + 0.004), 0.002, (0, 0.4, 0.5, 0))
    L.col_scatola((x0 - 0.2, y0 - 0.2, h), (x1 + 0.2, y1 + 0.2, h + 0.15))


def importa(nome, file, dim, asse, loc, rot_z=0.0, rot=(0, 0, 0)):
    p = os.path.join(MESHY, file + '.glb')
    if not os.path.exists(p):
        print('MANCA', p); return None
    return L.importa_prop(nome, p, loc, R(rot_z), dim, asse, rot)


# ------------------------------------------------------------------ il corridoio
def corridoio(M):
    C = K.Mucchio('cabine_corridoio')
    W, E, S, N = K.Parete('W', CX0), K.Parete('E', CX1), K.Parete('S', CY0), K.Parete('N', CY1)
    ap_w = [(y - PW / 2, y + PW / 2, PH) for y in PORTE_W]
    ap_e = [VARCO_SCAFO] + [(y - PW / 2, y + PW / 2, PH) for y in PORTE_E] + [VARCO_BIA]
    zc = CH - 0.115
    st_w = _macchie([(6.35, 2.05, 0.35, 0.30), (11.1, 1.0, 0.35, 0.22)], 3.0)
    st_e = _macchie([(5.55, 2.1, 0.28, 0.34), (9.9, 1.95, 0.45, 0.30), (2.6, 1.02, 0.18, 0.2)], 4.0)
    K.parete_carta(C, W, CY0, CY1, CH, ap_w, st_w, _muffa(-1.7, 14), _gonfio([(4.1, 1.55, .32, .36, .03), (8.5, 1.5, .4, .42, .034), (11.9, 1.6, .3, .3, .03)], 6), 60)
    # a est la parete comincia dopo il vano della porta stagna (la cornice di ferro è sua)
    K.parete_carta(C, E, CY0, CY1, CH, ap_e, st_e, _muffa(-0.2, 15), _gonfio([(3.0, 1.5, .3, .34, .03), (6.0, 1.45, .34, .4, .032), (10.4, 1.4, .4, .32, .03)], 7), 80)
    K.parete_carta(C, S, CX0, CX1, CH, [], nessuno, _muffa(-1, 16), _gonfio([], 8), 90, spess=0.1)
    K.parete_carta(C, N, CX0, CX1, CH, [], _macchie([(-0.95, 2.15, .4, .2)], 9), _muffa(-1, 17), _gonfio([(-1.2, 1.4, .3, .3, .03)], 9), 95, spess=0.1)
    st = []
    st += K.muro_dietro(W, CY0 - 0.2, CY1 + 0.2, CH, ap_w, 0.18, mat=M['nero'])
    st += K.muro_dietro(E, CY0 - 0.2, CY1 + 0.2, CH, ap_e, 0.196, mat=M['nero'])
    st += K.muro_dietro(S, CX0, CX1, CH, [], 0.15, mat=M['nero']); st += K.muro_dietro(N, CX0, CX1, CH, [], 0.15, mat=M['nero'])
    # corrimano sul lato est, fra una porta e l'altra
    for a, b in ((2.0, 3.55), (4.65, 6.85), (7.95, 11.3)):
        K.corrimano(C, E, a, b)
    # nastri di carta che pendono
    for par, u, w, z, lu, s, alto in ((W, 6.35, 0.2, 1.80, 0.42, 21, False), (E, 5.55, 0.18, zc, 0.55, 22, True), (E, 9.75, 0.24, 1.72, 0.5, 23, False), (E, 10.15, 0.12, zc, 0.62, 25, True)):
        K.striscia(C, par, u, w, z, lu, s, fuori=0.05, dall_alto=alto)
    # le conchiglie: una spenta, una viva sopra la metà, una che muore verso il fondo
    K.applique(C, E, 5.05, 1.90, False)
    K.applique(C, W, 6.30 - 2.1, 1.90, True)
    K.applique(C, E, 11.05, 1.90, True)
    pavimento(C, CX0, CY0, CX1, CY1, 'pelle_moquette')
    # la moquette entra nel vano della porta stagna fino alla mastra, e nelle soglie delle cabine
    C.scatola('pelle_moquette', (CX1, 0.80, -0.02), (-0.004, 1.80, 0.0), 0)
    for y in PORTE_W:
        C.scatola('pelle_ottone', (CX0 - 0.18, y - PW / 2, -0.01), (CX0 - 0.002, y + PW / 2, 0.006), 0.002, (0, 0.4, 0.4, 0))
    for y in PORTE_E:
        C.scatola('pelle_ottone', (CX1 + 0.002, y - PW / 2, -0.01), (CX1 + 0.196, y + PW / 2, 0.006), 0.002, (0, 0.4, 0.4, 0))
    soffitto(C, CX0, CY0, CX1, CY1, CH, [(-1.15, 6.0, 0.62, 0.19), (-0.75, 8.5, 0.70, 0.17)])
    C.oggetto()

    # ---- le porte: ogni anta è un oggetto col perno; dietro, un metro di nero con una cosa chiara dentro
    B = K.Mucchio('cabine_buio')
    for lato, y in [('W', y) for y in PORTE_W] + [('E', y) for y in PORTE_E]:
        par = W if lato == 'W' else E
        nome = f'porta_cabina_{lato}{round(y * 10):03d}' if (lato, y) != ('E', 7.4) else 'porta_storta'
        K.porta_cabina(nome, par, y - PW / 2, y + PW / 2, PH, ANIMALI[(lato, y)], cardine_b=(lato == 'E'), maniglia_viva='maniglia_W096' if (lato, y) == ('W', 9.6) else None)
        if (lato, y) == ('E', 7.4):
            continue
        # la nicchia nera
        d0, d1 = -0.18 if lato == 'W' else -0.196, -1.15
        q = lambda u, d, z: par.p(u, d, z)
        ya, yb = y - 0.52, y + 0.52
        for (a, b) in ((q(ya, d1, 0), q(yb, d1 - 0.04, 2.1)), (q(ya, d0, 0), q(ya - 0.04, d1, 2.1)), (q(yb, d0, 0), q(yb + 0.04, d1, 2.1)), (q(ya, d0, 2.1), q(yb, d1, 2.14))):
            B.scatola('pelle_nero', a, b)
        B.scatola('pelle_moquette', q(ya, d0, -0.03), q(yb, d1, -0.002))
        # una pila di asciugamani per terra, bianca, appena in vista quando l'anta si scosta
        K.pila(B, q(y + (0.12 if lato == 'W' else -0.12), -0.72, 0.0), 0.36, 0.24, 3 + int(y) % 3, seme=int(y * 10), storta=0.01)
    B.oggetto()

    # ---- le scarpe, a coppie contro lo stipite: di papà, di mamma. Le piccole mancano.
    importa('scarpe_lui', 'scarpe_lui', 0.29, 'max', (-1.55, 5.2 + PW / 2 + 0.24, 0.0), 95)
    importa('scarpe_lei', 'scarpe_lei', 0.25, 'max', (-1.56, 5.2 + PW / 2 + 0.52, 0.0), 80)
    # ---- il carrello della biancheria contro il muro ovest, in fondo
    if importa('carrello_biancheria', 'carrello', 1.02, 'z', (-1.44, 11.9, 0.0), 90):
        L.col_scatola((-1.7, 11.45, 0), (-1.2, 12.35, 1.0))
    return st


# ------------------------------------------------------------------ la cabina
def letto(C, cx, cy, lx, ly):
    """Il letto matrimoniale con la testata a est: due corpi sotto la coperta e in mezzo una conca piccola."""
    x0, x1, y0, y1 = cx - lx / 2, cx + lx / 2, cy - ly / 2, cy + ly / 2
    lg = (0, 0.1, 0, 0)
    C.scatola('pelle_legno', (x0, y0 + 0.02, 0.10), (x1, y1 - 0.02, 0.26), 0.01, lg)
    for x in (x0 + 0.05, x1 - 0.10):
        for y in (y0 + 0.07, y1 - 0.07):
            C.scatola('pelle_legno', (x - 0.03, y - 0.03, -0.012), (x + 0.03, y + 0.03, 0.1005), 0.006, lg)
    # testata: pannello con la conchiglia
    C.scatola('pelle_legno', (x1 - 0.035, y0 - 0.04, 0.0), (x1 + 0.02, y1 + 0.04, 1.02), 0.012, lg)
    C.scatola('pelle_legno', (x1 - 0.050, y0 + 0.08, 0.52), (x1 - 0.030, y1 - 0.08, 0.93), 0.012, lg)
    # materasso, col lenzuolo: in mezzo, fra i due, una conca piccola ancora umida (G del colore)
    C.scatola('stoffa_spugna', (x0 + 0.01, y0 + 0.01, 0.26), (x1 - 0.06, y1 - 0.01, 0.405), 0.03, (0, 0.05, 0, 0))
    def conca(x, y):
        dx, dy = (x - (x1 - 0.86)) / 0.36, (y - cy - 0.02) / 0.135
        q = math.exp(-(dx * dx + dy * dy) ** 1.3)
        dx, dy = (x - (x1 - 0.40)) / 0.11, (y - cy - 0.03) / 0.10      # la testa
        return max(q, 0.9 * math.exp(-(dx * dx + dy * dy) ** 1.3))
    def lenz(s, t):
        x, y = x0 + 0.012 + (x1 - 0.062 - x0 - 0.012) * s, y0 + 0.012 + (y1 - y0 - 0.024) * t
        orlo = min(1, min(s, 1 - s) * 30, min(t, 1 - t) * 22)
        return Vector((x, y, 0.42 + 0.045 * orlo ** 0.5 - 0.050 * conca(x, y) + orlo * (0.004 * K.rum(x * 5, y * 11, 6) + 0.006 * K.rum(x * 2 + y * 2, y * 5, 7))))
    C.griglia('stoffa_spugna', lenz, 60, 70, lambda s, t: (s * 1.95, t * 1.5), lambda q: (0, min(1, 0.05 + 0.95 * conca(q.x, q.y) ** 0.7), 0, 0))
    # la coperta: altezza = i due corpi, la conca, il bordo rimboccato
    ya, yb = cy - 0.40, cy + 0.40        # lei a sud, lui a nord (visti dalla porta)
    LC = 0.80            # la coperta arriva alla vita: le braccia restano fuori
    def corpo(x, y, yc, larg, alto):
        # dai piedi (x0) al petto (x verso la testata)
        t = (x - x0) / LC
        w = larg * (0.66 + 0.34 * min(1, max(0, t) * 1.3)); h = alto * (0.50 + 0.50 * min(1, max(0, t - 0.05) * 1.15))
        piedi = 0.055 * math.exp(-((x - x0 - 0.20) / 0.075) ** 2)
        d = (y - yc) / w
        return (h + piedi) * math.exp(-abs(d) ** 2.6 * 1.1) * min(1, max(0, (x - x0 - 0.08) / 0.10))
    def alt(x, y):
        a = max(corpo(x, y, ya, 0.26, 0.27), corpo(x, y, yb, 0.29, 0.31))
        pieghe = 0.006 * K.rum(x * 6, y * 14, 5) + 0.010 * K.rum(x * 2.4 + y * 3, y * 7, 9) * min(1, a * 9)
        return a + pieghe
    nx, ny = 46, 84
    marg = 0.035
    def coperta(s, t):
        x = x0 - marg + (LC + marg) * s
        yy = (t - 0.5) * (ly + 2 * marg + 0.44)
        lim = ly / 2 + marg
        if abs(yy) <= lim - 0.03:
            return Vector((max(x, x0 - marg), cy + yy, 0.468 + alt(x, cy + yy)))
        giu = abs(yy) - (lim - 0.03)
        sg = 1 if yy > 0 else -1
        a = min(giu / 0.05, math.pi / 2)
        z = 0.468 + alt(x, cy + sg * (lim - 0.03)) * math.cos(a) - 0.03 * (1 - math.cos(a)) - max(0, giu - 0.078)
        return Vector((x, cy + sg * (lim - 0.03 + 0.03 * math.sin(a) + 0.006 * math.sin(x * 23) * min(1, giu * 6)), z))
    def tira(s, t):
        p = coperta(s, t)
        if s < 0.05:            # rimboccata ai piedi
            k = 1 - s / 0.05
            p.z -= 0.18 * k * k; p.x = x0 - marg + 0.006
        return p
    C.griglia('stoffa_coperta', tira, nx, ny, lambda s, t: (s * 1.4, t * 2.0), (0, 0.05, 0, 0))
    # il lenzuolo risvoltato sul petto
    def risvolto(s, t):
        x = x0 + LC - 0.17 + 0.18 * s
        p = coperta((x - (x0 - marg)) / (LC + marg), t)
        fuori = max(0, abs(p.y - cy) - (ly / 2 - 0.02)) * 0.5 + (0.010 if abs(p.y - cy) > ly / 2 else 0)
        return p + Vector((0, math.copysign(fuori, p.y - cy), 0.001 + 0.020 * math.sin(math.pi * s)))
    C.griglia('stoffa_spugna', risvolto, 8, ny, lambda s, t: (s * 0.23, t * 2.0), salta=lambda s, t: abs(t - 0.5) > 0.44)
    # due cuscini
    for yc in (ya, yb):
        def cusc(s, t, yc=yc, su=1):
            u, v = (s - 0.5) * 2, (t - 0.5) * 2
            f = max(0.0, (1 - abs(u) ** 3.2) * (1 - abs(v) ** 3.2)) ** 0.42
            testa = 0.045 * math.exp(-((u + 0.15) ** 2 + v * v) * 5)       # l'incavo della testa
            return Vector((x1 - 0.28 + u * 0.215, yc + v * 0.33, 0.52 + su * (0.075 * f) + (0.03 * u * f) - (testa if su > 0 else 0) + 0.004 * K.rum(u * 4, v * 4, 3) * f))
        C.griglia('stoffa_spugna', cusc, 22, 26, lambda s, t: (s * 0.45, t * 0.66))
        C.griglia('stoffa_spugna', lambda s, t: cusc(s, t, su=-1), 12, 14, lambda s, t: (s * 0.45, t * 0.66), gira=True)
    L.col_scatola((x0, y0, 0), (x1, y1, 0.6))
    return x0, x1, ya, yb


def cabina(M):
    x0, y0, x1, y1 = CAB
    C = K.Mucchio('cabina_grandi')
    W, E, S, N = K.Parete('W', x0), K.Parete('E', x1), K.Parete('S', y0), K.Parete('N', y1)
    porta = (7.4 - PW / 2, 7.4 + PW / 2, PH)
    g0 = _gonfio([], 3)
    K.parete_carta(C, W, y0, y1, CH, [porta], nessuno, _muffa(0, 20, 0.3), g0, 110, spess=0.012)
    K.parete_carta(C, E, y0, y1, CH, [], nessuno, _muffa(2.8, 21, 0.3), _gonfio([(7.6, 1.6, .3, .3, .03)], 4), 120)
    K.parete_carta(C, S, x0, x1, CH, [], nessuno, _muffa(1, 22, 0.3), g0, 130)
    K.parete_carta(C, N, x0, x1, CH, [], _macchie([(1.1, 2.15, .3, .16)], 11), _muffa(1, 23, 0.5), _gonfio([(1.3, 1.5, .3, .3, .03)], 5), 140)
    # (a est il pieno è già il muro degli spogliatoi, x 2,8-3,0: un secondo ci finiva dentro)
    st = K.muro_dietro(S, x0, x1, CH, [], 0.12, mat=M['nero']) + K.muro_dietro(N, x0, x1, CH, [], 0.12, mat=M['nero'])
    pavimento(C, x0, y0, x1, y1, 'pelle_moquette')
    soffitto(C, x0, y0, x1, y1, CH, [(2.0, 7.4, 0.5, 0.08)])
    bx0, bx1, ya, yb = letto(C, 1.80, 9.00, 1.95, 1.50)
    lg = (0, 0.1, 0, 0)
    # comodino, e sopra la lampada, un dentino da latte e una moneta verde di sale
    cxm, cym = 2.57, 9.985
    C.scatola('pelle_legno', (cxm - 0.19, cym - 0.18, 0.05), (cxm + 0.20, cym + 0.19, 0.50), 0.008, lg)
    C.scatola('pelle_legno', (cxm - 0.215, cym - 0.20, 0.50), (cxm + 0.225, cym + 0.212, 0.525), 0.006, lg)
    C.scatola('pelle_legno', (cxm - 0.20, cym - 0.13, 0.30), (cxm - 0.19, cym + 0.14, 0.46), 0.004, lg)
    C.tornito('pelle_ottone', (cxm - 0.198, cym, 0.38), (-1, 0, 0), [(0.012, 0.0), (0.008, 0.010), (0.014, 0.020), (0.0, 0.026)], 16)
    C.tornito('pelle_ottone', (cxm + 0.06, cym + 0.04, 0.525), (0, 0, 1), [(0.075, 0.0), (0.075, 0.010), (0.060, 0.020), (0.018, 0.032), (0.012, 0.09), (0.022, 0.12), (0.012, 0.15), (0.009, 0.235)], 32, (0, 0.2, 0.1, 0))
    C.tornito('paralume', (cxm + 0.06, cym + 0.04, 0.525), (0, 0, 1), [(0.135, 0.20), (0.132, 0.205), (0.085, 0.385), (0.082, 0.385)], 40)
    for a in range(3):      # i raggi che tengono il paralume
        C.cilindro('pelle_ottone', (cxm + 0.06, cym + 0.04, 0.738), (cxm + 0.06 + math.cos(a * 2.094) * 0.133, cym + 0.04 + math.sin(a * 2.094) * 0.133, 0.738), 0.0018, 6)
    C.tornito('ceramica', (cxm - 0.13, cym - 0.10, 0.525), (0.15, 0.1, 1), [(0.0, 0.0), (0.0035, 0.0), (0.0042, 0.003), (0.0036, 0.007), (0.0, 0.0072)], 12)
    C.tornito('pelle_ottone', (cxm - 0.095, cym - 0.135, 0.525), (0, 0, 1), [(0.0, 0.0), (0.0125, 0.0), (0.0125, 0.002), (0.0, 0.002)], 24, (0, 1, 0.9, 0))
    # armadio a muro, sud
    ax0, ax1, ay0, ay1 = 1.60, 2.50, y0, y0 + 0.55
    C.scatola('pelle_legno', (ax0, ay0, 0.0), (ax1, ay1 - 0.02, 2.02), 0.008, lg)
    C.scatola('pelle_legno', (ax0 - 0.02, ay0, 2.0), (ax1 + 0.02, ay1 + 0.02, 2.05), 0.008, lg)
    for a, b in ((ax0 + 0.02, (ax0 + ax1) / 2 - 0.004), ((ax0 + ax1) / 2 + 0.004, ax1 - 0.02)):
        C.scatola('pelle_legno', (a, ay1 - 0.022, 0.08), (b, ay1, 1.97), 0.004, lg)
        for z0_, z1_ in ((0.16, 0.92), (1.04, 1.89)):
            C.scatola('pelle_legno', (a + 0.07, ay1 - 0.002, z0_), (b - 0.07, ay1 + 0.007, z1_), 0.006, lg)
        m = b - 0.03 if a < 1.8 else a + 0.03
        C.tornito('pelle_ottone', (m, ay1, 1.0), (0, 1, 0), [(0.012, 0.0), (0.008, 0.010), (0.015, 0.022), (0.0, 0.03)], 16)
    L.col_scatola((ax0, ay0, 0), (ax1, ay1, 2.05))
    # lavabo d'angolo nord-ovest coi quattro bicchieri: due grandi, due piccoli
    lx, ly_ = 0.30, 9.95
    C.scatola('pelle_legno', (0.0, 9.66, 0.0), (0.52, y1, 0.80), 0.008, lg)
    C.scatola('ceramica', (0.0, 9.64, 0.80), (0.54, y1, 0.835), 0.010)
    C.tornito('ceramica', (lx, ly_, 0.835), (0, 0, 1), [(0.185, 0.0), (0.185, 0.012), (0.172, 0.016), (0.150, 0.004), (0.11, -0.03), (0.0, -0.034)], 40)
    C.tubo('pelle_ottone', [(0.07, ly_, 0.835), (0.07, ly_, 0.98), (0.10, ly_, 1.03), (0.17, ly_, 1.02), (0.19, ly_, 0.98)], 0.011, 12, (0, 0.3, 0.2, 0), curva=5)
    for dy in (-0.09, 0.09):
        C.tornito('pelle_ottone', (0.075, ly_ + dy, 0.835), (0, 0, 1), [(0.022, 0.0), (0.014, 0.02), (0.026, 0.035), (0.026, 0.05), (0.0, 0.054)], 18, (0, 0.3, 0.2, 0))
    for i, (gx, gy, hh, rr) in enumerate(((0.47, 9.71, 0.105, 0.033), (0.39, 9.70, 0.105, 0.033), (0.31, 9.70, 0.072, 0.026), (0.24, 9.70, 0.072, 0.026))):
        C.tornito('pelle_vetro', (gx, gy, 0.835), (0, 0, 1), [(rr * 0.8, 0.0), (rr, hh), (rr * 0.93, hh), (rr * 0.74, 0.006), (0.0, 0.006)], 24)
    C.scatola('pelle_ottone', (0.0, 9.70, 1.15), (0.018, y1 - 0.06, 1.75), 0.005, (0, 0.3, 0.2, 0))
    C.scatola('pelle_specchio', (0.016, 9.725, 1.175), (0.020, y1 - 0.085, 1.725))
    L.col_scatola((0, 9.64, 0), (0.54, y1, 0.85))
    C.oggetto()

    K_ = K.Mucchio('cabina_applique'); K.applique(K_, W, 8.75, 1.88, True); K_.oggetto()

    # ---- i grandi: due corpi di spugna rimboccati fino al petto; le teste sono oggetti a parte (una si gira)
    # il corpo di Meshy è lungo z o y: lo si stende con la testa a est
    grandi(bx0, bx1, ya, yb)
    return st


def _mesh_meshy(nome, file):
    """Il modello di Meshy com'è (metri suoi, fronte -y, z in alto), con le trasformazioni già nella mesh."""
    ob = importa(nome, file, None, 'max', (0, 0, 0))
    bpy.context.view_layer.update()
    ob.data.transform(ob.matrix_world); ob.matrix_world = Matrix.Identity(4)
    return ob


def _taglia(ob, tieni):
    """Toglie i vertici dove tieni(co) è falso."""
    import bmesh
    bm = bmesh.new(); bm.from_mesh(ob.data)
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if not tieni(v.co)], context='VERTS')
    bm.to_mesh(ob.data); bm.free(); ob.data.update()


def _scatola(ob):
    vs = [v.co for v in ob.data.vertices]
    return Vector([min(v[i] for v in vs) for i in range(3)]), Vector([max(v[i] for v in vs) for i in range(3)])


def testa(nome, lungo, dove, giro=0.0, orient='letto'):
    """Una testa di spugna: l'ovale liscio davanti, le pieghe raccolte dietro. Origine al centro, per girarla.
    Nel modello il davanti liscio guarda -x e la cima è +z."""
    ob = _mesh_meshy(nome, 'testa')
    prima = bpy.data.materials.get('meshy_testa_lui')      # le teste usano le stesse texture
    if prima and nome != 'testa_lui':
        ob.data.materials[0] = prima
    lo, hi = _scatola(ob); h = hi.z - lo.z
    _taglia(ob, lambda c: c.z > lo.z + h * 0.25)
    ob.data.transform(Matrix.Rotation(R(-41), 4, 'Z'))       # il davanti liscio del modello è un po' di sbieco
    lo, hi = _scatola(ob); c = (lo + hi) / 2; k = lungo / (hi.z - lo.z)
    ob.data.transform(Matrix.Scale(k, 4) @ Matrix.Translation(-c))
    if orient == 'letto':        # cima verso +x, davanti verso l'alto
        ob.data.transform(Matrix(((0, 0, 1, 0), (0, 1, 0, 0), (-1, 0, 0, 0), (0, 0, 0, 1))))
    else:                        # dritta, davanti verso -y
        ob.data.transform(Matrix.Rotation(math.pi / 2, 4, 'Z'))
    ob.location = dove
    ob.rotation_euler = (giro, 0, 0)
    bpy.context.view_layer.update()
    return ob


def corpo_a_letto(nome, file, collo_x, yc, lungo, largo, spesso, z, taglio_x):
    ob = _mesh_meshy(nome, file)
    lo, hi = _scatola(ob); d = hi - lo; c = (lo + hi) / 2
    ob.data.transform(Matrix.Diagonal((largo / d.x, spesso / d.y, lungo / d.z, 1)) @ Matrix.Translation((-c.x, -hi.y, -hi.z)))
    # steso: la cima (z) verso +x, il davanti (-y) verso l'alto
    ob.data.transform(Matrix(((0, 0, 1, 0), (-1, 0, 0, 0), (0, -1, 0, 0), (0, 0, 0, 1))))
    ob.data.transform(Matrix.Translation((collo_x, yc, z)))
    _taglia(ob, lambda q: q.x > taglio_x)
    return ob


def grandi(bx0, bx1, ya, yb):
    """Lui con la camicia a fiori (a nord), lei con le perle (a sud): i corpi rimboccati fino alla vita, le teste sui cuscini."""
    collo = bx1 - 0.44
    corpo_a_letto('grande_lui', 'lui', collo, yb, 1.52, 0.62, 0.30, 0.445, bx0 + 0.62)
    corpo_a_letto('grande_lei', 'lei', collo, ya, 1.46, 0.52, 0.27, 0.445, bx0 + 0.62)
    testa('testa_lui', 0.37, (bx1 - 0.310, yb, 0.660), R(3))
    testa('testa_lei', 0.35, (bx1 - 0.318, ya, 0.650), R(-6))


# ------------------------------------------------------------------ la biancheria
def biancheria(M):
    x0, y0, x1, y1 = BIA
    x1 -= 0.012         # (il muro delle docce finisce proprio a 2,8: la lamiera ci sta davanti, non dentro)
    C = K.Mucchio('biancheria')
    W, E, S, N = K.Parete('W', x0), K.Parete('E', x1), K.Parete('S', y0), K.Parete('N', y1)
    # muri di ferro bianco: è una stanza di servizio
    bianco = 'pelle_soffitto'
    def liscio(par, u0, u1, ap):
        u = u0
        for a, b, za in sorted(ap) + [(u1, u1, 0)]:
            if a - u > 0.01:
                C.griglia(bianco, lambda s, t, u=u, a=a: par.p(u + (a - u) * s, 0, CH * t), max(2, round((a - u) / 0.15)), 15, lambda s, t, u=u, a=a: (u + (a - u) * s, CH * t),
                          lambda q: (0, max(0, 0.15 + 0.5 * max(0, K.rum(q.x * 2, q.y * 2 + q.z, 33)) + (0.3 if q.z < 0.4 else 0)), max(0, 0.15 + 0.4 * K.rum(q.x + q.y, q.z * 1.4, 34) + (0.3 if q.z < 0.15 else 0)), 0), gira=par.specchia())
            if b > a:
                C.griglia(bianco, lambda s, t, a=a, b=b, za=za: par.p(a + (b - a) * s, 0, za + (CH - za) * t), 5, 2, lambda s, t, a=a, b=b, za=za: (a + (b - a) * s, za + (CH - za) * t), (0, 0.3, 0.3, 0), gira=par.specchia())
                for uu in (a - 0.05, b):
                    C.parete_scatola('pelle_ferro_piatto', par, uu, uu + 0.05, 0, 0.018, 0, za + 0.05, 0.004, (0, 0.2, 0.35, 0))
                C.parete_scatola('pelle_ferro_piatto', par, a, b, 0, 0.018, za, za + 0.05, 0.004, (0, 0.2, 0.35, 0))
            u = b
    liscio(W, y0, y1, [VARCO_BIA]); liscio(E, y0, y1, []); liscio(S, x0, x1, []); liscio(N, x0, x1, [])
    st = K.muro_dietro(S, x0, x1, CH, [], 0.12, mat=M['nero']) + K.muro_dietro(N, x0, x1, CH, [], 0.10, mat=M['nero'])
    pavimento(C, x0, y0, x1, y1, 'pelle_moquette', collide=True)
    C.scatola('pelle_moquette', (CX1, VARCO_BIA[0], -0.02), (x0, VARCO_BIA[1], 0.0), 0)
    # le mazzette del varco
    a, b, za = VARCO_BIA
    for y, s in ((a, -1), (b, 1)):
        C.scatola('pelle_ferro_piatto', (CX1, y, 0), (x0, y + s * 0.01, za), 0, (0, 0.3, 0.4, 0))
    C.scatola('pelle_ferro_piatto', (CX1, a, za), (x0, b, za + 0.01), 0, (0, 0.3, 0.4, 0))
    soffitto(C, x0, y0, x1, y1, CH, [])
    # scaffali a nord, fondi 40 cm: montanti di tubo bianco, ripiani di rete, e le pile
    A = K.Mucchio('biancheria_asciugamani')
    seme = 500
    rn = random.Random(4)
    def scaffale(a, b, prof, quote, y_retro, da_z=0.0):
        nonlocal seme
        yf = y_retro - prof
        for x in (a + 0.014, b - 0.014):
            for y in (yf + 0.014, y_retro - 0.014):
                C.cilindro('pelle_ferro_piatto', (x, y, da_z), (x, y, 2.10), 0.012, 12, (0, 0.2, 0.35, 0))
        for i, z in enumerate(quote):
            C.scatola('pelle_ferro_piatto', (a, yf, z - 0.018), (b, y_retro, z), 0.004, (0, 0.25, 0.4, 0))
            su = quote[i + 1] if i + 1 < len(quote) else 2.24
            n = max(1, int((su - z - 0.06) / 0.0745))
            k = max(1, round((b - a - 0.05) / 0.335)); w = (b - a - 0.05) / k
            for j in range(k):
                # le pile hanno tutte la riga azzurra alla stessa altezza: chi le ha fatte non sbaglia mai
                K.pila(A, (a + 0.025 + w * (j + 0.5), yf + prof * 0.5, z), w * 0.955, prof * 0.90, n if i + 1 < len(quote) else min(n, 3), seme=seme, storta=0.0025)
                seme += 1
    scaffale(0.02, 1.18, 0.40, (0.16, 0.60, 1.04, 1.48, 1.90), y1)
    # sopra il tavolo due ripiani a muro
    scaffale(1.18, 2.22, 0.30, (1.72,), y1, da_z=1.70)
    # il tavolo da piega
    C.scatola('pelle_legno', (1.22, 12.44, 0.80), (2.18, 12.89, 0.84), 0.006, (0, 0.2, 0, 0))
    for x in (1.27, 2.13):
        for y in (12.49, 12.85):
            C.cilindro('pelle_ferro_piatto', (x, y, 0), (x, y, 0.80), 0.018, 12, (0, 0.2, 0.4, 0))
    C.scatola('pelle_ferro_piatto', (1.24, 12.46, 0.24), (2.16, 12.88, 0.26), 0.004, (0, 0.2, 0.4, 0))
    K.pila(A, (1.42, 12.67, 0.26), 0.30, 0.30, 5, seme=901); K.pila(A, (1.98, 12.67, 0.26), 0.30, 0.30, 3, seme=902)
    K.pila(A, (1.335, 12.60, 0.84), 0.19, 0.26, 2, seme=903)
    # in fondo, da muro a muro: l'armadio basso, chiuso, col piano di legno; sopra, tre ripiani con le pile girate verso chi entra
    fx, ya, yb = 2.42, y0 + 0.015, y1 - 0.015
    C.scatola('pelle_ferro_piatto', (fx + 0.06, ya, 0.0), (x1, yb, 0.07), 0, (0, 0.4, 0.7, 0))
    C.scatola('pelle_ferro_piatto', (fx, ya, 0.07), (x1, yb, 0.785), 0.003, (0, 0.25, 0.4, 0))
    larga = (yb - ya) / 3
    for i in range(3):
        ua, ub = ya + larga * i + 0.004, ya + larga * (i + 1) - 0.004
        C.scatola('pelle_ferro_piatto', (fx - 0.018, ua, 0.085), (fx, ub, 0.772), 0.005, (0, 0.2, 0.35, 0))
        # la maniglia: le prime due ante si aprono una verso l'altra
        ym = ub - 0.045 if i == 0 else ua + 0.045
        C.cilindro('pelle_ottone', (fx - 0.042, ym, 0.56), (fx - 0.042, ym, 0.68), 0.006, 12, (0, 0.3, 0.3, 0))
        for z in (0.575, 0.665):
            C.cilindro('pelle_ottone', (fx - 0.042, ym, z), (fx - 0.016, ym, z), 0.005, 10, (0, 0.3, 0.3, 0))
    C.scatola('pelle_legno', (fx - 0.03, ya - 0.012, 0.785), (x1, yb + 0.012, 0.825), 0.006, (0, 0.2, 0, 0))
    def pila_est(cx, cy, z, larg, prof, n):
        # (come K.pila, girata: la piega davanti guarda la porta)
        nonlocal seme
        r = random.Random(seme); q = -0.004
        for i in range(n):
            hh = 0.074 * r.uniform(0.94, 1.06)
            K.asciugamano_piegato(A, Vector((cx + r.uniform(-1, 1) * 0.00125, cy + r.uniform(-1, 1) * 0.0025, z + q)), larg, prof, hh, -math.pi / 2 + r.uniform(-1, 1) * 0.005, seme * 31 + i)
            q += hh * 0.97
        seme += 1
    for y in (ya + 0.014, (ya + yb) / 2, yb - 0.014):
        for x in (fx + 0.064, x1 - 0.014):
            C.cilindro('pelle_ferro_piatto', (x, y, 0.825), (x, y, 2.10), 0.012, 12, (0, 0.2, 0.35, 0))
    w = (yb - ya - 0.05) / 4
    for k, z in enumerate((1.16, 1.54, 1.90)):
        C.scatola('pelle_ferro_piatto', (fx + 0.05, ya, z - 0.018), (x1, yb, z), 0.004, (0, 0.25, 0.4, 0))
        for j in range(4):
            pila_est(fx + 0.05 + 0.165, ya + 0.025 + w * (j + 0.5), z, w * 0.95, 0.30, (4, 3, 3)[k])
    # sul piano, le lenzuola che aspettavano di essere messe via
    pila_est(x1 - 0.20, ya + 0.26, 0.825, 0.34, 0.31, 3); pila_est(x1 - 0.20, ya + 0.64, 0.825, 0.34, 0.31, 2)
    L.col_scatola((0, 12.5, 0), (1.18, y1, 2.1)); L.col_scatola((1.18, 12.44, 0), (2.22, y1, 0.84)); L.col_scatola((fx - 0.02, y0, 0), (x1, y1, 2.1))
    C.oggetto(); A.oggetto(angolo=60)
    fig = importa('figura_meta', 'figura_meta', 0.74, 'z', (1.74, 12.70, 0.84), 0)
    mano_di_spugna(fig)
    _taglia(fig, lambda q: q.z < 0.74 * 0.735)           # la palla che aveva per testa: al suo posto quella di spugna annodata
    testa('testa_figura', 0.30, (1.74, 12.71, 0.84 + 0.74 * 0.735 + 0.115), orient='su')
    return st


def mano_di_spugna(fig):
    """La mano che prima non c'era: un rotolo legato e quattro dita di spugna, in fondo al braccio monco della figura (quello
    col lembo che pende, verso est). Oggetto a parte, il gioco la mostra quando torni a guardare (StoffaInterni)."""
    bpy.context.view_layer.update()
    ws = [fig.matrix_world @ v.co for v in fig.data.vertices]
    cx = sum(p.x for p in ws) / len(ws)
    br = [p for p in ws if p.x > cx + 0.12 and p.z < 0.84 + 0.45]
    ymin = min(p.y for p in br)
    punta = [p for p in br if p.y < ymin + 0.05]
    c = sum(punta, Vector()) / len(punta)
    c.z = max(c.z, 0.84 + 0.055)
    print('braccio monco della figura:', tuple(round(v, 3) for v in c))
    H = K.Mucchio('figura_mano')
    d = Vector((-0.10, -1.0, -0.10)).normalized(); lat = Vector((1, -0.1, 0)).normalized()
    def rotolo(p, q, r0, r1):
        n = 9; P = [p.lerp(q, i / (n - 1)) for i in range(n)]
        for a, b, i in zip(P, P[1:], range(n)):
            t = i / (n - 1)
            H.cilindro('stoffa_spugna', a, b + (b - a) * 0.12, (r0 + (r1 - r0) * t) * (1 + 0.05 * math.sin(i * 2.6)), 14, (1.0 if i == n - 3 else 0, 0, 0.35 if i % 3 == 0 else 0, 0), r2=(r0 + (r1 - r0) * (t + 0.12)) * (1 + 0.05 * math.sin((i + 1) * 2.6)))
    base = c + d * 0.01
    rotolo(base - d * 0.06, base + d * 0.075, 0.040, 0.044)
    H.tubo('pelle_tela', [base - d * 0.01 + (lat * math.cos(a) + Vector((0, 0, 1)) * math.sin(a)) * 0.045 for a in [2 * math.pi * k / 20 for k in range(21)]], 0.005, 8, tappi=False)
    for k, (l, r) in enumerate(((0.085, 0.0125), (0.100, 0.0135), (0.095, 0.0135), (0.075, 0.012))):
        p = base + d * 0.065 + lat * (k - 1.5) * 0.024
        rotolo(p, p + (d + lat * (k - 1.5) * 0.13 + Vector((0, 0, -0.12))).normalized() * l, r, r * 0.9)
    p = base + d * 0.02 - lat * 0.040
    rotolo(p, p + (d * 0.55 - lat * 0.9).normalized() * 0.075, 0.0135, 0.012)
    H.oggetto(angolo=70)


def costruisci():
    L.reset()
    L.usa_collezione('cabine')
    M = L.materiali_base()
    st = corridoio(M) + cabina(M) + biancheria(M)
    L.unisci('cabine_dietro', st)
    L.crea_collisione('cabine', 'cabine')
    L.vuoto('marker_cigno', (3.4, 1.3, 0)); L.vuoto('marker_cabina_porta', (0.25, 7.4, 1.6))


if __name__ == '__main__':
    costruisci()
    os.makedirs(USCITA, exist_ok=True)
    L.esporta_glb(os.path.join(USCITA, 'cabine.gltf'), ['cabine'])
