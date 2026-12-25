# L'impronta bagnata (0.8.0): dalla maschera asciutta di mani_impronta.py fa quella che si legge: più piena, col velo d'acqua
# nel cavo del palmo, le colature, il rilievo del bordo d'acqua e la texture orm (lucida).
# Uso: python tools/blender/mani_impronta_bagnata.py assets_src/corpo/impronta_asciutta.png godot/assets/models/corpo
import sys, cv2
import numpy as np
A = cv2.imread(sys.argv[1], cv2.IMREAD_UNCHANGED)[..., 3].astype(np.float32) / 255
W = A.shape[0]; yy, xx = np.mgrid[0:W, 0:W].astype(np.float32); rng = np.random.default_rng(8)
pieno = cv2.GaussianBlur(cv2.morphologyEx(A, cv2.MORPH_CLOSE, np.ones((9, 9), np.uint8)), (0, 0), 1.6)
B = np.clip(A ** .5 * .55 + pieno * .75, 0, 1)
# il cavo del palmo: un velo a chiazze, più sottile in mezzo
v = np.zeros_like(A)
cv2.fillPoly(v, [np.array([(178, 268), (215, 246), (262, 240), (318, 252), (330, 300), (352, 336), (290, 396), (228, 404), (190, 330)], np.int32)], 1.)
chiazze = cv2.resize(rng.normal(size=(22, 22)).astype(np.float32), (W, W), interpolation=cv2.INTER_CUBIC) + .6 * cv2.resize(rng.normal(size=(60, 60)).astype(np.float32), (W, W), interpolation=cv2.INTER_CUBIC)
v = cv2.GaussianBlur(v, (0, 0), 6) * (.34 + .30 * 1 / (1 + np.exp(-chiazze * 3.5)))
B = np.maximum(B, v)
# le colature: da polpastrelli e palmo, sottili, con la goccia in fondo
for x, y0, l, r in ((226, 400, 88, 3.2), (300, 412, 60, 2.6)):
    cx = x + 2.2 * np.sin(yy / 17 + x); t = np.clip((yy - y0) / l, 0, 1)
    riga = np.exp(-((xx - cx) / r) ** 2) * ((yy > y0) & (yy < y0 + l)) * (.45 + .35 * t)
    goccia = np.clip(1.25 - np.hypot(xx - (x + 2.2 * np.sin((y0 + l) / 17 + x)), (yy - y0 - l) * .75) / (r * 1.5), 0, 1)
    B = np.maximum(B, np.maximum(riga, goccia))
B[:3] = B[-3:] = 0; B[:, :3] = B[:, -3:] = 0
u8 = lambda z: (np.clip(z, 0, 1) * 255).astype(np.uint8); D = sys.argv[2]
cv2.imwrite(D + '/impronta.png', np.dstack([np.full((W, W, 3), 255, np.uint8), u8(B)]))
cv2.imwrite(D + '/impronta_luce.png', np.repeat(u8(B)[..., None], 3, 2))
h = cv2.GaussianBlur(np.clip(B * 1.6, 0, 1), (0, 0), 2.0) * 7
gx, gy = np.gradient(h, axis=1), np.gradient(h, axis=0); n = np.dstack([-gx, gy, np.ones_like(h)]); n /= np.linalg.norm(n, axis=2, keepdims=True)
cv2.imwrite(D + '/impronta_rilievo.png', u8(n[..., ::-1] * .5 + .5))
orm = np.zeros((W, W, 3), np.uint8); orm[..., 2] = 255; orm[..., 1] = 18
cv2.imwrite(D + '/impronta_orm.png', cv2.resize(orm, (16, 16)))
