"""Le lastre dell'infermeria («Le lastre che non dovrebbero esistere», squadra infermeria). Niente immagini generate: la
sagoma dell'orsetto è lo spessore attraversato dai raggi nel modello vero del gioco (proiezione ortografica), le ossa sono
disegnate a formule (capsule con l'osso compatto sul bordo). Grigi: 1 = la luce passa poco (osso, metallo: chiaro).
Uso: blender-venv/bin/python tools/blender/radiografie.py  ->  godot/assets/infermeria/lastre/*.png"""
import os, sys
import numpy as np
from scipy.ndimage import gaussian_filter, map_coordinates
from PIL import Image

RAD = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..')
OUT = os.path.join(RAD, 'godot', 'assets', 'infermeria', 'lastre')
W, H = 512, 672          # 0,32 x 0,42 m
rng = np.random.default_rng(417)
Y, X = np.mgrid[0:H, 0:W].astype(np.float32)
X = (X + .5) / W * 0.32 - 0.16      # metri, x a destra
Y = 0.21 - (Y + .5) / H * 0.42      # y in alto


def rumore(s, seme=0, f=(H, W)):
    r = np.random.default_rng(seme).standard_normal(f)
    g = gaussian_filter(r, s)
    return (g / (g.std() + 1e-9)).astype(np.float32)


def liscio(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def osso(p, q, r, testa=1.35, x=None, y=None, cavo=0.62, storto=0.0):
    """Un osso lungo da p a q, raggio r a metà e r*testa alle teste: spessore di un tubo cavo (bordo chiaro)."""
    x = X if x is None else x
    y = Y if y is None else y
    p, q = np.array(p, float), np.array(q, float)
    d = q - p
    L = np.hypot(*d)
    u = d / L
    t = ((x - p[0]) * u[0] + (y - p[1]) * u[1]) / L
    n = (x - p[0]) * -u[1] + (y - p[1]) * u[0]
    n = n - storto * np.sin(np.pi * np.clip(t, 0, 1))
    tc = np.clip(t, 0, 1)
    rr = r * (1 + (testa - 1) * (np.abs(tc * 2 - 1) ** 5))
    fuori = np.maximum(np.abs(t - 0.5) - 0.5, 0) * L
    dist = np.sqrt(n ** 2 + fuori ** 2)
    pieno = np.sqrt(np.clip(rr ** 2 - dist ** 2, 0, None)) / r
    ri = rr * cavo * (1 - 0.75 * np.abs(tc * 2 - 1) ** 4)
    vuoto = np.sqrt(np.clip(ri ** 2 - dist ** 2, 0, None)) / r
    return pieno - 0.72 * vuoto


def pellicola(d, seme, espo=1.0):
    """Lo spessore d diventa la lastra: esposizione, grana, bordo della pellicola, angoli tondi, graffi leggeri."""
    a = 1 - np.exp(-np.clip(d, 0, None) * espo)
    a = gaussian_filter(a, 0.7)
    a = a * 0.93 + 0.035
    a += rumore(0.7, seme) * 0.012 + rumore(26, seme + 1) * 0.012
    bx = np.minimum(X + 0.16, 0.16 - X)
    by = np.minimum(Y + 0.21, 0.21 - Y)
    a *= 0.35 + 0.65 * liscio(0.001, 0.010, np.minimum(bx, by))
    # le ditate e i graffi
    for k in range(5):
        x0, y0, an = rng.uniform(-.14, .14), rng.uniform(-.19, .19), rng.uniform(0, 3.14)
        l = np.abs((X - x0) * np.sin(an) - (Y - y0) * np.cos(an))
        al = np.abs((X - x0) * np.cos(an) + (Y - y0) * np.sin(an))
        a += 0.05 * np.exp(-(l / 0.00035) ** 2) * (al < rng.uniform(.01, .04))
    return np.clip(a, 0, 1)


def salva(a, nome):
    Image.fromarray((np.clip(a, 0, 1) ** (1 / 1.0) * 255).astype(np.uint8)).save(os.path.join(OUT, nome + '.png'), optimize=True)
    print(nome, a.shape)


def spessore(glb, alt, su=0.0):
    """Lo spessore del modello lungo i raggi (m), da davanti, alto alt m e centrato."""
    import bpy
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=glb)
    v, f = [], []
    for o in [o for o in bpy.data.objects if o.type == 'MESH']:
        o.data.calc_loop_triangles()
        n0 = len(v)
        v += [tuple(o.matrix_world @ w.co) for w in o.data.vertices]
        f += [[n0 + i for i in t.vertices] for t in o.data.loop_triangles]
    v = np.array(v)
    mn, mx = v.min(0), v.max(0)
    s = alt / (mx[2] - mn[2])
    v = (v - (mn + mx) / 2) * s
    v[:, 2] += su
    px = np.stack([(v[:, 0] + 0.16) / 0.32 * W - .5, (0.21 - v[:, 2]) / 0.42 * H - .5], 1)
    d = np.zeros((H, W), np.float64)
    for t in f:
        a, b, c = px[t]
        z = v[t, 1]
        x0, y0 = np.floor(np.minimum(np.minimum(a, b), c)).astype(int)
        x1, y1 = np.ceil(np.maximum(np.maximum(a, b), c)).astype(int)
        x0, y0, x1, y1 = max(x0, 0), max(y0, 0), min(x1, W - 1), min(y1, H - 1)
        det = (b[0] - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (b[1] - a[1])
        if x1 < x0 or y1 < y0 or abs(det) < 1e-9:
            continue
        yy, xx = np.mgrid[y0:y1 + 1, x0:x1 + 1]
        w1 = ((xx - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (yy - a[1])) / det
        w2 = ((b[0] - a[0]) * (yy - a[1]) - (xx - a[0]) * (b[1] - a[1])) / det
        dentro = (w1 >= 0) & (w2 >= 0) & (w1 + w2 <= 1)
        d[y0:y1 + 1, x0:x1 + 1] += np.where(dentro, (z[0] + w1 * (z[1] - z[0]) + w2 * (z[2] - z[0])) * np.sign(det), 0)
    if d.sum() < 0:
        d = -d
    from scipy.ndimage import median_filter
    return np.clip(median_filter(d, 5), 0, 0.4).astype(np.float32)


def orsetti():
    sp = spessore(os.path.join(RAD, 'assets_src', 'infermeria', 'meshy', 'orsetto_N.glb'), 0.36)
    pieno = sp > 0.002
    bordo = np.clip(gaussian_filter(pieno.astype(np.float32), 1.2) * (1 - gaussian_filter(pieno.astype(np.float32), 3.0)) * 4, 0, 1)
    ovatta = 1 + 0.16 * rumore(7, 3) + 0.10 * rumore(2.5, 4)
    base = sp / 0.16 * 0.42 * ovatta + bordo * 0.16
    base += (sp > 0.01) * 0.02 * np.abs(rumore(1.2, 9))
    # il fischietto nella pancia: metallo
    def fisch(cx, cy, k):
        c, s = np.cos(.5), np.sin(.5)
        x = (X - cx) * c + (Y - cy) * s
        y = -(X - cx) * s + (Y - cy) * c
        disco = np.sqrt(np.clip(0.017 ** 2 - x ** 2 - y ** 2, 0, None)) / 0.017
        cavo = np.sqrt(np.clip(0.013 ** 2 - x ** 2 - y ** 2, 0, None)) / 0.017
        becco = ((np.abs(x - 0.022) < 0.018) & (np.abs(y - 0.009) < 0.0062)).astype(np.float32)
        palla = np.sqrt(np.clip(0.005 ** 2 - (x + .003) ** 2 - (y + .004) ** 2, 0, None)) / 0.005
        return gaussian_filter((disco * 1.6 - cavo * 0.9 + becco * 1.1 + palla * 0.8), 0.8) * k
    a = base + fisch(0.004, -0.075, 1.6)
    salva(pellicola(a, 11), 'orsetto')
    # lo stesso orsetto, stessa posa: nell'ovatta è cresciuta una spina dorsale, nel cranio un buco solo
    b = base.copy() * 0.92
    n = 19
    for i in range(n):
        t = i / (n - 1)
        y = -0.140 + t * 0.200
        cx = 0.0045 * np.sin(t * 5.2) + 0.001
        r = 0.0088 - 0.0035 * t
        corpo = np.exp(-(((X - cx) / r) ** 4 + ((Y - y) / 0.0036) ** 4)) * 0.85
        ali = np.exp(-((np.abs(X - cx) - r * 1.55) / (r * 0.6)) ** 2 - ((Y - y - 0.0012 * np.sign(1)) / 0.0017) ** 2) * 0.55
        spina = np.exp(-((X - cx) / 0.0016) ** 2 - ((Y - y + 0.001) / 0.0032) ** 2) * 0.5
        b += corpo + ali + spina
        if 8 <= i <= 14:
            # le costole, sottili, appena accennate
            for lato in (-1, 1):
                k = (i - 8) / 6
                xx = (X - cx) * lato
                giu = y - 0.010 * np.sin(np.clip(xx / 0.05, 0, 1) * 1.9) - xx * 0.10
                b += np.exp(-((Y - giu) / 0.0013) ** 2) * liscio(0.006, 0.012, xx) * (1 - liscio(0.034 + 0.012 * np.sin(k * 3.1), 0.040 + 0.012 * np.sin(k * 3.1), xx)) * 0.42
    cy, rx, ry = 0.112, 0.043, 0.040
    e = np.sqrt((X / rx) ** 2 + ((Y - cy) / ry) ** 2)
    b += np.exp(-((e - 1) / 0.055) ** 2) * 0.75 + (e < 1) * 0.26
    foro = np.hypot(X, (Y - cy + 0.002) * 1.05) / 0.0165
    b *= 1 - 0.80 * (1 - liscio(0.86, 1.04, foro))
    b += np.exp(-((foro - 1.06) / 0.10) ** 2) * 0.75
    for k in range(-3, 4):     # i dentini
        b += np.exp(-((X - k * 0.0052) / 0.0017) ** 4 - ((Y - (cy - 0.034 + 0.0004 * k * k)) / 0.0036) ** 4) * 0.7
    salva(pellicola(b, 12), 'orsetto_spina')


def dita(base, punte, lung, r, curva=0.0):
    """Le falangi (e il metacarpo) di un dito lungo la linea base->punta."""
    a = np.zeros_like(X)
    p, q = np.array(base, float), np.array(punte, float)
    tot = sum(lung)
    s = 0.0
    k = 0
    for l in lung:
        p0 = p + (q - p) * (s + 0.012 * (k > 0)) / tot
        p1 = p + (q - p) * (s + l - 0.012 * tot / tot) / tot
        a += osso(p0, p1, r * (1 - 0.13 * k), storto=curva * r)
        s += l
        k += 1
    return a


def capsula(p, q, r):
    p, q = np.array(p, float), np.array(q, float)
    d = q - p; L = np.hypot(*d); u = d / L
    t = np.clip((X - p[0]) * u[0] + (Y - p[1]) * u[1], 0, L)
    return np.hypot(X - p[0] - u[0] * t, Y - p[1] - u[1] * t) / r


def mano():
    """Una mano piccola, da bambino, dentro un guanto da grande: le ossa arrivano a metà delle dita (racconto.md, 10)."""
    a = np.zeros_like(X)
    s = 0.62
    teste = [(-0.052, 0.128), (-0.018, 0.158), (0.020, 0.150), (0.055, 0.112)]
    radici = [(-0.020, -0.050), (-0.007, -0.047), (0.007, -0.048), (0.019, -0.053)]
    T = lambda p: np.array(p) * s + (0, -0.030)
    pelle = np.full_like(X, 9.0)
    for (t, b) in zip(teste, radici):
        a += dita(T(b), T(t), [0.36, 0.28, 0.20, 0.15], 0.0034) * 0.66
        pelle = np.minimum(pelle, capsula(T(b), T(t), 0.0072))
    a += dita(T((0.026, -0.062)), T((0.094, 0.030)), [0.42, 0.33, 0.25], 0.0037) * 0.66
    pelle = np.minimum(pelle, capsula(T((0.026, -0.062)), T((0.094, 0.030)), 0.0082))
    pelle = np.minimum(pelle, np.sqrt((X / 0.027) ** 2 + ((Y + 0.060) / 0.034) ** 2))
    pelle = np.minimum(pelle, np.where(Y < -0.07, np.abs(X) / (0.0165 + 0.001 * np.sin(Y * 50)), 9))
    a += np.sqrt(np.clip(1 - pelle ** 2, 0, None)) * 0.34
    for (cx, cy, r) in [(-.012, -.054, .0052), (-.002, -.052, .0058), (.009, -.055, .0050), (-.010, -.065, .0050), (.001, -.064, .0056), (.011, -.066, .0048), (.018, -.059, .0040)]:
        c = T((cx, cy)); e = np.hypot(X - c[0], Y - c[1]) / (r * s * 1.1)
        a += np.sqrt(np.clip(1 - e ** 2, 0, None)) * 0.42 + np.exp(-((e - .92) / .16) ** 2) * 0.22
    a += osso((-0.0072, -0.082), (-0.009, -0.24), 0.0042) * 0.64 + osso((0.0072, -0.081), (0.009, -0.24), 0.0048) * 0.64
    # il guanto: vuoto in punta, la stoffa si vede solo dove è di taglio (l'orlo della sagoma)
    G = [((-0.030, -0.030), (-0.066, 0.110)), ((-0.010, -0.026), (-0.022, 0.150)), ((0.012, -0.028), (0.026, 0.142)),
         ((0.032, -0.036), (0.070, 0.098)), ((0.034, -0.068), (0.118, 0.018))]
    g = np.full_like(X, 9.0)
    for k, (p, q) in enumerate(G):
        g = np.minimum(g, capsula(p, q, [0.0150, 0.0160, 0.0155, 0.0140, 0.0165][k]) )
    palmo = np.maximum(np.abs(X - 0.002) / 0.054, np.abs(Y + 0.062) / 0.062)
    palmo = np.sqrt(((X - 0.002) / 0.056) ** 4 + ((Y + 0.060) / 0.066) ** 4) ** 0.5
    g = np.minimum(g, palmo)
    polsino = np.where((Y < -0.10) & (Y > -0.168), np.abs(X - 0.002) / (0.040 + (-0.10 - Y) * 0.16), 9)
    g = np.minimum(g, polsino)
    dentro = (g < 1).astype(np.float32)
    morb = gaussian_filter(dentro, 1.0)
    orlo = np.clip(morb * (1 - gaussian_filter(dentro, 3.2)) * 3.2, 0, 1)
    a += morb * (0.10 + 0.012 * rumore(3, 31)) + orlo * 0.26
    a += cuciture((0.0, -0.050), (0, 1), 0.016, 0.052)
    a += dentro * (np.exp(-((Y + 0.158) / 0.0018) ** 2) * 0.34 + np.exp(-((Y + 0.150) / 0.0011) ** 2) * 0.20)
    e = np.hypot(X - 0.002, Y + 0.135) / 0.0055
    a += (e < 1) * 0.9 - np.exp(-(e / 0.3) ** 2) * 0.4
    salva(pellicola(a, 14, 1.12), 'mano')


def cuciture(centro, dir_, passo, lungo):
    """Le tre cuciture sul dorso del guanto: trattini di filo."""
    c, d = np.array(centro, float), np.array(dir_, float)
    d = d / np.hypot(*d)
    t = (X - c[0]) * d[0] + (Y - c[1]) * d[1]
    n = -(X - c[0]) * d[1] + (Y - c[1]) * d[0]
    a = np.zeros_like(X)
    for k in (-1, 0, 1):
        nn = n - k * passo * (1 + t * 3.0)
        a += np.exp(-(nn / 0.0011) ** 2) * (np.abs(t) < lungo / 2) * (0.35 + 0.65 * (np.sin(t * 2200) > -0.3)) * 0.42
    return a


def torace():
    """Sedici fotogrammi: un torace, e al posto del cuore una medusa che pulsa."""
    w, h = 256, 336
    y, x = np.mgrid[0:h, 0:w].astype(np.float32)
    x = (x + .5) / w * 2 - 1
    y = 1 - (y + .5) / h * 2
    y = y * h / w
    base = np.zeros_like(x)
    corpo = 1 - liscio(0.80, 0.93, np.abs(x) / (0.93 + 0.05 * np.cos(y * 2)))
    base += corpo * 0.62
    for s in (-1, 1):       # i polmoni: neri
        e = np.sqrt(((x * s - 0.42) / (0.33 + 0.05 * (0.4 - y))) ** 2 + ((y - 0.10) / 0.86) ** 2)
        base -= 0.42 * (1 - liscio(0.82, 1.03, e))
    base += np.exp(-(x / 0.115) ** 4) * 0.55                 # la colonna
    for i in range(15):
        yy = 1.2 - i * 0.175
        base += np.exp(-(x / 0.10) ** 4 - ((y - yy) / 0.055) ** 4) * 0.22
    for i in range(10):     # le costole
        yy = 0.98 - i * 0.205
        for s in (-1, 1):
            xs = x * s
            larg = 0.78 - 0.02 * abs(i - 5)
            t = np.clip((xs - 0.10) / larg, 0, 1)
            dietro = yy + 0.10 * np.sin(t * 1.7) - 0.42 * t ** 2.3
            davanti = yy - 0.40 - 0.30 * (1 - t) + 0.05
            m = (xs > 0.08) & (xs < 0.10 + larg)
            for c, k, la in ((dietro, 0.30, 0.034), (davanti, 0.13, 0.036)):
                e = (y - c) / la
                base += m * (np.exp(-e ** 4) * k * 0.6 + (np.exp(-((np.abs(e) - 1) / 0.35) ** 2)) * k * 0.55)
    for s in (-1, 1):       # le clavicole
        c = 1.07 + 0.10 * np.sin(x * s * 3.0 - 0.6)
        base += np.exp(-((y - c) / 0.035) ** 4) * ((x * s > 0.10) & (x * s < 0.84)) * 0.34
    tav = np.zeros((h * 4, w * 4), np.float32)
    for k in range(16):
        f = k / 16
        # la pulsazione: si stringe in fretta, si riapre piano
        c = (0.5 - 0.5 * np.cos(2 * np.pi * min(f / 0.35, 1.0))) if f < 0.175 else 0.0
        c = np.exp(-((f - 0.22) / 0.13) ** 2) + np.exp(-((f - 1.22) / 0.13) ** 2)
        a = base.copy()
        inc = 0.28
        xr = (x - 0.10) * np.cos(inc) - (y + 0.02 - 0.05 * c) * np.sin(inc)
        yr = (x - 0.10) * np.sin(inc) + (y + 0.02 - 0.05 * c) * np.cos(inc)
        rx, ry = 0.300 * (1 - 0.20 * c), 0.235 * (1 + 0.18 * c)
        e = np.sqrt((xr / rx) ** 2 + (np.maximum(yr, 0) / ry) ** 2)
        su = (yr > -0.02).astype(np.float32)
        volta = np.sqrt(np.clip(1 - e ** 2, 0, None)) * su
        guscio = np.exp(-((e - 0.97) / 0.045) ** 2) * su
        fest = -0.02 - 0.030 * np.abs(np.sin(xr / rx * np.pi * 3.5))
        gonna = ((yr <= -0.02 + 0.001) & (yr > fest) & (np.abs(xr) < rx)).astype(np.float32)
        raggi = np.clip(np.cos(np.arctan2(xr, yr + 0.10) * 14) - 0.55, 0, 1) * volta
        a += volta * 0.55 + guscio * 0.75 + gonna * 0.65 + raggi * 0.55
        # le quattro lune dentro la campana
        for q in (-0.12, -0.04, 0.04, 0.12):
            z = np.hypot((xr - q * (1 - .2 * c)) / 0.034, (yr - 0.085) / 0.045)
            a += np.exp(-((z - 1) / 0.28) ** 2) * 0.35 * su
        for j in range(9):      # i tentacoli, che seguono in ritardo
            x0 = (j - 4) / 4.4 * rx
            s0 = np.clip((-0.03 - yr) / 0.62, 0, 1.2)
            on = 0.045 * np.sin(s0 * 7.5 - 2 * np.pi * f + j * 1.3) * s0 + (x0 * (0.25 - 0.5 * c)) * s0
            lun = 0.62 + 0.25 * np.sin(j * 2.2)
            a += np.exp(-((xr - x0 - on) / (0.013 - 0.006 * np.clip(s0, 0, 1))) ** 2) * (yr < -0.03) * (s0 < lun) * 0.50
        img = 1 - np.exp(-np.clip(a, 0, None) * 0.95)
        img = gaussian_filter(img, 0.6) * 0.93 + 0.03
        img += np.random.default_rng(50 + k).standard_normal(img.shape) * 0.008
        bx = np.minimum(np.minimum(np.arange(w), np.arange(w)[::-1])[None, :], np.minimum(np.arange(h), np.arange(h)[::-1])[:, None])
        img *= 0.35 + 0.65 * liscio(1, 8, bx.astype(np.float32))
        r, q = divmod(k, 4)
        tav[r * h:(r + 1) * h, q * w:(q + 1) * w] = img
    salva(tav, 'torace')


def pugno():
    """La tua mano: destra, col guanto, chiusa sulla lancia."""
    a = np.zeros_like(X)
    # la lancia: tubo di metallo, quasi bianco, con le ghiere
    inc = 0.20
    u = (X - 0.004) * np.cos(inc) + (Y - 0.02) * np.sin(inc)
    v = -(X - 0.004) * np.sin(inc) + (Y - 0.02) * np.cos(inc)
    tubo = lambda c, r, rr=0.0: np.sqrt(np.clip(r * r - (u - c) ** 2, 0, None)) / r - 0.55 * np.sqrt(np.clip((r * .72) ** 2 - (u - c) ** 2, 0, None)) / r
    a += tubo(0, 0.0165) * 1.25
    for q in (0.105, 0.118, -0.100, -0.150):
        a += (np.abs(v - q) < 0.0045) * np.sqrt(np.clip(0.021 ** 2 - u ** 2, 0, None)) / 0.021 * 1.2
    a += (np.abs(v + 0.125) < 0.018) * np.clip(np.cos(v * 1500 + u * 260), 0, 1) * (np.abs(u) < 0.0165) * 0.5     # la molla
    carne = np.zeros_like(X)
    # quattro dita girate intorno al tubo, viste di fronte: una fila di falangi per dito
    for i in range(4):
        vv = 0.055 - i * 0.0265
        l = [1.0, 1.08, 1.03, 0.86][i]
        P = lambda uu, w: (0.004 + uu * np.cos(inc) - w * np.sin(inc), 0.02 + uu * np.sin(inc) + w * np.cos(inc))
        pp = [P(0.060 * l, vv - 0.012), P(0.034 * l, vv + 0.004), P(-0.012, vv + 0.003), P(-0.036 * l, vv - 0.002), P(-0.022, vv - 0.008)]
        a += osso(P(0.082, vv * 0.62 - 0.040), pp[0], 0.0052) * 0.52
        a += osso(pp[0], pp[2], 0.0050) * 0.60 + osso(pp[2], pp[3], 0.0045) * 0.60 + osso(pp[3], pp[4], 0.0040) * 0.60
        q0, q1 = np.array(pp[0]), np.array(pp[3])
        d = q1 - q0; L = np.hypot(*d); k = d / L
        t = np.clip((X - q0[0]) * k[0] + (Y - q0[1]) * k[1], 0, L)
        carne = np.maximum(carne, np.sqrt(np.clip(1 - (np.hypot(X - q0[0] - k[0] * t, Y - q0[1] - k[1] * t) / 0.0142) ** 2, 0, None)))
    P = lambda uu, w: (0.004 + uu * np.cos(inc) - w * np.sin(inc), 0.02 + uu * np.sin(inc) + w * np.cos(inc))
    a += osso(P(0.078, -0.075), P(0.050, -0.022), 0.0060) * 0.6 + osso(P(0.050, -0.022), P(0.012, 0.020), 0.0056) * 0.6 + osso(P(0.012, 0.020), P(-0.012, 0.044), 0.0048) * 0.6
    pal = np.sqrt(np.clip(1 - ((u - 0.062) / 0.040) ** 2 - ((v + 0.018) / 0.074) ** 2, 0, None))
    braccio0, braccio1 = np.array(P(0.080, -0.085)), np.array((0.135, -0.25))
    d = braccio1 - braccio0; L = np.hypot(*d); k = d / L
    t = (X - braccio0[0]) * k[0] + (Y - braccio0[1]) * k[1]
    n = np.abs(-(X - braccio0[0]) * k[1] + (Y - braccio0[1]) * k[0])
    avam = np.sqrt(np.clip(1 - (n / 0.030) ** 2, 0, None)) * (t > -0.01)
    a += np.maximum(np.maximum(carne * 0.34, pal * 0.44), avam * 0.44)
    for lato in (-1, 1):
        nn = np.array((-k[1], k[0])) * lato * 0.0125
        a += osso(braccio0 + nn, braccio1 + nn * 1.15, 0.0064) * 0.58
    for (uu, w, r) in [(.070, -.062, .0062), (.082, -.058, .0064), (.093, -.064, .0056), (.074, -.075, .0060), (.087, -.074, .0062)]:
        c = P(uu, w); e = np.hypot(X - c[0], Y - c[1]) / r
        a += np.sqrt(np.clip(1 - e ** 2, 0, None)) * 0.40 + np.exp(-((e - .92) / .16) ** 2) * 0.22
    # il guanto: l'orlo doppio al polso, le tre cuciture sul dorso e il bottone di metallo
    a += np.exp(-((t - 0.040) / 0.0022) ** 2) * (n < 0.036) * 0.34 + np.exp(-((t - 0.048) / 0.0012) ** 2) * (n < 0.036) * 0.22
    a += ((n > 0.030) & (n < 0.0345) & (t > -0.01) & (t < 0.044)) * 0.20
    e = np.hypot(X - braccio0[0] - k[0] * 0.030, Y - braccio0[1] - k[1] * 0.030) / 0.0055
    a += (e < 1) * 0.9 - np.exp(-(e / 0.3) ** 2) * 0.4
    dd = np.array(P(0.084, 0.0)) - np.array(P(0.066, -0.055))
    a += cuciture(P(0.071, -0.024), dd, 0.0125, 0.052)
    salva(pellicola(a, 15, 1.0), 'pugno')


if __name__ == '__main__':
    os.makedirs(OUT, exist_ok=True)
    quali = sys.argv[1:] or ['orsetti', 'mano', 'torace', 'pugno']
    for q in quali:
        globals()[q]()
