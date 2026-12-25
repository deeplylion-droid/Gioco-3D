"""Le facce dei grandi di asciugamano: due sorrisi a pastello, disegnati da chi non li ha più visti (sfondo trasparente).
Uso: /home/user/tools/blender-venv/bin/python assets_src/interni/facce.py"""
import math, os
import numpy as np, cv2
QUI = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(QUI, '../../godot/assets/interni/texture')
N = 512


def tratto(im, pts, col, w, seme):
    """Una linea di pastello a cera: spezzata col tremolio, bordo granuloso, la mano ripassa due volte."""
    r = np.random.default_rng(seme)
    P = np.array(pts, float)
    for giro in range(2):
        q = P + r.normal(0, 2.2, P.shape)
        fitto = np.concatenate([np.linspace(a, b, 24, endpoint=False) for a, b in zip(q, q[1:])] + [q[-1:]])
        fitto = cv2.GaussianBlur(fitto.astype(np.float32), (1, 9), 2.2)
        m = np.zeros((N, N), np.float32)
        for (a, b) in zip(fitto, fitto[1:]):
            cv2.line(m, tuple(int(v) for v in a), tuple(int(v) for v in b), 1.0, int(w * r.uniform(0.85, 1.15)), cv2.LINE_AA)
        g = cv2.resize(r.random((N // 2, N // 2)).astype(np.float32), (N, N), interpolation=cv2.INTER_LINEAR)
        g = 0.6 * g + 0.4 * r.random((N, N)).astype(np.float32)
        a = np.clip(m * (g * 2.2 - 0.35), 0, 1) * 0.92
        for k in range(3):
            im[..., k] = im[..., k] * (1 - a) + col[k] * a
        im[..., 3] = 1 - (1 - im[..., 3]) * (1 - a)


def arco(cx, cy, rx, ry, a0, a1, n=14):
    return [(cx + rx * math.cos(math.radians(a0 + (a1 - a0) * i / n)), cy + ry * math.sin(math.radians(a0 + (a1 - a0) * i / n))) for i in range(n + 1)]


def salva(im, nome):
    a = im[..., 3:4]
    rgb = np.where(a > 0.01, im[..., :3] / np.maximum(a, 0.01), im[..., :3])
    out = np.dstack([np.clip(rgb[..., ::-1], 0, 1), a]) * 255
    cv2.imwrite(os.path.join(OUT, nome), out.astype(np.uint8))


NERO, ROSSO, BLU, ROSA, MARR = (.09, .07, .07), (.74, .10, .09), (.13, .27, .62), (.93, .48, .55), (.30, .17, .09)
# lui: gli occhi chiusi di chi dorme (due archi), i baffi, un sorriso troppo largo che sale fin quasi agli occhi
im = np.zeros((N, N, 4), np.float32)
tratto(im, arco(165, 205, 44, 26, 15, 165), NERO, 11, 1); tratto(im, arco(347, 212, 42, 24, 12, 168), NERO, 11, 2)
tratto(im, arco(256, 285, 150, 118, 8, 172, 20), ROSSO, 13, 3)
for i, x in enumerate(range(196, 320, 20)):
    tratto(im, [(x, 296 + 4 * math.sin(i)), (x - 12, 322)], MARR, 9, 10 + i)
tratto(im, [(255, 235), (246, 268), (264, 272)], NERO, 8, 4)
for k in range(3):
    tratto(im, [(125 + 8 * k, 152 - 6 * k), (196, 146 - 5 * k)], MARR, 8, 30 + k); tratto(im, [(312, 148 - 5 * k), (384 - 7 * k, 158 - 6 * k)], MARR, 8, 40 + k)
salva(im, 'faccia_lui.png')
# lei: le ciglia, le guance rosa, la bocca a cuore larga quanto il viso
im = np.zeros((N, N, 4), np.float32)
for cx, cy, s in ((168, 215, 1), (345, 209, 2)):
    tratto(im, arco(cx, cy, 42, 25, 12, 168), NERO, 10, s)
    for j, a in enumerate((25, 60, 95, 130, 160)):
        x, y = cx + 42 * math.cos(math.radians(a)), cy + 25 * math.sin(math.radians(a))
        tratto(im, [(x, y), (x + 16 * math.cos(math.radians(a)), y + 20 * math.sin(math.radians(a)))], NERO, 6, 50 + j + 10 * s)
for cx in (112, 402):
    tratto(im, [(cx + (18 - k * 0.9) * math.cos(k * 0.9), 300 + (18 - k * 0.9) * math.sin(k * 0.9)) for k in range(18)], ROSA, 13, cx)
tratto(im, arco(256, 296, 122, 92, 10, 170, 18), ROSSO, 15, 6)
tratto(im, [(134, 306), (200, 316), (256, 300), (312, 316), (378, 304)], ROSSO, 12, 7)
tratto(im, [(256, 240), (250, 268), (262, 272)], NERO, 7, 8)
salva(im, 'faccia_lei.png')
