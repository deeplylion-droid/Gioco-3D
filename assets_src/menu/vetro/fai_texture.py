# Texture di prova del vetro del menu: tutte procedurali (numpy + PIL), nessuna immagine generata.
import math, random, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
OUT = sys.argv[1]
FONT = sys.argv[2]
LOGO = sys.argv[3]
rng = np.random.default_rng(7)
random.seed(7)

def rumore(w, h, passo, seme=0):
    r = np.random.default_rng(seme)
    g = r.random((h // passo + 3, w // passo + 3)).astype(np.float32)
    im = Image.fromarray((g * 255).astype(np.uint8)).resize(((w // passo + 3) * passo, (h // passo + 3) * passo), Image.BICUBIC)
    return np.asarray(im).astype(np.float32)[:h, :w] / 255.0

# --- 1. il sorriso fatto col dito: R = tratto, G = quando compare (0..1)
def sorriso(n=768):
    S = 2
    w = n * S
    tempo = np.zeros((w, w), np.float32)
    tratto = np.zeros((w, w), np.float32)
    def pennella(punti, t0, t1, largo):
        nonlocal tempo, tratto
        N = len(punti)
        yy, xx = np.mgrid[0:w, 0:w]
        for i, (x, y) in enumerate(punti):
            t = t0 + (t1 - t0) * i / max(N - 1, 1)
            r = largo * (0.82 + 0.18 * math.sin(i * 0.21) + 0.10 * random.random())
            x0, x1 = int(max(x - r - 2, 0)), int(min(x + r + 2, w))
            y0, y1 = int(max(y - r - 2, 0)), int(min(y + r + 2, w))
            sub = np.hypot(xx[y0:y1, x0:x1] - x, yy[y0:y1, x0:x1] - y)
            m = np.clip((r - sub) / (r * 0.35), 0, 1)
            z = tratto[y0:y1, x0:x1]
            nuovo = (m > 0.02) & (z <= 0.02)
            tz = tempo[y0:y1, x0:x1]
            tz[nuovo] = t
            tratto[y0:y1, x0:x1] = np.maximum(z, m)
    c = w * 0.5
    R = w * 0.36
    # il cerchio della faccia, tremolante, che non si chiude bene
    p = []
    for k in range(420):
        a = -math.pi * 0.55 + k / 419 * math.tau * 1.03
        r = R * (1.0 + 0.030 * math.sin(a * 3 + 0.7) + 0.018 * math.sin(a * 7))
        p.append((c + math.cos(a) * r * 0.98, c + math.sin(a) * r))
    pennella(p, 0.0, 0.52, w * 0.026)
    # un occhio solo, grande, in mezzo
    p = [(c + math.cos(k / 60 * math.tau) * w * 0.045, c - w * 0.085 + math.sin(k / 60 * math.tau) * w * 0.05) for k in range(70)]
    pennella(p, 0.58, 0.72, w * 0.030)
    # il sorriso
    p = []
    for k in range(200):
        u = k / 199
        a = math.pi * (0.90 - 0.80 * u)
        p.append((c + math.cos(a) * R * 0.60, c + w * 0.045 + math.sin(a) * R * 0.52))
    pennella(p, 0.78, 1.0, w * 0.027)
    # le colature: dal fondo dei tratti scende l'acqua
    for (x, y, l, t) in [(c - R * 0.52, c + w * 0.18, 0.10, 0.99), (c + R * 0.12, c + R * 1.0, 0.13, 0.6), (c - R * 0.30, c + R * 0.95, 0.08, 0.62), (c + R * 0.50, c + w * 0.17, 0.15, 1.0)]:
        p = [(x + math.sin(k * 0.15) * 3, y + k / 59 * l * w) for k in range(60)]
        pennella(p, t, min(t + 0.02, 1.0), w * 0.006)
    im = np.dstack([tratto, tempo, tratto * 0]).clip(0, 1)
    im = Image.fromarray((im * 255).astype(np.uint8)).resize((n, n), Image.LANCZOS)
    im.save(OUT + '/sorriso.png')

# --- 2. la crepa: R = linea, G = distanza dall'impatto (0..1), B,A = spostamento della scheggia
def crepa(w=1280, h=720, ix=0.665, iy=0.47):
    cx, cy = ix * w, iy * h
    im = Image.new('L', (w * 2, h * 2), 0)
    d = ImageDraw.Draw(im)
    def ramo(x, y, a, l, largo, liv):
        passi = int(l / 26)
        for i in range(passi):
            a += random.gauss(0, 0.16)
            nx, ny = x + math.cos(a) * 26, y + math.sin(a) * 26
            lw = max(1, int(largo * (1 - i / max(passi, 1)) + 1))
            d.line([(x, y), (nx, ny)], fill=int(140 + 115 * random.random()), width=lw)
            x, y = nx, ny
            if liv < 3 and random.random() < 0.13:
                ramo(x, y, a + random.choice([-1, 1]) * random.uniform(0.45, 1.0), l * random.uniform(0.25, 0.5), max(largo * 0.6, 1), liv + 1)
    N = 15
    for k in range(N):
        a = k / N * math.tau + random.uniform(-0.15, 0.15)
        ramo(cx * 2, cy * 2, a, random.uniform(420, 1500), 4.5, 0)
    # gli anelli spezzati attorno all'impatto
    for r in (46, 92, 170, 300):
        n = int(10 + r / 14)
        pts = []
        for k in range(n + 1):
            a = k / n * math.tau
            rr = r * 2 * random.uniform(0.86, 1.14)
            pts.append((cx * 2 + math.cos(a) * rr, cy * 2 + math.sin(a) * rr * 0.95))
        for k in range(n):
            if random.random() < (0.92 if r < 100 else 0.55):
                d.line([pts[k], pts[k + 1]], fill=int(120 + 110 * random.random()), width=2)
    linea = np.asarray(im.resize((w, h), Image.LANCZOS)).astype(np.float32) / 255
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    dist = np.hypot(xx - cx, yy - cy) / math.hypot(w * 0.7, h * 0.7)
    # le schegge: voronoi in coordinate polari, ognuna spinge l'immagine un po' da una parte
    ns = 90
    ang = np.random.default_rng(3).uniform(0, math.tau, ns)
    rad = np.random.default_rng(4).uniform(0, 1, ns) ** 0.7 * w * 0.8
    sx, sy = cx + np.cos(ang) * rad, cy + np.sin(ang) * rad
    best = np.full((h, w), 1e9, np.float32)
    idx = np.zeros((h, w), np.int32)
    for i in range(ns):
        dd = (xx - sx[i]) ** 2 + (yy - sy[i]) ** 2
        m = dd < best
        best[m] = dd[m]
        idx[m] = i
    ox = np.random.default_rng(5).uniform(0, 1, ns)[idx]
    oy = np.random.default_rng(6).uniform(0, 1, ns)[idx]
    out = np.dstack([linea, dist.clip(0, 1), ox, oy])
    Image.fromarray((out * 255).astype(np.uint8), 'RGBA').save(OUT + '/crepa.png')

# --- 3. gli omini arancioni a pastello, per mano: 12 in fila (alfa = cera sul vetro)
def omini(n=12, u=128):
    S = 3
    im = Image.new('L', (n * u * S, 2 * u * S), 0)
    d = ImageDraw.Draw(im)
    def linea(pts, l):
        for giro in range(3):
            q = [(x + random.gauss(0, 1.6 * S), y + random.gauss(0, 1.6 * S)) for x, y in pts]
            d.line(q, fill=int(150 + 90 * random.random()), width=int(l * S * random.uniform(0.6, 1.0)), joint='curve')
    mani = []
    for k in range(n):
        cx = (k + 0.5) * u * S + random.gauss(0, 3 * S)
        base = 2 * u * S - 14 * S + random.gauss(0, 3 * S)
        alto = random.uniform(0.86, 1.08)
        testa = base - 176 * S * alto
        r = 23 * S * random.uniform(0.9, 1.1)
        linea([(cx + math.cos(a / 14 * math.tau) * r, testa + math.sin(a / 14 * math.tau) * r) for a in range(16)], 7)
        collo = testa + r
        anca = base - 62 * S * alto
        linea([(cx, collo), (cx + random.gauss(0, 3 * S), anca)], 8)
        linea([(cx, anca), (cx - 21 * S, base)], 8)
        linea([(cx, anca), (cx + 21 * S, base)], 8)
        spalla = collo + 20 * S
        mani.append((cx, spalla))
        if k > 0:
            px, ps = mani[k - 1]
            mx, my = (px + cx) / 2, max(ps, spalla) + 34 * S + random.gauss(0, 3 * S)
            linea([(px, ps), (mx, my)], 7)
            linea([(cx, spalla), (mx, my)], 7)
    linea([(mani[0][0], mani[0][1]), (mani[0][0] - 44 * S, mani[0][1] + 36 * S)], 7)
    linea([(mani[-1][0], mani[-1][1]), (mani[-1][0] + 44 * S, mani[-1][1] + 36 * S)], 7)
    a = np.asarray(im.resize((n * u, 2 * u), Image.LANCZOS)).astype(np.float32) / 255
    g = rumore(n * u, 2 * u, 3, 21) * 0.55 + rumore(n * u, 2 * u, 7, 22) * 0.45
    a = a * np.clip((g - 0.28) * 3.4, 0.12, 1.0)
    col = np.zeros((2 * u, n * u, 4), np.float32)
    col[..., 0], col[..., 1], col[..., 2] = 1.0, 0.50, 0.12
    col[..., 3] = a
    Image.fromarray((col * 255).astype(np.uint8), 'RGBA').save(OUT + '/omini.png')

# --- 4. quello che si riflette nell'occhio
def riflesso_ui(w=1024, h=576):
    im = Image.new('RGB', (w, h), (0, 0, 0))
    d = ImageDraw.Draw(im)
    k = w / 1280
    lg = Image.open(LOGO).convert('RGBA').resize((int(431 * k), int(225 * k)), Image.LANCZOS)
    im.paste(lg, (int(91 * k), int(30 * k)), lg)
    f = ImageFont.truetype(FONT, int(30 * k))
    for i, t in enumerate(['CONTINUA', 'NUOVA PARTITA', 'POLAROID', 'OPZIONI', 'COMANDI', 'ESCI']):
        d.text((int(86 * k), int((322 + 52 * i) * k)), t, font=f, fill=(255, 255, 255))
    im.save(OUT + '/riflesso_ui.png')

def riflesso_stanza(w=1024, h=576):
    # R = tu (testa e spalle), G = la porta socchiusa col corridoio acceso, B = il bambino col cubo nella porta, A = filo di luce
    S = 2
    tu = Image.new('L', (w * S, h * S), 0)
    d = ImageDraw.Draw(tu)
    cx = w * S * 0.5
    d.ellipse([cx - 92 * S, 118 * S, cx + 92 * S, 352 * S], fill=255)
    d.rounded_rectangle([cx - 44 * S, 310 * S, cx + 44 * S, 440 * S], 30 * S, fill=255)
    d.pieslice([cx - 300 * S, 385 * S, cx + 300 * S, 900 * S], 180, 360, fill=255)
    tu = tu.filter(ImageFilter.GaussianBlur(3 * S)).resize((w, h), Image.LANCZOS)
    porta = Image.new('L', (w * S, h * S), 0)
    d = ImageDraw.Draw(porta)
    d.rectangle([700 * S, 70 * S, 826 * S, 560 * S], fill=255)
    porta = porta.filter(ImageFilter.GaussianBlur(4 * S)).resize((w, h), Image.LANCZOS)
    b = Image.new('L', (w * S, h * S), 0)
    d = ImageDraw.Draw(b)
    bx = 764 * S
    d.polygon([(bx - 40 * S, 250 * S), (bx + 34 * S, 240 * S), (bx + 42 * S, 312 * S), (bx - 34 * S, 322 * S)], fill=255)      # il cubo, un po' storto
    d.rounded_rectangle([bx - 27 * S, 322 * S, bx + 27 * S, 440 * S], 12 * S, fill=255)
    d.line([(bx - 24 * S, 335 * S), (bx - 36 * S, 428 * S)], fill=255, width=14 * S)
    d.line([(bx + 24 * S, 335 * S), (bx + 36 * S, 428 * S)], fill=255, width=14 * S)
    d.line([(bx - 13 * S, 430 * S), (bx - 15 * S, 560 * S)], fill=255, width=19 * S)
    d.line([(bx + 13 * S, 430 * S), (bx + 15 * S, 560 * S)], fill=255, width=19 * S)
    b = b.filter(ImageFilter.GaussianBlur(1.6 * S)).resize((w, h), Image.LANCZOS)
    t = np.asarray(tu).astype(np.float32) / 255
    largo = np.asarray(Image.fromarray((t * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(9))).astype(np.float32) / 255
    filo = np.clip(t - largo, 0, 1) * 2.0
    out = np.dstack([t, np.asarray(porta) / 255.0, np.asarray(b) / 255.0, filo.clip(0, 1)])
    Image.fromarray((out * 255).astype(np.uint8), 'RGBA').save(OUT + '/riflesso_stanza.png')

sorriso(); print('sorriso')
crepa(); print('crepa')
omini(); print('omini')
riflesso_ui(); riflesso_stanza(); print('riflessi')
