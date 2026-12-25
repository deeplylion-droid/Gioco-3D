#!/usr/bin/env python3
"""Scheda della finitura per uno scatto (post_camera). Uso: scheda_immagine.py scatto.png [altri...]
Le classi di luce (C, L, B, N) le misura luce con misura_luce.py; qui c'e' quello che dipende da curva, lente e fuoco."""
import sys
import numpy as np
from PIL import Image

LUMA = np.array([0.2126, 0.7152, 0.0722])


def misura(im):
    a = np.asarray(im.convert("RGB")).astype(np.float64)
    lum, mx, mn = a @ LUMA, a.max(2), a.min(2)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    k = {}
    k["morto"] = (mx < 2).mean() * 100                      # pixel senza niente dentro
    n = np.bincount(np.clip(np.rint(lum), 0, 255).astype(int).ravel(), minlength=256) / lum.size
    k["livelli"] = int((n[:32] >= 0.002).sum())            # quanti toni diversi vivono sotto 32/255 (almeno lo 0,2% dei pixel l'uno)
    k["p99"] = np.percentile(lum, 99)
    k["bruciato"] = (mn > 250).mean() * 100
    lap = np.abs(4 * lum[1:-1, 1:-1] - lum[:-2, 1:-1] - lum[2:, 1:-1] - lum[1:-1, :-2] - lum[1:-1, 2:])
    k["dettaglio"] = np.percentile(lap / (lum[1:-1, 1:-1] + 4.0), 90)   # nitidezza relativa alla luce: vale anche al buio
    acceso = mx > 24
    k["solo_rosso"] = ((r > 24) & (g < 0.25 * r) & (b < 0.25 * r)).sum() / max(acceso.sum(), 1) * 100
    return k


if __name__ == "__main__":
    for f in sys.argv[1:]:
        k = misura(Image.open(f))
        print("%-44s" % f.split("/")[-1], "  ".join("%s %.1f" % (n, v) for n, v in k.items()))
