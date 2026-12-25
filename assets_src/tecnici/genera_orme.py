#!/usr/bin/env python3
"""Le orme della gita dipinte a stampino davanti alle pompe: un paio da bambino e un paio da grande, vernice gialla
consumata. Uso: python assets_src/tecnici/genera_orme.py -> godot/assets/tecnici/cuore/orme_{bimbo,grande}.png"""
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy.ndimage import gaussian_filter
def suola(d, cx, lato, s, H):
    # punta in alto: avampiede, arco, tacco
    def el(x, y, a, b): d.ellipse([cx + lato * x * s - a * s, H / 2 + y * s - b * s, cx + lato * x * s + a * s, H / 2 + y * s + b * s], fill=255)
    P = [(-.30, -.55), (-.17, -.93), (.10, -.99), (.33, -.72), (.36, -.38), (.24, .02), (.22, .30)]
    d.polygon([(cx + lato * x * s, H / 2 + y * s) for x, y in P + [(-.16, .30), (-.17, .0), (-.31, -.30)]], fill=255)
    el(.03, -.62, .33, .36); el(.03, .60, .23, .31)
def fai(nome, seme, N=512):
    im = Image.new('L', (N * 2, N * 2)); d = ImageDraw.Draw(im); s = N * .86
    suola(d, N * .56, 1, s, N * 2) if False else None
    suola(d, N * .55, -1, s, N * 2); suola(d, N * 1.45, 1, s, N * 2)
    a = np.asarray(im.filter(ImageFilter.GaussianBlur(5)).resize((N, N)), float) / 255
    a = np.clip((a - .42) / .16, 0, 1)
    # lo stampino lascia una striscia fra pianta e tacco
    y = np.linspace(-1, 1, N)[:, None]; a = a * np.clip(np.abs(y - .20) / .012 - 2.2, 0, 1)
    r = np.random.default_rng(seme)
    n = lambda q: (lambda g: (g - g.mean()) / g.std())(gaussian_filter(r.random((N, N)), q))
    usura = np.clip(.72 + n(26) * .28 + n(5) * .22 + n(1.3) * .16, 0, 1)
    a = a * np.clip((usura - .32) * 2.2, 0, 1) * .92
    c = np.stack([232 + n(12) * 8, 176 + n(12) * 10, 52 + n(12) * 8], -1).clip(0, 255)
    Image.fromarray(np.dstack([c, a * 255]).astype(np.uint8), 'RGBA').save(f'godot/assets/tecnici/cuore/orme_{nome}.png', optimize=True)
fai('bimbo', 3); fai('grande', 8)
