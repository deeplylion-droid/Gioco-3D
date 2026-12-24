#!/usr/bin/env python3
"""I fili di lei: non un'infezione, una pettinatura. Ciocche che salgono dall'acqua, parallele, alla stessa distanza, che si
intrecciano a due a due con pazienza; ogni tanto un punto di cucito le tiene insieme, coi suoi grani in fila. 1024 px = 1,2 m,
piastrellabile; il verso e' v (in su sui muri). r profilo, g velo fra i fili, b grani.
    blender-venv/bin/python assets_src/superfici/genera_fili.py <cartella>      -> M_fili.png
"""
import sys
import numpy as np
from PIL import Image
N = 1024
r = np.random.default_rng(11)
y = np.arange(N)
t = 2 * np.pi * y / N
prof, dist, grani = np.zeros((N, N)), np.full((N, N), 60.0), np.zeros((N, N))
X = np.arange(N)[None, :]


def ciocca(cx, raggio):
    """cx: posizione per riga; raggio per riga (px)."""
    d = np.abs((X - cx[:, None] + N / 2) % N - N / 2)
    h = np.sqrt(np.clip(1 - (d / raggio[:, None]) ** 2, 0, 1)) * (raggio[:, None] / 8.0) ** .6
    np.maximum(prof, h, out=prof)
    np.minimum(dist, d - raggio[:, None], out=dist)


def onda(amp, ks=(1, 2, 3)):
    return sum(amp / k * np.sin(k * t + r.uniform(0, 6.28)) for k in ks)


GRUPPI = 7
largo = onda(26)                               # tutte seguono la stessa corrente
for g in range(GRUPPI):
    base = (g + .5) * N / GRUPPI + r.uniform(-14, 14) + largo + onda(9)
    giri = r.integers(3, 6)
    f = r.uniform(0, 6.28)
    for k in range(3):                          # la treccia: tre fili che si passano davanti
        a = giri * t + f + k * 2 * np.pi / 3
        ciocca(base + 11 * np.sin(a), 4.6 + 1.6 * np.cos(a) + .5 * np.sin(5 * t + k))
    for k in range(4):                          # i capelli sciolti accanto, sottili e pettinati
        lato = (-1) ** k * (22 + 9 * (k // 2) + r.uniform(-3, 3))
        ciocca(base + lato + onda(5, (1, 2, 4)), 1.5 + .5 * np.sin(2 * t + k * 1.7))
    for m in range(5):                          # il punto di cucito: un arco verso la ciocca accanto
        y0 = (m + .5 + .16 * r.uniform(-1, 1)) * N / 5 + (g % 2) * N / 10
        lung = N / GRUPPI
        for s in np.linspace(0, 1, 260):
            i = int(y0 + 13 * np.sin(np.pi * s)) % N
            cx = (base[i] + lung * s) % N
            R = 1.9
            for di in range(-4, 5):
                ii = (i + di) % N
                dx = np.arange(int(cx) - 4, int(cx) + 5)
                d = np.hypot(dx - cx, di)
                np.maximum.at(prof, (np.full(len(dx), ii), dx % N), np.sqrt(np.clip(1 - (d / R) ** 2, 0, 1)) * .45)
                np.minimum.at(dist, (np.full(len(dx), ii), dx % N), d - R)
        for s in (.2, .35, .5, .65, .8):        # cinque grani in fila, come una collana
            i, cx, R = int(y0 + 13 * np.sin(np.pi * s)), base[int(y0) % N] + lung * s, 4.4
            q = np.arange(-7, 8)
            gx, gy = np.meshgrid(q, q)
            np.maximum.at(grani, ((i + gy) % N, (int(cx) + gx) % N), np.sqrt(np.clip(1 - (np.hypot(gx, gy) / R) ** 2, 0, 1)))
alone = np.clip(1 - np.maximum(dist, 0) / 26.0, 0, 1) ** 2
im = np.dstack([np.clip(prof, 0, 1), alone, grani])
Image.fromarray((im * 255 + .5).astype('uint8'), 'RGB').save(sys.argv[1] + '/M_fili.png')
print('coperto dai fili', round(float((prof > .05).mean()), 3))
