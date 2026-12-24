import sys, importlib.util
import numpy as np
from PIL import Image
sp = importlib.util.spec_from_file_location("c", sys.argv[1]); c = importlib.util.module_from_spec(sp); sp.loader.exec_module(c)
box = [float(a) for a in sys.argv[2].split(",")]
for p in sys.argv[3:]:
    im = np.asarray(Image.open(p).convert("RGB")).astype(np.float32); h, w = im.shape[:2]
    x0, y0, x1, y1 = [int(a * b) for a, b in zip(box, (w, h, w, h))]
    z = im[y0:y1, x0:x1]; r = np.clip(z[..., 0] - np.maximum(z[..., 1], z[..., 2]), 0, None)
    pk = float(np.percentile(r, 99.8)); aree = sorted([a for a in c.componenti(r > pk * 0.35) if a >= 5], reverse=True)
    tot = sum(aree) or 1
    print(p.split("/")[-1], "macchie", len(aree), "la piu' grande %.0f%%" % (100 * (aree[0] if aree else 0) / tot), "picco %.0f" % pk, aree[:8])
