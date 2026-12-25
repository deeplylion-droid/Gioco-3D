"""Le uniche parole scritte dai bambini: «FINE DEL CAPITOLO 1» (e in inglese), in arancione, storte, a mano (interfaccia 7).
Ogni lettera è fatta di tratti, in ordine, con le stesse tre mani e la mappa del tempo delle icone (disegna_icone.py): così
DisegnoPastello la scrive lettera per lettera. Escono in godot/assets/ui/icone/: fine_it.png, fine_en.png e i loro vivi.
Uso: /home/user/tools/blender-venv/bin/python assets_src/schermo/disegna_scritte.py [anteprima.jpg]
"""
import math
import os
import random
import sys

import numpy as np
from PIL import Image

import disegna_icone as di

arco = di.arco
# (0..1 in larghezza e altezza della lettera, y in giù)
L = {
    "F": [[(0.1, 1), (0.1, 0)], [(0.1, 0), (0.85, 0.02)], [(0.1, 0.48), (0.65, 0.46)]],
    "I": [[(0.5, 0), (0.5, 1)]],
    "N": [[(0.08, 1), (0.08, 0)], [(0.08, 0), (0.9, 1)], [(0.9, 1), (0.9, 0)]],
    "E": [[(0.85, 0), (0.1, 0.02), (0.1, 1), (0.88, 0.97)], [(0.1, 0.5), (0.7, 0.47)]],
    "D": [[(0.1, 0), (0.1, 1)], [(0.1, 0)] + arco(0.18, 0.5, 0.72, -80, 80, 14, ry=0.49) + [(0.1, 1)]],
    "L": [[(0.12, 0), (0.12, 1), (0.85, 0.98)]],
    "C": [arco(0.55, 0.5, 0.45, -48, -312, 18, ry=0.5)],
    "A": [[(0.02, 1), (0.48, 0)], [(0.48, 0), (0.95, 1)], [(0.2, 0.64), (0.78, 0.62)]],
    "P": [[(0.12, 1), (0.12, 0)], [(0.12, 0)] + arco(0.2, 0.27, 0.58, -78, 78, 12, ry=0.27) + [(0.12, 0.55)]],
    "T": [[(0.0, 0.02), (1.0, 0)], [(0.5, 0), (0.48, 1)]],
    "O": [arco(0.5, 0.5, 0.46, -100, 268, 26, ry=0.5)],
    "R": [[(0.12, 1), (0.12, 0)], [(0.12, 0)] + arco(0.2, 0.27, 0.55, -78, 78, 12, ry=0.27) + [(0.12, 0.55)], [(0.3, 0.55), (0.9, 1)]],
    "H": [[(0.1, 0), (0.1, 1)], [(0.88, 0), (0.88, 1)], [(0.1, 0.5), (0.88, 0.48)]],
    "1": [[(0.2, 0.22), (0.55, 0), (0.55, 1)]],
}
LARGO = {"I": 0.35, "1": 0.55, "L": 0.8, "E": 0.82, "F": 0.82, "T": 0.95, "O": 1.05, "C": 0.95, "D": 0.98}
W, H = 1536, 512


def scritta(righe, seme, variante):
    di.VARIANTE = variante
    r = random.Random(seme)          # (le stesse storture nelle tre mani)
    rgb = np.zeros((H, W, 4), np.float32)
    quando = np.zeros((H, W), np.float32)
    lettere = []
    for j, riga in enumerate(righe):
        larg = sum(LARGO.get(c, 0.9) + 0.30 if c != " " else 0.62 for c in riga)
        alt = 150 if len(righe) > 1 else 200
        passo = min(alt * 0.82, (W - 120) / larg)
        x = 60 + 26 * j
        for c in riga:
            if c == " ":
                x += 0.62 * passo
                continue
            w = LARGO.get(c, 0.9) * passo
            lettere.append((c, x, 60 + j * 232 + r.uniform(-14, 14) + 10 * math.sin(x * 0.006), w, alt * r.uniform(0.92, 1.12), r.uniform(-0.09, 0.09)))
            x += w + 0.30 * passo
    for i, (c, x, y, w, h, ang) in enumerate(lettere):
        f = di.Foglio(200 + i + seme)
        lato = max(w, h) + 70
        for tr in L[c]:
            pts = []
            for px, py in tr:
                qx, qy = (px - 0.5) * w, (py - 0.5) * h
                rx, ry = qx * math.cos(ang) - qy * math.sin(ang), qx * math.sin(ang) + qy * math.cos(ang)
                pts.append((0.5 + rx / lato, 0.5 + ry / lato))
            f.tratto(pts, di.ARANCIO, spessore=22 * 512 / lato, passate=3)
        n = int(lato)
        a = f.alfa[..., None]
        col = np.where(a > 1e-4, f.rgb / np.maximum(a, 1e-4), 0)
        im = np.asarray(Image.fromarray((np.clip(np.dstack([col * a, a]), 0, 1) * 255).astype(np.uint8), "RGBA").resize((n, n), Image.LANCZOS)).astype(np.float32) / 255
        from scipy import ndimage
        iy, ix = ndimage.distance_transform_edt(f.quando < 0, return_distances=False, return_indices=True)
        q = np.asarray(Image.fromarray((f.quando[iy, ix] / max(f.passo, 1) * 255).astype(np.uint8)).resize((n, n))).astype(np.float32) / 255
        x0, y0 = int(x + w / 2 - n / 2), int(y + h / 2 - n / 2)
        sx, sy = max(0, -x0), max(0, -y0)
        ex, ey = min(n, W - x0), min(n, H - y0)
        d = rgb[y0 + sy:y0 + ey, x0 + sx:x0 + ex]
        s = im[sy:ey, sx:ex]
        k = s[..., 3:4]
        d[...] = s + d * (1 - k)
        z = quando[y0 + sy:y0 + ey, x0 + sx:x0 + ex]
        m = s[..., 3] > 0.02
        z[m] = ((i + q[sy:ey, sx:ex]) / len(lettere))[m]
    a = rgb[..., 3:4]
    out = np.dstack([np.where(a > 1e-4, rgb[..., :3] / np.maximum(a, 1e-4), 0), a])
    di.VARIANTE = 0
    return Image.fromarray((np.clip(out, 0, 1) * 255).astype(np.uint8), "RGBA"), quando


if __name__ == "__main__":
    fogli = []
    for nome, righe in (("fine_it", ["FINE DEL", "CAPITOLO 1"]), ("fine_en", ["END OF", "CHAPTER 1"])):
        for v in (0, 1, 2):
            im, q = scritta(righe, 7, v)
            if v == 0:
                im.save(os.path.join(di.FUORI, nome + ".png"))
                from scipy import ndimage
                iy, ix = ndimage.distance_transform_edt(q <= 0, return_distances=False, return_indices=True)
                Image.fromarray((np.clip(q[iy, ix], 0, 1) * 255).astype(np.uint8), "L").resize((W * 3 // 8, H * 3 // 8), Image.LANCZOS).save(os.path.join(di.VIVI, nome + "_tempo.png"))
                fogli.append(im)
            else:
                im.resize((W * 3 // 8, H * 3 // 8), Image.LANCZOS).save(os.path.join(di.VIVI, nome + "_" + "abc"[v] + ".png"))
    if len(sys.argv) > 1:
        w = Image.new("RGB", (W, H * 2), (4, 4, 5))
        for i, im in enumerate(fogli):
            w.paste(im, (0, H * i), im)
        w.resize((W // 2, H)).save(sys.argv[1], quality=88)
