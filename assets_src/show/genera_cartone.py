"""I settantasette bambini di cartone della vasca dello show e il foglio del bambino col cubo.

La catena è quella delle sagome del club (assets_src/sagome_club/genera.py: tempera sul cartone, pastello, taglio a mano,
età). Otto figure sedute, dalla vita in su, col cappellino di carta; una sola texture 2048 (4 × 2 riquadri 512 × 1024).
Niente di turchese (è solo del bambino col cubo). Niente lettere, numeri o frecce. Niente immagini fatte con l'IA.
Scrive godot/assets/show/cartone.jpg e cartone.json (contorno in metri e uv di ogni figura) e il fondale fondale.jpg.
Uso: /home/user/tools/blender-venv/bin/python assets_src/show/genera_cartone.py
"""
import json
import math
import os
import sys

import cv2
import numpy as np
from PIL import Image

QUI = os.path.dirname(os.path.abspath(__file__))
RADICE = os.path.normpath(os.path.join(QUI, '..', '..'))
sys.path.insert(0, os.path.join(QUI, '..', 'scarabocchi'))
sys.path.insert(0, os.path.join(QUI, '..', 'sagome_club'))      # (prima: anche scarabocchi ha un genera.py)
import genera as G  # noqa: E402
from animali import ell, forma, occhio, sorriso  # noqa: E402

USCITA = os.path.join(RADICE, 'godot', 'assets', 'show')
PELLE = [(240, 200, 170), (226, 176, 138), (168, 112, 78), (244, 212, 190), (120, 78, 54), (232, 188, 150), (200, 146, 104), (238, 196, 164)]
# maglia, righe o tinta, capelli, pettinatura, cappello, pois o strisce, bocca, età
TIPI = [
    ('rosso', 'bianco', 'marrone', 'corti', 'giallo', 'pois', 'riso', 'media'),
    ('giallo', None, 'nero', 'codini', 'rosa', 'strisce', 'oh', 'nuova'),
    ('verde', 'giallo', 'arancio', 'ricci', 'rosso', 'pois', 'riso', 'vecchia'),
    ('viola', None, 'giallo', 'caschetto', 'verde_chiaro', 'strisce', 'sorriso', 'media'),
    ('arancio', 'marrone', 'nero', 'corti', 'blu', 'pois', 'sorriso', 'nuova'),
    ('blu', 'bianco', 'marrone', 'codini', 'giallo', 'strisce', 'riso', 'vecchia'),
    ('rosa', None, 'marrone', 'caschetto', 'viola', 'pois', 'oh', 'media'),
    ('verde_chiaro', 'verde', 'nero', 'ricci', 'arancio', 'strisce', 'riso', 'nuova'),
]


def bambino(i):
    maglia, righe, capelli, taglio, cappello, motivo, bocca, _ = TIPI[i]
    pelle = PELLE[i]

    def fn(p, W, H):
        rng = np.random.default_rng(40 + i)
        cx = W * 0.5
        ty = H * 0.46              # il centro della testa
        r = W * 0.27
        # le spalle e il busto, fino al sedile
        busto = [(cx - r * 0.45, ty + r * 0.95), (cx - r * 1.35, ty + r * 1.45), (cx - r * 1.55, H * 0.99), (cx + r * 1.55, H * 0.99),
                 (cx + r * 1.35, ty + r * 1.45), (cx + r * 0.45, ty + r * 0.95)]
        forma(p, busto, maglia, passo=11)
        if righe:
            for k in range(4):
                y = ty + r * (1.75 + 0.45 * k)
                if y < H * 0.97:
                    p.linea((cx - r * 1.35, y), (cx + r * 1.35, y + rng.normal(0, 5)), righe, larg_mm=26)
        # i capelli dietro
        if taglio == 'codini':
            for s in (-1, 1):
                forma(p, ell(cx + s * r * 1.25, ty + r * 0.15, r * 0.36, r * 0.55), capelli, capelli, passo=8)
        if taglio == 'ricci':
            for k in range(9):
                a = math.pi * (1.0 + k / 8.0)
                forma(p, ell(cx + r * 1.02 * math.cos(a), ty + r * 0.95 * math.sin(a), r * 0.34, r * 0.34, 16), capelli, capelli, passo=8)
        if taglio == 'caschetto':
            forma(p, ell(cx, ty - r * 0.05, r * 1.22, r * 1.18), capelli, capelli, passo=9)
        # la testa
        forma(p, ell(cx, ty, r, r * 1.05), pelle, passo=9)
        for s in (-1, 1):
            if taglio in ('corti',):
                forma(p, ell(cx + s * r * 1.0, ty + r * 0.08, r * 0.17, r * 0.24, 14), pelle, passo=7)
        # la frangia
        fr = ell(cx, ty - r * 0.1, r * 1.02, r * 0.98, 20, math.pi * 1.02, math.pi * 1.98)
        fr += [(cx + r * (0.8 - 0.32 * k), ty - r * (0.42 + 0.16 * (k % 2))) for k in range(6)]
        forma(p, fr, capelli, capelli, passo=8)
        for s in (-1, 1):
            occhio(p, cx + s * r * 0.40, ty + r * 0.02, r * 0.16)
            p.riempi(ell(cx + s * r * 0.58, ty + r * 0.42, r * 0.16, r * 0.11, 12), 'rosa', passo_mm=7)
        if bocca == 'oh':
            forma(p, ell(cx, ty + r * 0.55, r * 0.15, r * 0.20, 14), 'rosso', passo=6)
        elif bocca == 'riso':
            m = ell(cx, ty + r * 0.42, r * 0.38, r * 0.34, 14, 0.05, math.pi - 0.05)
            forma(p, m, 'rosso', larg=11, passo=6)
        else:
            sorriso(p, cx, ty + r * 0.48, r * 0.75)
        # il cappellino di carta a cono, un po' storto, col pompon
        st = rng.uniform(-0.18, 0.18) * r
        punta = (cx + st, ty - r * 2.05)
        cono = [(cx - r * 0.62, ty - r * 0.80), punta, (cx + r * 0.62, ty - r * 0.80), (cx, ty - r * 0.68)]
        forma(p, cono, cappello, passo=8)
        for k in range(3):
            t = 0.22 + 0.24 * k
            larg = r * 0.62 * (1 - t)
            y = ty - r * (0.80 + 1.25 * t)
            if motivo == 'strisce':
                p.linea((cx + st * t - larg, y), (cx + st * t + larg, y - r * 0.05), 'bianco', larg_mm=20)
            else:
                p.riempi(ell(cx + st * t + larg * (0.45 if k % 2 else -0.4), y, r * 0.09, r * 0.09, 10), 'bianco', passo_mm=5)
        forma(p, ell(punta[0], punta[1], r * 0.17, r * 0.17, 14), 'bianco', passo=6)
    return fn


def cartone():
    nomi = ['bambino_%d' % i for i in range(8)]
    G.PPM = 820
    foglio = Image.new('RGB', (2048, 2048), (150, 116, 80))
    dati = []
    for i, nome in enumerate(nomi):
        G.animali.ANIMALI[nome] = (bambino(i), 0.52, 1.10)
        G.SEMI[nome] = 900 + i * 7
        rng = np.random.default_rng(950 + i)
        p, Wt, Ht = G.disegna(nome)
        pts, maschera = G.taglio(p, Wt, Ht, rng)
        im = G.faccia(p, Wt, Ht, maschera, pts, TIPI[i][7], rng, G.SEMI[nome])
        s = min(504.0 / Wt, 1016.0 / Ht)
        im = im.resize((int(Wt * s), int(Ht * s)), Image.LANCZOS)
        ox, oy = (i % 4) * 512 + 4, (i // 4) * 1024 + 4
        foglio.paste(im, (ox, oy))
        base = pts[:, 1].max()
        cx = (pts[:, 0].min() + pts[:, 0].max()) / 2
        dati.append({'contorno': [[round((x - cx) / G.PPM, 4), round((base - y) / G.PPM, 4)] for x, y in pts],
                     'uv': [[round((ox + x * s) / 2048, 5), round((oy + y * s) / 2048, 5)] for x, y in pts]})
        print(nome, TIPI[i][7], len(pts), 'punti, alto %.2f m' % ((base - pts[:, 1].min()) / G.PPM))
    foglio.save(os.path.join(USCITA, 'cartone.jpg'), quality=90)
    with open(os.path.join(USCITA, 'cartone.json'), 'w') as f:
        json.dump(dati, f, separators=(',', ':'))


def fondale():
    """La nave allegra su un mare di pastello, su sei lenzuola cucite insieme."""
    from motivi import onde
    from pastello import Pastello, rumore
    W, H = 2048, 1024
    rng = np.random.default_rng(77)
    p = Pastello(W, H, 77, mm=7.5)

    def forma(p, pts, colore, bordo='nero', larg=80, passo=55):
        p.riempi(pts, colore, larg_mm=95, passo_mm=passo)
        p.tratto(list(pts) + [pts[0]], bordo, larg_mm=larg)
    # il sole, le nuvole
    p.sagome = []
    forma(p, ell(330, 230, 120, 120), 'giallo', 'arancio', larg=60, passo=55)
    for k in range(14):
        a = 2 * math.pi * k / 14
        p.linea((330 + 150 * math.cos(a), 230 + 150 * math.sin(a)), (330 + 215 * math.cos(a), 230 + 215 * math.sin(a)), 'arancio', larg_mm=70)
    for x, y in ((820, 170), (1620, 230)):
        for dx, r in ((-80, 55), (0, 80), (85, 60)):
            p.ovale(x + dx, y, r, r * 0.72, 'azzurro', larg_mm=70)
    # la nave: scafo rosso, ponti bianchi, tre fumaioli, gli oblò, uno scivolo giallo
    scafo = [(420, 610), (1720, 590), (1600, 800), (560, 810)]
    forma(p, scafo, 'rosso', larg=90, passo=60)
    forma(p, [(600, 600), (600, 480), (1500, 470), (1540, 596)], 'bianco', larg=80, passo=60)
    forma(p, [(720, 476), (720, 380), (1360, 372), (1380, 470)], 'bianco', larg=80, passo=60)
    for x, c in ((840, 'giallo'), (1020, 'blu'), (1200, 'verde')):
        forma(p, [(x, 376), (x + 8, 250), (x + 92, 248), (x + 100, 374)], c, larg=80, passo=55)
        p.ovale(x + 70, 190, 40, 28, 'viola', larg_mm=60)
    for k in range(9):
        p.ovale(690 + k * 98, 545, 26, 26, 'blu', larg_mm=70)
    p.riempi([(0, 815), (W, 815), (W, H), (0, H)], 'blu', larg_mm=95, passo_mm=80)
    p.tratto([(1360, 400), (1500, 430), (1420, 520), (1580, 560), (1700, 700), (1790, 820)], 'giallo', larg_mm=170)
    for k in range(4):
        onde(p, -20, W + 20, 800 + k * 52, 20, ['blu', 'azzurro', 'blu', 'azzurro'][k], righe=1)
        onde(p, -20, W + 20, 814 + k * 52, 20, 'blu', righe=1)
    cera = np.asarray(p.finisci(bagnato=0.25, sbiadito=0.12), np.float32) / 255.0
    # le lenzuola: sei teli, ognuno col suo bianco, le cuciture grosse e storte, le pieghe, l'acqua che sale dal fondo
    tela = np.ones((H, W, 3), np.float32) * np.array([0.80, 0.77, 0.69], np.float32)
    for i in range(3):
        for j in range(2):
            x0, x1 = i * W // 3, (i + 1) * W // 3
            y0, y1 = j * H // 2, (j + 1) * H // 2
            tela[y0:y1, x0:x1] *= np.array([1, 0.985, 0.95]) * rng.uniform(0.86, 1.0)
    tela *= (0.88 + 0.16 * rumore((H, W), 5, 7))[..., None]
    a = cera[..., 3:4]
    rgb = tela * (1 - a * 0.92) + cera[..., :3] * a * 0.92 * (0.85 + 0.15 * tela)
    filo = np.zeros((H, W), np.uint8)
    ombra = np.zeros((H, W), np.uint8)
    for x in (W // 3, 2 * W // 3):
        for y in range(6, H, 26):
            cv2.line(filo, (int(x - 9 + rng.normal(0, 2)), y), (int(x + 9 + rng.normal(0, 2)), y + 9), 255, 3)
        cv2.line(ombra, (x, 0), (x, H), 255, 5)
    for x in range(6, W, 26):
        cv2.line(filo, (x, int(H // 2 - 9 + rng.normal(0, 2))), (x + 9, int(H // 2 + 9 + rng.normal(0, 2))), 255, 3)
    cv2.line(ombra, (0, H // 2), (W, H // 2), 255, 5)
    o = cv2.GaussianBlur(ombra, (9, 9), 0)[..., None] / 255.0
    rgb = rgb * (1 - o * 0.6)
    f = cv2.GaussianBlur(filo, (3, 3), 0)[..., None] / 255.0
    rgb = rgb * (1 - f) + np.array([0.45, 0.07, 0.08]) * f
    marea = H - 120 + 26 * np.sin(np.arange(W) / 170.0) + 20 * rumore((1, W), 8, 20)[0]
    sotto = np.clip((np.arange(H)[:, None] - marea[None, :]) / 14, 0, 1)[..., None]
    rgb *= 1 - sotto * np.array([0.42, 0.50, 0.58])
    Image.fromarray((np.clip(rgb, 0, 1) * 255).astype(np.uint8)).save(os.path.join(USCITA, 'fondale.jpg'), quality=90)
    print('fondale fatto')


if __name__ == '__main__':
    if '--fondale' not in sys.argv:
        cartone()
    fondale()
