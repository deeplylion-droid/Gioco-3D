"""Il disegno che la lanterna della tana proietta sui muri: pesci di luce, a tutto giro (panorama equirettangolare).
Uso: /home/user/tools/blender-venv/bin/python assets_src/interni/lanterna.py"""
import math, os, sys
import numpy as np, cv2
QUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(QUI, '../../tools/blender'))
import interni_kit as K
W, H = 1536, 768
S = 2
pesce = max(K.sagoma('pesce'), key=len)
im = np.zeros((H * S, W * S), np.uint8)
def metti(giro, alto, gradi, verso, ruota=0.0):
    cx, cy = giro * W * S, (0.5 - alto / 180.0) * H * S
    k = gradi / 360.0 * W * S
    r = math.radians(ruota)
    for dx in (-W * S, 0, W * S):
        p = [(cx + dx + k * (verso * x * math.cos(r) - y * math.sin(r)), cy - k * (verso * x * math.sin(r) + y * math.cos(r))) for x, y in pesce]
        cv2.fillPoly(im, [np.array(p, np.int32)], 255, cv2.LINE_AA)
        e = (cx + dx + k * (verso * -0.23 * math.cos(r) - 0.04 * math.sin(r)), cy - k * (verso * -0.23 * math.sin(r) + 0.04 * math.cos(r)))
        cv2.circle(im, (int(e[0]), int(e[1])), int(k * 0.022), 0, -1, cv2.LINE_AA)
for i in range(5):
    metti(0.10 + i * 0.2, 13 + 4 * math.sin(i * 2.1), 36, 1, 6 * math.sin(i * 1.7))
    metti(0.20 + i * 0.2, 33 + 3 * math.sin(i * 1.3), 27, 1, -5)
    metti(0.00 + i * 0.2 + 0.03, -6 + 3 * math.sin(i), 20, 1, 4)
for i in range(26):          # i forellini in cima
    cv2.circle(im, (int((i + 0.5) / 26 * W * S), int((0.5 - 56 / 180) * H * S)), 13, 200, -1, cv2.LINE_AA)
a = cv2.resize(im, (W, H), interpolation=cv2.INTER_AREA).astype(np.float32) / 255
a = cv2.GaussianBlur(np.hstack([a, a, a]), (0, 0), 1.6)[:, W:2 * W]
al = cv2.GaussianBlur(np.hstack([a, a, a]), (0, 0), 14)[:, W:2 * W]
v = np.linspace(90, -90, H)[:, None]
base = 0.50 + 0.35 * np.clip((v - 62) / 8, 0, 1)      # il coperchio è aperto: sul soffitto un tondo chiaro
out = np.clip(base + a * 0.95 + al * 0.18, 0, 1)
out *= np.clip((v + 46) / 14, 0.7, 1)
rgb = np.dstack([out * 0.72, out * 0.90, out])          # BGR: ambra nei bordi
rgb = rgb[::-1]          # Godot legge la panorama delle luci omni col cielo in basso
cv2.imwrite(os.path.join(QUI, '../../godot/assets/interni/texture/lanterna_pesci.png'), (np.clip(rgb, 0, 1) * 255).astype(np.uint8))
