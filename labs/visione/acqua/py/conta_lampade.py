# Quante macchie di luce ha il riflesso? Calma: tante. Fiato: una. Si conta sulla forma, non sul colore.
import sys
import numpy as np
from PIL import Image
def componenti(b):
    h, w = b.shape; lab = np.zeros((h, w), np.int32); aree = []; k = 0
    for y in range(h):
        for x in range(w):
            if b[y, x] and not lab[y, x]:
                k += 1; pila = [(y, x)]; lab[y, x] = k; n = 0
                while pila:
                    a, c = pila.pop(); n += 1
                    for dy in (-1, 0, 1):
                        for dx in (-1, 0, 1):
                            yy, xx = a + dy, c + dx
                            if 0 <= yy < h and 0 <= xx < w and b[yy, xx] and not lab[yy, xx]:
                                lab[yy, xx] = k; pila.append((yy, xx))
                aree.append(n)
    return aree
def conta(p, box):
    im = np.asarray(Image.open(p).convert("RGB")).astype(np.float32)
    h, w = im.shape[:2]; m = im.max(axis=2)
    x0, y0, x1, y1 = [int(a * b) for a, b in zip(box, (w, h, w, h))]
    m = m[y0:y1, x0:x1]
    picco = float(np.percentile(m, 99.7)); sog = max(28.0, picco * 0.5)
    aree = sorted([a for a in componenti(m > sog) if a >= max(4, m.size * 2e-5)], reverse=True)
    tot = sum(aree) or 1
    return "macchie %d  la piu' grande %.0f%% del totale  picco %.0f  aree %s" % (len(aree), 100.0 * (aree[0] if aree else 0) / tot, picco, aree[:6])
if __name__ == "__main__":
    box = [float(a) for a in sys.argv[1].split(",")]
    for p in sys.argv[2:]:
        print(p.split("/")[-1], conta(p, box))
