"""Spogliatoi, docce, stanzino e gabbiotto della build di stupore: quello che si aggiunge alle stanze di ambienti1_build.py
(le chiama lui, INTERNI_KIT=1). Pelli di ferro sui muri, lavabo e specchio, tende e recipienti sotto le docce, la tana e la
lanterna, il guardiano di spugna."""
import math, os, random
import bpy, bmesh
from mathutils import Vector, Matrix
import ambienti1_lib as L
import interni_kit as K

MESHY = os.path.join(L.ROOT, 'assets_src/interni/meshy')
R = math.radians


def _col(seme, base=0.24):
    def f(q):
        u = q.x + q.y
        return (0, max(0, 0.18 + 0.45 * K.rum(u * 1.1, q.z * 1.3, seme) + (0.25 if q.z < 0.4 else 0)),
                max(0, min(1, base + 0.5 * K.rum(u * 1.5, q.z * 1.2, seme + 4) + (0.35 if q.z < 0.18 else 0) + (0.2 if q.z > 2.4 else 0))), 0)
    return f


def pelle(C, par, u0, u1, h, aperture, zoc, seme, alto='pelle_verde_chiaro', basso='pelle_verde', d=0.006, passo=1.25):
    """Il muro di ferro dipinto in due colori, a 6 mm dal muro della stanza: lamiere, fasce chiodate ogni 1,25 m, il
    battitoio di legno fra i due colori."""
    ap = sorted(aperture)
    col = _col(seme)
    def tratto(a, b, za, zb, mat):
        if b - a < 0.02 or zb - za < 0.02:
            return
        C.griglia(mat, lambda s, t: par.p(a + (b - a) * s, d, za + (zb - za) * t), max(1, round((b - a) / 0.14)), max(1, round((zb - za) / 0.14)),
                  lambda s, t: (a + (b - a) * s, za + (zb - za) * t), col, gira=par.specchia())
    u = u0
    pieni = []
    for a, b, za in ap + [(u1, u1, 0)]:
        tratto(u, a, 0, zoc, basso); tratto(u, a, zoc, h, alto)
        if a - u > 0.05:
            pieni.append((u, a))
        if b > a:
            tratto(a, b, za, h, alto)
        u = b
    nn = par.p(0, 1, 0) - par.p(0, 0, 0)
    for a, b in pieni:
        C.profilo('pelle_legno', par, a, b, [(d, zoc - 0.045), (0.026, zoc - 0.040), (0.034, zoc - 0.02), (0.034, zoc + 0.02), (0.026, zoc + 0.040), (d, zoc + 0.045)], (0, 0.2, 0, 0))
        C.parete_scatola(basso, par, a, b, d, 0.030, 0.0, 0.12, 0.004, col)
        n = max(1, round((b - a) / passo))
        for i in range(n + 1):
            c = a + (b - a) * i / n
            ca, cb = max(a, c - 0.05), min(b, c + 0.05)
            C.parete_scatola(basso, par, ca, cb, d, 0.020, 0.12, zoc - 0.04, 0.003, col); C.parete_scatola(alto, par, ca, cb, d, 0.020, zoc + 0.04, h, 0.003, col)
            z = 0.2
            while z < h - 0.05:
                if abs(z - zoc) > 0.07:
                    C.rivetto(alto if z > zoc else basso, par.p((ca + cb) / 2, 0.020, z), nn, 0.010, (0, 0, 0.35, 0))
                z += 0.17


def importa(nome, file, loc, rot, dim, asse):
    p = os.path.join(MESHY, file + '.glb')
    if not os.path.exists(p):
        print('MANCA', file); return None
    return L.importa_prop(nome, p, loc, R(rot), dim, asse)


# ------------------------------------------------------------------ spogliatoi
def spogliatoi():
    C = K.Mucchio('spogliatoi_pelle')
    S, N, W, E = K.Parete('S', 3.0), K.Parete('N', 11.0), K.Parete('W', 3.0), K.Parete('E', 11.0)
    pelle(C, S, 3.0, 11.0, 2.9, [(5.92, 7.68, 2.28)], 1.2, 1)
    pelle(C, N, 3.0, 11.0, 2.9, [(3.6, 7.8, 2.4), (8.6, 10.8, 2.4)], 1.2, 2)
    pelle(C, W, 3.0, 11.0, 2.9, [], 1.2, 3)
    pelle(C, E, 3.0, 11.0, 2.9, [(7.92, 8.98, 2.13)], 1.2, 4)
    for i, x in enumerate((4.33, 5.67, 7.0, 8.33, 9.67)):
        K.baglio(C, x, 3.0, 11.0, 2.9, 300 + i)
    C.oggetto()
    lavabo()


def lavabo():
    """Il lavabo a canale lungo il muro sud e, sopra, la striscia di specchio."""
    C = K.Mucchio('lavabo_spogliatoi')
    x0, x1, y0, y1, z = 7.95, 10.35, 3.006, 3.45, 0.80
    c = (0, 0.35, 0.1, 0)
    # canale di ceramica: bordo tondo, fondo che pende verso lo scarico
    prof = [(y1, z - 0.16), (y1 + 0.005, z - 0.02), (y1 - 0.004, z + 0.004), (y1 - 0.030, z + 0.004), (y1 - 0.045, z - 0.015), (y1 - 0.075, z - 0.115), (y0 + 0.09, z - 0.125), (y0 + 0.055, z - 0.02), (y0 + 0.04, z + 0.004), (y0, z + 0.006)]
    m = len(prof); n = 12
    vs = [Vector((x0 + (x1 - x0) * i / n, y, zz)) for i in range(n + 1) for y, zz in prof]
    fs = [[i * m + j, i * m + j + 1, (i + 1) * m + j + 1, (i + 1) * m + j] for i in range(n) for j in range(m - 1)]
    C.pezzo('ceramica', vs, fs, None, c); C.pezzo('ceramica', vs, [f[::-1] for f in fs], None, c)
    C.scatola('ceramica', (x0 - 0.02, y0, z - 0.17), (x0 + 0.01, y1 + 0.004, z + 0.006), 0.006, c); C.scatola('ceramica', (x1 - 0.01, y0, z - 0.17), (x1 + 0.02, y1 + 0.004, z + 0.006), 0.006, c)
    C.scatola('ceramica', (x0, y0, z - 0.175), (x1, y1, z - 0.155), 0.004, c)
    for x in (x0 + 0.25, (x0 + x1) / 2, x1 - 0.25):
        C.scatola('pelle_ferro_piatto', (x - 0.02, y0, 0.0), (x + 0.02, y0 + 0.04, z - 0.17), 0.004, (0, 0.3, 0.6, 0))
        C.scatola('pelle_ferro_piatto', (x - 0.02, y0 + 0.03, z - 0.21), (x + 0.02, y1 - 0.06, z - 0.17), 0.004, (0, 0.3, 0.6, 0))
    C.tubo('pelle_ottone', [((x0 + x1) / 2 + 0.3, y0 + 0.2, z - 0.17), ((x0 + x1) / 2 + 0.3, y0 + 0.2, 0.42), ((x0 + x1) / 2 + 0.3, y0 + 0.12, 0.36), ((x0 + x1) / 2 + 0.3, y0, 0.36)], 0.022, 14, (0, 0.4, 0.5, 0), curva=4)
    C.tubo('pelle_ottone', [(x0 + 0.05, y0 + 0.03, 1.02), (x1 - 0.05, y0 + 0.03, 1.02)], 0.013, 12, (0, 0.3, 0.3, 0))
    for i in range(5):
        x = x0 + 0.24 + i * 0.48
        C.tornito('pelle_ottone', (x, y0 - 0.004, 1.02), (0, 1, 0), [(0.0, 0.0), (0.028, 0.0), (0.028, 0.006), (0.016, 0.012), (0.016, 0.07), (0.0, 0.075)], 18, (0, 0.3, 0.3, 0))
        C.tubo('pelle_ottone', [(x, y0 + 0.06, 1.02), (x, y0 + 0.13, 1.03), (x, y0 + 0.16, 0.99), (x, y0 + 0.16, 0.96)], 0.010, 10, (0, 0.3, 0.3, 0), curva=4)
        for a in range(4):
            C.cilindro('pelle_ottone', (x, y0 + 0.045, 1.028), (x + math.cos(a * math.pi / 2 + .4) * 0.030, y0 + 0.045 + math.sin(a * math.pi / 2 + .4) * 0.030, 1.052), 0.005, 8)
    # cornice dello specchio
    zx0, zx1, a, b = 1.15, 2.0, 7.92, 10.38
    for u0, u1, w0, w1 in ((a, b, zx0 - 0.03, zx0), (a, b, zx1, zx1 + 0.03), (a - 0.03, a, zx0 - 0.03, zx1 + 0.03), (b, b + 0.03, zx0 - 0.03, zx1 + 0.03)):
        C.scatola('pelle_ottone', (u0, y0, w0), (u1, y0 + 0.042, w1), 0.005, (0, 0.4, 0.35, 0))
    C.oggetto()
    V = K.Mucchio('specchio_spogliatoi')
    V.pezzo('specchio_appannato', [(a, y0 + 0.030, zx0), (b, y0 + 0.030, zx0), (b, y0 + 0.030, zx1), (a, y0 + 0.030, zx1)], [[3, 2, 1, 0]], [(0, 0), (1, 0), (1, 1), (0, 1)])
    V.oggetto()
    L.col_scatola((x0, 3.0, 0), (x1, y1, z))


# ------------------------------------------------------------------ docce
DOCCE_X = (3.7, 4.65, 5.6, 6.55, 7.5)


def docce():
    """Cinque tende sull'asta (una per doccia, oggetti separati col perno sull'asta) e i cinque recipienti che suonano."""
    # (sopra i 2,05 m, e sopra la finestra di vetrocemento, che finisce a 2,10: a 1,98 il capo est stava nel suo vano)
    ya, za = 13.62, 2.14
    A = K.Mucchio('docce_asta')
    A.tubo('pelle_ottone', [(3.0, ya, za), (8.2, ya, za)], 0.0125, 12, (0, 0.3, 0.2, 0))
    for x in (3.0, 8.2):
        A.tornito('pelle_ottone', (x, ya, za), (1 if x < 5 else -1, 0, 0), [(0.034, 0.0), (0.034, 0.008), (0.010, 0.016)], 20, (0, 0.3, 0.2, 0))
    A.oggetto()
    for i, x in enumerate(DOCCE_X):
        T = K.Mucchio(f'tenda_doccia_{i + 1}')
        rn = random.Random(20 + i)
        # raccolta da un lato, a pieghe: si vede dentro, ma non tutto
        w = 0.50 if i != 4 else 0.62; x0 = x - 0.42
        pieghe = 7.0
        ph = rn.uniform(0, 3)
        def fn(s, t, x0=x0, w=w, ph=ph, i=i):
            zz = za - 0.034 - 1.80 * t
            am = 0.030 * (0.55 + 0.75 * t)
            f = s * pieghe * 2 * math.pi + ph + 0.8 * math.sin(t * 2.4 + i) + 2.4 * K.rum(s * 2.2, 0.4 * t, i + 3.1)
            y = ya + am * (0.55 + 0.75 * abs(K.rum(s * 3.1, 0.5 * t, i + 9))) * (math.sin(f) + 0.28 * math.sin(2 * f + 1)) + 0.03 * K.rum(s * 3, t * 3, i) * t
            return Vector((x0 + w * s + 0.03 * t * K.rum(s * 4, t * 2, i + 7), y, zz + 0.012 * abs(math.sin(s * pieghe * math.pi)) * (1 if t < 0.02 else 0)))
        T.griglia('tenda_doccia', fn, 84, 26, lambda s, t, w=w: (s * w * 2.2, 1.80 * (1 - t)), lambda q: (0, max(0, min(1, 0.1 + 1.1 * max(0, 0.75 - q.z) + 0.4 * K.rum(q.x * 3, q.z * 3, 2))), 0, 0))
        for k in range(8):
            xx = x0 + w * (k + 0.5) / 8
            T.tubo('pelle_ottone', [(xx, ya + 0.026 * math.cos(a), za + 0.026 * math.sin(a) - 0.0125) for a in [2 * math.pi * j / 10 for j in range(11)]], 0.0022, 6, (0, 0.2, 0.2, 0), tappi=False)
        L.origine(T.oggetto(angolo=70), (x, ya, za))
    # i recipienti, ognuno sotto la sua goccia (y 14,22)
    V = K.Mucchio('docce_recipienti')
    y = 14.22
    c = (0, 0.3, 0.3, 0)
    # 1 secchiello da spiaggia rosso, 2 vassoio del buffet, 3 barattolo di vetro, 4 tazza grande, 5 bacinella di latta
    V.tornito('plastica_rossa', (DOCCE_X[0], y, 0.0), (0, 0, 1), [(0.0, 0.0), (0.075, 0.0), (0.080, 0.006), (0.104, 0.175), (0.112, 0.178), (0.112, 0.186), (0.100, 0.186), (0.074, 0.012), (0.0, 0.010)], 40, c)
    V.tubo('plastica_gialla', [(DOCCE_X[0] + 0.108 * math.cos(a), y + 0.05 + 0.02 * math.sin(a), 0.180 - 0.10 * math.sin(a) * 0.4) for a in [math.pi * j / 14 for j in range(15)]], 0.005, 8, c)
    V.tornito('pelle_ottone', (DOCCE_X[1] - 0.05, y, 0.0), (0, 0, 1), [(0.0, 0.004), (0.165, 0.004), (0.185, 0.020), (0.200, 0.022), (0.200, 0.026), (0.182, 0.026), (0.162, 0.008), (0.0, 0.008)], 48, c)
    V.tornito('pelle_vetro', (DOCCE_X[2], y, 0.0), (0, 0, 1), [(0.0, 0.0), (0.050, 0.0), (0.055, 0.006), (0.055, 0.115), (0.044, 0.130), (0.044, 0.150), (0.040, 0.150), (0.040, 0.128), (0.050, 0.112), (0.050, 0.010), (0.0, 0.008)], 36)
    V.tornito('ceramica', (DOCCE_X[3], y, 0.0), (0, 0, 1), [(0.0, 0.004), (0.036, 0.0), (0.040, 0.004), (0.052, 0.090), (0.052, 0.094), (0.047, 0.094), (0.036, 0.010), (0.0, 0.008)], 36, c)
    V.tubo('ceramica', [(DOCCE_X[3] + 0.047, y, 0.075), (DOCCE_X[3] + 0.082, y, 0.070), (DOCCE_X[3] + 0.082, y, 0.035), (DOCCE_X[3] + 0.043, y, 0.025)], 0.006, 10, c, curva=5)
    V.tornito('pelle_ferro_piatto', (DOCCE_X[4], y, 0.0), (0, 0, 1), [(0.0, 0.004), (0.13, 0.0), (0.135, 0.004), (0.190, 0.090), (0.200, 0.094), (0.200, 0.100), (0.186, 0.098), (0.130, 0.012), (0.0, 0.010)], 44, c)
    V.oggetto()


# ------------------------------------------------------------------ stanzino: la tana e la lanterna
def stanzino():
    C = K.Mucchio('stanzino_pelle')
    S, N, E = K.Parete('S', 6.2), K.Parete('N', 10.6), K.Parete('E', 15.2)
    pelle(C, S, 11.2, 15.2, 2.6, [], 1.0, 11, 'pelle_crema', 'pelle_ocra'); pelle(C, N, 11.2, 15.2, 2.6, [], 1.0, 12, 'pelle_crema', 'pelle_ocra')
    pelle(C, E, 6.2, 10.6, 2.6, [], 1.0, 13, 'pelle_crema', 'pelle_ocra')
    W = K.Parete('W', 11.2)
    pelle(C, W, 6.2, 10.6, 2.6, [(7.92, 8.98, 2.13)], 1.0, 14, 'pelle_crema', 'pelle_ocra')
    # le mazzette del vano (il muro fra le due cornici era intonaco liscio beige): lamiera come la stanza, con la fascia chiodata
    for ya, yb, s in ((8.0, 8.008, 1), (8.892, 8.9, -1)):
        C.scatola('pelle_ocra', (11.0, ya, 0.0), (11.2, yb, 1.0), 0, (0, 0.35, 0.5, 0))
        C.scatola('pelle_crema', (11.0, ya, 1.0), (11.2, yb, 2.05), 0, (0, 0.3, 0.35, 0))
        fy = (ya, yb + 0.005) if s > 0 else (ya - 0.005, yb)
        C.scatola('pelle_ferro_piatto', (11.0, fy[0], 0.985), (11.2, fy[1], 1.025), 0.002, (0, 0.3, 0.4, 0))
        C.scatola('pelle_ferro_piatto', (11.0, fy[0], 0.0), (11.2, fy[1], 0.09), 0.002, (0, 0.4, 0.7, 0))
        for z in (0.045, 1.005):
            for x in (11.04, 11.10, 11.16):
                y0 = fy[1] if s > 0 else fy[0]
                C.tornito('pelle_ferro_piatto', (x, y0, z), (0, s, 0), [(0.008, 0.0), (0.0065, 0.003), (0.0, 0.0045)], 10, (0, 0.3, 0.3, 0))
    C.scatola('pelle_crema', (11.0, 8.008, 2.042), (11.2, 8.892, 2.05), 0, (0, 0.3, 0.3, 0))
    C.oggetto()
    tana(); lanterna(); regalo()


def tana():
    """Sotto la scrivania (x 11,8-13,2, y 6,2-6,8, piano a 0,78): due asciugamani appuntati come un sipario, un cuscino, le
    sei tazze piccole e una grande capovolta, i pastelli."""
    T = K.Mucchio('tana')
    yf = 6.875
    for lato, (xa, xb, apre) in enumerate(((11.84, 12.26, 1), (12.32, 12.76, -1))):
        def fn(s, t, xa=xa, xb=xb, apre=apre, lato=lato):
            z = 0.74 - 0.70 * t
            # il sipario: in basso si scosta verso il lato
            k = t ** 1.4 * 0.30
            u = xa + (xb - xa) * s
            u = (xa + (u - xa) * (1 - k)) if apre > 0 else (xb - (xb - u) * (1 - k))
            y = yf + 0.018 * math.sin(s * 5 * 2 * math.pi + lato) * (0.4 + 0.8 * t) + 0.010 * K.rum(s * 4, t * 4, lato)
            return Vector((u, y, z))
        T.griglia('stoffa_spugna', fn, 60, 20, lambda s, t: (s * 0.42, 0.70 * t), lambda q: (1.0 if 0.115 < q.z < 0.15 else 0.0, 0, 0, 0))
        for k in range(4):    # le puntine
            u = xa + (xb - xa) * (0.06 + 0.29 * k)
            T.tornito('plastica_rossa' if (k + lato) % 2 else 'plastica_gialla', (u, yf + 0.012, 0.725), (0, 1, 0), [(0.0, -0.045), (0.002, -0.045), (0.003, 0.0), (0.003, 0.006), (0.007, 0.008), (0.006, 0.013), (0.0, 0.015)], 14)
    # il listello a cui sono appuntati, sotto il bordo del piano
    T.scatola('pelle_legno', (11.80, yf - 0.060, 0.70), (12.80, yf - 0.006, 0.775), 0.004, (0, 0.2, 0, 0))
    # cuscino e coperta dentro
    def cus(s, t, su=1):
        u, v = (s - .5) * 2, (t - .5) * 2
        f = max(0, (1 - abs(u) ** 3) * (1 - abs(v) ** 3)) ** 0.45
        return Vector((12.30 + u * 0.24, 6.52 + v * 0.17, 0.055 + su * 0.057 * f + 0.004 * K.rum(u * 4, v * 4, 1) * f))
    T.griglia('stoffa_coperta', cus, 20, 18, lambda s, t: (s * .48, t * .34)); T.griglia('stoffa_coperta', lambda s, t: cus(s, t, -1), 10, 10, lambda s, t: (s * .48, t * .34), gira=True)
    # le tazze: sei piccole in cerchio, di sei tinte, e una grande capovolta
    tinte = ['tazza_turchese', 'ceramica', 'tazza_rossa', 'tazza_verde', 'tazza_viola', 'tazza_blu']
    def tazza(m, x, y, r, h, giu=False, ang=0.0):
        ax = Vector((0, 0, -1 if giu else 1)); z = h if giu else 0.0
        T.tornito(m, (x, y, z), ax, [(0.0, 0.003), (r * .62, 0.0), (r * .68, 0.003), (r, h * .94), (r, h), (r * .92, h), (r * .62, h * .10), (0.0, h * .08)], 26)
        s = -1 if giu else 1
        T.tubo(m, [(x + math.cos(ang) * r * k, y + math.sin(ang) * r * k, z + s * h * q) for k, q in ((.92, .80), (1.55, .74), (1.55, .38), (.78, .28))], r * .11, 8, curva=4)
    for i in range(6):
        a = math.radians(200 + i * 44)
        tazza(tinte[i], 12.26 + 0.155 * math.cos(a), 6.99 + 0.10 * math.sin(a) + 0.03, 0.026, 0.045, ang=a + 1.2)
    tazza('ceramica', 12.26, 7.17, 0.046, 0.088, giu=True, ang=0.7)
    # i pastelli a cera, sparsi davanti
    rn = random.Random(12)
    for i, m in enumerate(['tazza_turchese', 'plastica_rossa', 'plastica_gialla', 'tazza_verde', 'tazza_blu', 'plastica_arancio', 'tazza_viola']):
        x, y, a = 12.66 + rn.uniform(-.13, .16), 7.02 + rn.uniform(-.07, .09), rn.uniform(0, 6.28)
        lu = rn.uniform(.035, .065); r = 0.0045
        d = Vector((math.cos(a), math.sin(a), 0)); p = Vector((x, y, r))
        T.cilindro(m, p, p + d * lu, r, 10); T.cilindro(m, p + d * lu, p + d * (lu + .010), r, 10, r2=0.0016)
    T.oggetto(angolo=60)


def lanterna():
    """La lanterna: un barattolo di latta bucato a forma di pesci che gira intorno a una lampadina. Origine sul perno."""
    from mathutils.geometry import intersect_point_line   # noqa: F401 (solo per chiarezza: il test è fatto a mano)
    cx, cy, z0 = 12.10, 6.50, 0.78
    F = K.Mucchio('lanterna_base')
    F.tornito('pelle_ferro_piatto', (cx, cy, z0), (0, 0, 1), [(0.0, 0.0), (0.070, 0.0), (0.070, 0.010), (0.055, 0.018), (0.012, 0.022), (0.006, 0.030), (0.006, 0.060), (0.0, 0.060)], 32, (0, 0.2, 0.4, 0))
    F.tornito('lampadina_lanterna', (cx, cy, z0 + 0.058), (0, 0, 1), [(0.0, 0.0), (0.011, 0.0), (0.012, 0.014), (0.021, 0.034), (0.022, 0.044), (0.016, 0.058), (0.0, 0.064)], 24)
    F.oggetto()
    G = K.Mucchio('lanterna')
    r, h = 0.066, 0.165
    pesce = [max(K.sagoma('pesce'), key=len)][0]
    def dentro(px, py):
        c = False; n = len(pesce); j = n - 1
        for i in range(n):
            xi, yi = pesce[i]; xj, yj = pesce[j]
            if (yi > py) != (yj > py) and px < (xj - xi) * (py - yi) / (yj - yi) + xi:
                c = not c
            j = i
        return c
    # pesci: quattro giri sfalsati, uno grande e uno piccolo
    posti = [(0.02 + k * 0.25, 0.60, 0.082, 1) for k in range(4)] + [(0.145 + k * 0.25, 0.27, 0.052, -1) for k in range(4)]
    per = 2 * math.pi * r
    def buco(s, t):
        for (u, v, dim, verso) in posti:
            du = (s - u + 0.5) % 1.0 - 0.5
            if dentro(verso * du * per / dim, (t - v) * h / dim):
                return True
        # forellini in cima, un giro
        return abs(t - 0.90) < 0.018 and (s * 24) % 1.0 < 0.38
    nu, nv = 208, 84
    G.griglia('latta_lanterna', lambda s, t: Vector((cx + r * math.cos(2 * math.pi * s), cy + r * math.sin(2 * math.pi * s), z0 + 0.026 + h * t)), nu, nv, lambda s, t: (s * per, t * h), salta=buco)
    top = z0 + 0.026 + h
    for a in range(3):      # i tre raggi del fondo la appoggiano sul perno della base
        G.cilindro('latta_lanterna', (cx, cy, z0 + 0.030), (cx + math.cos(a * 2.094) * r, cy + math.sin(a * 2.094) * r, z0 + 0.030), 0.0016, 6)
    G.tornito('latta_lanterna', (cx, cy, top), (0, 0, 1), [(r, 0.0), (r + 0.003, 0.002), (r, 0.006), (r * 0.55, 0.020), (r * 0.52, 0.020)], 48)
    G.tornito('latta_lanterna', (cx, cy, z0 + 0.026), (0, 0, 1), [(r, 0.0), (r + 0.003, 0.003), (r, 0.006)], 48)
    ob = G.oggetto()
    L.origine(ob, (cx, cy, z0 + 0.026))


# ------------------------------------------------------------------ il gabbiotto: il guardiano
def gabbiotto():
    """Il guardiano di spugna, seduto dietro il vetro col braccio sul banco. La testa col berretto è a parte: si gira."""
    ob = importa('guardiano', 'guardiano', (0, 0, 0), 0, 1.36, 'z')
    if ob is None:
        return
    bpy.context.view_layer.update()
    ob.data.transform(ob.matrix_world); ob.matrix_world = Matrix.Identity(4)
    te = ob.copy(); te.data = ob.data.copy(); te.name = 'guardiano_testa'; L._link(te)
    taglio = 1.36 * 0.735
    for o, su in ((ob, False), (te, True)):
        bm = bmesh.new(); bm.from_mesh(o.data)
        bmesh.ops.delete(bm, geom=[v for v in bm.verts if (v.co.z > taglio) != su], context='VERTS')
        bm.to_mesh(o.data); bm.free()
    vs = [v.co for v in te.data.vertices]
    c = Vector(((min(v.x for v in vs) + max(v.x for v in vs)) / 2, (min(v.y for v in vs) + max(v.y for v in vs)) / 2, taglio))
    # seduto a est, girato verso il tornello (ovest) e un po' verso chi arriva: il fronte del modello è -y
    M = Matrix.Translation((12.12, 15.27, 0.0)) @ Matrix.Rotation(R(-68), 4, 'Z')
    ob.matrix_world = M
    te.data.transform(Matrix.Translation(-c)); te.matrix_world = M @ Matrix.Translation(c)
    bpy.context.view_layer.update()
    import sys
    B = sys.modules.get('ambienti1_build') or sys.modules['__main__']
    B.prop('sedia_gabbiotto', 'sedia', (12.18, 15.24, 0), 90 - 68 + 90, 0.80, 'z')


def regalo():
    """Il regalo: lo zaino avvolto in un telo a righe, sul suo gancio (y 8,43); e il telo com'è quando è caduto."""
    importa('regalo', 'regalo', (14.60, 8.43, 0.64), -90, 0.86, 'z')
    importa('regalo_telo', 'telo_terra', (14.12, 8.38, 0.0), 35, 0.78, 'max')


def mani_serranda():
    """Otto dita sotto il bordo della saracinesca, dall'altra parte. Dal modello che stringe una sbarra: capovolto (le
    braccia restano dietro la serranda), senza la sbarra, le due mani allargate. Origine al centro del bordo di sotto."""
    import numpy as np
    ob = importa('mani_serranda', 'mani', (0, 0, 0), 0, None, 'max')
    if ob is None:
        return None
    bpy.context.view_layer.update()
    ob.data.transform(ob.matrix_world); ob.matrix_world = Matrix.Identity(4)
    me = ob.data
    im = None
    for n in me.materials[0].node_tree.nodes:
        if n.type == 'BSDF_PRINCIPLED':
            im = n.inputs['Base Color'].links[0].from_node.image
    w, h = im.size
    px = np.empty(w * h * 4, np.float32); im.pixels.foreach_get(px); px = px.reshape(h, w, 4)
    uv = me.uv_layers.active.data
    bm = bmesh.new(); bm.from_mesh(me); bm.faces.ensure_lookup_table()
    lay = bm.loops.layers.uv.active
    via = []
    for f in bm.faces:
        u = sum(l[lay].uv.x for l in f.loops) / len(f.loops); v = sum(l[lay].uv.y for l in f.loops) / len(f.loops)
        r, g, b = px[int(v % 1 * (h - 1)), int(u % 1 * (w - 1)), :3]
        if r < b * 1.15 + 0.02:            # la sbarra è grigia, la pelle no (le unghie sono piccole e restano attaccate)
            via.append(f)
    # solo la sbarra: le facce grigie lontane dalle mani o lungo il suo asse
    zs = [v.co.z for v in bm.verts]; zt = max(zs)
    bmesh.ops.delete(bm, geom=[f for f in via], context='FACES')
    lo = min(v.co.z for v in bm.verts)
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if v.co.z < zt - 0.62], context='VERTS')      # via i polsi
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context='VERTS')
    bm.to_mesh(me); bm.free()
    k = 0.135
    cz = zt - 0.26                          # l'asse della sbarra
    cy = sum(v.co.y for v in me.vertices) / len(me.vertices)
    for v in me.vertices:
        c = v.co
        s = -1 if c.x < 0 else 1
        x, y, z = c.x * k + s * 0.055, (c.y - cy) * k, (c.z - cz) * k
        v.co = Vector((-x, y, -z))          # mezzo giro intorno all'asse che guarda chi arriva
    me.update()
    ob.location = (9.7, 20.6 - 0.052, 0.012)
    return ob
