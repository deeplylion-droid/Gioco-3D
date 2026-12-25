"""La Polaroid 17: lo scatto del motore (tests/show/foto_palco.gd) dentro la carta della P16, un po' mosso e virato come le altre.
Uso: blender-venv/bin/python assets_src/show/foto_palco.py <scatto.png>"""
import sys
import numpy as np, cv2
T = 'godot/assets/models/polaroid/texture/'
carta = cv2.imread(T + 'P16.jpg').astype(np.float32) / 255
h, w = carta.shape[:2]
x0, y0, x1, y1 = round(.051 * w), round(.061 * h), round(.947 * w), round(.799 * h)
f = cv2.imread(sys.argv[1]).astype(np.float32) / 255
f = cv2.resize(f, (x1 - x0, y1 - y0), interpolation=cv2.INTER_AREA)
f = cv2.filter2D(f, -1, np.eye(5, dtype=np.float32) / 5) * .6 + f * .4          # appena mossa: battevano le mani
f = f + cv2.GaussianBlur(np.clip(f - .55, 0, 1), (0, 0), 18) * .8               # l'alone del lampo
f = np.clip(f, 0, 1) ** .82
f = f * np.array([.80, .93, 1.0]) + np.array([.055, .04, .05])                  # neri lattiginosi, bianchi caldi
yy, xx = np.mgrid[-1:1:f.shape[0] * 1j, -1:1:f.shape[1] * 1j]
f *= (1 - .38 * np.clip(xx ** 2 + yy ** 2 - .35, 0, 1.6))[..., None]
f += np.random.default_rng(3).normal(0, .014, f.shape[:2])[..., None]
carta[y0:y1, x0:x1] = np.clip(f, 0, 1)
cv2.imwrite(T + 'P17.jpg', (carta * 255).astype(np.uint8), [cv2.IMWRITE_JPEG_QUALITY, 90])
import shutil; shutil.copy(T + 'P16_rugosita.jpg', T + 'P17_rugosita.jpg')
