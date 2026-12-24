"""Prova a occhio: una luna a pastello per ogni notte passata lontano dal gioco (1, 4, 7, 30), sul muro."""
import importlib.util, math, random, sys, os
import numpy as np
from PIL import Image, ImageFilter
Q = '/tmp/claude-0/s/039842774802/scratchpad/interfaccia_py/prova_icone.py'
spec = importlib.util.spec_from_file_location('prova_icone', Q)
sys.argv = ['x']
m = importlib.util.module_from_spec(spec)
src = open(Q).read().split("if __name__")[0]
exec(compile(src, Q, 'exec'), m.__dict__)
OUT = '/tmp/claude-0/s/039842774802/scratchpad/interfaccia_prova/out/'

def luna(seme, colore, spess=26, storta=0.0, rovescia=False):
    f = m.Foglio(seme)
    r = random.Random(seme)
    a0 = 50 + r.uniform(-14, 14) + storta
    # fuori: arco grande; dentro: arco spostato
    R = 0.33 * r.uniform(0.9, 1.05)
    cx, cy = 0.5, 0.5
    fuori = m.arco(cx, cy, R, a0, a0 + 235, 26)
    p0, p1 = fuori[0], fuori[-1]
    mx, my = (p0[0] + p1[0]) / 2, (p0[1] + p1[1]) / 2
    # la curva di dentro: quadratica che passa verso il centro pieno
    vx, vy = cx - mx, cy - my
    d = math.hypot(vx, vy) + 1e-6
    k = 0.21 * r.uniform(0.85, 1.15)
    ctrl = (mx + vx / d * k * 2.0, my + vy / d * k * 2.0)
    dentro = []
    for i in range(19):
        t = i / 18
        dentro.append(((1 - t) ** 2 * p1[0] + 2 * (1 - t) * t * ctrl[0] + t * t * p0[0], (1 - t) ** 2 * p1[1] + 2 * (1 - t) * t * ctrl[1] + t * t * p0[1]))
    pol = fuori + dentro
    if rovescia:
        pol = [(1 - x, y) for x, y in pol]
    f.pieno(pol, colore)
    f.tratto(pol + [pol[0]], colore, spessore=spess, bordo=False, passate=2)
    a = f.alfa[..., None]
    rgb = np.where(a > 1e-4, f.rgb / np.maximum(a, 1e-4), 0)
    return Image.fromarray(np.clip(np.dstack([rgb, f.alfa]) * 255, 0, 255).astype(np.uint8), 'RGBA')

T = (40, 170, 175)
varianti = [luna(11 + i, T) for i in range(6)]
rosa = luna(77, (255, 90, 168), spess=40, storta=20, rovescia=True)

def muro(w, h, seme):
    g = np.random.default_rng(seme)
    n = g.random((h // 8 + 1, w // 8 + 1)).astype(np.float32)
    n = np.array(Image.fromarray((n * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC)).astype(np.float32) / 255
    n2 = g.random((h, w)).astype(np.float32)
    y = np.linspace(1.15, 0.75, h)[:, None]
    base = np.array([58, 52, 48], np.float32)
    v = (0.86 + 0.16 * n + 0.07 * n2) * y
    im = base[None, None, :] * v[..., None]
    im[int(h * 0.62):int(h * 0.62) + 3] *= 0.55     # la riga dello zoccolo
    im[int(h * 0.62) + 3:] *= np.array([0.72, 0.82, 0.92])
    return im

PX_M = 749  # pixel per metro a 1,2 m di distanza, 1080p, campo 62
W, H = int(1.5 * PX_M * 0.62), int(0.95 * PX_M * 0.62)
quadri = []
for n in (1, 4, 7, 30):
    im = Image.fromarray(np.clip(muro(W, H, 3), 0, 255).astype(np.uint8)).convert('RGBA')
    r = random.Random(5)
    lato = int(0.115 * PX_M * 0.62)
    per_riga = 7
    x0, y0 = int(W * 0.10), int(H * 0.16)
    quale_rosa = 5 if n >= 7 else -1
    for i in range(n):
        c, rr = i % per_riga, i // per_riga
        x = x0 + c * int(lato * 1.52) + r.randint(-9, 9)
        y = y0 + rr * int(lato * 1.28) + r.randint(-10, 10) + int(3 * math.sin(c))
        l = rosa if i == quale_rosa else varianti[r.randrange(6)]
        s = int(lato * (1.75 if i == quale_rosa else r.uniform(0.86, 1.12)))
        q = l.resize((s, s), Image.LANCZOS).rotate(r.uniform(-16, 16), Image.BICUBIC)
        # la cera prende la luce del muro: 0,62 della tinta piena
        arr = np.array(q).astype(np.float32)
        arr[..., :3] *= 0.62 if i != quale_rosa else 0.80
        arr[..., 3] *= 0.93
        q = Image.fromarray(arr.astype(np.uint8), 'RGBA')
        im.alpha_composite(q, (max(0, x - (s - lato) // 2), max(0, y - (s - lato) // 2)))
    quadri.append(im.convert('RGB'))
foglio = Image.new('RGB', (W * 2 + 12, H * 2 + 12), (0, 0, 0))
for i, q in enumerate(quadri):
    foglio.paste(q, ((i % 2) * (W + 12), (i // 2) * (H + 12)))
foglio.save(OUT + 'lune.jpg', quality=92)
print(foglio.size, 'lato luna px (schermo 1080p a 1,2 m):', int(0.115 * PX_M))
