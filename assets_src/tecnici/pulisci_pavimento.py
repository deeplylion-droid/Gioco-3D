#!/usr/bin/env python3
"""Il pavimento della sala pompe senza le finte pozze dipinte nel colore (le chiazze a leopardo): si toglie solo la
parte lenta della luminosità, restano piastrelle, ruggine e sporco fine. Le pozze vere le mette la maschera.
E la rete delle onde per il proiettore rosa, da una fetta delle caustiche dell'acqua.
Uso: blender-venv/bin/python assets_src/tecnici/pulisci_pavimento.py"""
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter
D = 'godot/assets/ambienti_tecnici/texture/'
a = np.asarray(Image.open(D + 'pavimento_sporco_Color.jpg').convert('RGB'), float) / 255
S = a.shape[0]
l = a.mean(2); piano = np.stack([gaussian_filter(a[..., k], S * .045, mode='wrap') for k in range(3)], -1)
b = a / np.clip(piano, .02, 1) * np.array([.300, .305, .292])
r = np.random.default_rng(4)
n = gaussian_filter(r.random((S, S)), S * .012, mode='wrap'); n = (n - n.mean()) / n.std()
b *= (1 + .05 * n)[..., None]
Image.fromarray((np.clip(b, 0, 1) * 255).astype(np.uint8)).save(D + 'pavimento_pulito_Color.jpg', quality=92)
print('prima', l.std().round(3), 'dopo', b.mean(2).std().round(3))
c = Image.open('godot/addons/acqua/textures/caustics_3d.png').convert('L').crop((256 * 3, 256 * 2, 256 * 4, 256 * 3))
c = np.asarray(Image.fromarray(np.tile(np.asarray(c), (2, 2))).resize((512, 512), Image.BICUBIC), float) / 255
c = gaussian_filter(c, 1.2, mode='wrap'); c = np.clip((c - np.percentile(c, 20)) / (np.percentile(c, 99.3) - np.percentile(c, 20)), 0, 1)
y, x = np.mgrid[-1:1:512j, -1:1:512j]; q = np.hypot(x, y)
v = np.clip((1.0 - q) / .35, 0, 1); v = v * v * (3 - 2 * v)
Image.fromarray(((.60 + .40 * c ** 1.1) * v * 255).astype(np.uint8)).save('godot/assets/tecnici/cuore/rete_onde.png', optimize=True)
