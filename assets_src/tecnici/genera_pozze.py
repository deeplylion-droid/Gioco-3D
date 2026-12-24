#!/usr/bin/env python3
"""La maschera delle pozze d'acqua di camera delle onde e sala pompe (piastrelle.gdshader, maschera_pozze): pozze vere,
dove l'acqua cade o cola, al posto delle chiazze a leopardo del rumore. Coordinate locali di Tecnici (x, z); nella
maschera la u è il mondo x = -z, la v il mondo z = x + 1,36.
Uso: python assets_src/tecnici/genera_pozze.py -> godot/assets/ambienti_tecnici/texture/pozze_tecnici.png"""
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, zoom
PASSO = 0.025
X0, X1, Z0, Z1 = -0.5, 46.5, -8.5, 4.5          # tutta la zona, locale
W, H = round((Z1 - Z0) / PASSO), round((X1 - X0) / PASSO)
rng = np.random.default_rng(12)
# (x, z, raggio lungo x, raggio lungo z, forza)
POZZE = [
    # sala pompe: sotto la goccia del cavedio attorno alla vasca, sotto le perdite delle pompe, lungo la canaletta
    (33.6, 0.5, .5, 1.5, 1), (39.5, 0.4, .55, 1.6, 1), (40.4, -1.2, 1.3, .7, 1), (36.4, -1.5, 1.9, .5, .95),
    (31.6, -1.9, 1.3, .6, .95), (43.6, -0.2, .7, 1.0, .9), (29.6, 1.7, .9, .7, .95), (38.6, 3.1, 1.3, .4, .85),
    (44.6, 2.2, .5, .45, .8), (30.2, -5.8, .6, 1.2, .9), (42.6, -6.4, 1.6, .7, .9),
    # camera delle onde: la canaletta davanti alle nicchie trabocca, sotto le bocchette
    (3.2, .9, .8, .5, .9), (6.4, 1.2, 1.0, .45, .95), (9.7, -.5, 1.2, .5, .95), (13.6, .9, 1.1, .6, .95), (18.9, .4, .7, 1.0, .9),
    (22.2, -.7, .8, .6, .9), (26.4, .3, .9, .5, .9),
]
def rumore(sigma, seme):
    r = np.random.default_rng(seme).random((H, W)).astype(np.float32)
    g = gaussian_filter(r, sigma, mode='wrap'); g -= g.mean(); return g / g.std()
n1, n2 = rumore(14, 1), rumore(4, 2)
z = Z1 - (np.arange(W) + .5) * PASSO              # u cresce col mondo x = -z
x = X0 + (np.arange(H) + .5) * PASSO
ZZ, XX = np.meshgrid(z, x)
campo = np.full((H, W), -9.0, np.float32)
for px, pz, rx, rz, f in POZZE:
    d = 1 - np.sqrt(((XX - px) / rx) ** 2 + ((ZZ - pz) / rz) ** 2)
    campo = np.maximum(campo, d + (f - 1))
campo = campo + n1 * .13 + n2 * .035               # bordi mangiati, qualche isola asciutta
m = np.clip((campo + .02) / .07, 0, 1)
img = Image.fromarray((m * 255).astype(np.uint8), 'L')
img.save('godot/assets/ambienti_tecnici/texture/pozze_tecnici.png', optimize=True)
print(img.size, 'coperto', round(float((m > .5).mean()), 3), 'rettangolo mondo', (-Z1, X0 + 1.36, Z1 - Z0, X1 - X0))
