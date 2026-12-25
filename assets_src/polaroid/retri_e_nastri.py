"""Dietro e dentro le Polaroid (interfaccia 8, racconto 12).
I sedici retri sono un foglio solo, quattro per quattro: la nave di notte, tenuta in braccio; dal dito di chi la tiene parte
un filo rosa, e finisce su una barchetta arancione. Ogni retro ha in un angolo il contrassegno di chi te l'ha lasciata.
I nastri: nelle otto foto più allegre, quello che si vede solo alla luce della sua acqua, già nel 1997.
Escono in godot/assets/ui/polaroid/: retri.jpg (1640 x 1992, 4 x 4) e nastri.png (1536 x 768, 4 x 2, grigi).
Uso: /home/user/tools/blender-venv/bin/python assets_src/polaroid/retri_e_nastri.py [anteprima.jpg]
"""
import math
import os
import random
import sys

import numpy as np
from PIL import Image, ImageFilter

QUI = os.path.dirname(os.path.abspath(__file__))
RAD = os.path.normpath(os.path.join(QUI, "..", ".."))
sys.path.insert(0, os.path.join(RAD, "assets_src", "schermo"))
import disegna_icone as di  # noqa: E402

FUORI = os.path.join(RAD, "godot", "assets", "ui", "polaroid")
FOTO = os.path.join(RAD, "godot", "assets", "models", "polaroid", "texture")
CW, CH = 410, 498
W, H = CW * 4, CH * 4
arco = di.arco
# (il dietro di una Polaroid è nero: cera chiara, che copre)
BLU, NOTTE, TURCHESE, ROSA, GIALLO, ARANCIO, ROSSO, LILLA, GRIGIO, BRUNO = ((74, 122, 224), (176, 200, 246), (52, 188, 192), (240, 104, 170),
    (250, 208, 60), (246, 130, 42), (224, 70, 52), (186, 168, 240), (176, 178, 184), (186, 124, 78))
CIGLIA = (62, 40, 112)


def morbida(p, n=7):
    """Una curva che passa per tutti i punti (Catmull-Rom): la mano di un bambino, non un righello."""
    p = [p[0]] + list(p) + [p[-1]]
    out = []
    for a, b, c, d in zip(p, p[1:], p[2:], p[3:]):
        for i in range(n):
            t = i / n
            out.append(tuple(0.5 * (2 * b[k] + (c[k] - a[k]) * t + (2 * a[k] - 5 * b[k] + 4 * c[k] - d[k]) * t * t
                                    + (3 * b[k] - a[k] - 3 * c[k] + d[k]) * t ** 3) for k in (0, 1)))
    return out + [p[-2]]


def retri():
    di.LATO = H
    f = di.Foglio(1997)
    k = 1.0 / 4.0                                   # una cella di altezza
    ax = CW / CH / 4.0                              # una cella di larghezza, nelle stesse unità

    def P(x, y):
        """(colonna, riga) con le frazioni -> foglio."""
        return (x * ax, y * k)

    def t(punti, colore, sp=9, passate=2):
        f.tratto([P(*p) for p in punti], colore, spessore=sp, bordo=False, passate=passate)

    def pieno(punti, colore, passo=11, inclina=0.35, sp=7):
        from PIL import ImageDraw
        m = Image.new("L", (H, H), 0)
        ImageDraw.Draw(m).polygon([(P(*p)[0] * H, P(*p)[1] * H) for p in punti], fill=255)
        d = np.array(m) > 0
        xs = [P(*p)[0] * H for p in punti]
        ys = [P(*p)[1] * H for p in punti]
        y = min(ys) - (max(xs) - min(xs)) * abs(inclina)
        while y < max(ys) + (max(xs) - min(xs)) * abs(inclina):
            riga = [(x, y + (x - min(xs)) * inclina) for x in np.arange(min(xs), max(xs), 4)]
            corr = []
            for q in riga + [(-1, -1)]:
                ok = 0 <= q[0] < H and 0 <= q[1] < H and d[int(q[1]), int(q[0])]
                if ok:
                    corr.append(q)
                elif len(corr) > 2:
                    f.tratto([(corr[0][0] / H, corr[0][1] / H), (corr[-1][0] / H, corr[-1][1] / H)], colore, spessore=sp, bordo=False, passate=1)
                    corr = []
                else:
                    corr = []
            y += passo

    r = random.Random(4)
    # la notte: tratti radi di pastello scuro dietro tutto, e la pioggia (P1)
    for i in range(46):
        x, y = r.uniform(0.02, 3.95), r.uniform(0.05, 2.3)
        t([(x, y), (x - 0.10, y + 0.22)], (104, 124, 176), 6, 1)
    t([(0.30, 0.10), (0.52, 0.42), (0.38, 0.46), (0.66, 0.92)], GIALLO, 15)
    # lei: i capelli, la fronte (P2), l'occhio chiuso (P3), e la guancia appoggiata alla nave
    testa = arco(2.05, 0.72, 0.86, 178, 382, 40, ry=0.60)
    pieno(testa + [(2.75, 1.05), (1.30, 1.05)], (196, 186, 226), 13, 0.3, 8)
    t(testa, LILLA, 13)
    for i in range(9):
        x = 1.10 + i * 0.06
        t(morbida([(x, 0.80 - i * 0.075), (x - 0.24 + 0.02 * i, 1.10), (x - 0.12, 1.45), (x - 0.30 + 0.03 * i, 1.85)]), ROSA, 9)
    for i in range(7):
        x = 2.98 - i * 0.05
        t(morbida([(x, 0.72 - i * 0.06), (x + 0.20, 1.02), (x + 0.10, 1.38), (x + 0.26, 1.72)]), ROSA, 9)
    t(arco(2.46, 0.52, 0.27, 12, 168, 16, ry=0.15), CIGLIA, 16, 3)
    for a in (30, 58, 90, 122, 150):
        c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
        t([(2.46 + 0.27 * c, 0.52 + 0.15 * s), (2.46 + 0.36 * c, 0.52 + 0.25 * s)], CIGLIA, 10, 3)
    # la torre degli scivoli (P4), con la treccia rossa che pende
    t([(3.30, 1.75), (3.36, 0.28), (3.70, 0.28), (3.76, 1.75)], ROSSO, 12)
    t([(3.28, 0.28), (3.53, 0.08), (3.78, 0.28)], GIALLO, 12)
    t(morbida([(3.72, 0.55), (3.93, 0.70), (3.68, 0.92), (3.94, 1.12), (3.70, 1.34)]), TURCHESE, 13)
    for i in range(8):
        y = 0.36 + i * 0.095
        t([(3.44, y), (3.54, y + 0.05), (3.44, y + 0.095)], (176, 66, 34), 9)
        t([(3.55, y), (3.45, y + 0.05), (3.55, y + 0.095)], (176, 66, 34), 9)
    t([(3.44, 1.13), (3.50, 1.22), (3.56, 1.13)], (60, 140, 70), 9)
    # la nave: la cupola con sei finestre accese (P6), due spente (P7), lo scafo, la chiglia (P10)
    cupola = arco(1.75, 1.72, 0.62, 180, 360, 24, ry=0.56)
    pieno(cupola, (150, 196, 214), 14, -0.3, 7)
    t(cupola, BLU, 13)
    for a in (215, 250, 290, 325):
        t([(1.75, 1.18), (1.75 + 0.62 * math.cos(math.radians(a)), 1.72 + 0.56 * math.sin(math.radians(a)))], BLU, 6, 1)
    ponte = [(0.72, 1.74), (3.92, 1.74)]
    t(ponte, BLU, 14)
    scafo = [(0.72, 1.74), (0.95, 2.18), (1.35, 2.52), (2.95, 2.52), (3.60, 2.20), (3.92, 1.74)]
    pieno([(0.72, 1.74), (0.95, 2.18), (1.10, 2.32), (3.38, 2.32), (3.60, 2.20), (3.92, 1.74)], BLU, 12, 0.28, 8)
    pieno([(1.10, 2.32), (1.35, 2.52), (2.95, 2.52), (3.38, 2.32)], ROSSO, 12, 0.28, 8)
    t(scafo, NOTTE, 14)
    for i in range(6):
        x, y = 1.18 + (i % 3) * 0.24 + 0.02, 1.86 + (i // 3) * 0.16
        q = [(x, y), (x + 0.13, y), (x + 0.13, y + 0.10), (x, y + 0.10), (x, y)]
        pieno(q, GIALLO, 6, 0.3, 7)
        pieno(q, GIALLO, 6, -0.3, 7)
        t(q, NOTTE, 6)
    for i in range(2):
        x = 2.30 + i * 0.30
        q = [(x, 1.88), (x + 0.15, 1.88), (x + 0.15, 2.00), (x, 2.00), (x, 1.88)]
        pieno(q, (24, 24, 34), 6, 0.3, 9)
        t(q, NOTTE, 7)
    # le braccia che la tengono: a sinistra (P5, P9), a destra (P8, P12)
    sin = [(0.95, 1.05), (0.42, 1.35), (0.22, 1.85), (0.34, 2.35), (0.78, 2.66), (1.18, 2.70)]
    sin2 = [(1.22, 1.32), (0.72, 1.52), (0.54, 1.88), (0.62, 2.20), (0.92, 2.42), (1.22, 2.46)]
    sin, sin2 = morbida(sin), morbida(sin2)
    pieno(sin + sin2[::-1], (184, 174, 222), 13, -0.4, 8)
    t(sin, LILLA, 13)
    t(sin2, LILLA, 13)
    des = [(3.02, 1.02), (3.62, 1.28), (3.90, 1.80), (3.80, 2.36), (3.42, 2.70), (3.02, 2.78)]
    des2 = [(2.86, 1.30), (3.34, 1.48), (3.56, 1.86), (3.50, 2.20), (3.24, 2.46), (2.98, 2.52)]
    des, des2 = morbida(des), morbida(des2)
    pieno(des + des2[::-1], (184, 174, 222), 13, 0.4, 8)
    t(des, LILLA, 13)
    t(des2, LILLA, 13)
    for i, (x, y) in enumerate(((1.42, 2.44), (1.46, 2.56), (1.42, 2.68), (1.34, 2.78))):
        t([(1.16, 2.50 + 0.07 * i), (x, y)], LILLA, 22)
    for i, (x, y) in enumerate(((2.80, 2.50), (2.74, 2.62), (2.78, 2.75))):
        t([(3.06, 2.56 + 0.08 * i), (x, y)], LILLA, 22)
    dito = [(3.08, 2.74), (3.06, 2.93)]
    t(dito, LILLA, 22)
    # il filo rosa, dal dito alla barca (P12, P15, P16)
    filo = [(3.06, 2.93), (2.92, 3.02), (2.62, 3.10), (2.36, 3.28), (2.52, 3.46), (2.86, 3.42), (3.10, 3.30), (3.30, 3.42), (3.44, 3.50)]
    t(morbida(filo, 10), (255, 78, 160), 11, 3)
    t(arco(3.06, 2.90, 0.055, 0, 360, 12, ry=0.045), (255, 78, 160), 8, 3)
    # sotto la chiglia: il tunnel e la porta tonda (P11)
    t(arco(2.40, 2.86, 0.20, 0, 370, 24, ry=0.165), GRIGIO, 13)
    t(arco(2.40, 2.86, 0.10, 0, 370, 16, ry=0.082), GRIGIO, 9)
    t([(2.31, 2.86), (2.49, 2.86)], GRIGIO, 8)
    t([(2.40, 2.79), (2.40, 2.94)], GRIGIO, 8)
    t([(2.02, 2.70), (2.22, 2.74)], GRIGIO, 10)
    t([(2.02, 3.02), (2.22, 2.98)], GRIGIO, 10)
    # il mare (P13-P16)
    for j in range(5):
        y = 2.98 + j * 0.22
        pt = [(x, y + 0.055 * math.sin(x * 7.5 + j * 1.9) + 0.015 * math.sin(x * 19)) for x in np.arange(0.03, 3.98, 0.05)]
        a = [q for q in pt if not (j == 2 and 3.18 < q[0] < 3.92)]
        for tratto in ([q for q in a if q[0] < 3.2], [q for q in a if q[0] >= 3.9]) if j == 2 else (a,):
            if len(tratto) > 1:
                t(tratto, TURCHESE if j % 2 else BLU, 11)
    # un barattolo aperto sul fondo (P14), vuoto, col coperchio accanto
    t([(1.30, 3.62), (1.30, 3.90), (1.62, 3.90), (1.62, 3.62)], GRIGIO, 11)
    t(arco(1.46, 3.62, 0.16, 0, 370, 20, ry=0.035), GRIGIO, 9)
    t(arco(1.80, 3.90, 0.13, 0, 370, 18, ry=0.030), GRIGIO, 9)
    t([(1.46, 3.70), (1.46, 3.70)], ROSA, 16)
    # la barchetta (P16)
    barca = [(3.22, 3.46), (3.34, 3.66), (3.76, 3.66), (3.90, 3.46), (3.22, 3.46)]
    pieno(barca, ARANCIO, 8, 0.3, 9)
    pieno(barca, ARANCIO, 8, -0.3, 9)
    t(barca, ARANCIO, 14)
    t([(3.56, 3.46), (3.56, 3.24)], BRUNO, 9)

    base = Image.open(os.path.join(FOTO, "retro.jpg")).convert("RGB").resize((CW, CH), Image.LANCZOS)
    carta = np.asarray(base).astype(np.float32) / 255
    foglio = np.tile(carta, (4, 4, 1))
    a = f.alfa[:, :W, None]
    rgb = np.where(a > 1e-4, f.rgb[:, :W] / np.maximum(a, 1e-4), 1)
    out = foglio * (1 - a * 0.95) + rgb * 0.86 * a * 0.95 + foglio * a * 0.10
    im = Image.fromarray((np.clip(out, 0, 1) * 255).astype(np.uint8))
    # il contrassegno di chi l'ha lasciata
    segni = Image.open(os.path.join(RAD, "godot", "assets", "racconto", "contrassegni.png")).convert("RGBA")
    ordine = ["margherita", "berretto", "squalo", "aquilone", "ape", "balena", "treccia", "fiocco"]
    chi = ["squalo", "ape", "berretto", "treccia", "aquilone", "margherita", "fiocco", "ape", "berretto", "aquilone", "margherita", "fiocco", "ape", "treccia", "squalo", "margherita"]
    for i, c in enumerate(chi):
        n = ordine.index(c)
        s = segni.crop(((n % 4) * 256, (n // 4) * 256, (n % 4 + 1) * 256, (n // 4 + 1) * 256)).resize((74, 74), Image.LANCZOS)
        s = s.rotate([8, -11, 5, -6][i % 4], Image.BICUBIC)
        im.paste(s, ((i % 4) * CW + CW - 98, (i // 4) * CH + CH - 96), s)
    im.save(os.path.join(FUORI, "retri.jpg"), quality=86)
    return im


# foto -> caviglie e polsi (percento del riquadro), raggio, e da che parte se ne va il nastro
GIUNTI = {
    1: [((38.0, 91.0), 2.6), ((54.5, 91.0), 2.4), ((36.5, 74.5), 2.4), ((67.0, 84.5), 2.6)],
    2: [((4.8, 84), 1.5), ((7.6, 84.5), 1.5), ((16.4, 84), 1.5), ((19.6, 84), 1.5), ((26, 84), 1.4), ((29, 84), 1.4), ((36.3, 84), 1.3), ((38.8, 84), 1.3),
        ((58.3, 83.5), 1.6), ((62.5, 83.5), 1.6), ((68.6, 83.5), 1.4), ((72.4, 83.5), 1.4), ((79.2, 85), 1.3), ((83, 85), 1.3), ((91.3, 85), 1.2), ((94, 85.5), 1.2)],
    3: [((8, 85), 2.0), ((14, 85), 2.0), ((22.8, 85), 1.8), ((28.6, 85), 1.8), ((81, 86.5), 1.7), ((85.8, 86.5), 1.7), ((69.6, 86.5), 1.9), ((35.5, 88), 2.2), ((61.5, 91.5), 1.8)],
    4: [((36, 62), 1.2), ((49, 62.5), 1.2), ((51.6, 62.5), 1.2), ((56.8, 60.5), 1.1), ((59, 60.5), 1.1), ((75.5, 64), 1.1), ((78.4, 64), 1.1)],
    12: [((5.0, 86.5), 2.0), ((12.6, 83.5), 1.9), ((23.0, 88.5), 1.8), ((31.0, 85.5), 1.7), ((34.5, 93.5), 2.1), ((47.0, 93.0), 2.1), ((72.6, 89.5), 1.6), ((80.8, 91.5), 1.6),
         ((88.0, 85.5), 1.4), ((94.4, 87.0), 1.4)],
    13: [((15.5, 88.5), 4.0), ((89.0, 92.0), 3.8)],
    14: [((17.0, 85.5), 4.0)],
    15: [((43.5, 71.5), 2.6), ((36.8, 63.5), 2.4), ((62.5, 71.5), 2.4), ((87.0, 68.5), 2.4), ((21.5, 52.0), 2.2), ((68.5, 48.5), 1.8), ((76.0, 49.0), 1.8)],
}
SOPRA = {13, 14, 1}          # qui vengono da sotto il bordo della foto


def nastro(n):
    lato = 768
    im = np.zeros((lato, lato), np.float32)
    yy, xx = np.mgrid[0:lato, 0:lato].astype(np.float32)
    r = random.Random(n * 7)

    def tratto(pt, larghi, forza):
        for (ax, ay, la), (bx, by, lb) in zip([p + (l,) for p, l in zip(pt, larghi)], [p + (l,) for p, l in zip(pt[1:], larghi[1:])]):
            m = max(la, lb) * 3 + 4
            x0, x1 = int(max(0, min(ax, bx) - m)), int(min(lato, max(ax, bx) + m))
            y0, y1 = int(max(0, min(ay, by) - m)), int(min(lato, max(ay, by) + m))
            if x1 <= x0 or y1 <= y0:
                continue
            X, Y = xx[y0:y1, x0:x1], yy[y0:y1, x0:x1]
            vx, vy = bx - ax, by - ay
            l2 = vx * vx + vy * vy + 1e-6
            t = np.clip(((X - ax) * vx + (Y - ay) * vy) / l2, 0, 1)
            d = np.hypot(X - ax - vx * t, Y - ay - vy * t)
            w = la + (lb - la) * t
            c = np.clip(1 - (d / w) ** 2, 0, 1) * 0.55 + np.exp(-((d - w * 0.75) / (w * 0.3)) ** 2) * 0.45
            z = im[y0:y1, x0:x1]
            np.maximum(z, c * forza, out=z)

    for (cx, cy), rad in GIUNTI[n]:
        cx, cy, R = cx * lato / 100, cy * lato / 100, rad * lato / 100
        spire = 2 + (R > 14)
        pt, la = [], []
        fase = r.uniform(0, 6.28)
        for i in range(spire * 16 + 1):
            a = fase + i / 16 * 2 * math.pi
            y = cy - R * 0.55 + i / (spire * 16) * R * 1.3
            pt.append((cx + R * 1.12 * math.cos(a), y + R * 0.34 * math.sin(a)))
            la.append(R * 0.17)
        for i in range(len(pt) - 1):
            dietro = math.sin(fase + i / 16 * 2 * math.pi) < -0.15
            tratto(pt[i:i + 2], la[i:i + 2], 0.16 if dietro else 1.0)
        # se ne va lungo il pavimento, sottile, fuori dalla foto
        x, y = pt[-1]
        coda, lc = [(x, y)], [R * 0.17]
        ang = r.uniform(0.9, 2.2)
        for i in range(26):
            ang += r.uniform(-0.34, 0.34) + (math.pi / 2 - ang) * 0.10
            x += math.cos(ang) * R * 0.62
            y += math.sin(ang) * R * (0.42 if n not in SOPRA else 0.8)
            coda.append((x, y))
            lc.append(R * 0.17 * (1 - i / 34))
        tratto(coda, lc, 0.72)
    v = Image.fromarray((np.clip(im, 0, 1) * 255).astype(np.uint8))
    alone = np.asarray(v.filter(ImageFilter.GaussianBlur(9))).astype(np.float32) / 255
    molle = np.asarray(v.filter(ImageFilter.GaussianBlur(1.3))).astype(np.float32) / 255
    return Image.fromarray((np.clip(molle * 0.86 + alone * 0.75, 0, 1) * 255).astype(np.uint8)).resize((384, 384), Image.LANCZOS)


def nastri():
    a = Image.new("L", (1536, 768), 0)
    for i, n in enumerate(sorted(GIUNTI)):
        a.paste(nastro(n), ((i % 4) * 384, (i // 4) * 384))
    a.save(os.path.join(FUORI, "nastri.png"))
    return a


if __name__ == "__main__":
    os.makedirs(FUORI, exist_ok=True)
    quali = os.environ.get("SOLO", "retri nastri")
    if "nastri" in quali:
        a = nastri()
    if "retri" in quali:
        im = retri()
    if len(sys.argv) > 1:
        if "retri" in quali:
            im.resize((W // 2, H // 2), Image.LANCZOS).save(sys.argv[1], quality=88)
        s = Image.new("RGB", (1600, 800))
        for i, n in enumerate(sorted(GIUNTI)):
            foto = Image.open(os.path.join(FOTO, "P%02d.jpg" % n)).convert("RGB")
            w, h = foto.size
            c = np.asarray(foto.crop((int(.051 * w), int(.061 * h), int(.947 * w), int(.799 * h))).resize((400, 400))).astype(np.float32) / 255
            m = np.asarray(a.crop(((i % 4) * 384, (i // 4) * 384, (i % 4 + 1) * 384, (i // 4 + 1) * 384)).resize((400, 400))).astype(np.float32)[..., None] / 255
            c = c * 0.75 * (1 - m * 0.5) + np.array((1.0, 0.24, 0.58)) * m * 0.95
            s.paste(Image.fromarray((np.clip(c, 0, 1) * 255).astype(np.uint8)), ((i % 4) * 400, (i // 4) * 400))
        s.save(sys.argv[1].replace(".jpg", "_nastri.jpg"), quality=88)
