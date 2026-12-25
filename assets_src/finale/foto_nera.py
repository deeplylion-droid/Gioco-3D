"""La foto nera: dai quattro scatti del motore (rendi_foto.gd) alle tre texture del gioco.
  allora.jpg   la foto finita   ·   senza.jpg   la stessa, con la barca vuota
  soglie.png   R quando compare ogni punto (0 subito, 1 per ultimo) · G dov'è il bambino · B il disco della luna
  seconda.jpg  (con «seconda» in fondo) la foto di chi lo rigioca dopo averlo finito
Uso: blender-venv/bin/python assets_src/finale/foto_nera.py <cartella degli scatti> [seconda]
"""
import os
import sys

import cv2
import numpy as np

D = sys.argv[1]
SECONDA = sys.argv[2:] == ['seconda']     # solo la foto della seconda partita: seconda.jpg, le altre tre non si toccano
FUORI = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'godot', 'assets', 'racconto', 'foto')
N, K = 1024, 0.4112
leggi = lambda n: cv2.resize(cv2.imread(os.path.join(D, n + '.png')).astype(np.float32) / 255, (N, N), interpolation=cv2.INTER_AREA)  # noqa: E731
senza, allora, vuota, stanza = [leggi(n) for n in (('seconda',) * 4 if SECONDA else ('senza', 'allora', 'vuota', 'stanza'))]
bl = lambda a, r: cv2.GaussianBlur(a, (0, 0), r)  # noqa: E731
rng = np.random.default_rng(97)


def rum(s, seme):
    r = np.random.default_rng(seme).random((max(2, N // s), max(2, N // s))).astype(np.float32)
    return cv2.resize(r, (N, N), interpolation=cv2.INTER_CUBIC)


y, x = np.mgrid[0:N, 0:N].astype(np.float32)
diff = lambda a, b: np.clip(bl(np.abs(a - b).max(-1), 2.0) * 14, 0, 1)  # noqa: E731
bambino = np.clip(bl(cv2.dilate((np.abs(allora - senza).max(-1) > 0.02).astype(np.float32), np.ones((9, 9))), 5), 0, 1)
gente = diff(senza, vuota)
barca = np.clip(bl(cv2.morphologyEx((np.abs(vuota - stanza).max(-1) > 0.03).astype(np.uint8), cv2.MORPH_OPEN, np.ones((13, 13))).astype(np.float32), 4), 0, 1)
barca *= np.clip((y - 575) / 30, 0, 1)
corde = np.clip(diff(vuota, stanza) - barca, 0, 1)
# la luna: TU (0, 1.6, -4.1), oblò a (0, 2.02, -9.44)
cy = N / 2 * (1 - (2.02 - 1.6) / 5.34 / K)
rl = 0.56 * 0.62 / 5.34 / K * N / 2
r = np.hypot(x - N / 2, y - cy)
luna = np.clip((rl - r) / 5 + 0.5, 0, 1)
inter = np.zeros((N, N), np.float32)
ub, vb = N / 2, 690.0
dentro = barca * np.clip(1 - np.hypot((x - ub) / 190, (y - vb) / 62), 0, 1)

lum = bl(senza.mean(-1), 6)
s = 0.86 - 0.22 * np.clip(lum * 2, 0, 1)
s = s * (1 - gente) + gente * (0.56 - 0.12 * np.clip(lum * 2, 0, 1))
s = s * (1 - corde) + corde * 0.72
s = s * (1 - luna) + luna * 0.25
s = s * (1 - barca) + barca * (0.13 + 0.12 * (1 - np.clip(lum * 2.2, 0, 1)))
s = s * (1 - dentro) + dentro * 0.70
s += 0.07 * (rum(90, 3) - 0.5) + 0.05 * (rum(22, 5) - 0.5)


g_ = np.clip(bl(cv2.dilate((np.abs(senza - vuota).max(-1) > 0.02).astype(np.float32), np.ones((7, 7))), 6), 0, 1)
g_ *= np.clip(np.abs(x - N / 2) / 150 - 0.55, 0, 1)


def pellicola(a):
    """La gente ai lati resta mezza in ombra e mossa: il flash prende solo la barca. Dei visi non si legge niente.
    La pasta della Polaroid: i lati fuori fuoco, le luci che sbavano, i neri verdastri, il giallo del tempo."""
    f = np.clip(np.hypot((x - N / 2) / 420, (y - 560) / 420) - 0.62, 0, 1)[..., None]
    a = a * (1 - f) + bl(a, 7) * f
    mosso = cv2.blur(bl(a, 4.5), (15, 5))
    luce = np.clip(1.25 - np.abs(x - N / 2) / 330 - np.clip((y - 640) / 700, 0, 1), 0.10, 1)[..., None]
    a = a * (1 - g_[..., None]) + mosso * luce * 0.95 * np.array([1.12, 1.0, 0.86]) * g_[..., None]
    a = bl(a, 0.9)
    a = a + 0.35 * bl(np.clip(a - 0.45, 0, 1), 22)
    a = np.clip(a * 1.35, 0, None)
    a = a / (1 + 0.35 * a)
    a = a * np.array([0.80, 0.97, 1.05]) + np.array([0.020, 0.026, 0.017])
    v = 1.06 - 0.42 * (np.hypot(x - N / 2, y - N / 2)[..., None] / 724) ** 2
    g = rng.normal(0, 1, (N, N, 1)).astype(np.float32)
    return np.clip(a * v + 0.012 * bl(g, 0.8)[..., None], 0, 1)


os.makedirs(FUORI, exist_ok=True)
if SECONDA:
    rng = np.random.default_rng(1)
    cv2.imwrite(os.path.join(FUORI, 'seconda.jpg'), (pellicola(leggi('seconda')) * 255).astype(np.uint8), [cv2.IMWRITE_JPEG_QUALITY, 92])
    print('fatta la seconda')
    sys.exit()
rng = np.random.default_rng(1)
A = pellicola(allora)
rng = np.random.default_rng(1)
B = pellicola(senza)
cv2.imwrite(os.path.join(FUORI, 'allora.jpg'), (A * 255).astype(np.uint8), [cv2.IMWRITE_JPEG_QUALITY, 92])
cv2.imwrite(os.path.join(FUORI, 'senza.jpg'), (B * 255).astype(np.uint8), [cv2.IMWRITE_JPEG_QUALITY, 92])
M = np.dstack([luna, bambino, np.clip(s, 0.03, 0.97)])     # BGR
cv2.imwrite(os.path.join(FUORI, 'soglie.png'), (cv2.resize(M, (512, 512), interpolation=cv2.INTER_AREA) * 255).astype(np.uint8))

# il foglio degli stadi, per guardarlo
stadi = []
for k in (0.06, 0.14, 0.40, 0.62, 0.86, 1.0):
    sm = lambda a, b, v: np.clip((v - a) / (b - a), 0, 1) ** 2 * (3 - 2 * np.clip((v - a) / (b - a), 0, 1))  # noqa: E731
    c = B + (A - B) * np.clip(bambino * sm(0.80, 0.97, k) + sm(0.88, 0.99, k), 0, 1)[..., None]
    m = sm(-0.07, 0.07, k - s)[..., None]
    eta = np.clip((k - s) / 0.30, 0, 1)[..., None]
    c = (c.mean(-1, keepdims=True) * 0.55 * np.array([0.86, 1.02, 0.93]) + 0.035) * (1 - eta) + c * eta
    l = (luna * (1 - sm(0.84, 0.96, k)))[..., None]
    c = c * (1 - l) + np.array([0.56, 0.57, 0.62]) * (0.5 + 0.5 * eta) * l
    c = np.array([0.062, 0.072, 0.052]) * (1 - m) + c * m
    stadi.append(cv2.resize(np.clip(c, 0, 1), (500, 500), interpolation=cv2.INTER_AREA))
cv2.imwrite(os.path.join(D, 'stadi.jpg'), (np.vstack([np.hstack(stadi[:3]), np.hstack(stadi[3:])]) * 255).astype(np.uint8), [cv2.IMWRITE_JPEG_QUALITY, 88])
print('fatto')
