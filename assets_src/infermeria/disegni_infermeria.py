"""I disegni a pastello dell'infermeria, tratto per tratto (niente immagini generate, niente lettere né numeri):
- tacche.png: accanto alla giraffa, le tacche dell'altezza di otto bambini, ognuno col suo contrassegno in fondo
  (margherita, berretto, squalo, aquilone, ape, balena, treccia, fiocco). Sei file si fermano; la treccia esce dal foglio
  e sale fino a 2,60 m; la balena ha una tacca sola a 1,02 m e una fresca a 1,60 (racconto.md, 9 e 10).
- turni.png: i sette disegni del quadretto che chiama i pazienti (coniglio, papera, polpo, elefante, foca, agnello, l'omino
  arancione che sei tu), in fila, un quadrato l'uno.
- vista.png: la tavola della vista, a figure; l'ultima riga è un occhio.
Uso: blender-venv/bin/python assets_src/infermeria/disegni_infermeria.py"""
import os
import numpy as np
from scipy.ndimage import gaussian_filter
from PIL import Image

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'godot', 'assets', 'infermeria', 'texture')
rng = np.random.default_rng(1997)


class Foglio:
    def __init__(s, w, h, ppm):
        s.w, s.h, s.p = int(w * ppm), int(h * ppm), ppm
        s.col = np.zeros((s.h, s.w, 3), np.float32)
        s.a = np.zeros((s.h, s.w), np.float32)
        r = rng.standard_normal((s.h, s.w))
        s.scala, s.spesso = 1.0, 1.0
        s.carta = gaussian_filter(r, 0.8) / gaussian_filter(r, 0.8).std() * 0.6 + gaussian_filter(r, 2.2) / gaussian_filter(r, 2.2).std() * 0.5

    def tratto(s, punti, colore, largo=0.005, forza=0.9, trema=0.0012):
        """Una pastellata lungo i punti (m, y in alto dal fondo)."""
        P = np.array(punti, float)
        if s.scala != 1.0:
            P = s.perno + (P - s.perno) * s.scala
        largo = largo * s.spesso
        seg = np.hypot(*(np.diff(P, axis=0)).T)
        t = np.concatenate([[0], np.cumsum(seg)])
        n = max(int(t[-1] / 0.0015), 2)
        u = np.linspace(0, t[-1], n)
        x = np.interp(u, t, P[:, 0]) + gaussian_filter(rng.standard_normal(n), 4) * trema * 3
        y = np.interp(u, t, P[:, 1]) + gaussian_filter(rng.standard_normal(n), 4) * trema * 3
        r = largo * s.p / 2
        k = int(r + 3)
        m = np.zeros((s.h, s.w), np.float32)
        for i in range(n):
            cx, cy = x[i] * s.p, s.h - y[i] * s.p
            x0, x1, y0, y1 = int(cx) - k, int(cx) + k + 1, int(cy) - k, int(cy) + k + 1
            if x0 < 0 or y0 < 0 or x1 > s.w or y1 > s.h:
                continue
            yy, xx = np.mgrid[y0:y1, x0:x1]
            d = np.hypot(xx - cx, yy - cy)
            m[y0:y1, x0:x1] = np.maximum(m[y0:y1, x0:x1], np.clip(r - d + .5, 0, 1))
        a = m * np.clip(0.80 + s.carta * 0.45, 0, 1) * forza
        s.col = s.col * (1 - a[..., None]) + np.array(colore, np.float32) * a[..., None]
        s.a = np.maximum(s.a, a)

    def cerchio(s, cx, cy, r, colore, largo=0.005, da=0, a=360, sch=1.0, **k):
        t = np.radians(np.linspace(da, a, 40))
        s.tratto([(cx + r * np.cos(q), cy + r * sch * np.sin(q)) for q in t], colore, largo, **k)

    def salva(s, nome):
        c = s.col / np.maximum(s.a, 1e-3)[..., None]
        im = np.dstack([np.clip(np.where(s.a[..., None] > 0.02, c, 0.5), 0, 1), np.clip(s.a, 0, 1)])
        Image.fromarray((im * 255).astype(np.uint8), 'RGBA').save(os.path.join(OUT, nome), optimize=True)
        print(nome, im.shape)


ROSSO, BLU, VERDE, VIOLA = (.72, .10, .10), (.10, .22, .60), (.10, .48, .20), (.42, .16, .55)
GIALLO, NERO, ARANCIO, ROSA, BRUNO, AZZ = (.88, .66, .08), (.07, .06, .07), (.90, .38, .05), (.90, .35, .55), (.36, .19, .09), (.20, .52, .74)


def contrassegno(f, k, x, y):
    f.perno = np.array([x, y])
    c, t = f.cerchio, f.tratto
    if k == 0:                                      # margherita
        for i in range(7):
            q = i / 7 * 6.283
            c(x + .016 * np.cos(q), y + .016 * np.sin(q), .0075, ROSA, .004)
        c(x, y, .005, GIALLO, .008)
    elif k == 1:                                    # berretto
        c(x, y - .004, .017, ROSSO, .005, 0, 180)
        t([(x - .017, y - .004), (x + .030, y - .006)], ROSSO, .006)
        for q in (-.008, 0, .008):
            t([(x + q, y - .002), (x + q, y + .008)], ROSSO, .006)
    elif k == 2:                                    # squalo
        t([(x - .026, y), (x - .008, y + .009), (x + .016, y + .004), (x + .028, y + .013), (x + .025, y - .009), (x + .012, y - .004), (x - .010, y - .009), (x - .026, y)], VERDE)
        t([(x - .003, y + .008), (x + .003, y + .021), (x + .009, y + .006)], VERDE)
        c(x - .015, y + .002, .0015, NERO, .004)
    elif k == 3:                                    # aquilone
        t([(x, y + .023), (x + .015, y), (x, y - .017), (x - .015, y), (x, y + .023), (x, y - .017)], VIOLA)
        t([(x - .015, y), (x + .015, y)], VIOLA)
        t([(x, y - .017), (x + .007, y - .024), (x - .004, y - .030)], VIOLA, .003)
    elif k == 4:                                    # ape
        c(x, y, .013, GIALLO, .006, sch=.7)
        for q in (-.006, .001, .008):
            t([(x + q, y - .007), (x + q, y + .007)], NERO, .004)
        c(x - .003, y + .014, .007, BLU, .003)
        c(x + .008, y + .013, .006, BLU, .003)
    elif k == 5:                                    # balena
        c(x, y - .004, .022, AZZ, .006, 0, 180, .75)
        t([(x - .022, y - .004), (x - .012, y - .011), (x + .012, y - .010), (x + .022, y - .003), (x + .031, y + .009), (x + .027, y + .013)], AZZ, .006)
        t([(x + .031, y + .009), (x + .037, y + .010)], AZZ, .005)
        c(x - .011, y, .0015, NERO, .004)
        t([(x - .003, y + .014), (x - .004, y + .024), (x - .010, y + .021)], AZZ, .003)
    elif k == 6:                                    # treccia
        for i in range(5):
            t([(x - .007, y + .018 - i * .008), (x + .007, y + .011 - i * .008)], BRUNO, .005)
            t([(x + .007, y + .018 - i * .008), (x - .007, y + .011 - i * .008)], BRUNO, .005)
        t([(x - .009, y - .022), (x + .009, y - .022)], ROSSO, .005)
    else:                                           # fiocco
        t([(x, y), (x - .019, y + .011), (x - .019, y - .010), (x, y), (x + .019, y + .011), (x + .019, y - .010), (x, y)], ARANCIO, .005)
        t([(x, y), (x - .007, y - .018)], ARANCIO, .004)
        t([(x, y), (x + .008, y - .018)], ARANCIO, .004)


def tacche():
    f = Foglio(0.60, 2.0, 820)      # dal fondo a 0,70 m dal pavimento
    z = lambda h: h - 0.70
    col = [ROSA, ROSSO, VERDE, VIOLA, GIALLO, AZZ, BRUNO, ARANCIO]
    ferma = [1.13, 1.19, 1.22, 1.16, 1.20, None, None, 1.10]
    for k in range(8):
        x = 0.045 + k * 0.0725
        f.scala, f.spesso = 1.25, 1.7
        contrassegno(f, k, x, z(0.78))
        f.scala, f.spesso = 1.0, 1.65
        if k == 5:                                  # la balena: una tacca sola, e una fresca
            f.tratto([(x - .022, z(1.02)), (x + .022, z(1.022))], col[k], .006, .7)
            f.tratto([(x - .024, z(1.598)), (x + .026, z(1.60))], ARANCIO, .008, 1.0)
            continue
        h, fine = 0.86 + rng.uniform(0, .05), 2.60 if k == 6 else ferma[k]
        while h < fine - 0.004:
            f.tratto([(x - .021 + rng.uniform(-.003, .003), z(h)), (x + .021 + rng.uniform(-.003, .003), z(h + rng.uniform(-.003, .003)))], col[k], .0055, .85)
            h += rng.uniform(.035, .062) if h < 1.25 else rng.uniform(.045, .085)
        if k != 6:
            # l'ultima ripassata tante volte: non cresce più
            for i in range(9):
                f.tratto([(x - .023, z(fine + rng.uniform(-.005, .005))), (x + .023, z(fine + rng.uniform(-.005, .005)))], col[k], .0055, .95)
        else:
            f.tratto([(x - .024, z(2.60)), (x + .024, z(2.602))], col[k], .006, .9)
    f.salva('tacche.png')


def vista():
    f = Foglio(0.42, 0.62, 900)
    B = (.06, .06, .07)
    def pesce(x, y, k): f.cerchio(x, y, .5 * k, B, .10 * k, sch=.6); f.tratto([(x + .45 * k, y), (x + .85 * k, y + .3 * k), (x + .85 * k, y - .3 * k), (x + .45 * k, y)], B, .10 * k)
    def stella(x, y, k): f.tratto([(x + .6 * k * np.sin(q * 2.5133), y + .6 * k * np.cos(q * 2.5133)) for q in range(6)], B, .10 * k)
    def barca(x, y, k): f.tratto([(x - .6 * k, y - .1 * k), (x - .35 * k, y - .45 * k), (x + .35 * k, y - .45 * k), (x + .6 * k, y - .1 * k), (x - .6 * k, y - .1 * k)], B, .10 * k); f.tratto([(x, y - .1 * k), (x, y + .6 * k), (x + .45 * k, y + .05 * k), (x, y + .05 * k)], B, .10 * k)
    def ombrello(x, y, k): f.cerchio(x, y, .55 * k, B, .10 * k, 0, 180); f.tratto([(x - .55 * k, y), (x + .55 * k, y)], B, .10 * k); f.tratto([(x, y), (x, y - .5 * k), (x + .15 * k, y - .6 * k), (x + .25 * k, y - .45 * k)], B, .10 * k)
    fig = [pesce, stella, barca, ombrello]
    righe = [(.525, .085, 1), (.425, .060, 2), (.340, .046, 3), (.268, .035, 4), (.208, .026, 5), (.158, .019, 6)]
    i = 0
    for (y, k, n) in righe:
        for j in range(n):
            fig[i % 4](.21 + (j - (n - 1) / 2) * k * 1.9, y, k)
            i += 1
    # l'ultima riga, fatta da un'altra mano: un occhio, a pastello rosa
    x, y = .21, .075
    for q in range(3):
        f.cerchio(x, y, .042 + q * .0016, ROSA, .005, sch=.62)
    f.cerchio(x, y, .019, (.62, .08, .32), .008)
    f.cerchio(x, y, .007, NERO, .012)
    for q in range(-3, 4):
        an = np.radians(90 + q * 21)
        f.tratto([(x + .045 * np.cos(an), y + .030 * np.sin(an)), (x + .058 * np.cos(an), y + .043 * np.sin(an))], ROSA, .004)
    f.salva('vista.png')


def turni():
    f = Foglio(1.40, 0.20, 1280)
    G, GR = (.40, .36, .44), .0085
    for k in range(7):
        x, y = 0.10 + 0.20 * k, 0.10
        c = lambda dx, dy, r, col=G, l=GR, da=0, a=360, sch=1.0: f.cerchio(x + dx, y + dy, r, col, l, da, a, sch)
        t = lambda pp, col=G, l=GR: f.tratto([(x + a, y + b) for a, b in pp], col, l)
        def occhio(dx=0.0, dy=0.0):                  # i due cerotti in croce al posto degli occhi, e il suo occhio
            c(dx, dy, .0085, ROSA, .007)
            c(dx, dy, .002, NERO, .006)
        if k == 0:                                   # coniglio
            c(0, -.022, .040)
            for q in (-1, 1):
                t([(q * .014, .014), (q * .022, .066), (q * .034, .064), (q * .030, .008)])
            occhio(0, -.018)
        elif k == 1:                                 # papera
            c(-.006, .030, .028, GIALLO)
            c(.004, -.028, .042, GIALLO, sch=.72)
            t([(-.032, .032), (-.056, .026), (-.032, .020)], ARANCIO)
            occhio(-.008, .032)
        elif k == 2:                                 # polpo
            c(0, .020, .040, AZZ)
            for q in range(5):
                a = -.044 + q * .022
                t([(a * .7, -.018), (a * 1.15, -.044), (a * 1.5 + .006, -.062)], AZZ)
            occhio(0, .020)
        elif k == 3:                                 # elefante
            c(0, .012, .034, BLU)
            for q in (-1, 1):
                c(q * .046, .020, .022, BLU, sch=1.25)
            t([(0, -.004), (.002, -.036), (.012, -.056), (.026, -.054)], BLU, .011)
            occhio(0, .020)
        elif k == 4:                                 # foca
            t([(-.060, -.040), (-.020, -.046), (.030, -.040), (.056, -.022), (.060, -.040), (.066, -.020)], VIOLA)
            t([(-.060, -.040), (-.050, .000), (-.036, .030)], VIOLA)
            t([(-.004, .024), (.014, -.006), (.050, -.024)], VIOLA)
            c(-.020, .034, .024, VIOLA)
            occhio(-.022, .036)
        elif k == 5:                                 # agnello: ha ancora i suoi bottoni
            for q in range(9):
                a = q / 9 * 6.283
                c(.036 * np.cos(a), .010 + .032 * np.sin(a), .014, (.62, .56, .48), .009)
            c(0, .002, .024, BRUNO, .007)
            for q in (-1, 1):
                c(q * .009, .006, .0035, GIALLO, .006)
                t([(q * .040, .034), (q * .060, .030), (q * .056, .012)], BRUNO)
        else:                                        # tu: l'omino della targhetta
            c(0, .048, .021, ARANCIO, .013)
            t([(0, .024), (0, -.022)], ARANCIO, .016)
            t([(-.044, .008), (0, .016), (.046, .022)], ARANCIO, .012)
            t([(0, -.022), (-.022, -.070)], ARANCIO, .013)
            t([(0, -.022), (.024, -.070)], ARANCIO, .013)
            t([(.014, .012), (.028, .010), (.027, -.012), (.013, -.012)], ARANCIO, .008)
    f.salva('turni.png')


if __name__ == '__main__':
    import sys
    for n, d in (('tacche', tacche), ('vista', vista), ('turni', turni)):
        # (il caso è uno solo per tutto il file: gli altri disegni restano com'erano)
        if len(sys.argv) < 2 or n in sys.argv[1:]:
            d()
