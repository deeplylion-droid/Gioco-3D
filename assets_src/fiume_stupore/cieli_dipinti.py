"""I quattro cieli delle quinte del labirinto (alba, mezzogiorno, tramonto, notte), dipinti a pennellate: un cielo di rumore con le sue
nuvole, ridipinto con migliaia di colpi di pennello larghi, medi e stretti. Si ripetono in orizzontale (2,58 m x 2,7 m a ripetizione).
Uso: /home/user/tools/blender-venv/bin/python assets_src/fiume_stupore/cieli_dipinti.py"""
import os
import numpy as np, cv2
QUI = os.path.dirname(os.path.abspath(__file__))
FUORI = os.path.join(QUI, '..', '..', 'godot', 'assets', 'fiume_stupore', 'cieli')
os.makedirs(FUORI, exist_ok=True)
N = 1024
rng = np.random.default_rng(2024)

def rumore(ottave, fx, fy):
    """fbm che si ripete in orizzontale"""
    out = np.zeros((N, N), np.float32); a = 1.0
    for o in range(ottave):
        w, h = fx * 2 ** o, fy * 2 ** o
        g = rng.random((h + 3, w)).astype(np.float32)
        g = np.concatenate([g, g[:, :3]], 1)
        x = np.linspace(0, w, N, endpoint=False, dtype=np.float32) + 0.0
        y = np.linspace(0, h, N, endpoint=False, dtype=np.float32) + 1.0
        mx, my = np.meshgrid(x, y)
        g = np.concatenate([g[:, w - 1:w], g], 1)
        out += a * cv2.remap(g, mx + 1, my, cv2.INTER_CUBIC); a *= 0.5
    out -= out.min(); return out / out.max()

def rampa(y, tappe):
    ys = [t[0] for t in tappe]
    return np.stack([np.interp(y, ys, [t[1][c] for t in tappe]) for c in range(3)], -1)

def sfumato(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)

def dipingi(img, mappa):
    """colpi di pennello lungo il verso delle nuvole, dal largo allo stretto"""
    tela = cv2.GaussianBlur(img, (0, 0), 18)
    gx = cv2.Sobel(cv2.GaussianBlur(mappa, (0, 0), 9), cv2.CV_32F, 1, 0); gy = cv2.Sobel(cv2.GaussianBlur(mappa, (0, 0), 9), cv2.CV_32F, 0, 1)
    ang = np.degrees(np.arctan2(gx, -gy))
    rilievo = np.zeros((N, N), np.float32)
    for largo, lungo, quanti, varia in ((26, 95, 1500, .05), (13, 60, 5200, .06), (6, 32, 9000, .07)):
        x = rng.integers(0, N, quanti); y = rng.integers(0, N, quanti)
        dett = np.abs(img - cv2.GaussianBlur(img, (0, 0), largo)).sum(-1)
        for i in range(quanti):
            if largo < 20 and dett[y[i], x[i]] < 0.03 and rng.random() < 0.6:
                continue
            c = np.clip(img[y[i], x[i]] * (1 + rng.normal(0, varia)) + rng.normal(0, varia * .25, 3), 0, 1)
            a = ang[y[i], x[i]] * 0.8 + rng.normal(0, 14)
            l = int(lungo * rng.uniform(.6, 1.2)); w = int(largo * rng.uniform(.7, 1.2))
            m = np.zeros((l + 12, l + 12), np.float32); q = (l + 12) // 2
            cv2.ellipse(m, (q, q), (l // 2, max(1, w // 2)), a, 0, 360, 1.0, -1, cv2.LINE_AA)
            setole = rng.uniform(.55, 1, (l + 12,)).astype(np.float32)
            yy, xx = np.mgrid[0:l + 12, 0:l + 12] - q
            v = (-xx * np.sin(np.radians(a)) + yy * np.cos(np.radians(a)))
            m *= setole[np.clip((v + q).astype(int), 0, l + 11)]
            px = (np.arange(l + 12) + x[i] - q) % N; py = np.arange(l + 12) + y[i] - q
            ok = (py >= 0) & (py < N)
            if not ok.any():
                continue
            ix = np.ix_(py[ok], px); mm = (m[ok] * .85)[..., None]
            tela[ix] = tela[ix] * (1 - mm) + c * mm
            rilievo[ix] = rilievo[ix] * (1 - mm[..., 0]) + (m[ok] * rng.uniform(.4, 1)) * mm[..., 0]
    return tela, rilievo

y = np.linspace(0, 1, N, dtype=np.float32)[:, None].repeat(N, 1)   # 0 in alto
x = np.linspace(0, 1, N, endpoint=False, dtype=np.float32)[None].repeat(N, 0)
h = lambda s: tuple(int(s[i:i + 2], 16) / 255 for i in (0, 2, 4))
CIELI = {
    'alba': dict(t=[(0, h('6f86b4')), (.4, h('b79bb8')), (.68, h('eab0a0')), (.88, h('f6d29a')), (1, h('f3e0b4'))], luce=h('ffe7cf'), ombra=h('a77f9e'), quanto=.52),
    'mezzogiorno': dict(t=[(0, h('2f7fb8')), (.5, h('6fb3d6')), (1, h('c4e3e6'))], luce=h('fffaf0'), ombra=h('8fa9c2'), quanto=.50),
    'tramonto': dict(t=[(0, h('4a3a6b')), (.35, h('a8456a')), (.62, h('e5673f')), (.85, h('f7a23f')), (1, h('f9cf6a'))], luce=h('ffc56b'), ombra=h('6d3050'), quanto=.50),
    'notte': dict(t=[(0, h('0a1030')), (.6, h('16214f')), (1, h('2c3a70'))], luce=h('5866a0'), ombra=h('0c1230'), quanto=.56),
}
for nome, c in CIELI.items():
    img = rampa(y, c['t']).astype(np.float32)
    n = rumore(6, 3, 5); n2 = np.roll(n, 26, 0)
    nuv = sfumato(c['quanto'], c['quanto'] + .16, n * (0.75 + .35 * np.sin(y * np.pi)))
    chiaro = np.clip(.5 + (n - n2) * 5.0, 0, 1)[..., None]
    col = np.array(c['ombra']) * (1 - chiaro) + np.array(c['luce']) * chiaro
    img = img * (1 - nuv[..., None] * .92) + col * nuv[..., None] * .92
    if nome in ('alba', 'tramonto', 'mezzogiorno'):
        cy = {'alba': .80, 'tramonto': .72, 'mezzogiorno': .20}[nome]; r = .085
        d = np.hypot(x - .5, y - cy); a = np.arctan2(y - cy, x - .5)
        raggi = (np.cos(a * 12) > .25) & (d > r * 1.25) & (d < r * 1.9)
        img[raggi] = img[raggi] * .35 + np.array(h('ffd76a')) * .65
        img[d < r] = h('ffdf7e') if nome != 'tramonto' else h('ff8a4a')
    else:
        d = np.hypot(x - .5, y - .27); img[d < .10] = h('e9e6c8')
        d2 = np.hypot(x - .545, y - .25); img[(d2 < .09) & (d < .12)] = h('131c46')
        for _ in range(46):
            sx, sy, sr = rng.random() * N, rng.random() * N * .85, rng.uniform(4, 9)
            p = [(sx + np.sin(k * np.pi / 5) * sr * (1 if k % 2 == 0 else .42), sy - np.cos(k * np.pi / 5) * sr * (1 if k % 2 == 0 else .42)) for k in range(10)]
            b = img.copy(); cv2.fillPoly(b, [np.int32(p)], h('f4ecc0'), cv2.LINE_AA); img = b
    tela, ril = dipingi(img.astype(np.float32), n)
    # vent'anni in un capannone allagato: la tela slavata, colature, umido dal basso
    col_ = cv2.GaussianBlur(rumore(3, 40, 1), (0, 0), 2); macchie = rumore(5, 4, 4)
    umido = sfumato(.78, 1.0, y + .10 * (macchie - .5)) * .55
    tela *= (1 - .16 * sfumato(.6, .9, col_) * sfumato(.1, .7, y))[..., None] * (1 - .13 * sfumato(.55, .8, macchie))[..., None]
    tela = tela * (1 - umido[..., None]) + tela * np.array([.42, .40, .34]) * umido[..., None]
    grana = cv2.GaussianBlur(rng.normal(0, 1, (N, N)).astype(np.float32), (0, 0), .8) * .012
    tela = np.clip(tela + grana[..., None], 0, 1)
    cv2.imwrite(os.path.join(FUORI, nome + '.jpg'), (tela[..., ::-1] * 255).astype(np.uint8), [cv2.IMWRITE_JPEG_QUALITY, 90])
    r8 = cv2.GaussianBlur(ril, (0, 0), 1.0); gx = cv2.Sobel(r8, cv2.CV_32F, 1, 0) * 1.1; gy = cv2.Sobel(r8, cv2.CV_32F, 0, 1) * 1.1
    nz = 1 / np.sqrt(gx ** 2 + gy ** 2 + 1); nn = np.stack([nz, gy * nz, -gx * nz], -1) * .5 + .5
    cv2.imwrite(os.path.join(FUORI, nome + '_n.jpg'), (nn * 255).astype(np.uint8), [cv2.IMWRITE_JPEG_QUALITY, 88])
    print('FATTO', nome)
