"""Le due texture della stazione del tunnel (squadra tunnel, 0.8.0). Fatte da codice, mai immagini generate.

  dito_vetro.png     512x384: i tratti del dito di lei sul vetro sporco. R: quando passa il dito (0 l'inizio, 1 la fine);
                     G: quanto pulisce. Sei testoline in fila, poi una piu' grande, poi i due occhi.
  quadro_barca.png   512x256: la scialuppa dipinta a smalto sul quadro (con trasparenza).

Uso: /home/user/tools/blender-venv/bin/python assets_src/scarabocchi/stazione.py
"""
import math
import os

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

QUI = os.path.dirname(os.path.abspath(__file__))
FUORI = os.path.join(QUI, '..', '..', 'godot', 'assets', 'ambiente', 'sottomarino', 'stazione')
rng = np.random.default_rng(1997)
W, H, K = 512, 384, 2


def cerchio(cx, cy, r, giri=1.06, da=-1.7):
    return [(cx + math.cos(da + math.tau * giri * k / 40) * r * (1 + 0.05 * math.sin(k * 0.5)),
             cy + math.sin(da + math.tau * giri * k / 40) * r * 1.06) for k in range(41)]


def linea(*p):
    out = []
    for a, b in zip(p[:-1], p[1:]):
        out += [(a[0] + (b[0] - a[0]) * k / 12, a[1] + (b[1] - a[1]) * k / 12) for k in range(13)]
    return out


def dito():
    tratti = []
    for i in range(6):
        x = 44 + i * 55 + rng.normal(0, 3)
        y = 236 + rng.normal(0, 5)
        r = 17 + rng.normal(0, 1.2)
        tratti.append((cerchio(x, y, r), 8.5))
        tratti.append((linea((x, y + r + 2), (x + rng.normal(0, 2), y + 72)), 8.5))
    # quello grande, in fondo alla fila
    tratti.append((cerchio(424, 128, 38), 10.5))
    tratti.append((linea((424, 170), (421, 262), (398, 322)), 10.5))
    tratti.append((linea((421, 262), (446, 322)), 10.5))
    tratti.append((linea((384, 206), (422, 192), (466, 212)), 10.5))
    occhi = [(cerchio(410, 124, 3.5), 7.5), (cerchio(438, 125, 3.5), 7.5)]
    lung = [sum(math.dist(a, b) for a, b in zip(t[:-1], t[1:])) + 60 for t, _ in tratti]
    tot = sum(lung)
    quando = Image.new('L', (W * K, H * K), 0)
    quanto = Image.new('L', (W * K, H * K), 0)
    dq, da = ImageDraw.Draw(quando), ImageDraw.Draw(quanto)

    def segna(t, largo, t0, t1):
        n = len(t)
        for k, (x, y) in enumerate(t):
            v = int(round(255 * (t0 + (t1 - t0) * k / n)))
            x += rng.normal(0, 0.7)
            y += rng.normal(0, 0.7)
            ax, ay = t[max(k - 1, 0)]
            for f in np.linspace(0, 1, 5):
                px, py = (ax + (x - ax) * f) * K, (ay + (y - ay) * f) * K
                R = (largo + 5) * K
                dq.ellipse((px - R, py - R, px + R, py + R), fill=max(v, 2))
                r = largo * K * 0.5 * (1 + 0.10 * math.sin(k * 0.9))
                da.ellipse((px - r, py - r, px + r, py + r), fill=255)

    t0 = 0.0
    for (t, largo), lu in zip(tratti, lung):
        dt = 0.86 * lu / tot
        segna(t, largo, t0, t0 + dt * 0.8)
        t0 += dt
    for i, (t, largo) in enumerate(occhi):
        segna(t, largo, 0.91 + i * 0.05, 0.93 + i * 0.05)
    q = quando.resize((W, H), Image.NEAREST)
    a = quanto.filter(ImageFilter.GaussianBlur(1.2)).resize((W, H), Image.LANCZOS)
    Image.merge('RGB', (q, a, Image.new('L', (W, H), 0))).save(os.path.join(FUORI, 'dito_vetro.png'))


def barca():
    w, h = 512, 256
    im = Image.new('RGBA', (w * K, h * K), (28, 64, 78, 0))
    d = ImageDraw.Draw(im)
    blu, rosso = (24, 58, 74, 255), (150, 44, 30, 255)
    P = lambda *v: [(x * K, y * K) for x, y in v]
    d.polygon(P((70, 132), (442, 132), (398, 196), (114, 196)), fill=rosso)
    d.polygon(P((70, 132), (442, 132), (437, 141), (75, 141)), fill=blu)
    d.line(P((70, 132), (442, 132), (398, 196), (114, 196), (70, 132)), fill=blu, width=6 * K, joint='curve')
    # il telo, le panche, i due ganci
    d.arc((130 * K, 74 * K, 382 * K, 190 * K), 180, 360, fill=blu, width=6 * K)
    for x in (193, 256, 319):
        d.line(P((x, 132), (x, 84 if x != 256 else 76)), fill=blu, width=4 * K)
    for x in (112, 400):
        d.line(P((x, 132), (x, 30)), fill=blu, width=5 * K)
        d.arc(((x - 12) * K, 18 * K, (x + 12) * K, 42 * K), 0, 300, fill=blu, width=5 * K)
    for k in range(3):
        y = 216 + k * 12
        d.line(P(*[(60 + i * 8, y + 4 * math.sin(i * 0.8 + k)) for i in range(50)]), fill=blu, width=3 * K)
    im = im.resize((w, h), Image.LANCZOS)
    a = np.asarray(im).astype(np.float32)
    # lo smalto scheggiato
    g = np.asarray(Image.fromarray((rng.random((32, 64)) * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC), np.float32) / 255
    f = np.asarray(Image.fromarray((rng.random((128, 256)) * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC), np.float32) / 255
    a[..., 3] *= 1 - np.clip((g * 0.7 + f * 0.5 - 0.86) * 9, 0, 1)
    Image.fromarray(a.astype(np.uint8)).save(os.path.join(FUORI, 'quadro_barca.png'))


os.makedirs(FUORI, exist_ok=True)
dito()
barca()
