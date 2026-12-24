"""Conta in quanti pezzi è rotto il riflesso delle lampade in uno scatto, anche in scala di grigi.
Uso: conta_lampade_riflesse.py x0,y0,x1,y1 scatto...   (il riquadro del riflesso, in frazioni dello schermo)
Calma: molti pezzi, nessuno che pesa più di metà. Fiato trattenuto: pochi, e uno pesa quasi tutto."""
import sys
import numpy as np
from PIL import Image
from scipy import ndimage

box = [float(a) for a in sys.argv[1].split(",")]
for p in sys.argv[2:]:
    im = Image.open(p).convert("L")
    w, h = im.size
    z = np.asarray(im.crop((int(box[0] * w), int(box[1] * h), int(box[2] * w), int(box[3] * h)))).astype(np.float32)
    z = np.clip(z - ndimage.uniform_filter(z, int(w * 0.09)), 0, None)   # toglie il chiarore largo del volume
    picco = float(np.percentile(z, 99.7))
    segni, n = ndimage.label(z > picco * 0.4)
    luce = np.sort(ndimage.sum(z, segni, range(1, n + 1)))[::-1] if n else np.array([0.0])
    grandi = luce[luce > luce.sum() * 0.01]
    print(f"{p.split('/')[-1]}: pezzi {len(grandi)}, il più grande {100 * luce[0] / max(luce.sum(), 1e-6):.0f}%, picco {picco:.0f}")
