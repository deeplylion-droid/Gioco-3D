"""Le lune sul muro (interfaccia, sezione 4): otto lune turchesi col pastello dei bambini, tutte diverse, e quella rosa,
fatta da lei con un dito bagnato: al contrario, liscia dove la cera è ruvida, con due colature. Un foglio 4 x 3 da 1024x768:
godot/assets/ui/lune/lune.png.  Uso: /home/user/tools/blender-venv/bin/python assets_src/schermo/disegna_lune.py [anteprima.jpg]
"""
import math
import os
import random
import sys

import numpy as np
from PIL import Image, ImageFilter

import disegna_icone as di

QUI = os.path.dirname(os.path.abspath(__file__))
FUORI = os.path.normpath(os.path.join(QUI, "..", "..", "godot", "assets", "ui", "lune", "lune.png"))
TURCHESE = (40, 170, 175)
ROSA = (255, 88, 164)


def falce(seme, storta=0.0):
    r = random.Random(seme)
    a0 = 50 + r.uniform(-14, 14) + storta
    raggio = 0.35 * r.uniform(0.92, 1.05)
    fuori = di.arco(0.5, 0.5, raggio, a0, a0 + 235, 26)
    p0, p1 = fuori[0], fuori[-1]
    mx, my = (p0[0] + p1[0]) / 2, (p0[1] + p1[1]) / 2
    vx, vy = 0.5 - mx, 0.5 - my
    d = math.hypot(vx, vy) + 1e-6
    k = 0.22 * r.uniform(0.85, 1.15)
    c = (mx + vx / d * k * 2, my + vy / d * k * 2)
    dentro = [((1 - t) ** 2 * p1[0] + 2 * (1 - t) * t * c[0] + t * t * p0[0], (1 - t) ** 2 * p1[1] + 2 * (1 - t) * t * c[1] + t * t * p0[1])
              for t in (i / 18 for i in range(19))]
    return fuori, dentro


def luna(seme):
    f = di.Foglio(seme)
    fuori, dentro = falce(seme)
    pol = fuori + dentro
    f.pieno(pol, TURCHESE)
    f.tratto(pol + [pol[0]], TURCHESE, spessore=26, bordo=False, passate=2)
    a = f.alfa[..., None]
    rgb = np.where(a > 1e-4, f.rgb / np.maximum(a, 1e-4), np.array(TURCHESE, np.float32) / 255)
    return Image.fromarray((np.clip(np.dstack([rgb, f.alfa]), 0, 1) * 255).astype(np.uint8), "RGBA")


def dito():
    """Tre passate di un polpastrello bagnato lungo la falce: i solchi del dito, i bordi più carichi, le colature."""
    n = 512
    yy, xx = np.mgrid[0:n, 0:n].astype(np.float32) / n
    fuori, dentro = falce(77, 20)
    alfa = np.zeros((n, n), np.float32)
    rng = np.random.default_rng(3)

    def passata(punti, largo, forza):
        p = np.array(punti, np.float32)
        d2 = np.full((n, n), 9.0, np.float32)
        lato = np.zeros((n, n), np.float32)
        corso = np.zeros((n, n), np.float32)
        lung = 0.0
        for a, b in zip(p, p[1:]):
            v = b - a
            l2 = float(v @ v) + 1e-9
            t = np.clip(((xx - a[0]) * v[0] + (yy - a[1]) * v[1]) / l2, 0, 1)
            dx, dy = xx - (a[0] + v[0] * t), yy - (a[1] + v[1] * t)
            q = dx * dx + dy * dy
            m = q < d2
            d2[m] = q[m]
            lato[m] = (dx * -v[1] + dy * v[0])[m] / math.sqrt(l2)
            corso[m] = lung + t[m] * math.sqrt(l2)
            lung += math.sqrt(l2)
        s = np.sqrt(d2) / largo
        solchi = 0.80 + 0.20 * np.sin(lato / largo * 15 + 2.0 * np.sin(corso * 9))
        bordo = 0.62 + 0.38 * np.clip((s - 0.55) / 0.35, 0, 1)
        secca = 1.0 - 0.45 * np.clip(corso / lung - 0.6, 0, 1) / 0.4
        return np.clip((1 - s) / 0.10, 0, 1) * solchi * bordo * secca * forza

    media = [((a[0] + b[0]) / 2, (a[1] + b[1]) / 2) for a, b in zip([fuori[int(i * 25 / 18)] for i in range(19)], dentro[::-1])]
    for pt, w, f in ((fuori, 0.055, 0.85), (media, 0.062, 0.80), (dentro[::-1], 0.050, 0.85)):
        alfa = np.maximum(alfa, passata(pt, w, f))
    basso = max(fuori, key=lambda q: q[1])
    for dx, l in ((-0.03, 0.10), (0.055, 0.055)):
        x, y = basso[0] + dx, basso[1] - 0.01
        alfa = np.maximum(alfa, passata([(x, y), (x + 0.003, y + l * 0.6), (x, y + l)], 0.013, 0.9))
        alfa = np.maximum(alfa, passata([(x, y + l), (x, y + l + 0.004)], 0.018, 0.95))
    g = np.array(Image.fromarray((rng.random((64, 64)) * 255).astype(np.uint8)).resize((n, n), Image.BICUBIC)).astype(np.float32) / 255
    alfa *= 0.86 + 0.20 * g
    col = np.array(ROSA, np.float32) / 255
    rgb = np.repeat(col[None, None], n, 0).repeat(n, 1) * (0.88 + 0.12 * alfa[..., None])
    im = Image.fromarray((np.clip(np.dstack([rgb, alfa]), 0, 1) * 255).astype(np.uint8), "RGBA")
    return im.filter(ImageFilter.GaussianBlur(0.8))


if __name__ == "__main__":
    foglio = Image.new("RGBA", (1024, 768), TURCHESE + (0,))
    for i in range(8):
        foglio.paste(luna(11 + i).resize((256, 256), Image.LANCZOS), ((i % 4) * 256, (i // 4) * 256))
    fondo = Image.new("RGBA", (256, 256), ROSA + (0,))
    foglio.paste(fondo, (0, 512))
    foglio.paste(dito().resize((256, 256), Image.LANCZOS), (0, 512))
    os.makedirs(os.path.dirname(FUORI), exist_ok=True)
    foglio.save(FUORI)
    if len(sys.argv) > 1:
        w = Image.new("RGB", foglio.size, (52, 46, 43))
        w.paste(foglio, (0, 0), foglio)
        w.save(sys.argv[1], quality=88)
