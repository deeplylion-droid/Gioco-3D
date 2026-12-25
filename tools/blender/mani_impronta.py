# L'impronta del palmo del giocatore (decal), dalle capsule delle sue ossa vere: impronta.png, 512², dita in su, pollice a destra.
# Uso: python tools/blender/mani_impronta.py assets_src/corpo/mani_completo.blend godot/assets/models/corpo/impronta.png
import bpy, sys, json, cv2
import numpy as np
bpy.ops.wm.open_mainfile(filepath=sys.argv[1]); J = {k: np.array(v) for k, v in json.loads(bpy.context.scene['giunti']).items()}
W = 512; L = 0.24; yy, xx = np.mgrid[0:W, 0:W]; P = np.stack([(xx + .5) / W * L - L / 2, L / 2 - (yy + .5) / W * L], -1); c = np.array([0.012, 0.085])
raggi = dict(pollice=.0095, indice=.0080, medio=.0082, anulare=.0076, mignolo=.0066); rng = np.random.default_rng(5)
def r(n, f=4):
    z = np.zeros((W, W), np.float32)
    for k in range(f): q = n * 2 ** k; z += cv2.resize(rng.normal(size=(q, q)).astype(np.float32), (W, W), interpolation=cv2.INTER_CUBIC) * .55 ** k
    return z / z.std()
macchie, fine = r(9), r(70, 2); Q = P + np.stack([r(14, 2), r(14, 2)], -1) * .0007
def cap(a, b, ra):
    a, b = np.array(a)[:2] - c, np.array(b)[:2] - c; ab = b - a; t = np.clip(((Q - a) @ ab) / (ab @ ab), 0, 1); return np.linalg.norm(Q - a - t[..., None] * ab, axis=-1) - ra
A = np.zeros((W, W), np.float32); s = lambda d, m: 1 / (1 + np.exp(np.clip(d / m, -30, 30)))
for k, j in J.items():
    for i in range(3):
        a = j[i] + (j[i + 1] - j[i]) * (.46 if i == 0 else .10); b = j[i] + (j[i + 1] - j[i]) * (.93 if i < 2 else .78); A = np.maximum(A, s(cap(a, b, raggi[k] * (.80, .84, 1.0)[i]), .0006) * (.62, .8, 1.0)[i])
o = np.zeros(3); m = lambda a, b, t: a * (1 - t) + b * t
for a, b, ra, f in ((m(o, J['indice'][0], .97), m(o, J['mignolo'][0], .97), .0088, .9), (m(o, J['pollice'][1], .42), m(o, J['pollice'][1], .95), .0135, 1.), (m(o, J['mignolo'][0], .28), m(o, J['mignolo'][0], .80), .0115, .95)): A = np.maximum(A, s(cap(a, b, ra), .0009) * f)
A *= np.clip(.74 + .30 * macchie + .16 * fine, 0, 1)
# due colature
for x, y, l in ((.004, -.030, .034), (-.020, -.012, .022)):
    d = np.abs(P[..., 0] - x - .0008 * np.sin(P[..., 1] * 300)) - .0011; A = np.maximum(A, s(d, .0004) * (P[..., 1] < y) * np.clip((P[..., 1] - y + l) / l, 0, 1) * .7)
cv2.imwrite(sys.argv[2], np.dstack([np.full((W, W, 3), 255, np.uint8), (np.clip(A, 0, 1) * 255).astype(np.uint8)]), [9, 9])
cv2.imwrite(sys.argv[2].replace('.png', '_luce.png'), np.repeat((np.clip(A, 0, 1) * 255).astype(np.uint8)[..., None], 3, 2), [9, 9])
