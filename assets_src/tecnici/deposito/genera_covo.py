"""Il covo dell'agnellino (deposito dei premi, 10): le ventuno tessere con una faccia a pastello al posto della foto, e gli otto
fogli dove ha provato a disegnare te, sempre di spalle (giacca arancione, zaino). Niente lettere né numeri.
Esce in godot/assets/tecnici/deposito/: tessere_covo.png (7 x 3), prove_covo.png (4 x 2).
Uso: blender-venv/bin/python assets_src/tecnici/deposito/genera_covo.py"""
import math, os, random
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
Q = os.path.dirname(os.path.abspath(__file__)); G = os.path.join(Q, '..', '..', '..', 'godot', 'assets')
S = 4                                              # si disegna in grande e si riduce
rng = random.Random(21); nrg = np.random.default_rng(21)
grana = Image.fromarray((nrg.random((900, 900)) * 255).astype('uint8')).filter(ImageFilter.GaussianBlur(1.1))
G_ = np.asarray(grana, float); G_ = (G_ - G_.min()) / (G_.max() - G_.min())


def cera(im, linee, colore, largo, forza=.92):
    """Tratti di pastello: ogni linea ripassata tre volte tremando, mangiata dalla grana della carta."""
    m = Image.new('L', im.size, 0); d = ImageDraw.Draw(m)
    for l in linee:
        for k in range(3):
            o = [(x + rng.uniform(-1, 1) * largo * .28, y + rng.uniform(-1, 1) * largo * .28) for x, y in l]
            d.line(o, fill=255, width=max(2, int(largo * rng.uniform(.65, 1.0))), joint='curve')
    a = np.asarray(m.filter(ImageFilter.GaussianBlur(largo * .10)), float) / 255
    h, w = a.shape; ox, oy = rng.randrange(200), rng.randrange(200)
    g = np.tile(G_, (h // 700 + 2, w // 700 + 2))[oy:oy + h, ox:ox + w]
    a = np.clip(a * 1.5 - np.clip((g - .42) * 3.0, 0, 1) * .8, 0, 1) * forza
    b = np.asarray(im.convert('RGB'), float); c = np.array(colore, float)
    return Image.fromarray((b * (1 - a[..., None]) + c * a[..., None]).astype('uint8'))


def arco(cx, cy, rx, ry, a0=0, a1=360, n=28):
    return [(cx + rx * math.cos(math.radians(a0 + (a1 - a0) * i / n)), cy + ry * math.sin(math.radians(a0 + (a1 - a0) * i / n))) for i in range(n + 1)]


def zig(x0, y0, x1, y1, passi, dentro=lambda x, y: True):
    """Riempimento a scarabocchio, in diagonale."""
    out = []; riga = []
    for i in range(passi + 1):
        y = y0 + (y1 - y0) * i / passi
        xs = [x0 + (x1 - x0) * t / 24 for t in range(25)]; xs = [x for x in xs if dentro(x, y)]
        if len(xs) > 1:
            riga += [(xs[0], y), (xs[-1], y + (y1 - y0) / passi * .5)] if i % 2 == 0 else [(xs[-1], y), (xs[0], y + (y1 - y0) / passi * .5)]
    return [riga] if len(riga) > 1 else out


PELLE = [(226, 176, 138), (198, 142, 104), (236, 194, 160), (150, 100, 72)]
CAPELLI = [(88, 56, 34), (40, 34, 34), (196, 150, 60), (150, 74, 36), (150, 146, 142), (112, 80, 50)]
SCURO = (46, 40, 44)


def faccia(im, x0, y0, x1, y1, k):
    cx, cy = (x0 + x1) / 2, (y0 + y1) / 2 + (y1 - y0) * .04; rx, ry = (x1 - x0) * .30, (y1 - y0) * .34; L = (x1 - x0) * .045
    pelle = PELLE[k % 4]; cap = CAPELLI[(k * 5 + 1) % 6]; tipo = k % 7
    im = cera(im, zig(cx - rx, cy - ry, cx + rx, cy + ry, 11, lambda x, y: ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 < .92), pelle, L * 1.5, .8)
    im = cera(im, [arco(cx, cy, rx, ry)], SCURO, L)
    if tipo != 3:                                   # i capelli: a caschetto, a ciuffo, ricci, lunghi; uno è calvo
        if tipo in (0, 4): t = [arco(cx, cy - ry * .18, rx * 1.05, ry * .95, 185, 355), arco(cx, cy - ry * .30, rx * .9, ry * .82, 190, 350)]
        elif tipo in (1, 5): t = [[(cx + rx * (i / 4 - 1), cy - ry * .72), (cx + rx * (i / 4 - 1) + rng.uniform(-.1, .1) * rx, cy - ry * rng.uniform(1.15, 1.45))] for i in range(9)]
        elif tipo == 2: t = [arco(cx + rx * .95 * math.cos(math.radians(a)), cy + ry * math.sin(math.radians(a)), rx * .24, rx * .24, n=10) for a in range(185, 360, 25)]
        else: t = [[(cx + s * rx * (1.0 + .06 * j), cy - ry * .7), (cx + s * rx * (1.08 + .06 * j), cy + ry * .9)] for s in (-1, 1) for j in range(3)] + [arco(cx, cy - ry * .15, rx * 1.05, ry * .95, 190, 350)]
        im = cera(im, t, cap, L * 1.35)
    for s in (-1, 1): im = cera(im, [arco(cx + s * rx * .40, cy - ry * .10, L * .35, L * .5, n=8)], SCURO, L * .9)
    if k % 3 == 1:                                  # gli occhiali
        im = cera(im, [arco(cx + s * rx * .42, cy - ry * .10, rx * .30, ry * .22) for s in (-1, 1)] + [[(cx - rx * .12, cy - ry * .1), (cx + rx * .12, cy - ry * .1)]], (52, 74, 140), L * .8)
    if k % 4 == 2: im = cera(im, [[(cx - rx * .5, cy + ry * .34), (cx - rx * .1, cy + ry * .24), (cx, cy + ry * .32), (cx + rx * .1, cy + ry * .24), (cx + rx * .5, cy + ry * .34)]], cap, L * 1.5)      # i baffi
    if k % 5 == 3: im = cera(im, zig(cx - rx * .7, cy + ry * .55, cx + rx * .7, cy + ry * 1.12, 6), cap, L * 1.2)   # la barba
    bocca = arco(cx, cy + ry * .34, rx * .38, ry * .22, 20, 160) if k % 6 else [(cx - rx * .3, cy + ry * .52), (cx + rx * .3, cy + ry * .52)]
    return cera(im, [bocca], (170, 44, 40), L)


def tessere():
    base = Image.open(os.path.join(G, 'tessera/texture/tessera_1.png')).convert('RGB').resize((214 * S, 135 * S), Image.LANCZOS)
    out = Image.new('RGB', (7 * 256, 3 * 160))
    fw, fh = base.size; x0, y0, x1, y1 = [int(v) for v in (.045 * fw, .232 * fh, .312 * fw, .688 * fh)]
    for k in range(21):
        im = base.copy()
        # ognuna invecchiata per conto suo: le più vecchie quasi senza colore
        v = k / 20; a = np.asarray(im, float); gri = a.mean(2, keepdims=True)
        a = a * (1 - .55 * v) + (gri * .82 + np.array([34, 24, 6])) * .55 * v
        im = Image.fromarray(np.clip(a * (1 - .18 * v), 0, 255).astype('uint8'))
        d = ImageDraw.Draw(im); d.rectangle((x0, y0, x1, y1), fill=(222, 214, 196))
        im = faccia(im, x0, y0, x1, y1, k)
        out.paste(im.resize((256, 160), Image.LANCZOS), ((k % 7) * 256, (k // 7) * 160))
    return out


ARANCIO = (232, 108, 28)


def di_spalle(im, cx, cy, h, zaino=True):
    """Tu, da dietro: la testa tonda coi capelli, la giacca arancione, lo zaino, gli stivali."""
    L = h * .035
    im = cera(im, zig(cx - h * .10, cy - h * .50, cx + h * .10, cy - h * .28, 8, lambda x, y: ((x - cx) / (h * .10)) ** 2 + ((y - cy + h * .39) / (h * .11)) ** 2 < 1), (92, 60, 40), L * 1.5)
    im = cera(im, [arco(cx, cy - h * .39, h * .105, h * .115)], SCURO, L)
    im = cera(im, zig(cx - h * .16, cy - h * .26, cx + h * .16, cy + h * .14, 13), ARANCIO, L * 1.8)
    im = cera(im, [[(cx - h * .16, cy - h * .25), (cx - h * .27, cy + h * .08)], [(cx + h * .16, cy - h * .25), (cx + h * .27, cy + h * .08)]], ARANCIO, L * 2.6)
    if zaino:
        im = cera(im, zig(cx - h * .10, cy - h * .20, cx + h * .10, cy + h * .08, 9), (70, 120, 170), L * 1.6)
        im = cera(im, [[(cx - h * .105, cy - h * .21), (cx + h * .105, cy - h * .21), (cx + h * .105, cy + h * .09), (cx - h * .105, cy + h * .09), (cx - h * .105, cy - h * .21)]], SCURO, L)
    for s in (-1, 1):
        im = cera(im, [[(cx + s * h * .07, cy + h * .14), (cx + s * h * .08, cy + h * .44)]], (60, 74, 96), L * 2.4)
        im = cera(im, [[(cx + s * h * .08, cy + h * .46), (cx + s * h * .14, cy + h * .48)]], SCURO, L * 2.0)
    return im


def prove():
    W, H = 256 * S, 256 * S; out = Image.new('RGB', (4 * 256, 2 * 256)); T = (38, 150, 150); R = (236, 96, 150)
    def carta():
        a = np.full((H, W, 3), (216, 206, 182), float); n = np.tile(G_, (2, 2))[:H, :W]; return Image.fromarray((a - n[..., None] * 16).astype('uint8'))
    def foglio(k):
        im = carta(); cx, cy, h = W * .5, H * .56, H * .62
        if k == 0:                                   # lo spogliatoio: gli armadietti
            im = cera(im, [[(W * x, H * .12), (W * x, H * .82)] for x in (.08, .24, .40, .60, .76, .92)] + [[(W * .08, H * .12), (W * .92, H * .12)]], T, 9 * S / 2)
        elif k == 1:                                 # la sala: la vasca e la cupola
            im = cera(im, [arco(W * .5, H * .62, W * .44, H * .5, 180, 360)], (90, 100, 120), 5 * S); im = cera(im, zig(W * .06, H * .80, W * .94, H * .95, 5), T, 6 * S)
        elif k == 2:                                 # davanti al cuore
            t = [math.radians(a) for a in range(0, 361, 12)]
            im = cera(im, [[(W * .5 + W * .024 * 16 * math.sin(a) ** 3, H * .42 - H * .024 * (13 * math.cos(a) - 5 * math.cos(2 * a) - 2 * math.cos(3 * a) - math.cos(4 * a))) for a in t]], (206, 40, 44), 7 * S); h *= .8
        elif k == 3:                                 # sulla ciambella
            im = cera(im, zig(W * .04, H * .74, W * .96, H * .95, 6), T, 6 * S); cy = H * .46; h *= .82
        elif k == 4:                                 # le scale
            im = cera(im, [[(W * (.08 + .14 * i), H * (.90 - .10 * i)), (W * (.22 + .14 * i), H * (.90 - .10 * i)), (W * (.22 + .14 * i), H * (.80 - .10 * i))] for i in range(6)], (110, 104, 100), 5 * S); cy = H * .46; h *= .62
        elif k == 5:                                 # le pozze colorate
            for i, c in enumerate(((214, 60, 50), (236, 190, 40), (60, 110, 190), (96, 160, 70))): im = cera(im, zig(W * (.06 + .23 * i), H * .80, W * (.24 + .23 * i), H * .94, 5), c, 5 * S)
            h *= .85; cy = H * .48
        elif k == 6:                                 # al buio, con la luce di lei
            im = cera(im, zig(W * .04, H * .04, W * .96, H * .96, 20), (54, 50, 78), 9 * S, .7); im = cera(im, zig(W * .60, H * .60, W * .95, H * .92, 9, lambda x, y: ((x - W * .78) / (W * .17)) ** 2 + ((y - H * .76) / (H * .15)) ** 2 < 1), R, 7 * S)
        im = di_spalle(im, cx, cy, h, zaino=k != 0)
        if k == 3: im = cera(im, [arco(W * .5, H * .76, W * .30, H * .09)], (222, 60, 60), 13 * S)
        if k == 7:                                   # tu e lui, lui piccolo dietro
            im = di_spalle(im, W * .38, H * .52, H * .66)
            x, y = W * .78, H * .74; im = cera(im, zig(x - 26 * S, y - 26 * S, x + 26 * S, y + 22 * S, 9, lambda a, b: ((a - x) / (26 * S)) ** 2 + ((b - y) / (25 * S)) ** 2 < 1), (236, 230, 214), 6 * S)
            im = cera(im, [arco(x, y, 26 * S, 25 * S), [(x - 10 * S, y + 24 * S), (x - 10 * S, y + 40 * S)], [(x + 10 * S, y + 24 * S), (x + 10 * S, y + 40 * S)]] + [arco(x + s * 24 * S, y - 16 * S, 8 * S, 8 * S) for s in (-1, 1)], SCURO, 3.4 * S)
        return im
    for k in range(8):
        im = foglio(k) if k != 7 else None
        if im is None:
            # (senza il «tu» grande al centro)
            global di_spalle_vera
            vera = globals()['di_spalle']; n = [0]
            def salta(im, *a, **kw):
                n[0] += 1; return im if n[0] == 1 else vera(im, *a, **kw)
            globals()['di_spalle'] = salta; im = foglio(7); globals()['di_spalle'] = vera
        out.paste(im.resize((256, 256), Image.LANCZOS), ((k % 4) * 256, (k // 4) * 256))
    return out


def istruzioni():
    """Le due vignette del bambino col cubo, turchesi: lei si copre l'occhio e l'omino corre; lei guarda e l'omino sta dietro
    una cassa."""
    W, H = 512 * S, 256 * S; T = (30, 146, 146); R = (232, 84, 142); L = 4.5 * S
    a = np.full((H, W, 3), (222, 214, 194), float); n = np.tile(G_, (2, 3))[:H, :W]; im = Image.fromarray((a - n[..., None] * 16).astype('uint8'))
    im = cera(im, [[(W * .5, H * .05), (W * .5, H * .95)]], T, L)
    for q in (0, 1):
        cx, cy = W * (.13 + .5 * q), H * .40; r = H * .24
        im = cera(im, [arco(cx, cy, r, r, 180, 360), [(cx - r, cy), (cx + r, cy)]] + [[(cx + r * f, cy + 4 * S), (cx + r * f * 1.1 + 6 * S, cy + r * .8), (cx + r * f * 1.1 - 4 * S, cy + r * 1.5)] for f in (-.7, -.25, .25, .7)], R, L * 1.2)
        im = cera(im, [[(W * (.02 + .5 * q), H * .80), (W * (.25 + .5 * q), H * .80)]], T, L * 1.6)
        if q == 0:
            for s in (-1, 1): im = cera(im, [[(cx + s * r * 1.15, cy + r * .5), (cx + s * r * .75, cy - r * .1), (cx + s * r * .12, cy - r * .42)], arco(cx + s * r * .16, cy - r * .42, r * .20, r * .16)], R, L * 1.3)
        else:
            im = cera(im, [arco(cx, cy - r * .45, r * .36, r * .30), arco(cx, cy - r * .45, r * .10, r * .10)], SCURO, L)
            im = cera(im, [[(cx + r * .9, cy - r * .5), (W * .845, H * .30)], [(cx + r * .9, cy - r * .25), (W * .845, H * .62)]], (240, 196, 40), L * 1.4)
        x, y, h = W * (.39 if q == 0 else .955), H * .52, H * .42
        im = cera(im, [arco(x, y - h * .36, h * .13, h * .14)], SCURO, L); im = cera(im, zig(x - h * .11, y - h * .2, x + h * .11, y + h * .12, 7), ARANCIO, L * 1.6)
        g = [[(x, y + h * .14), (x - h * .22, y + h * .46)], [(x, y + h * .14), (x + h * .20, y + h * .30), (x + h * .28, y + h * .48)]] if q == 0 else [[(x - h * .05, y + h * .14), (x - h * .05, y + h * .48)], [(x + h * .06, y + h * .14), (x + h * .06, y + h * .48)]]
        im = cera(im, g, (60, 74, 96), L * 1.6)
        if q == 0: im = cera(im, [[(x - h * .55, y + h * k), (x - h * .30, y + h * k)] for k in (-.1, .05, .2)], T, L)
        else:
            bx, by = W * .885, H * .52; im = cera(im, zig(bx - 24 * S, by - 34 * S, bx + 24 * S, by + 50 * S, 8), (176, 128, 70), L * 1.4)
            im = cera(im, [[(bx - 24 * S, by - 34 * S), (bx + 24 * S, by - 34 * S), (bx + 24 * S, by + 50 * S), (bx - 24 * S, by + 50 * S), (bx - 24 * S, by - 34 * S)]], SCURO, L)
    return im.resize((512, 256), Image.LANCZOS)


if __name__ == '__main__':
    istruzioni().save(os.path.join(G, 'tecnici/deposito/conta_disegno.png'))
    d = os.path.join(G, 'tecnici/deposito'); os.makedirs(d, exist_ok=True)
    a = tessere(); a.save(os.path.join(d, 'tessere_covo.png')); b = prove(); b.save(os.path.join(d, 'prove_covo.png')); print(a.size, b.size)
