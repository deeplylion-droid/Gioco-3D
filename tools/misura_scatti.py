"""La regola di luce degli interni (docs/visione/reparti/interni.md, intervento 3), misurata su uno scatto:
meno del 35% dei punti sotto 8 su 255, rosso puro sotto il 25%, almeno due tinte; e il dettaglio medio (gradiente) almeno 2.
Uso: python tools/misura_scatti.py scatto.jpg [...]"""
import sys
import numpy as np
from PIL import Image

for f in sys.argv[1:]:
    a = np.asarray(Image.open(f).convert('RGB'), np.float32)
    l = a @ np.array([0.2126, 0.7152, 0.0722], np.float32)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    mx, mn = a.max(2), a.min(2)
    nero = (mx < 8).mean() * 100
    rosso = ((r > 24) & (g < r * 0.30) & (b < r * 0.30)).mean() * 100
    sat = (mx - mn) / np.maximum(mx, 1)
    d = np.maximum(mx - mn, 1e-3)
    h = np.where(mx == r, ((g - b) / d) % 6, np.where(mx == g, (b - r) / d + 2, (r - g) / d + 4)) * 60
    ok = (mx > 20) & (sat > 0.18)
    ist = np.histogram(h[ok], 12, (0, 360))[0] / h.size * 100
    tinte = int((ist > 3).sum())
    det = (np.abs(np.diff(l, axis=1)).mean() + np.abs(np.diff(l, axis=0)).mean()) / 2
    esito = 'ok' if nero < 35 and rosso < 25 and tinte >= 2 and det >= 2 else 'NO'
    print(f'{esito}  {f.split("/")[-1]:28s} nero {nero:5.1f}%  rosso {rosso:5.1f}%  tinte {tinte}  dettaglio {det:.2f}  media {l.mean():.0f}')
