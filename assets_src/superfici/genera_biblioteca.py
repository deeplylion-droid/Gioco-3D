#!/usr/bin/env python3
"""La biblioteca delle superfici della Jubilee: 20 strati 1024x1024 piastrellabili.

    blender-venv/bin/python assets_src/superfici/genera_biblioteca.py [cartella di lavoro] [nome strato ...]
    poi: godot/addons/superfici/comprimi_biblioteca.gd (col renderer acceso) li comprime in BC7 (vedi LEGGIMI.md)

A_xx.png = rgb colore, a altezza (0..1).   B_xx.png = rg normale OpenGL, b ruvidita', a cavita'.
Il colore e' NEUTRO: la media lineare di ogni canale vale 0,2140 (0,5 sRGB). Nel gioco `tinta` e' quindi il colore medio
che si vede davvero, ed e' lo stesso che si da' alla cottura della luce. I colori veri sono in superfici.gd (RICETTE).
Le mattonelle sono "mazzi": n x n mattonelle diverse e livellate (scarto di chiaro fra due mattonelle sotto l'8%).
"""
import json, os, sys
import numpy as np
from PIL import Image
QUI = os.path.dirname(os.path.abspath(__file__))
N = 1024
U = sys.argv[1] if len(sys.argv) > 1 else os.path.join(QUI, 'lavoro')
SOLO = set(sys.argv[2:])
os.makedirs(U, exist_ok=True)
fy = np.fft.fftfreq(N)[:, None] * N
fx = np.fft.fftfreq(N)[None, :] * N
yy, xx = np.mgrid[0:N, 0:N].astype(float)
MISURE = {}


def rum(seme, k0, k1, pend=1.0, sx=1.0, sy=1.0):
    """Rumore periodico nella banda k0..k1 (cicli per texture), media 0 e scarto 1; sx, sy stirano."""
    r = np.random.default_rng(seme)
    k = np.sqrt((fx * sx) ** 2 + (fy * sy) ** 2)
    a = np.where((k >= k0) & (k <= k1), 1.0 / np.maximum(k, 1e-6) ** pend, 0.0)
    f = np.fft.ifft2(np.fft.fft2(r.standard_normal((N, N))) * a).real
    f -= f.mean()
    return f / (f.std() + 1e-9)


def ls(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def sfoca(x, s):
    return np.fft.ifft2(np.fft.fft2(x) * np.exp(-2 * (np.pi * s / N) ** 2 * (fx ** 2 + fy ** 2))).real


def n01(h):
    a, b = np.percentile(h, [0.2, 99.8])
    return np.clip((h - a) / (b - a), 0, 1)


def normale(h, lato):
    p = lato / N
    dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) / (2 * p)
    dy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) / (2 * p)
    l = np.sqrt(dx * dx + dy * dy + 1)
    return -dx / l, dy / l, 1 / l


def cavita(h, gradi):
    """Occlusione fine: solo i buchi stretti, e tanto quanto il rilievo e' ripido (se no le ondulazioni fanno i pois)."""
    c, d = h - sfoca(h, 2), h - sfoca(h, 8)
    c = c / (c.std() + 1e-9) * 0.5 + d / (d.std() + 1e-9) * 0.5
    return np.clip(1 + np.minimum(c, 0) * 0.2 * min(1.0, gradi / 7), 0.3, 1)


def in_lineare(c):
    c = np.clip(c, 0, 1)
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def in_srgb(c):
    c = np.clip(c, 0, 1)
    return np.where(c <= 0.0031308, c * 12.92, 1.055 * c ** (1 / 2.4) - 0.055)


def salva(i, nome, colore, h, lato, ruv, gradi=None, cav=None, alt=None):
    """colore: lineare, (N,N) o (N,N,3), qualunque media. h in metri. gradi: pendenza media voluta (il rilievo si scala)."""
    if gradi:
        for _ in range(4):
            m = np.degrees(np.arccos(np.clip(normale(h, lato)[2], -1, 1))).mean()
            h = h * gradi / m
    nx, ny, nz = normale(h, lato)
    if colore.ndim == 2:
        colore = np.repeat(colore[..., None], 3, 2)
    c = colore / colore.mean((0, 1)) * 0.2140
    for _ in range(3):                       # il taglio in alto sposta la media: si rimette
        c = np.minimum(c, 1.0)
        c = c / c.mean((0, 1)) * 0.2140
    A = np.dstack([in_srgb(c), np.clip(n01(h) if alt is None else alt, 0, 1)])
    B = np.dstack([nx * .5 + .5, ny * .5 + .5, np.clip(ruv, 0.05, 1), cavita(h, np.degrees(np.arccos(np.clip(nz, -1, 1))).mean()) if cav is None else np.clip(cav, 0, 1)])
    for q, M in (('A', A), ('B', B)):
        Image.fromarray((M * 255 + .5).astype('uint8'), 'RGBA').save(f'{U}/{q}_{i:02d}.png')
    L = c @ np.array([.2126, .7152, .0722])
    s = in_srgb(L)
    MISURE[nome] = dict(strato=i, pendenza=round(float(np.degrees(np.arccos(nz)).mean()), 2),
                        contrasto=round(float((sfoca(s, 4) - sfoca(s, 32)).std() / s.mean()), 3), ruvidita=round(float(np.mean(ruv)), 2))
    print(f'{i:02d} {nome:16s}', MISURE[nome], flush=True)


def scansione(nome):
    f = lambda k, m: np.asarray(Image.open(f'{QUI}/cc0/{nome}_1K-JPG_{k}.jpg').convert(m), float) / 255
    c = in_lineare(f('Color', 'RGB'))
    base = np.dstack([sfoca(c[..., k], 60) for k in range(3)])
    return c / base * c.mean((0, 1)), f('Displacement', 'L'), f('Roughness', 'L')


# ------------------------------------------------------------------------------------------------ gli strati
def vernice(i, n):
    """Vernice navale a rullo su lamiera: buccia d'arancia, passate, qualche goccia. 1 m."""
    h = rum(1, 110, 330, .6) * 3.0e-5 + rum(2, 3, 60, .8, 1, 14) * 4.5e-5 + rum(3, 1, 7) * 2.0e-4
    gr, g = np.random.default_rng(4), np.zeros((N, N))
    for _ in range(9):
        x0, y0, l, w = gr.integers(N), gr.integers(N), gr.integers(40, 190), gr.uniform(2.5, 4.5)
        dx, dy = (xx - x0 + N / 2) % N - N / 2, (yy - y0) % N
        g = np.maximum(g, np.exp(-(dx / w) ** 2) * ls(0, 40, dy) * (1 - ls(l - 8, l + 4, dy)) * (.25 + .75 * ls(l * .5, l, dy)))
    h += g * 4.0e-4
    v = 1 + .022 * rum(5, 1, 6) + .018 * rum(6, 20, 120, .8) - .035 * ls(1.4, 2.6, rum(7, 40, 200, .4))
    salva(i, n, v, h, 1.0, .42 + .045 * rum(8, 2, 30) + .03 * rum(2, 3, 60, .8, 1, 14) - .05 * g, 3.0, alt=.5 + .16 * rum(9, 6, 90, .9))


def ruggine(i, n):
    base, cr = rum(11, 2, 40), rum(12, 30, 260, .7)
    h = base * 6e-4 + cr * 2.2e-4 - ls(1.2, 2.4, rum(14, 25, 140, .5)) * 1.2e-3
    t = n01(.55 * base + .45 * cr + .4 * rum(15, 1, 8))
    a, b = ls(.25, .62, t)[..., None], ls(.66, .92, t)[..., None]
    c = (np.array([.030, .014, .010]) * (1 - a) + np.array([.085, .028, .010]) * a) * (1 - b) + np.array([.19, .066, .018]) * b
    salva(i, n, c, h, 1.0, .82 + .035 * cr, 9.0)


def antiruggine(i, n):
    g, gra = rum(21, 2, 40), rum(22, 60, 300, .4, 9, 1)
    h = rum(23, 60, 300, .6) * 3e-5 + g * 1e-4 - ls(1.9, 2.8, gra) * 2e-4
    salva(i, n, 1 + .05 * g, h, 1.0, .68 + .04 * g, 2.6)


def cemento(i, n):
    f, bolle = rum(32, 40, 400, .7), ls(2.1, 2.9, rum(33, 60, 220, .3))
    h = rum(31, 1, 9, 1.1) * 9e-4 + f * 1e-4 - bolle * 2.2e-3
    salva(i, n, 1 + .013 * rum(34, 2, 20) + .010 * f - .05 * bolle, h, 2.0, .82 + .03 * f, 2.8, cav=1 - .28 * bolle)


def intonaco(i, n):
    """Intonaco tirato a cazzuola: grandi passate storte, bordi sottili, grana. 2 m."""
    w = rum(41, 1, 5) * 40
    p = np.sin((xx * 3 + yy * 2) / N * 2 * np.pi + w * .05)
    s = np.abs(rum(42, 3, 26, 1.2, 1, 2.4))
    h = rum(43, 2, 14, 1.2) * 6e-4 + s * 5e-4 + rum(44, 80, 420, .5) * 7e-5 + p * 2e-4
    salva(i, n, 1 + .02 * rum(45, 2, 16) + .012 * rum(46, 60, 300, .5), h, 2.0, .86 + .02 * rum(47, 4, 60), 2.7)


def malta(i, n):
    g, f = ls(.7, 2.2, rum(51, 50, 260, .3)), rum(52, 6, 120, 1.0)
    h = f * 7e-4 + g * 7e-4 + rum(53, 150, 480, .3) * 1.4e-4
    salva(i, n, 1 + .09 * f + .16 * g, h, 1.0, .92 + .02 * f, 7.5)


def zinco(i, n):
    """Lamiera zincata: i fiori di zinco, cristalli piatti ognuno col suo verso. 0,5 m."""
    r = np.random.default_rng(61)
    P = r.uniform(0, N, (340, 2))
    d1, chi = np.full((N, N), 1e9), np.zeros((N, N), int)
    wx, wy = xx + 9 * rum(62, 6, 40), yy + 9 * rum(63, 6, 40)
    for k, (a, b) in enumerate(P):
        dx, dy = (wx - a + N / 2) % N - N / 2, (wy - b + N / 2) % N - N / 2
        d = dx * dx + dy * dy
        m = d < d1
        d1[m], chi[m] = d[m], k
    tono, ang = r.normal(0, 1, 340)[chi], r.uniform(0, np.pi, 340)[chi]
    righe = np.sin((xx * np.cos(ang) + yy * np.sin(ang)) * .55)
    h = sfoca((r.normal(0, 1, 340)[chi] * 8e-6) + righe * 3e-6, 2.0) + rum(64, 1, 8) * 8e-5
    salva(i, n, sfoca(1 + .055 * tono + .012 * righe, .8), h, .5, sfoca(.40 + .05 * r.normal(0, 1, 340)[chi], 1) + .03 * rum(65, 2, 40), 1.3)


def ottone(i, n):
    """Ottone toccato e ossidato: strie di lucidatura, ossido nei bassi. 0,5 m."""
    st, o = rum(71, 40, 480, .3, 1, 22), ls(.2, 1.7, rum(72, 2, 70, 1.1))
    c = np.dstack([1 - .42 * o + .03 * st, 1 - .36 * o + .03 * st, 1 - .22 * o + .03 * st])
    salva(i, n, c, st * 6e-6 + rum(73, 2, 14) * 1e-4 - o * 2e-5, .5, .30 + .30 * o + .02 * st, 1.5)


def vetroresina(i, n):
    """Gelcoat degli scivoli: liscio e ondulato, cotto dal sole, ragnatele di crepe appena visibili. 1 m."""
    r = np.random.default_rng(81)
    P = r.uniform(0, N, (90, 2))
    d1 = np.full((N, N), 1e9); d2 = d1.copy()
    wx, wy = xx + 14 * rum(82, 4, 40), yy + 14 * rum(83, 4, 40)
    for a, b in P:
        d = np.hypot((wx - a + N / 2) % N - N / 2, (wy - b + N / 2) % N - N / 2)
        d2 = np.where(d < d1, d1, np.minimum(d2, d)); d1 = np.minimum(d1, d)
    crepe = np.exp(-((d2 - d1) / 1.6) ** 2) * ls(.5, 1.4, rum(84, 2, 7))
    grana = rum(85, 60, 400, .5)
    salva(i, n, 1 + .02 * rum(86, 1, 9) - .30 * crepe, rum(87, 2, 16, 1.2) * 4e-4 - crepe * 1e-4 + grana * 6e-6, 1.0,
          .33 + .05 * rum(88, 2, 30) + .3 * crepe, 1.9)


def plastica(i, n):
    """Plastica stampata anni '90: goffratura fine, graffi d'uso. 0,5 m."""
    gr, g = np.random.default_rng(91), np.zeros((N, N))
    for _ in range(70):
        x0, y0, a, l, c = gr.uniform(0, N), gr.uniform(0, N), gr.uniform(0, np.pi), gr.uniform(30, 260), gr.uniform(-.0012, .0012)
        dx, dy = (xx - x0 + N / 2) % N - N / 2, (yy - y0 + N / 2) % N - N / 2
        u, v = dx * np.cos(a) + dy * np.sin(a), -dx * np.sin(a) + dy * np.cos(a)
        g = np.maximum(g, np.exp(-((v - c * u * u) / .9) ** 2) * ls(l, l * .5, np.abs(u)) * gr.uniform(.3, 1))
    gof = rum(92, 170, 380, .2)
    salva(i, n, 1 + .012 * rum(93, 2, 20) + .10 * g, gof * 8e-6 - g * 2e-5 + rum(94, 1, 6) * 8e-5, .5, .46 + .03 * gof - .05 * g, 2.4)


def gomma(i, n):
    """Pavimento di gomma a bolli: 16 x 16 bolli in 0,5 m."""
    p = N / 16
    d = np.hypot((xx % p) - p / 2, (yy % p) - p / 2) / p * (.5 / 16)
    bollo = 1 - ls(.0088, .0108, d)
    us = rum(101, 2, 30)
    salva(i, n, 1 + .03 * us + .06 * bollo - .05 * (1 - bollo), bollo * 1.1e-3 + rum(102, 100, 400, .4) * 1.5e-5, .5,
          .62 - .10 * bollo + .04 * us, None, alt=.25 + .6 * bollo + .03 * us)


def moquette(i, n):
    c, h, r = scansione('Carpet016')
    f = rum(111, 160, 500, .1)
    salva(i, n, c * (1 + .05 * f)[..., None], (h - .5) * 6e-3 + f * 1.6e-4, 1.0, .94 + 0 * r, 11.0)


def legno(i, n):
    c, h, r = scansione('Wood027')
    salva(i, n, c, h * 8e-4, 1.0, .42 + (r - r.mean()) * .8, 2.2)


def roccia(i, n):
    """Roccia finta da parco: cemento spruzzato e scolpito, spigoli arrotondati. 3 m."""
    a = 1 - np.abs(rum(131, 2, 18, 1.4)) * .8
    b = 1 - np.abs(rum(132, 5, 60, 1.3, 1, 1.8)) * .7
    h = a * .045 + b * .014 + rum(133, 40, 400, .8) * 1.1e-3
    t = n01(h)
    salva(i, n, .72 + .5 * t + .05 * rum(134, 2, 30), h, 3.0, .86 + .04 * rum(135, 10, 200), 14.0, alt=t)


def carta(i, n):
    """Carta da parati vinilica: tessuto stampato a righe sottili, giunti ogni mezzo metro. 1 m."""
    tr = np.sin(xx * 2 * np.pi * 128 / N) * .5 + np.sin(yy * 2 * np.pi * 128 / N) * .5
    b = rum(141, 2, 24, 1.3)
    gi = np.exp(-(((xx + 2) % (N / 2) - 2) / 1.6) ** 2)
    salva(i, n, 1 + .012 * tr + .018 * rum(142, 1, 12) - .12 * gi, tr * 1.6e-5 + b * 2.5e-4 - gi * 1e-4, 1.0, .66 + .03 * b + .02 * tr, 2.3)


def cartone(i, n):
    """Cartone ondulato: le onde sotto la carta (7 mm), fibre. 0,9 m = 128 onde."""
    o = np.sin(xx * 2 * np.pi * 128 / N)
    fib = rum(151, 60, 420, .4, 3, 1)
    sc = ls(1.7, 2.6, rum(152, 4, 40, 1))
    salva(i, n, 1 + .02 * o + .035 * fib + .03 * rum(153, 2, 16) - .05 * sc, o * 3.2e-5 + rum(154, 2, 20) * 3e-4 + fib * 8e-6, .9,
          .88 + .02 * fib, 2.8)


def tela(i, n):
    c, h, r = scansione('Fabric030')
    salva(i, n, c, (h - .5) * 6e-4 + rum(161, 1, 9) * 2.5e-4, .5, .9 + (r - r.mean()) * .3, 6.0)


def mazzo(i, n, lati, cm, fuga_mm, seme, bombe_mm, onda_mm, bolli=False, grana=0.0, ruv=.16):
    """lati x lati mattonelle diverse, livellate; la fuga sta a meta' fra due celle."""
    r = np.random.default_rng(seme)
    p = N // lati
    lato = cm / 100 * lati
    mm = p / (cm * 10)                                  # pixel per millimetro
    cx, cy = xx // p, yy // p
    ci = (cy * lati + cx).astype(int)
    bx = np.minimum(xx % p, p - 1 - xx % p) + .5
    by = np.minimum(yy % p, p - 1 - yy % p) + .5
    sb = rum(seme + 1, lati, lati * 6, 1) * .10 * mm
    f, rg = fuga_mm / 2 * mm, 1.6 * mm + 1.0
    # angolo arrotondato: distanza dal rettangolo rientrato
    qx, qy = np.maximum(rg + f - bx, 0), np.maximum(rg + f - by, 0)
    d = np.where((qx > 0) & (qy > 0), rg - np.hypot(qx, qy), np.minimum(bx, by) - f) + sb
    # sbeccature sul bordo, su una mattonella su sei
    sbe = ls(1.1, 1.9, rum(seme + 2, 12, 90, .8)) * (r.random(lati * lati)[ci] < .16) * ls(9 * mm, 1 * mm, d)
    faccia = ls(-.6, .9, d - sbe * 3.5 * mm)
    dentro = np.clip(d / (p / 2), 0, 1)
    onda = rum(seme + 3, lati * 1.5, lati * 7, 1.2)
    h = (faccia * 1.5 + faccia * bombe_mm * (1 - (1 - np.clip(d / (4 * mm + 2), 0, 1)) ** 2) + faccia * onda * onda_mm) * 1e-3
    if bolli:
        q = 25 * mm / 2
        u, v = (xx % p) % q - q / 2, (yy % p) % q - q / 2
        alt_ = ((xx % p) // q + (yy % p) // q) % 2 == 0
        a, b = np.where(alt_, u, v), np.where(alt_, v, u)
        h += faccia * .45e-3 * (1 - ls(.7, 1.15, np.hypot(a / (4.4 * mm), b / (1.5 * mm)))) * ls(3 * mm, 5 * mm, d)
    fine = rum(seme + 4, 150, 480, .3)
    h += (1 - faccia) * (rum(seme + 5, 60, 400, .6) * 9e-5) + faccia * fine * grana * 1e-5
    tono = np.clip(r.normal(0, .015, lati * lati), -.024, .024)[ci]
    cavillo = np.zeros((N, N))
    if not bolli:                                       # il cavillo dello smalto, su una mattonella su quattro
        z = np.abs(rum(seme + 6, lati * 2, lati * 11, .9))
        cavillo = np.exp(-(z / .022) ** 2) * (r.random(lati * lati)[ci] < .25) * faccia
    c = 1 + tono + .012 * onda + .010 * fine - .10 * cavillo
    c = c * faccia + (1 - faccia) * (.80 + .05 * rum(seme + 7, 20, 200, .6)) - .16 * sbe * (1 - faccia)
    # la polvere si ferma lungo il bordo, poca
    c *= 1 - .05 * faccia * (1 - ls(0, 5 * mm, d))
    ru = faccia * (ruv + .035 * rum(seme + 8, lati, lati * 12) + .10 * cavillo) + (1 - faccia) * .88
    alt = .18 * (1 - faccia) * (1 + .3 * fine) + faccia * (.62 + .22 * dentro + .05 * onda)
    salva(i, n, c, h, lato, ru, None, cav=.55 + .45 * ls(-1.5, 3.0, d), alt=alt)


STRATI = [
    ('vernice', vernice), ('ruggine', ruggine), ('antiruggine', antiruggine), ('cemento', cemento), ('intonaco', intonaco),
    ('malta', malta), ('zinco', zinco), ('ottone', ottone), ('vetroresina', vetroresina), ('plastica', plastica),
    ('gomma', gomma), ('moquette', moquette), ('legno', legno), ('roccia', roccia), ('carta', carta), ('cartone', cartone),
    ('tela', tela),
    ('mattonelle_12', lambda i, n: mazzo(i, n, 8, 12.5, 3.0, 300, .35, .035, ruv=.15)),
    ('mattonelle_25', lambda i, n: mazzo(i, n, 4, 25.0, 4.0, 320, .20, .03, bolli=True, grana=2.0, ruv=.46)),
    ('mosaico', lambda i, n: mazzo(i, n, 16, 2.5, 1.6, 340, .25, .02, ruv=.20)),
]

def uno(i):
    MISURE.clear()
    STRATI[i][1](i, STRATI[i][0])
    return dict(MISURE)


if __name__ == '__main__':
    from multiprocessing import Pool
    with Pool(4) as p:
        for m in p.imap(uno, [i for i, (nome, _) in enumerate(STRATI) if not SOLO or nome in SOLO]):
            MISURE.update(m)
    f = f'{QUI}/misure.json'
    M = json.load(open(f)) if os.path.exists(f) else {}
    M.update(MISURE)
    json.dump(M, open(f, 'w'), indent=1, ensure_ascii=False)
    # maschere (R8): 0 colature, 1 rumore largo
    if not SOLO or 'maschere' in SOLO:
        m = [0.5 + .20 * rum(41, 10, 240, .75, 1, 38) + .12 * rum(42, 3, 40, 1, 1, 18), n01(rum(43, 1, 200, 1.25))]
        for nome, x in zip(('colature', 'rumore'), m):
            Image.fromarray((np.clip(x, 0, 1) * 255 + .5).astype('uint8'), 'L').save(f'{U}/M_{nome}.png')
