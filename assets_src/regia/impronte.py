"""Le impronte bagnate delle scarpe del giocatore (colpo 1, «Le orme dentro le tue»): suola da lavoro col battistrada, l'acqua che non
prende dappertutto. Trasparenza = quanta acqua. Uso: /home/user/tools/blender-venv/bin/python assets_src/regia/impronte.py
Scrive godot/assets/regia/impronta_scarpa_sx.png e _dx.png (128 x 320; la punta in alto)."""
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

RADICE = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
sys.path.insert(0, os.path.join(RADICE, 'assets_src', 'scarabocchi'))
from pastello import rumore  # noqa: E402

W, H, K = 128, 320, 4


def suola():
    im = Image.new('L', (W * K, H * K), 0)
    d = ImageDraw.Draw(im)
    # il piede sinistro: la punta piega verso destra (l'alluce)
    pts = []
    for t in np.linspace(0, 1, 60):
        y = 14 + t * 292
        largo = 46 * np.sin(np.pi * min(1, t / 0.62)) ** 0.45 if t < 0.36 else 46 - 17 * np.sin(np.pi * np.clip((t - 0.36) / 0.40, 0, 1)) - 10 * np.clip((t - 0.5) / 0.5, 0, 1)
        if t > 0.92:
            largo *= np.sqrt(max(0.0, 1 - ((t - 0.92) / 0.08) ** 2))
        centro = 64 + 7 * np.cos(t * 3.0)
        pts.append((centro, y, largo))
    d.polygon([((c - l) * K, y * K) for c, y, l in pts] + [((c + l * 0.92) * K, y * K) for c, y, l in reversed(pts)], fill=255)
    # il battistrada: tasselli a spina, il vuoto sotto l'arco
    b = Image.new('L', im.size, 0)
    e = ImageDraw.Draw(b)
    for y in range(10, H, 17):
        for s in (-1, 1):
            e.line([(64 * K, y * K), ((64 + s * 60) * K, (y + 13) * K)], fill=255, width=6 * K)
    e.line([(64 * K, 0), (64 * K, H * K)], fill=255, width=4 * K)
    a = np.asarray(im.resize((W, H), Image.LANCZOS), np.float32) / 255
    v = np.asarray(b.resize((W, H), Image.LANCZOS), np.float32) / 255
    yy = np.linspace(0, 1, H)[:, None]
    arco = np.exp(-((yy - 0.60) / 0.055) ** 2)
    a *= 1 - 0.72 * v
    a *= 1 - 0.92 * arco
    return a


def main():
    fuori = os.path.join(RADICE, 'godot', 'assets', 'regia')
    for k, n in enumerate(('sx', 'dx')):
        a = suola()
        m = 0.55 * rumore((H, W), 11 + k, 26) + 0.45 * rumore((H, W), 31 + k, 7)
        a = np.clip(a * np.clip((m - 0.22) * 2.6, 0, 1.0), 0, 1)
        im = Image.fromarray((a * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.1))
        a = np.asarray(im)
        if k:
            a = a[:, ::-1]
        Image.fromarray(np.dstack([np.full_like(a, 255)] * 3 + [a])).save(os.path.join(fuori, f'impronta_scarpa_{n}.png'), optimize=True)
    print('impronte')


if __name__ == '__main__':
    main()
