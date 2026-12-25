"""L'acqua che cola addosso alle creature: texture ripetibile 256x512 (R quanto è bagnato il rivolo, G l'altezza per la
normale, B dove scorre la goccia). Rami quasi verticali che si spostano piano di lato. Uso: python rivoli.py"""
import os, cv2, numpy as np
R = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..', '..'))
rng = np.random.default_rng(7); W, H = 256, 512
filo = np.zeros((H, W * 3), np.float32); corsa = np.zeros((H, W * 3), np.float32)
for i in range(15):
    x0 = rng.uniform(0, W); f1, f2 = rng.uniform(0, 6.28, 2); a1, a2 = rng.uniform(2, 9), rng.uniform(1, 3); r = rng.uniform(1.2, 3.2); fase = rng.uniform()
    pt = [(x0 + a1 * np.sin(2 * np.pi * y / H + f1) + a2 * np.sin(6 * np.pi * y / H + f2), y) for y in range(H)]
    for y in range(H):
        for k in (0, W, 2 * W):
            cv2.circle(filo, (int(pt[y][0]) + k, y), max(1, int(r)), 1.0, -1)
            cv2.circle(corsa, (int(pt[y][0]) + k, y), int(r) + 3, (y / H + fase) % 1.0, -1)
lato = np.concatenate([filo] * 3)
alt = cv2.GaussianBlur(lato, (0, 0), 1.8)[H:2 * H, W:2 * W]; bag = cv2.GaussianBlur(lato, (0, 0), 4)[H:2 * H, W:2 * W]
m = np.dstack([corsa[:, W:2 * W], alt / alt.max(), np.clip(bag / bag.max() * 1.3, 0, 1)])
os.makedirs(f'{R}/godot/assets/creature_comuni', exist_ok=True)
cv2.imwrite(f'{R}/godot/assets/creature_comuni/rivoli.png', (m * 255).astype(np.uint8))
