"""Due immagini delle quinte: i sei pastelli sotto le stelle delle porte (emblemi.png: cubo, agnello, rosso, verde, viola,
blu) e il foglio di cartone coi buchi dei ritagli (ritagli.png). Uso: blender-venv/bin/python assets_src/show_quinte/disegni.py"""
import math
import os
import random

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

QUI = os.path.dirname(os.path.abspath(__file__))
os.makedirs(os.path.join(QUI, 'scartati'), exist_ok=True)
OUT = os.path.join(QUI, '..', '..', 'godot', 'assets', 'show_quinte', 'texture')
L = 256
random.seed(4)
rng = np.random.default_rng(4)


def tratto(im, punti, colore, largo=11, volte=3):
    """Pastello a cera: più passate un po' spostate, con la grana del muro."""
    for _ in range(volte):
        m = Image.new('L', im.size, 0)
        d = ImageDraw.Draw(m)
        o = [(x + random.uniform(-2.5, 2.5), y + random.uniform(-2.5, 2.5)) for x, y in punti]
        d.line(o, fill=255, width=largo, joint='curve')
        for x, y in (o[0], o[-1]):
            d.ellipse([x - largo / 2, y - largo / 2, x + largo / 2, y + largo / 2], fill=255)
        a = np.asarray(m.filter(ImageFilter.GaussianBlur(0.8)), np.float32) / 255
        g = rng.random(a.shape)
        g = np.asarray(Image.fromarray((g * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(0.9)), np.float32) / 255
        a = a * np.clip((g - 0.40) * 7.0 + 0.45, 0, 1) * 0.8
        c = Image.new('RGBA', im.size, colore + (0,))
        c.putalpha(Image.fromarray((a * 255).astype(np.uint8)))
        im.alpha_composite(c)


def cerchio(cx, cy, r, n=26, da=0.0, a=2 * math.pi, sx=1.0):
    return [(cx + sx * r * math.cos(da + (a - da) * i / n), cy + r * math.sin(da + (a - da) * i / n)) for i in range(n + 1)]


def faccia(im, col, tipo):
    t = tratto
    if tipo == 'cubo':
        t(im, [(62, 66), (192, 60), (196, 190), (60, 194), (62, 66)], col)
        for x in (100, 156):
            t(im, [(x - 9, 118), (x + 9, 117), (x + 8, 136), (x - 9, 135), (x - 9, 118)], col, 8, 2)
    elif tipo == 'agnello':
        p = []
        for k in range(9):
            a = 2 * math.pi * k / 9
            p += [(128 + 62 * math.cos(a) + 24 * math.cos(a + j), 122 + 54 * math.sin(a) + 24 * math.sin(a + j)) for j in (-1.1, -0.5, 0, 0.5, 1.1)]
        t(im, p + [p[0]], col)
        for x in (106, 150):
            t(im, [(x, 118), (x + 1, 122)], col, 14, 2)
        t(im, [(42, 128), (20, 146), (34, 160), (52, 146)], col, 9)
        t(im, [(214, 128), (236, 146), (222, 160), (204, 146)], col, 9)
    else:
        t(im, cerchio(128, 134, 64), col)
        for x in (104, 152):
            t(im, [(x, 124), (x + 1, 129)], col, 13, 2)
        t(im, cerchio(128, 140, 28, 12, 0.35, 2.8), col, 8, 2)
        if tipo == 'rosso':
            t(im, [(70, 92), (92, 56), (164, 56), (186, 94), (228, 104)], col)
        if tipo == 'verde':
            t(im, [(76, 92), (34, 66), (26, 100), (60, 116)], col)
        if tipo == 'viola':
            t(im, cerchio(72, 66, 24, 14), col)
            t(im, cerchio(184, 66, 24, 14), col)
        if tipo == 'blu':
            t(im, [(58, 170), (62, 100), (128, 26), (194, 100), (198, 170)], col)


F = Image.new('RGBA', (L * 6, L), (0, 0, 0, 0))
for i, (tipo, col) in enumerate((('cubo', (60, 190, 185)), ('agnello', (232, 224, 214)), ('rosso', (196, 38, 34)), ('verde', (60, 150, 66)),
                                 ('viola', (128, 66, 160)), ('blu', (50, 84, 178)))):
    im = Image.new('RGBA', (L, L), tuple(col) + (0,))
    faccia(im, col, tipo)
    F.paste(im, (L * i, 0))
F.save(os.path.join(QUI, 'scartati', 'emblemi.png'))      # sostituiti dai contrassegni del racconto

# il foglio dei ritagli: cartone, coi buchi veri (alfa)
W, H = 1024, 548
S = 2
M = Image.new('L', (W * S, H * S), 255)
d = ImageDraw.Draw(M)


def pol(p):
    d.polygon([((x + random.uniform(-1.5, 1.5)) * S, (y + random.uniform(-1.5, 1.5)) * S) for x, y in p], fill=0)


def ell(x, y, rx, ry):
    pol([(x + rx * math.cos(a / 24 * 2 * math.pi), y + ry * math.sin(a / 24 * 2 * math.pi)) for a in range(24)])


pol([(60, 170), (120, 170), (130, 110), (190, 110), (196, 60), (226, 60), (230, 110), (270, 110), (276, 60), (306, 60), (312, 112), (372, 112), (384, 168), (452, 160), (410, 250), (100, 250)])
pol([(480, 280), (520, 150), (600, 60), (700, 40), (770, 80), (784, 130), (750, 150), (738, 120), (690, 100), (640, 140), (640, 200), (690, 280)])
for i in range(6):
    x, h = 80 + i * 78, (92, 82, 96, 84, 100, 74)[i]
    y = 500
    if i == 2:
        pol([(x - 20, y - h), (x + 20, y - h), (x + 20, y - h + 38), (x - 20, y - h + 38)])
    else:
        ell(x, y - h + 19, 19, 20)
    pol([(x - 9, y - h + 34), (x + 9, y - h + 34), (x + 16, y - 26), (x - 16, y - 26)])
    for s in (-1, 1):
        pol([(x + s * 3, y - 28), (x + s * 13, y - 28), (x + s * 13, y), (x + s * 3, y)])
        pol([(x + s * 8, y - h + 38), (x + s * 34, y - h + 52), (x + s * 31, y - h + 60), (x + s * 7, y - h + 50)])
for i in range(4):
    x, y, h = 600 + i * 104, 520, 190
    ell(x, y - h + 18, 14, 18)
    if i % 2:
        ell(x, y - h + 2, 30, 6)
    pol([(x - 18, y - h + 36), (x + 18, y - h + 36), (x + (34 if i % 2 else 18), y - 50), (x - (34 if i % 2 else 18), y - 50)])
    for s in (-1, 1):
        pol([(x + s * 4, y - 54), (x + s * 14, y - 54), (x + s * 12, y), (x + s * 5, y)])
        pol([(x + s * 16, y - h + 40), (x + s * 34, y - h + 96), (x + s * 27, y - h + 98), (x + s * 14, y - h + 56)])
a = np.asarray(M.resize((W, H), Image.LANCZOS))
r = np.asarray(Image.fromarray((rng.random((H // 6, W // 90)) * 255).astype(np.uint8)).resize((W, H), Image.BICUBIC), np.float32) / 255
g = rng.normal(0, 5, (H, W))
rgb = np.stack([np.clip(c * (0.84 + 0.22 * r) + g, 0, 255) for c in (150, 118, 80)], -1).astype(np.uint8)
im = Image.fromarray(np.dstack([rgb, a]), 'RGBA')
im.save(os.path.join(OUT, 'ritagli.png'))


# i contorni al muro, a pastello, attorno ai chiodi: nave, onda, quattro grandi, i sei, l'omino. La medusa manca.
random.seed(9)
C = Image.new('RGBA', (2048, 650), (232, 226, 210, 0))
B = (226, 218, 200)


def giro(p, col=B, l=7):
    tratto(C, p + [p[0]], col, l, 2)


def t2(p, x, y, k):
    return [(x + a * k, y + b * k) for a, b in p]


giro(t2([(60, 170), (120, 170), (130, 110), (190, 110), (196, 60), (226, 60), (230, 110), (270, 110), (276, 60), (306, 60), (312, 112), (372, 112), (384, 168), (452, 160), (410, 250), (100, 250)], -10, 10, 1.15))
giro(t2([(480, 280), (520, 150), (600, 60), (700, 40), (770, 80), (784, 130), (750, 150), (738, 120), (690, 100), (640, 140), (640, 200), (690, 280)], 120, 20, 1.05))
for i in range(4):
    x, y, h = 1229 + i * 205, 330, 230
    p = [(0, -h), (16, -h + 12), (16, -h + 34), (22, -h + 46), (44, -h + 116), (30, -h + 120), (26, -h + 90), (38 if i % 2 else 22, -66), (14, -62), (14, 0), (-14, 0), (-14, -62), (-(38 if i % 2 else 22), -66), (-26, -h + 90), (-30, -h + 120), (-44, -h + 116), (-22, -h + 46), (-16, -h + 34), (-16, -h + 12)]
    giro(t2(p, x, y, 1.0))
for i in range(6):
    x, y, h = 184 + i * 174, 612, (232, 212, 236, 214, 246, 194)[i]
    r = h * 0.19
    if i == 2:
        testa = [(-r, -h), (r, -h), (r, -h + 2 * r), (r * .4, -h + 2 * r)]
        testb = [(-r * .4, -h + 2 * r), (-r, -h + 2 * r)]
    else:
        testa = [(r * math.cos(a), -h + r + r * math.sin(a)) for a in [-1.57 + k * 2.75 / 8 for k in range(9)]]
        testb = [(r * math.cos(a), -h + r + r * math.sin(a)) for a in [1.95 + k * 2.75 / 8 for k in range(9)]]
    corpo = [(h * .1, -h * .56), (h * .30, -h * .44), (h * .28, -h * .38), (h * .11, -h * .46), (h * .17, -h * .22), (h * .12, 0), (h * .03, 0), (0, -h * .2), (-h * .03, 0), (-h * .12, 0), (-h * .17, -h * .22), (-h * .11, -h * .46), (-h * .28, -h * .38), (-h * .30, -h * .44), (-h * .1, -h * .56)]
    col = ((196, 60, 52), (92, 160, 88), (84, 196, 190), B, (150, 96, 176), (84, 112, 196))[i]
    giro(t2(testa + corpo + testb, x, y, 1.0), col)
# l'omino arancione è alto come i piccoli, ed è il più consumato: ripassato tante volte, sbavato dalle dita
h = 208
k = h / 236
sag = [(0, -236), (22, -220), (22, -196), (34, -186), (62, -182), (62, -116), (34, -114), (30, -86), (26, 0), (4, 0), (0, -80), (-4, 0), (-26, 0), (-30, -86), (-46, -118), (-32, -192), (-22, -200), (-22, -220)]
for j in range(4):
    giro(t2(sag, 1236 + random.uniform(-7, 7), 612 + random.uniform(-4, 4), k), (232, 122, 40), 8)
# i due contorni senza chiodo: la treccia e il fiocco, pallidi
for x, extra in ((1420, [(-52, -196), (-78, -170), (-60, -138), (-80, -108)]), (1610, [(-34, -214), (-70, -244), (-66, -196), (-8, -210), (30, -246), (36, -206)])):
    h = 222
    r = h * .19
    p = [(r * math.cos(q), -h + r + r * math.sin(q)) for q in [-1.57 + i * 2.75 / 8 for i in range(9)]]
    p += [(h * .1, -h * .56), (h * .30, -h * .44), (h * .28, -h * .38), (h * .11, -h * .46), (h * .17, -h * .22), (h * .12, 0), (h * .03, 0), (0, -h * .2), (-h * .03, 0), (-h * .12, 0), (-h * .17, -h * .22), (-h * .11, -h * .46), (-h * .28, -h * .38), (-h * .30, -h * .44), (-h * .1, -h * .56)]
    p += [(r * math.cos(q), -h + r + r * math.sin(q)) for q in [1.95 + i * 2.75 / 8 for i in range(9)]]
    giro(t2(p, x, 612, 1.0), (158, 150, 136), 6)
    tratto(C, t2(extra, x, 612, 1.0), (158, 150, 136), 6, 2)
C.save(os.path.join(OUT, 'contorni.png'))
