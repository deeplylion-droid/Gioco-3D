# Otto cerotti da bambini coi disegnini a pastello (procedurali): atlante 4 x 2, 384 x 144 l'uno, alfa.
import math, random, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
OUT = sys.argv[1]
random.seed(11)
W, H, S = 384, 144, 3
rng = np.random.default_rng(2)
def grana(w, h, p, s):
    r = np.random.default_rng(s).random((h // p + 3, w // p + 3))
    return np.asarray(Image.fromarray((r * 255).astype(np.uint8)).resize(((w // p + 3) * p, (h // p + 3) * p), Image.BICUBIC)).astype(np.float32)[:h, :w] / 255
COL = [(96, 208, 200), (250, 206, 96), (244, 150, 160), (150, 206, 128), (250, 168, 98), (160, 176, 236), (236, 224, 204), (120, 196, 226)]
def cera(strato, pts, col, l):
    d = ImageDraw.Draw(strato)
    for g in range(4):
        q = [(x + random.gauss(0, 1.5 * S), y + random.gauss(0, 1.5 * S)) for x, y in pts]
        d.line(q, fill=col + (int(random.uniform(130, 235)),), width=int(l * S * random.uniform(0.5, 1.0)), joint='curve')
def cerchio(cx, cy, r, n=18, a0=0, a1=math.tau, sch=1.0):
    return [(cx + math.cos(a0 + (a1 - a0) * i / n) * r, cy + math.sin(a0 + (a1 - a0) * i / n) * r * sch) for i in range(n + 1)]
def disegno(k, st):
    cx, cy = W * S / 2, H * S / 2
    u = S
    if k == 0:   # pesce
        cera(st, cerchio(cx - 6 * u, cy, 34 * u, sch=0.62), (40, 96, 200), 6); cera(st, [(cx + 26 * u, cy), (cx + 50 * u, cy - 20 * u), (cx + 50 * u, cy + 20 * u), (cx + 26 * u, cy)], (40, 96, 200), 6); cera(st, cerchio(cx - 22 * u, cy - 6 * u, 3 * u), (20, 20, 40), 5)
    elif k == 1:  # sole
        cera(st, cerchio(cx, cy, 19 * u), (232, 90, 30), 7)
        for i in range(9):
            a = i / 9 * math.tau; cera(st, [(cx + math.cos(a) * 26 * u, cy + math.sin(a) * 26 * u), (cx + math.cos(a) * 40 * u, cy + math.sin(a) * 40 * u)], (232, 90, 30), 5)
    elif k == 2:  # faccina con un occhio solo
        cera(st, cerchio(cx, cy, 33 * u), (150, 40, 110), 6); cera(st, cerchio(cx, cy - 9 * u, 6 * u), (150, 40, 110), 6); cera(st, cerchio(cx, cy + 2 * u, 18 * u, a0=0.35, a1=math.pi - 0.35), (150, 40, 110), 6)
    elif k == 3:  # barchetta
        cera(st, [(cx - 34 * u, cy + 8 * u), (cx - 22 * u, cy + 26 * u), (cx + 22 * u, cy + 26 * u), (cx + 34 * u, cy + 8 * u), (cx - 34 * u, cy + 8 * u)], (240, 120, 30), 6); cera(st, [(cx, cy + 8 * u), (cx, cy - 32 * u), (cx + 24 * u, cy - 2 * u), (cx, cy)], (240, 120, 30), 6)
    elif k == 4:  # omino arancione (tu)
        c = (196, 72, 10)
        cera(st, cerchio(cx, cy - 27 * u, 11 * u), c, 6); cera(st, [(cx, cy - 16 * u), (cx, cy + 14 * u)], c, 6); cera(st, [(cx - 22 * u, cy - 2 * u), (cx, cy - 8 * u), (cx + 22 * u, cy - 2 * u)], c, 6); cera(st, [(cx - 13 * u, cy + 38 * u), (cx, cy + 14 * u), (cx + 13 * u, cy + 38 * u)], c, 6)
    elif k == 5:  # stella
        p = []
        for i in range(11):
            a = -math.pi / 2 + i / 10 * math.tau; r = (36 if i % 2 == 0 else 15) * u; p.append((cx + math.cos(a) * r, cy + math.sin(a) * r))
        cera(st, p, (250, 214, 70), 6)
    elif k == 6:  # medusa
        c = (224, 60, 140)
        cera(st, cerchio(cx, cy - 4 * u, 26 * u, a0=math.pi, a1=math.tau), c, 6); cera(st, [(cx - 26 * u, cy - 4 * u), (cx + 26 * u, cy - 4 * u)], c, 6)
        for i in range(5):
            x = cx + (i - 2) * 11 * u; cera(st, [(x, cy - 2 * u), (x + 4 * u, cy + 12 * u), (x - 4 * u, cy + 24 * u), (x + 3 * u, cy + 36 * u)], c, 4)
    else:        # onde
        for j in range(3):
            cera(st, [(cx - 60 * u + i * 10 * u, cy + (j - 1) * 20 * u + math.sin(i * 1.3) * 8 * u) for i in range(13)], (30, 90, 190), 5)
A = Image.new('RGBA', (W * 4, H * 2), (0, 0, 0, 0))
for k in range(8):
    im = Image.new('RGBA', (W * S, H * S), (0, 0, 0, 0))
    m = Image.new('L', (W * S, H * S), 0)
    d = ImageDraw.Draw(m)
    r = 50 * S
    d.rounded_rectangle([10 * S, 14 * S, (W - 10) * S, (H - 14) * S], r, fill=255)
    base = Image.new('RGBA', im.size, COL[k] + (255,))
    # la garza in mezzo, i forellini, le pieghe
    d2 = ImageDraw.Draw(base)
    c = COL[k]
    d2.rounded_rectangle([(W / 2 - 70) * S, 20 * S, (W / 2 + 70) * S, (H - 20) * S], 10 * S, fill=tuple(min(255, int(v * 0.35 + 170)) for v in c) + (255,))
    for lato in (-1, 1):
        for i in range(4):
            for j in range(4):
                x = (W / 2 + lato * (92 + i * 20)) * S; y = (H / 2 + (j - 1.5) * 22) * S
                d2.ellipse([x - 3 * S, y - 3 * S, x + 3 * S, y + 3 * S], fill=tuple(int(v * 0.62) for v in c) + (255,))
    st = Image.new('RGBA', im.size, (0, 0, 0, 0))
    disegno(k, st)
    base.alpha_composite(st)
    base.putalpha(m)
    p = np.asarray(base.resize((W, H), Image.LANCZOS)).astype(np.float32) / 255
    g = grana(W, H, 3, 40 + k) * 0.5 + grana(W, H, 23, 60 + k) * 0.5
    p[..., :3] *= (0.70 + 0.42 * g)[..., None]
    # bordo sporco e un angolo che si alza
    al = p[..., 3]
    bl = np.asarray(Image.fromarray((al * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(5))).astype(np.float32) / 255
    p[..., :3] *= (0.55 + 0.45 * np.clip((bl - 0.5) * 2.4, 0, 1))[..., None]
    A.paste(Image.fromarray((p.clip(0, 1) * 255).astype(np.uint8), 'RGBA'), ((k % 4) * W, (k // 4) * H))
A.save(OUT + '/cerotti.png')
F = Image.new('RGB', A.size, (24, 28, 34)); F.paste(A, (0, 0), A); F.save(OUT + '/../../../foglio_cerotti.jpg', quality=88)
