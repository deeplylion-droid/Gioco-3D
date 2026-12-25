"""La telecamera di carta del colpo 3 (CAM 3): un foglio ritagliato male, una telecamera a pastello con l'occhio rosso e una faccina nel
vetro, quattro pezzi di nastro. Uso: /home/user/tools/blender-venv/bin/python assets_src/regia/telecamera_di_carta.py
Scrive godot/assets/regia/telecamera_di_carta.png (544 x 400)."""
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

RADICE = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
sys.path.insert(0, os.path.join(RADICE, 'assets_src', 'scarabocchi'))
from pastello import Pastello, rumore  # noqa: E402

W, H = 544, 400


def main():
    rng = np.random.default_rng(3)
    # il foglio, tagliato con le forbici dalla punta tonda
    m = Image.new('L', (W * 2, H * 2), 0)
    bordo = [(28, 60), (150, 34), (300, 40), (420, 26), (512, 70), (524, 200), (508, 330), (400, 366), (250, 356), (120, 372), (34, 330), (20, 190)]
    pts = []
    for (a, b), (c, d) in zip(bordo, bordo[1:] + bordo[:1]):
        for t in np.linspace(0, 1, 5, endpoint=False):
            pts.append(((a + (c - a) * t + rng.normal(0, 2.2)) * 2, (b + (d - b) * t + rng.normal(0, 2.2)) * 2))
    ImageDraw.Draw(m).polygon(pts, fill=255)
    m = m.resize((W, H), Image.LANCZOS)
    carta = np.ones((H, W, 3), np.float32) * np.array([222, 212, 188], np.float32)
    carta *= (0.90 + 0.12 * rumore((H, W), 5, 60) + 0.04 * rumore((H, W), 6, 4))[..., None]
    macchia = np.clip((rumore((H, W), 9, 120) - 0.55) * 3, 0, 1)
    carta *= (1 - 0.22 * macchia)[..., None]
    foglio = Image.fromarray(np.clip(carta, 0, 255).astype(np.uint8)).convert('RGBA')
    p = Pastello(W, H, 33, mm=1.0)
    corpo = [(110, 130), (350, 122), (356, 268), (106, 274)]
    p.riempi(corpo, 'nero', 13, 13)
    for a, b in zip(corpo, corpo[1:] + corpo[:1]):
        p.linea(a, b, 'nero', 13)
    muso = [(352, 158), (438, 128), (440, 262), (354, 236)]
    for a, b in zip(muso, muso[1:] + muso[:1]):
        p.linea(a, b, 'nero', 12)
    p.riempi(muso, 'azzurro', 10, 12)
    p.linea((228, 274), (222, 322), 'nero', 15)
    p.linea((170, 324), (280, 326), 'nero', 15)
    p.ovale(150, 160, 11, 11, 'rosso', 15)
    # nel vetro, chi guarda: un quadrato con due occhi e un sorriso
    for a, b in [((382, 172), (418, 168)), ((418, 168), (420, 214)), ((420, 214), (384, 216)), ((384, 216), (382, 172))]:
        p.linea(a, b, 'bianco', 7)
    p.ovale(393, 188, 2, 2, 'bianco', 6)
    p.ovale(409, 187, 2, 2, 'bianco', 6)
    p.linea((391, 202), (411, 201), 'bianco', 5, 0.3)
    foglio.alpha_composite(p.finisci())
    foglio.putalpha(m)
    # il nastro agli angoli
    for x, y, g in [(48, 52, -38), (486, 56, 40), (50, 340, 36), (490, 338, -35)]:
        n = Image.new('RGBA', (96, 34), (214, 198, 150, 205))
        n = n.rotate(g, expand=True, resample=Image.BICUBIC)
        foglio.alpha_composite(n, (max(0, min(W - n.width, x - n.width // 2)), max(0, min(H - n.height, y - n.height // 2))))
    a = np.asarray(foglio).copy()
    a[a[..., 3] == 0, :3] = (200, 190, 165)
    Image.fromarray(a).save(os.path.join(RADICE, 'godot', 'assets', 'regia', 'telecamera_di_carta.png'), optimize=True)
    print('telecamera')


if __name__ == '__main__':
    main()
