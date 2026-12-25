"""La mappa delle crepe sul viso di lei (medusa_crepe.png), vista dall'asse dell'occhio: il centro è l'iride, il raggio è l'angolo
(0..2,3 radianti) intorno al centro della testa. Rami veri, a raggiera dall'orbita, che si biforcano: niente celle chiuse, niente segni.
  R distanza dalla crepa più vicina (0..24 mm)   G quando si apre quel punto (0..1, contro «crepe»: le crepe CRESCONO dall'orbita)
  B quanto è larga lì                            A distanza dalla ragnatela sottile della vernice (0..6 mm)
Uso: blender-venv/bin/python tools/blender/medusa_crepe.py uscita.png
"""
import sys

import cv2
import numpy as np

N, ANG, RAGGIO = 1024, 2.3, 0.30       # pixel, radianti dal centro al bordo, metri (raggio della testa)
S = 4                                   # si disegna più grande
rng = np.random.default_rng(1997)
M = N * S
pixel = lambda a, t: ((np.array([np.cos(a), np.sin(a)]) * t / ANG * 0.5 + 0.5) * M)
rami = []                               # (punti in pixel, crescita, larghezza)


def ramo(a, t, verso, lungo, da, largo, livello):
    """Cammina dall'orbita all'indietro: a azimut, t angolo; verso: quanto piega di lato."""
    p, g, w = [pixel(a, t)], [da], [largo]
    fatti, curva = 0.0, 0.0
    while fatti < lungo and t < ANG * 0.97:
        passo = rng.uniform(0.022, 0.075)
        curva = 0.55 * curva + rng.normal() * 0.27
        d = verso + curva
        t += passo * np.cos(d)
        a += passo * np.sin(d) / max(np.sin(min(t, 1.6)), 0.4)
        fatti += passo
        k = min(fatti / lungo, 1.0)
        p.append(pixel(a, t))
        g.append(da + (0.98 - da) * k ** 0.85 * (0.75 if livello == 0 else 0.9))
        w.append(largo * (1 - k) ** 0.8)
        if livello < 3 and rng.random() < (0.26, 0.15, 0.07)[livello] and 0.05 < k < 0.8:
            lato = rng.choice([-1, 1])
            ramo(a, t, verso + curva + lato * rng.uniform(0.5, 1.15), lungo * (1 - k) * rng.uniform(0.35, 0.8), g[-1] + 0.03, w[-1] * 0.62, livello + 1)
            curva -= lato * 0.25
    rami.append((np.array(p), np.array(g), np.array(w)))


quanti = 15
azimut = (np.arange(quanti) + rng.uniform(-0.36, 0.36, quanti)) / quanti * 2 * np.pi
ordine = rng.permutation(quanti)
for i, a in enumerate(azimut):
    presto = ordine[i] / quanti
    ramo(a, 0.40, rng.normal() * 0.15, rng.uniform(0.60, 1.00) + 0.95 * (1 - presto) ** 2, 0.06 + 0.62 * presto, rng.uniform(0.55, 1.0) * (1 - 0.35 * presto), 0)

vuoto = np.full((M, M), 255, np.uint8)
cresce = np.zeros((M, M), np.float32)
larga = np.zeros((M, M), np.float32)
for p, g, w in rami:
    for k in range(len(p) - 1):
        a, b = tuple(np.round(p[k]).astype(int).tolist()), tuple(np.round(p[k + 1]).astype(int).tolist())
        cv2.line(vuoto, a, b, 0, 1)
        cv2.line(cresce, a, b, float(min(g[k], 1)), 2)
        cv2.line(larga, a, b, float(w[k]), 2)
dist, et = cv2.distanceTransformWithLabels(vuoto, cv2.DIST_L2, 5, labelType=cv2.DIST_LABEL_PIXEL)
yy, xx = np.where(vuoto == 0)
tab = np.zeros((et.max() + 1, 2), np.float32)
tab[et[yy, xx]] = np.stack([cresce[yy, xx], larga[yy, xx]], 1)
campo = tab[et]
mm = 2 * ANG * RAGGIO / M * 1000        # millimetri per pixel

# la ragnatela della vernice: i bordi di celle piccole e irregolari
pt = rng.random((5200, 2)) * M
semi = np.full((M, M), 255, np.uint8)
semi[pt[:, 1].astype(int), pt[:, 0].astype(int)] = 0
_, ce = cv2.distanceTransformWithLabels(semi, cv2.DIST_L2, 5, labelType=cv2.DIST_LABEL_PIXEL)
bordo = np.full((M, M), 255, np.uint8)
bordo[:, 1:][ce[:, 1:] != ce[:, :-1]] = 0
bordo[1:][ce[1:] != ce[:-1]] = 0
fine = cv2.distanceTransform(bordo, cv2.DIST_L2, 5)

giu = lambda x: cv2.resize(x.astype(np.float32), (N, N), interpolation=cv2.INTER_AREA)
R, G, B, A = np.clip(giu(dist * mm) / 24, 0, 1), giu(campo[..., 0]), giu(campo[..., 1]), np.clip(giu(fine * mm) / 6, 0, 1)
cv2.imwrite(sys.argv[1], (np.stack([B, G, R, A], -1) * 255).round().astype(np.uint8))
print('rami', len(rami))
