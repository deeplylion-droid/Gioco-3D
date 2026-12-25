"""Il cartamodello della tua sagoma (tavolo della sartoria, nella tana): carta velina ritagliata attorno alla sagoma arancione del
corridoio del risveglio (assets/racconto/contorno_arancione.png), alla stessa grandezza: il giocatore la deve riconoscere. Sulla carta ci
sono la linea di taglio tratteggiata e l'occhio sulla testa. Nessuna scritta. Stampa dove vanno gli spilli (metri, dal centro).
Uso: blender-venv/bin/python assets_src/show_quinte/cartamodello.py"""
import os

import cv2
import numpy as np

QUI = os.path.dirname(os.path.abspath(__file__))
A = os.path.join(QUI, '..', '..', 'godot', 'assets')
src = cv2.imread(os.path.join(A, 'racconto', 'contorno_arancione.png'), cv2.IMREAD_UNCHANGED)
H, W = src.shape[:2]
K = W / 2.0                                    # il disegno è 2 x 1 m
linea = (src[..., 3] > 60).astype(np.uint8) * 255
chiusa = cv2.morphologyEx(linea, cv2.MORPH_CLOSE, np.ones((9, 9), np.uint8))
fuori = np.zeros((H + 2, W + 2), np.uint8)
v = cv2.copyMakeBorder(chiusa, 1, 1, 1, 1, cv2.BORDER_CONSTANT, value=0)
m = np.zeros((H + 4, W + 4), np.uint8)
cv2.floodFill(v, m, (0, 0), 128)
corpo = ((v != 128)[1:-1, 1:-1]).astype(np.uint8) * 255


def giro(mm):
    r = max(1, int(mm / 1000 * K))
    return cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (2 * r + 1, 2 * r + 1))


foglio = cv2.dilate(corpo, giro(16))
rng = np.random.default_rng(7)
grana = cv2.GaussianBlur(rng.random((H, W)).astype(np.float32), (0, 0), 1.2)
pieghe = cv2.GaussianBlur(rng.random((H, W)).astype(np.float32), (0, 0), 26)
pieghe = (pieghe - pieghe.mean()) / pieghe.std()
base = np.ones((H, W, 3), np.float32) * np.array([0.80, 0.70, 0.52]) * (0.96 + 0.05 * pieghe + 0.5 * (grana - 0.5))[..., None]
for x in (W // 4, W // 2, 3 * W // 4):
    base[:, x - 1:x + 1] *= 0.80
    base[:, x + 1:x + 2] *= 1.10
tratti = np.zeros((H, W), np.uint8)
c = max(cv2.findContours(cv2.erode(corpo, giro(12)), cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE)[0], key=len)[:, 0]
for i in range(0, len(c), 21):
    cv2.polylines(tratti, [c[i:i + 13].reshape(-1, 1, 2)], False, 255, 2, cv2.LINE_AA)
a = (tratti.astype(np.float32) / 255 * (0.75 + 0.5 * grana)).clip(0, 1)[..., None]
rgb = base * (1 - a) + np.array([0.16, 0.13, 0.30]) * a
# l'occhio sulla testa, quello del disegno, a pastello
occhio = np.zeros((H, W), bool)
occhio[int(H * 0.44):int(H * 0.60), int(W * 0.072):int(W * 0.170)] = True
o = (src[..., 3].astype(np.float32) / 255 * occhio * 0.92)[..., None]
rgb = rgb * (1 - o) + src[..., 2::-1].astype(np.float32) / 255 * o
rgb[(foglio > 0) & (cv2.erode(foglio, np.ones((3, 3), np.uint8)) == 0)] *= 0.7
out = np.dstack([(rgb[..., ::-1] * 255).clip(0, 255), foglio]).astype(np.uint8)
cv2.imwrite(os.path.join(A, 'show_quinte', 'texture', 'cartamodello.png'), out)
s = max(cv2.findContours(corpo, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE)[0], key=len)[:, 0]
print('SPILLI', ', '.join('Vector2(%.3f, %.3f)' % ((x - W / 2) / K, (y - H / 2) / K) for x, y in s[::int(0.19 * K)]))
f = np.argwhere(foglio > 0)
print('ingombro', (f.min(0) / K).round(3), (f.max(0) / K).round(3))
