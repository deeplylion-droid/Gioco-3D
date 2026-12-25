"""La luce della tanica passa attraverso acqua che si muove: il disegno che proietta (panorama equirettangolare per
OmniLight3D.light_projector). Creste di caustiche calcolate su una sfera, quindi senza cuciture ne' poli tirati.
Uso: python genera_caustiche.py  -> godot/addons/grafica/caustiche_lanterna.png"""
import os

import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter
from scipy.spatial import cKDTree

W, H = 1024, 512
rng = np.random.default_rng(24)
th = (np.arange(H) + 0.5) / H * np.pi
ph = (np.arange(W) + 0.5) / W * 2 * np.pi
P = np.stack([np.sin(th)[:, None] * np.cos(ph), np.cos(th)[:, None] * np.ones(W), np.sin(th)[:, None] * np.sin(ph)], -1).reshape(-1, 3)


def onde(p, f, n, seme):
    r = np.random.default_rng(seme)
    k = r.normal(size=(n, 3))
    k /= np.linalg.norm(k, axis=1)[:, None]
    fase = r.uniform(0, 2 * np.pi, n)
    d = r.normal(size=(n, 3))
    s = np.sin(p @ (k * f).T + fase)
    return s @ d / n ** 0.5


def rete(quanti, seme, storce):
    """I bordi fra le celle: sottili, che si ispessiscono negli incroci, come sul fondo di una piscina."""
    q = P + storce * onde(P, 5.0, 7, seme) + storce * 0.5 * onde(P, 11.0, 7, seme + 1)
    s = np.random.default_rng(seme).normal(size=(quanti, 3))
    s /= np.linalg.norm(s, axis=1)[:, None]
    d, _ = cKDTree(s).query(q, k=3)
    lato = d[:, 1] - d[:, 0]
    nodo = d[:, 2] - d[:, 0]
    scala = 2.0 / quanti ** 0.5
    return np.exp(-lato / (0.13 * scala)) * (0.55 + 0.9 * np.exp(-nodo / (0.35 * scala)))


a = rete(260, 1, 0.09)
b = rete(760, 5, 0.05)
velo = 0.5 + 0.5 * np.clip(onde(P, 3.0, 9, 9)[:, 0] * 0.9, -1, 1)
x = (0.95 * a + 0.4 * b) * (0.45 + 0.75 * velo)
x = x.reshape(H, W)
x = np.concatenate([x[:, -32:], x, x[:, :32]], 1)
x = (gaussian_filter(x, 0.8) * 0.85 + gaussian_filter(x, 7) * 0.4)[:, 32:-32]
x = np.clip(x / np.percentile(x, 99.3), 0, 1)
base = 0.10
y = base + (1 - base) * x ** 1.15
img = np.stack([y, y ** 1.12, y ** 1.05], -1)      # le creste un filo piu' chiare, il fondo piu' rosa
print('media', y.mean().round(3))
out = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'godot', 'addons', 'grafica', 'caustiche_lanterna.png')
Image.fromarray((np.clip(img, 0, 1) ** (1 / 2.2) * 255).astype(np.uint8)).save(out, optimize=True)
